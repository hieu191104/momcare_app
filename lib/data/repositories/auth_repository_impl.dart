import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_constants.dart';
import '../../core/storage/token_storage.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../models/api_models.dart';


/// Real implementation cua AuthRepository dung Dio
/// Thay the MockAuthRepository
class AuthRepositoryImpl implements AuthRepository {
  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;
  bool _isGoogleInitialized = false;

  AuthRepositoryImpl(this._apiClient, this._tokenStorage);

  @override
  Future<UserEntity> login({
    required String email, // Su dung nhu userName
    required String password,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.login,
        data: {
          'userName': email.trim(), // API dung userName khong phai email
          'password': password,
        },
        requireAuth: false,
      );

      final responseData = _safeParseMap(response.data);
      if (responseData == null) {
        throw Exception('Dữ liệu phản hồi không hợp lệ.');
      }
      final apiData = _safeParseMap(responseData['data']);
      if (apiData == null) {
        throw Exception('Dữ liệu tài khoản không hợp lệ.');
      }
      final model = LoginResponseModel.fromJson(apiData);

      // Luu tokens va thong tin user
      await _tokenStorage.saveTokens(
        accessToken: model.accessToken,
        refreshToken: model.refreshToken,
      );
      await _tokenStorage.saveIsGoogleLogin(false);
      await _tokenStorage.saveUserInfo(
        userId: model.userResponse.id,
        userName: model.userResponse.email,
        firstName: model.userResponse.firstName,
        lastName: model.userResponse.lastName,
      );

      // Lay babyId tu onboarding status va luu vao storage
      try {
        final onboardingRes = await _apiClient.get(ApiConstants.onboardingMe);
        final onboardingData = _safeParseMap(onboardingRes.data);
        if (onboardingData != null) {
          // API co the wrap trong 'data' hoac tra thang
          final payload = onboardingData.containsKey('data') &&
                  onboardingData['data'] is Map
              ? Map<String, dynamic>.from(onboardingData['data'] as Map)
              : onboardingData;

          final babyId = (payload['babyId'] ?? payload['BabyId'])?.toString();
          final babyName = (payload['babyName'] ?? payload['BabyName'])?.toString();
          final isCompleted =
              payload['isCompleted'] as bool? ?? payload['IsCompleted'] as bool? ?? false;
          final stage =
              (payload['currentStage'] ?? payload['CurrentStage'])?.toString();

          if (babyId != null && babyId.isNotEmpty) {
            await _tokenStorage.saveBabyId(babyId);
          }
          await _tokenStorage.saveOnboardingStatus(
            isCompleted: isCompleted,
            currentStage: stage,
          );
          if (babyName != null && babyName.isNotEmpty) {
            // Luu ten be de hien thi tren UI
            await _tokenStorage.saveBabyName(babyName);
          }
        }
      } catch (_) {
        // Neu chua onboarding thi bo qua, khong block dang nhap
      }

      return model.toEntity();
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Future<UserEntity> loginWithGoogle() async {
    try {
      if (!_isGoogleInitialized) {
        try {
          await GoogleSignIn.instance.initialize(
            clientId: '765675771658-87o1pov21gr0a3f0a28kge8gitpn1o4u.apps.googleusercontent.com',
            serverClientId: '765675771658-87o1pov21gr0a3f0a28kge8gitpn1o4u.apps.googleusercontent.com',
          );
        } catch (e) {
          // Bỏ qua lỗi nếu GoogleSignIn đã được initialize (thường gặp khi hot restart)
          if (!e.toString().contains('already called')) {
            rethrow;
          }
        }
        _isGoogleInitialized = true;
      }
      final GoogleSignInAccount googleUser = await GoogleSignIn.instance.authenticate(
        scopeHint: ['email'],
      );

      final String email = googleUser.email;
      final String displayName = googleUser.displayName ?? 'Google User';

      final response = await _apiClient.post(
        ApiConstants.googleLogin,
        data: {
          'email': email,
          'fullName': displayName,
        },
        requireAuth: false,
      );

      final responseData = _safeParseMap(response.data);
      if (responseData == null) {
        throw Exception('Dữ liệu phản hồi không hợp lệ.');
      }
      final apiData = _safeParseMap(responseData['data']);
      if (apiData == null) {
        throw Exception('Dữ liệu tài khoản không hợp lệ.');
      }
      final model = LoginResponseModel.fromJson(apiData);

      // Luu tokens va thong tin user
      await _tokenStorage.saveTokens(
        accessToken: model.accessToken,
        refreshToken: model.refreshToken,
      );
      await _tokenStorage.saveIsGoogleLogin(true);
      await _tokenStorage.saveUserInfo(
        userId: model.userResponse.id,
        userName: model.userResponse.email,
        firstName: model.userResponse.firstName,
        lastName: model.userResponse.lastName,
      );

      // Lay babyId tu onboarding status va luu vao storage
      try {
        final onboardingRes = await _apiClient.get(ApiConstants.onboardingMe);
        final onboardingData = _safeParseMap(onboardingRes.data);
        if (onboardingData != null) {
          final payload = onboardingData.containsKey('data') &&
                  onboardingData['data'] is Map
              ? Map<String, dynamic>.from(onboardingData['data'] as Map)
              : onboardingData;

          final babyId = (payload['babyId'] ?? payload['BabyId'])?.toString();
          final babyName = (payload['babyName'] ?? payload['BabyName'])?.toString();
          final isCompleted =
              payload['isCompleted'] as bool? ?? payload['IsCompleted'] as bool? ?? false;
          final stage =
              (payload['currentStage'] ?? payload['CurrentStage'])?.toString();

          if (babyId != null && babyId.isNotEmpty) {
            await _tokenStorage.saveBabyId(babyId);
          }
          await _tokenStorage.saveOnboardingStatus(
            isCompleted: isCompleted,
            currentStage: stage,
          );
          if (babyName != null && babyName.isNotEmpty) {
            await _tokenStorage.saveBabyName(babyName);
          }
        }
      } catch (_) {
        // Neu chua onboarding thi bo qua, khong block dang nhap
      }

      return model.toEntity();
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    } catch (e) {
      throw Exception(e.toString());
    }
  }


  @override
  Future<UserEntity> register({
    required String email,
    required String password,
    required String fullName,
    required String phoneNumber,
  }) {
    // Khong su dung — dung registerFull thay the
    throw UnimplementedError('Su dung registerFull thay the');
  }

  /// Dang ky voi day du thong tin theo API
  Future<void> registerFull({
    required String firstName,
    required String lastName,
    required String email,
    required String userName,
    required String password,
    required String confirmPassword,
    String? phoneNumber,
    String role = 'MOTHER',
  }) async {
    try {
      await _apiClient.post(
        ApiConstants.register,
        data: {
          'firstName': firstName.trim(),
          'lastName': lastName.trim(),
          'email': email.trim(),
          'userName': userName.trim(),
          'password': password,
          'confirmPassword': confirmPassword,
          'phoneNumber': phoneNumber?.trim(),
          'role': role,
        },
        requireAuth: false,
      );
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  @override
  Future<void> logout() async {
    try {
      final refreshToken = _tokenStorage.refreshToken;
      if (refreshToken != null) {
        await _apiClient.post(
          ApiConstants.logout,
          data: {'refreshToken': refreshToken},
        );
      }
    } catch (_) {
      // Logout cuc bo du server co loi
    } finally {
      await _tokenStorage.clearUserSession();
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {}
    }
  }

  @override
  Future<UserEntity?> getCurrentUser() async {
    if (!_tokenStorage.isLoggedIn) return null;

    return UserEntity(
      id: _tokenStorage.userId ?? '',
      firstName: _tokenStorage.firstName ?? '',
      lastName: _tokenStorage.lastName ?? '',
      email: _tokenStorage.userName ?? '',
      accessToken: _tokenStorage.accessToken ?? '',
      refreshToken: _tokenStorage.refreshToken ?? '',
    );
  }

  /// Hoan thanh onboarding (tao be) → tu dong luu babyId vao storage
  Future<void> completeOnboarding({
    required String stage,
    String? babyName,
    DateTime? babyBirthDate,
    String? babyGender,
    DateTime? expectedDueDate,
    int? currentPregnancyWeek,
    DateTime? lastPeriodDate,
  }) async {
    try {
      // Bước 1: Gửi thông tin onboarding → backend tạo Baby hoặc Pregnancy record
      await _apiClient.post(
        ApiConstants.onboarding,
        data: {
          'stage': stage,
          if (babyName != null) 'babyName': babyName,
          if (babyBirthDate != null)
            'babyBirthDate': babyBirthDate.toIso8601String(),
          if (babyGender != null) 'babyGender': babyGender,
          if (expectedDueDate != null)
            'expectedDueDate': expectedDueDate.toIso8601String(),
          if (currentPregnancyWeek != null)
            'currentPregnancyWeek': currentPregnancyWeek,
          if (lastPeriodDate != null)
            'lastPeriodDate': lastPeriodDate.toIso8601String(),
        },
      );

      // Bước 2: Gọi /onboarding/me để lấy babyId vừa được tạo và lưu vào storage
      final onboardingRes = await _apiClient.get(ApiConstants.onboardingMe);
      final onboardingData = _safeParseMap(onboardingRes.data);
      if (onboardingData != null) {
        final payload = onboardingData.containsKey('data') &&
                onboardingData['data'] is Map
            ? Map<String, dynamic>.from(onboardingData['data'] as Map)
            : onboardingData;

        final fetchedBabyId = (payload['babyId'] ?? payload['BabyId'])?.toString();
        final fetchedBabyName =
            (payload['babyName'] ?? payload['BabyName'])?.toString();
        final fetchedStage =
            (payload['currentStage'] ?? payload['CurrentStage'])?.toString();

        if (fetchedBabyId != null && fetchedBabyId.isNotEmpty) {
          await _tokenStorage.saveBabyId(fetchedBabyId);
        }
        if (fetchedBabyName != null && fetchedBabyName.isNotEmpty) {
          await _tokenStorage.saveBabyName(fetchedBabyName);
        }
        await _tokenStorage.saveOnboardingStatus(
          isCompleted: true,
          currentStage: fetchedStage ?? stage,
        );
      }
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  /// Lay trang thai onboarding
  Future<Map<String, dynamic>> getOnboardingStatus() async {
    try {
      final response = await _apiClient.get(ApiConstants.onboardingMe);
      final parsed = _safeParseMap(response.data);
      return parsed ?? {};
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Map<String, dynamic>? _safeParseMap(dynamic data) {
    if (data == null) return null;
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    if (data is String && data.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(data);
        if (decoded is Map<String, dynamic>) return decoded;
        if (decoded is Map) return Map<String, dynamic>.from(decoded);
      } catch (_) {}
    }
    return null;
  }

  @override
  Future<void> forgotPassword(String email) async {
    try {
      await _apiClient.post(
        ApiConstants.forgotPassword,
        data: {'email': email.trim()},
        requireAuth: false,
      );
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  @override
  Future<void> resetPassword(String email, String token, String newPassword, String confirmNewPassword) async {
    try {
      await _apiClient.post(
        ApiConstants.resetPassword,
        data: {
          'email': email.trim(),
          'token': token.trim(),
          'newPassword': newPassword,
          'confirmNewPassword': confirmNewPassword,
        },
        requireAuth: false,
      );
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  @override
  Future<void> changePassword(String currentPassword, String newPassword, String confirmNewPassword) async {
    try {
      await _apiClient.post(
        ApiConstants.changePassword,
        data: {
          'currentPassword': currentPassword,
          'newPassword': newPassword,
          'confirmNewPassword': confirmNewPassword,
        },
        requireAuth: true,
      );
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }
}

