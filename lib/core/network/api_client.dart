import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import '../storage/token_storage.dart';
import 'api_constants.dart';
import 'package:flutter/material.dart';
import '../../main.dart';
import '../../app/features/auth/screens/login_screen.dart';

/// Dio HTTP Client voi Bearer token interceptor
/// Tu dong gan Authorization header cho moi request co auth
class ApiClient {
  final Dio _dio;
  final TokenStorage _tokenStorage;

  ApiClient(this._tokenStorage) : _dio = _buildDio() {
    _dio.interceptors.add(_AuthInterceptor(_dio, _tokenStorage));
  }

  static Dio _buildDio() {
    final dio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    // Bỏ qua lỗi chứng chỉ SSL cho môi trường Dev (https localhost)
    // Chi ap dung cho Mobile / Desktop (khong ho tro tren Web)
    if (!kIsWeb) {
      dio.httpClientAdapter = IOHttpClientAdapter(
        createHttpClient: () {
          final client = HttpClient();
          client.badCertificateCallback =
              (X509Certificate cert, String host, int port) => true;
          return client;
        },
      );
    }

    return dio;
  }

  // ── GET ──────────────────────────────────────────────────

  Future<Response> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool requireAuth = true,
    Map<String, dynamic>? extra,
  }) =>
      _dio.get(
        path,
        queryParameters: queryParameters,
        options: Options(extra: {
          'requireAuth': requireAuth,
          if (extra != null) ...extra,
        }),
      );

  // ── POST ─────────────────────────────────────────────────

  Future<Response> post(
    String path, {
    dynamic data,
    bool requireAuth = true,
    Map<String, dynamic>? extra,
  }) =>
      _dio.post(
        path,
        data: data,
        options: Options(extra: {
          'requireAuth': requireAuth,
          if (extra != null) ...extra,
        }),
      );

  // ── PUT ──────────────────────────────────────────────────

  Future<Response> put(
    String path, {
    dynamic data,
    bool requireAuth = true,
    Map<String, dynamic>? extra,
  }) =>
      _dio.put(
        path,
        data: data,
        options: Options(extra: {
          'requireAuth': requireAuth,
          if (extra != null) ...extra,
        }),
      );

  // ── DELETE ───────────────────────────────────────────────

  Future<Response> delete(
    String path, {
    bool requireAuth = true,
    Map<String, dynamic>? extra,
  }) =>
      _dio.delete(
        path,
        options: Options(extra: {
          'requireAuth': requireAuth,
          if (extra != null) ...extra,
        }),
      );

  // ── PATCH ────────────────────────────────────────────────

  Future<Response> patch(
    String path, {
    dynamic data,
    bool requireAuth = true,
    Map<String, dynamic>? extra,
  }) =>
      _dio.patch(
        path,
        data: data,
        options: Options(extra: {
          'requireAuth': requireAuth,
          if (extra != null) ...extra,
        }),
      );

  // ── UPLOAD FILE ──────────────────────────────────────────

  Future<Response> uploadFile(
    String path, {
    required FormData formData,
    bool requireAuth = true,
    Map<String, dynamic>? extra,
  }) =>
      _dio.post(
        path,
        data: formData,
        options: Options(
          contentType: 'multipart/form-data',
          extra: {
            'requireAuth': requireAuth,
            if (extra != null) ...extra,
          },
        ),
      );
}

/// Interceptor tu dong them Bearer token va xu ly loi 401
class _AuthInterceptor extends Interceptor {
  final Dio _dio;
  final TokenStorage _tokenStorage;
  static bool _isRefreshing = false;
  static final List<MapEntry<RequestOptions, ErrorInterceptorHandler>> _requestQueue = [];

  _AuthInterceptor(this._dio, this._tokenStorage);

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) {
    final requireAuth = options.extra['requireAuth'] ?? true;

    if (requireAuth) {
      String? token;
      if ((options.extra['useFamilyToken'] == true || 
           (options.path.startsWith('/family/') && 
            !options.path.startsWith('/family/connected/'))) && 
          !_tokenStorage.isFamilySession) {
        token = _tokenStorage.familyAccessToken;
      }
      token ??= _tokenStorage.accessToken;

      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }

    handler.next(options);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    // Lay thong bao loi tu body API tra ve
    final responseData = err.response?.data;
    String message = 'Da xay ra loi. Vui long thu lai.';

    if (responseData is Map<String, dynamic>) {
      message = responseData['message'] as String? ?? message;
    } else if (responseData is String) {
      try {
        final parsed = jsonDecode(responseData) as Map<String, dynamic>;
        message = parsed['message'] as String? ?? message;
      } catch (_) {}
    }

    final requireAuth = err.requestOptions.extra['requireAuth'] ?? true;
    if (err.response?.statusCode == 401 && requireAuth) {
      final options = err.requestOptions;

      if (_isRefreshing) {
        _requestQueue.add(MapEntry(options, handler));
        return;
      }

      _isRefreshing = true;
      try {
        final refreshToken = _tokenStorage.refreshToken;
        final accessToken = _tokenStorage.accessToken;

        if (refreshToken != null && refreshToken.isNotEmpty) {
          final refreshDio = Dio(BaseOptions(baseUrl: ApiConstants.baseUrl));
          if (!kIsWeb) {
            refreshDio.httpClientAdapter = IOHttpClientAdapter(
              createHttpClient: () {
                final client = HttpClient();
                client.badCertificateCallback = (cert, host, port) => true;
                return client;
              },
            );
          }

          final response = await refreshDio.post(
            ApiConstants.refreshToken,
            data: {'refreshToken': refreshToken},
            options: Options(
              headers: {'Authorization': 'Bearer $accessToken'},
            ),
          );

          if (response.statusCode == 200) {
            var data = response.data;
            if (data is String) {
              try { data = jsonDecode(data); } catch (_) {}
            }
            final newAccessToken = data['data']['accessToken'];
            final newRefreshToken = data['data']['refreshToken'];
            
            await _tokenStorage.saveTokens(
              accessToken: newAccessToken,
              refreshToken: newRefreshToken,
            );

            // Retry current request
            options.headers['Authorization'] = 'Bearer $newAccessToken';
            final retryResponse = await _dio.fetch(options);
            handler.resolve(retryResponse);

            // Retry all queued requests
            for (final entry in _requestQueue) {
              final queuedOptions = entry.key;
              final queuedHandler = entry.value;
              queuedOptions.headers['Authorization'] = 'Bearer $newAccessToken';
              try {
                final queuedResponse = await _dio.fetch(queuedOptions);
                queuedHandler.resolve(queuedResponse);
              } catch (e) {
                queuedHandler.next(e as DioException);
              }
            }
            _requestQueue.clear();
            _isRefreshing = false;
            return;
          }
        }
      } catch (_) {
        // Refresh failed
      } finally {
        _isRefreshing = false;
      }

      // If refresh failed, clean up and redirect
      await _tokenStorage.clearAll();

      for (final entry in _requestQueue) {
        final queuedHandler = entry.value;
        queuedHandler.next(DioException(
          requestOptions: entry.key,
          error: 'Phiên đăng nhập đã hết hạn.',
          message: 'Phiên đăng nhập đã hết hạn.',
        ));
      }
      _requestQueue.clear();

      WidgetsBinding.instance.addPostFrameCallback((_) {
        MomCareApp.navigatorKey.currentState?.pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (_) => false,
        );
      });
    }

    // Tao DioException voi thong bao de hieu
    final newErr = DioException(
      requestOptions: err.requestOptions,
      response: err.response,
      type: err.type,
      error: message,
      message: message,
    );

    handler.next(newErr);
  }
}

/// Extension trich xuat loi tu DioException
extension DioErrorMessage on DioException {
  String get userMessage {
    if (message != null && message!.isNotEmpty) return message!;
    switch (type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
        return 'Ket noi qua lau. Vui long kiem tra mang.';
      case DioExceptionType.connectionError:
        return 'Khong the ket noi den may chu. Kiem tra lai mang.';
      default:
        return 'Da xay ra loi. Vui long thu lai.';
    }
  }
}
