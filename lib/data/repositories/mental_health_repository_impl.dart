import 'dart:convert';
import 'package:dio/dio.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_constants.dart';
import '../models/mom_health_models.dart';

class MentalHealthRepositoryImpl {
  final ApiClient _apiClient;

  MentalHealthRepositoryImpl(this._apiClient);

  Future<MentalHealthLogModel> createMentalHealthLog(MentalHealthLogModel log) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.mentalHealth,
        data: log.toJson(),
        requireAuth: true,
      );
      final payload = _unpackData(response.data);
      return MentalHealthLogModel.fromJson(payload);
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Future<List<MentalHealthLogModel>> getMentalHealthHistory({int days = 30}) async {
    try {
      final response = await _apiClient.get(
        ApiConstants.mentalHealthHistory,
        queryParameters: {'days': days},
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
          .map((e) => MentalHealthLogModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Future<MentalHealthAnalysisModel> getLatestMentalHealthAnalysis() async {
    try {
      final response = await _apiClient.get(
        ApiConstants.mentalHealthAnalysis,
        requireAuth: true,
      );
      final payload = _unpackData(response.data);
      return MentalHealthAnalysisModel.fromJson(payload);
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
