import 'dart:convert';
import 'package:dio/dio.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_constants.dart';
import '../../domain/entities/pregnancy_entity.dart';

class PregnancyRepositoryImpl {
  final ApiClient _apiClient;

  PregnancyRepositoryImpl(this._apiClient);

  Future<PregnancyStatusEntity> getPregnancyStatus() async {
    try {
      final response = await _apiClient.get(
        ApiConstants.pregnancyStatus,
        requireAuth: true,
      );
      var data = response.data;
      if (data is String) {
        try {
          data = jsonDecode(data);
        } catch (_) {}
      }
      Map<String, dynamic> payload;
      if (data is Map<String, dynamic> && data['data'] is Map) {
        payload = data['data'] as Map<String, dynamic>;
      } else {
        payload = data as Map<String, dynamic>;
      }
      return PregnancyStatusEntity.fromJson(payload);
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Future<List<AppointmentEntity>> getAppointments() async {
    try {
      final response = await _apiClient.get(
        ApiConstants.pregnancyAppointments,
        requireAuth: true,
      );
      var data = response.data;
      if (data is String) {
        try {
          data = jsonDecode(data);
        } catch (_) {}
      }
      List<dynamic> list;
      if (data is Map<String, dynamic> && data['data'] is List) {
        list = data['data'] as List<dynamic>;
      } else if (data is List) {
        list = data;
      } else {
        return [];
      }
      return list
          .map((e) => AppointmentEntity.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Future<void> completeAppointment(String id) async {
    try {
      await _apiClient.put(
        ApiConstants.pregnancyCompleteAppointment(id),
        requireAuth: true,
      );
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }
}
