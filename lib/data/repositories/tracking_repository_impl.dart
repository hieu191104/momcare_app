import 'dart:convert';
import 'package:dio/dio.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_constants.dart';
import '../../domain/entities/tracking_entities.dart';
import '../models/api_models.dart';


/// Repository thuc te cho Tracking — ket noi API cua be
class TrackingRepositoryImpl {
  final ApiClient _apiClient;

  TrackingRepositoryImpl(this._apiClient);

  // ── FEEDING ──────────────────────────────────────────────

  Future<FeedingLogEntity> createFeeding({
    required String babyId,
    required String feedingType,
    int? amountML,
    int? bottleSizeML,
    required DateTime startTime,
    DateTime? endTime,
    String? note,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.feedings(babyId),
        data: {
          'feedingType': feedingType,
          if (amountML != null) 'amountML': amountML,
          if (bottleSizeML != null) 'bottleSizeML': bottleSizeML,
          'startTime': startTime.toIso8601String(),
          if (endTime != null) 'endTime': endTime.toIso8601String(),
          if (note != null) 'note': note,
        },
      );
      final parsed = _safeParseMap(response.data);
      if (parsed == null) throw Exception('Dữ liệu phản hồi không hợp lệ.');
      return FeedingLogModel.fromJson(parsed).toEntity();
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Future<List<FeedingLogEntity>> getFeedings(String babyId, {bool useFamilyToken = false}) async {
    try {
      final response = await _apiClient.get(
        ApiConstants.feedings(babyId),
        extra: {'useFamilyToken': useFamilyToken},
      );
      final list = _safeParseList(response.data);
      return list
          .map((e) => FeedingLogModel.fromJson(Map<String, dynamic>.from(e as Map))
              .toEntity())
          .toList();
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }


  Future<Map<String, dynamic>> getDailySummaryList(
    String babyId, {
    int page = 1,
    int pageSize = 10,
  }) async {
    try {
      final response = await _apiClient.get(
        ApiConstants.dailySummaryList(babyId),
        queryParameters: {'page': page, 'pageSize': pageSize},
      );
      final raw = _safeParseMap(response.data) ?? {};
      final itemsRaw = _safeParseList(raw['items'] ?? raw['Items']);
      return {
        'items': itemsRaw,
        'page': (raw['page'] ?? raw['Page'] ?? page) as int,
        'pageSize': (raw['pageSize'] ?? raw['PageSize'] ?? pageSize) as int,
        'totalItems': (raw['totalItems'] ?? raw['TotalItems'] ?? 0) as int,
        'totalPages': (raw['totalPages'] ?? raw['TotalPages'] ?? 0) as int,
      };
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }


  Future<void> deleteFeeding(String babyId, String feedingId) async {
    try {
      await _apiClient.delete(ApiConstants.feedingDelete(babyId, feedingId));
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Future<FeedingLogEntity> updateFeeding({
    required String babyId,
    required String feedingId,
    required DateTime endTime,
    int? amountML,
    int? bottleSizeML,
    String? feedingType,
    String? note,
  }) async {
    try {
      final response = await _apiClient.put(
        ApiConstants.feedingDelete(babyId, feedingId),
        data: {
          'endTime': endTime.toIso8601String(),
          if (amountML != null) 'amountML': amountML,
          if (bottleSizeML != null) 'bottleSizeML': bottleSizeML,
          if (feedingType != null) 'feedingType': feedingType,
          if (note != null) 'note': note,
        },
      );
      final parsed = _safeParseMap(response.data);
      if (parsed == null) throw Exception('Dữ liệu phản hồi không hợp lệ.');
      return FeedingLogModel.fromJson(parsed).toEntity();
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  // ── SLEEP ─────────────────────────────────────────────────

  Future<SleepLogEntity> createSleep({
    required String babyId,
    required DateTime sleepStart,
    DateTime? sleepEnd,
    String? quality,
    String? note,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.sleep(babyId),
        data: {
          'sleepStart': sleepStart.toIso8601String(),
          if (sleepEnd != null) 'sleepEnd': sleepEnd.toIso8601String(),
          if (quality != null) 'quality': quality,
          if (note != null) 'note': note,
        },
      );
      final parsed = _safeParseMap(response.data);
      if (parsed == null) throw Exception('Dữ liệu phản hồi không hợp lệ.');
      return SleepLogModel.fromJson(parsed).toEntity();
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Future<List<SleepLogEntity>> getSleepLogs(String babyId, {bool useFamilyToken = false}) async {
    try {
      final response = await _apiClient.get(
        ApiConstants.sleep(babyId),
        extra: {'useFamilyToken': useFamilyToken},
      );
      final list = _safeParseList(response.data);
      return list
          .map((e) =>
              SleepLogModel.fromJson(Map<String, dynamic>.from(e as Map)).toEntity())
          .toList();
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Future<SleepLogEntity> updateSleep({
    required String babyId,
    required String sleepId,
    required DateTime sleepEnd,
    String? quality,
    String? note,
  }) async {
    try {
      final response = await _apiClient.put(
        ApiConstants.sleepUpdate(babyId, sleepId),
        data: {
          'sleepEnd': sleepEnd.toIso8601String(),
          if (quality != null) 'quality': quality,
          if (note != null) 'note': note,
        },
      );
      final parsed = _safeParseMap(response.data);
      if (parsed == null) throw Exception('Dữ liệu phản hồi không hợp lệ.');
      return SleepLogModel.fromJson(parsed).toEntity();
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Future<void> deleteSleep(String babyId, String sleepId) async {
    try {
      await _apiClient.delete(ApiConstants.sleepDelete(babyId, sleepId));
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  // ── SOLID FOOD ────────────────────────────────────────────

  Future<SolidFoodLogEntity> createSolidFood({
    required String babyId,
    required DateTime mealTime,
    String? foodName,
    String? foodType,
    int? amountGram,
    String? reaction,
    String? allergyNote,
    String? note,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.solidFoods(babyId),
        data: {
          'mealTime': mealTime.toIso8601String(),
          if (foodName != null) 'foodName': foodName,
          if (foodType != null) 'foodType': foodType,
          if (amountGram != null) 'amountGram': amountGram,
          if (reaction != null) 'reaction': reaction,
          if (allergyNote != null) 'allergyNote': allergyNote,
          if (note != null) 'note': note,
        },
      );
      final parsed = _safeParseMap(response.data);
      if (parsed == null) throw Exception('Dữ liệu phản hồi không hợp lệ.');
      return SolidFoodLogModel.fromJson(parsed).toEntity();
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Future<List<SolidFoodLogEntity>> getSolidFoods(String babyId, {bool useFamilyToken = false}) async {
    try {
      final response = await _apiClient.get(
        ApiConstants.solidFoods(babyId),
        extra: {'useFamilyToken': useFamilyToken},
      );
      final list = _safeParseList(response.data);
      return list
          .map((e) =>
              SolidFoodLogModel.fromJson(Map<String, dynamic>.from(e as Map)).toEntity())
          .toList();
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }


  Future<void> deleteSolidFood(String babyId, String solidFoodId) async {
    try {
      await _apiClient
          .delete(ApiConstants.solidFoodDelete(babyId, solidFoodId));
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  // ── WEIGHT ────────────────────────────────────────────────

  Future<WeightLogEntity> createWeight({
    required String babyId,
    double? weightKg,
    DateTime? measuredAt,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.weights(babyId),
        data: {
          if (weightKg != null) 'weightKg': weightKg,
          if (measuredAt != null) 'measuredAt': measuredAt.toIso8601String(),
        },
      );
      final parsed = _safeParseMap(response.data);
      if (parsed == null) throw Exception('Dữ liệu phản hồi không hợp lệ.');
      return WeightLogModel.fromJson(parsed).toEntity();
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Future<List<WeightLogEntity>> getWeights(String babyId, {bool useFamilyToken = false}) async {
    try {
      final response = await _apiClient.get(
        ApiConstants.weights(babyId),
        extra: {'useFamilyToken': useFamilyToken},
      );
      final list = _safeParseList(response.data);
      return list
          .map((e) =>
              WeightLogModel.fromJson(Map<String, dynamic>.from(e as Map)).toEntity())
          .toList();
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Future<void> deleteWeight(String babyId, String weightId) async {
    try {
      await _apiClient.delete(ApiConstants.weightDelete(babyId, weightId));
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  // ── DAILY SUMMARY ─────────────────────────────────────────

  Future<Map<String, dynamic>?> getDailySummary(
    String babyId,
    DateTime date,
  ) async {
    try {
      final dateStr =
          '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
      final response = await _apiClient.get(
        ApiConstants.dailySummary(babyId),
        queryParameters: {'date': dateStr},
      );
      return _safeParseMap(response.data);
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Future<Map<String, dynamic>?> evaluateDailySummaryNow(
    String babyId,
    DateTime date,
  ) async {
    try {
      final dateStr =
          '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
      final response = await _apiClient.post(
        '${ApiConstants.evaluateDailySummaryNow(babyId)}?date=$dateStr',
      );
      var data = response.data;
      if (data is String) {
        try {
          data = jsonDecode(data);
        } catch (_) {}
      }
      if (data is Map<String, dynamic>) {
        if (data['success'] == true) {
          return _safeParseMap(data['data']);
        }
        throw Exception(data['message'] ?? 'Đã xảy ra lỗi khi phân tích.');
      }
      return null;
    } on DioException catch (e) {
      if (e.response?.statusCode == 403) {
        final payload = e.response?.data;
        if (payload is Map && (payload['code'] == 'UPGRADE_REQUIRED' || payload['Code'] == 'UPGRADE_REQUIRED')) {
          throw Exception('UPGRADE_REQUIRED');
        }
      }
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

  List<dynamic> _safeParseList(dynamic data) {
    if (data == null) return [];
    if (data is List) return data;
    if (data is String && data.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(data);
        if (decoded is List) return decoded;
      } catch (_) {}
    }
    return [];
  }
}

