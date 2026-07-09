import 'dart:convert';
import 'package:dio/dio.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_constants.dart';
import '../models/mom_health_models.dart';

class MomHealthRepositoryImpl {
  final ApiClient _apiClient;

  MomHealthRepositoryImpl(this._apiClient);

  Future<MomHealthLogModel> createLog({
    required String motherId,
    required MomHealthLogModel log,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.momHealth(motherId),
        data: log.toJson(),
        requireAuth: true,
      );
      final payload = _unpackData(response.data);
      return MomHealthLogModel.fromJson(payload);
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Future<List<MomHealthLogModel>> getLogs(String motherId) async {
    try {
      final response = await _apiClient.get(
        ApiConstants.momHealth(motherId),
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
          .map((e) => MomHealthLogModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Future<MomHealthSummaryModel> getSummary(String motherId) async {
    try {
      final response = await _apiClient.get(
        ApiConstants.momHealthSummary(motherId),
        requireAuth: true,
      );
      final payload = _unpackData(response.data);
      return MomHealthSummaryModel.fromJson(payload);
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Future<void> deleteLog({
    required String id,
    required String motherId,
  }) async {
    try {
      await _apiClient.delete(
        ApiConstants.momHealthById(id, motherId),
        requireAuth: true,
      );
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
