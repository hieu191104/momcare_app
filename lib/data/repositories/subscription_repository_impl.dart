import 'dart:convert';
import 'package:dio/dio.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_constants.dart';

class SubscriptionRepositoryImpl {
  final ApiClient _apiClient;

  SubscriptionRepositoryImpl(this._apiClient);

  Future<Map<String, dynamic>> getSubscriptionStatus() async {
    try {
      final response = await _apiClient.get(
        ApiConstants.subscriptionStatus,
        requireAuth: true,
      );
      var data = response.data;
      if (data is String) {
        try {
          data = jsonDecode(data);
        } catch (_) {}
      }
      if (data is Map<String, dynamic>) {
        return data['data'] as Map<String, dynamic>? ?? {};
      }
      return {};
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Future<Map<String, dynamic>> upgradeSubscription(String planType, int durationMonths) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.subscriptionUpgrade,
        data: {
          'planType': planType,
          'durationMonths': durationMonths,
        },
        requireAuth: true,
      );
      var data = response.data;
      if (data is String) {
        try {
          data = jsonDecode(data);
        } catch (_) {}
      }
      if (data is Map<String, dynamic>) {
        return data['data'] as Map<String, dynamic>? ?? {};
      }
      return {};
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Future<Map<String, dynamic>> askAiAgent({
    required String message,
    required String conversationId,
    required List<Map<String, dynamic>> history,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.aiAgentChat,
        data: {
          'message': message,
          'conversationId': conversationId,
          'history': history,
        },
        requireAuth: true,
      );
      var data = response.data;
      if (data is String) {
        try {
          data = jsonDecode(data);
        } catch (_) {}
      }
      if (data is Map<String, dynamic>) {
        return data['data'] as Map<String, dynamic>? ?? {};
      }
      return {};
    } on DioException catch (e) {
      if (e.response?.statusCode == 403) {
        final payload = e.response?.data;
        if (payload is Map && (payload['code'] == 'UPGRADE_REQUIRED' || payload['Code'] == 'UPGRADE_REQUIRED' ||
            (payload['error'] is Map && (payload['error']['code'] == 'UPGRADE_REQUIRED' || payload['error']['Code'] == 'UPGRADE_REQUIRED')))) {
          throw Exception('UPGRADE_REQUIRED');
        }
      }
      if (e.response?.statusCode == 429) {
        final payload = e.response?.data;
        if (payload is Map && (payload['code'] == 'LIMIT_EXHAUSTED' || payload['Code'] == 'LIMIT_EXHAUSTED' ||
            (payload['error'] is Map && (payload['error']['code'] == 'LIMIT_EXHAUSTED' || payload['error']['Code'] == 'LIMIT_EXHAUSTED')))) {
          throw Exception('LIMIT_EXHAUSTED');
        }
      }
      throw Exception(e.userMessage);
    }
  }

  Future<Map<String, dynamic>> confirmAiAction({
    required String toolName,
    required Map<String, dynamic> args,
    required bool confirmed,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.aiAgentConfirmAction,
        data: {
          'toolName': toolName,
          'args': args,
          'confirmed': confirmed,
        },
        requireAuth: true,
      );
      var data = response.data;
      if (data is String) {
        try {
          data = jsonDecode(data);
        } catch (_) {}
      }
      if (data is Map<String, dynamic>) {
        return data;
      }
      return {};
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Future<Map<String, dynamic>> askChatbot(String message) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.chatbotAsk,
        data: {'message': message},
        requireAuth: true,
      );
      var data = response.data;
      if (data is String) {
        try {
          data = jsonDecode(data);
        } catch (_) {}
      }
      if (data is Map<String, dynamic>) {
        return data; // contains {"success": true, "reply": "...", "remainingQueries": 29}
      }
      return {};
    } on DioException catch (e) {
      if (e.response?.statusCode == 403) {
        final payload = e.response?.data;
        if (payload is Map && (payload['code'] == 'UPGRADE_REQUIRED' || payload['Code'] == 'UPGRADE_REQUIRED')) {
          throw Exception('UPGRADE_REQUIRED');
        }
      }
      if (e.response?.statusCode == 429) {
        final payload = e.response?.data;
        if (payload is Map && (payload['code'] == 'LIMIT_EXHAUSTED' || payload['Code'] == 'LIMIT_EXHAUSTED')) {
          throw Exception('LIMIT_EXHAUSTED');
        }
      }
      throw Exception(e.userMessage);
    }
  }

  Future<Map<String, dynamic>> createPayment(String packageType, int durationMonths, {String? returnUrl, String? cancelUrl}) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.paymentCreate,
        data: {
          'packageType': packageType,
          'durationMonths': durationMonths,
          if (returnUrl != null) 'returnUrl': returnUrl,
          if (cancelUrl != null) 'cancelUrl': cancelUrl,
        },
        requireAuth: true,
      );
      var data = response.data;
      if (data is String) {
        try {
          data = jsonDecode(data);
        } catch (_) {}
      }
      if (data is Map<String, dynamic>) {
        return data['data'] as Map<String, dynamic>? ?? {};
      }
      return {};
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Future<Map<String, dynamic>> checkPaymentStatus(String orderCode) async {
    try {
      final response = await _apiClient.get(
        ApiConstants.paymentStatus(orderCode),
        requireAuth: true,
      );
      var data = response.data;
      if (data is String) {
        try {
          data = jsonDecode(data);
        } catch (_) {}
      }
      if (data is Map<String, dynamic>) {
        return data['data'] as Map<String, dynamic>? ?? {};
      }
      return {};
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Future<Map<String, dynamic>> redeemPromoCode(String code) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.promoCodeRedeem,
        data: {'code': code},
        requireAuth: true,
      );
      var data = response.data;
      if (data is String) {
        try {
          data = jsonDecode(data);
        } catch (_) {}
      }
      if (data is Map<String, dynamic>) {
        return data; // Return full response map to parse message and success status
      }
      return {};
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }
}
