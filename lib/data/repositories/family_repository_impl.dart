import 'dart:convert';
import 'package:dio/dio.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_constants.dart';
import '../models/family_models.dart';
import '../models/mom_health_models.dart';

class FamilyRepositoryImpl {
  final ApiClient _apiClient;

  FamilyRepositoryImpl(this._apiClient);

  // 1. Get grants (GET /family-access/grants)
  Future<List<FamilyGrantModel>> getGrants() async {
    try {
      final response = await _apiClient.get(
        ApiConstants.familyGrants,
        requireAuth: true,
      );
      final raw = response.data;
      List<dynamic> list;
      if (raw is Map<String, dynamic> && raw['data'] is List) {
        list = raw['data'] as List<dynamic>;
      } else if (raw is List) {
        list = raw;
      } else if (raw is String) {
        try {
          final decoded = jsonDecode(raw);
          if (decoded is Map<String, dynamic> && decoded['data'] is List) {
            list = decoded['data'] as List<dynamic>;
          } else if (decoded is List) {
            list = decoded;
          } else {
            list = [];
          }
        } catch (_) {
          list = [];
        }
      } else {
        list = [];
      }
      return list
          .map((e) => FamilyGrantModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  // 2. Create grant (POST /family-access/grants)
  Future<FamilyGrantModel> createGrant({
    required String displayName,
    required String relationship,
    required bool canViewMood,
    required bool canViewAppointments,
    required bool canViewBabyTracking,
    required bool canViewPostpartumHealth,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.familyGrants,
        data: {
          'displayName': displayName,
          'relationship': relationship,
          'canViewMood': canViewMood,
          'canViewAppointments': canViewAppointments,
          'canViewBabyTracking': canViewBabyTracking,
          'canViewPostpartumHealth': canViewPostpartumHealth,
        },
        requireAuth: true,
      );
      final payload = _unpackData(response.data);
      return FamilyGrantModel.fromJson(payload);
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  // 3. Revoke grant (DELETE /family-access/grants/{id})
  Future<bool> revokeGrant(String id) async {
    try {
      final response = await _apiClient.delete(
        ApiConstants.familyGrantRevoke(id),
        requireAuth: true,
      );
      final payload = response.data;
      if (payload is Map<String, dynamic>) {
        return payload['success'] as bool? ?? true;
      }
      return true;
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  // 3.5. Update grant (PUT /family-access/grants/{id})
  Future<FamilyGrantModel> updateGrant({
    required String id,
    required String displayName,
    required String relationship,
    required bool canViewMood,
    required bool canViewAppointments,
    required bool canViewBabyTracking,
    required bool canViewPostpartumHealth,
  }) async {
    try {
      final response = await _apiClient.put(
        ApiConstants.familyGrantUpdate(id),
        data: {
          'displayName': displayName,
          'relationship': relationship,
          'canViewMood': canViewMood,
          'canViewAppointments': canViewAppointments,
          'canViewBabyTracking': canViewBabyTracking,
          'canViewPostpartumHealth': canViewPostpartumHealth,
        },
        requireAuth: true,
      );
      final payload = _unpackData(response.data);
      return FamilyGrantModel.fromJson(payload);
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  // 4. Login Family (POST /family-access/login)
  Future<FamilyLoginResponseModel> loginFamily(String code, {String? familyUserId}) async {
    try {
      final Map<String, dynamic> requestData = {
        'accessCode': code,
      };
      if (familyUserId != null) {
        requestData['familyUserId'] = familyUserId;
      }

      final response = await _apiClient.post(
        ApiConstants.familyLogin,
        data: requestData,
        requireAuth: false, // Login is anonymous
      );
      final payload = _unpackData(response.data);
      return FamilyLoginResponseModel.fromJson(payload);
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  // 5. Get Family Mood Analysis (GET /family/me/mood/analysis)
  Future<FamilyMoodModel> getFamilyMoodAnalysis() async {
    try {
      final response = await _apiClient.get(
        ApiConstants.familyMoodAnalysis,
        requireAuth: true,
      );
      final payload = _unpackData(response.data);
      return FamilyMoodModel.fromJson(payload);
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  // 6. Get Family Reminders (GET /family/me/reminders)
  Future<List<FamilyReminderModel>> getFamilyReminders() async {
    try {
      final response = await _apiClient.get(
        ApiConstants.familyReminders,
        requireAuth: true,
      );
      final raw = response.data;
      List<dynamic> list;
      if (raw is Map<String, dynamic> && raw['data'] is List) {
        list = raw['data'] as List<dynamic>;
      } else if (raw is List) {
        list = raw;
      } else if (raw is String) {
        try {
          final decoded = jsonDecode(raw);
          if (decoded is Map<String, dynamic> && decoded['data'] is List) {
            list = decoded['data'] as List<dynamic>;
          } else if (decoded is List) {
            list = decoded;
          } else {
            list = [];
          }
        } catch (_) {
          list = [];
        }
      } else {
        list = [];
      }
      return list
          .map((e) => FamilyReminderModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  // 7. Get Family Baby Summary (GET /family/me/baby-summary)
  Future<FamilyBabySummaryResponse> getFamilyBabySummary() async {
    try {
      final response = await _apiClient.get(
        ApiConstants.familyBabySummary,
        requireAuth: true,
      );
      final payload = _unpackData(response.data);
      return FamilyBabySummaryResponse.fromJson(payload);
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  // 8. Get Family Postpartum Health (GET /family/me/postpartum-health)
  Future<MomHealthSummaryModel> getFamilyPostpartumHealth() async {
    try {
      final response = await _apiClient.get(
        ApiConstants.familyPostpartumHealth,
        requireAuth: true,
      );
      final payload = _unpackData(response.data);
      return MomHealthSummaryModel.fromJson(payload);
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  // 9. Self Revoke Grant (DELETE /family-access/my-link)
  Future<bool> selfRevokeGrant() async {
    try {
      final response = await _apiClient.delete(
        ApiConstants.familySelfRevoke,
        requireAuth: true,
      );
      final payload = response.data;
      if (payload is Map<String, dynamic>) {
        return payload['success'] as bool? ?? true;
      }
      return true;
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  // 10. Get Connected Grants (GET /family/connected/grants)
  Future<List<ConnectedGrantModel>> getConnectedGrants() async {
    try {
      final response = await _apiClient.get(
        ApiConstants.familyConnectedGrants,
        requireAuth: true,
      );
      final raw = response.data;
      List<dynamic> list;
      if (raw is Map<String, dynamic> && raw['data'] is List) {
        list = raw['data'] as List<dynamic>;
      } else if (raw is List) {
        list = raw;
      } else {
        list = [];
      }
      return list
          .map((e) => ConnectedGrantModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  // 11. Get Family Token for Grant (POST /family-access/token/{grantId})
  Future<FamilyLoginResponseModel> getFamilyTokenForGrant(String grantId) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.familyTokenForGrant(grantId),
        requireAuth: true,
      );
      final payload = _unpackData(response.data);
      return FamilyLoginResponseModel.fromJson(payload);
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Map<String, dynamic> _unpackData(dynamic data) {
    if (data is String) {
      try {
        data = jsonDecode(data);
      } catch (_) {}
    }
    if (data is Map<String, dynamic>) {
      if (data['data'] is Map) {
        return Map<String, dynamic>.from(data['data'] as Map);
      }
      return data;
    }
    return {};
  }
}
