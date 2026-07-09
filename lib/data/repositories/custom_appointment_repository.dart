import 'dart:convert';
import 'package:dio/dio.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_constants.dart';
import '../../domain/entities/custom_appointment_entity.dart';

class CustomAppointmentRepository {
  final ApiClient _apiClient;

  CustomAppointmentRepository(this._apiClient);

  Future<List<CustomAppointmentEntity>> getCustomAppointments({
    bool? isCompleted,
    String? search,
    int page = 1,
    int pageSize = 50,
  }) async {
    try {
      final response = await _apiClient.get(
        ApiConstants.appointments,
        queryParameters: {
          if (isCompleted != null) 'isCompleted': isCompleted,
          if (search != null && search.isNotEmpty) 'search': search,
          'page': page,
          'pageSize': pageSize,
        },
        requireAuth: true,
      );

      var data = response.data;
      if (data is String) {
        try {
          data = jsonDecode(data);
        } catch (_) {}
      }

      List<dynamic> list = [];
      if (data is Map<String, dynamic>) {
        if (data['items'] is List) {
          list = data['items'] as List<dynamic>;
        } else if (data['data'] is List) {
          list = data['data'] as List<dynamic>;
        } else if (data['data'] is Map && data['data']['items'] is List) {
          list = data['data']['items'] as List<dynamic>;
        }
      } else if (data is List) {
        list = data;
      }

      return list
          .map((e) => CustomAppointmentEntity.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Future<CustomAppointmentEntity> getCustomAppointment(String id) async {
    try {
      final response = await _apiClient.get(
        ApiConstants.appointmentById(id),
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

      return CustomAppointmentEntity.fromJson(payload);
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Future<CustomAppointmentEntity> createCustomAppointment({
    required String title,
    String? description,
    required DateTime appointmentDate,
    String? location,
    required String category,
    bool isDaily = false,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.appointments,
        data: {
          'title': title,
          'description': description,
          'appointmentDate': appointmentDate.toUtc().toIso8601String(),
          'location': location,
          'category': category,
          'isDaily': isDaily,
        },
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

      return CustomAppointmentEntity.fromJson(payload);
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Future<CustomAppointmentEntity> updateCustomAppointment(
    String id, {
    required String title,
    String? description,
    required DateTime appointmentDate,
    String? location,
    required String category,
    bool isDaily = false,
  }) async {
    try {
      final response = await _apiClient.put(
        ApiConstants.appointmentById(id),
        data: {
          'title': title,
          'description': description,
          'appointmentDate': appointmentDate.toUtc().toIso8601String(),
          'location': location,
          'category': category,
          'isDaily': isDaily,
        },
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

      return CustomAppointmentEntity.fromJson(payload);
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Future<CustomAppointmentEntity> completeCustomAppointment(
    String id, {
    String? resultNotes,
  }) async {
    try {
      final response = await _apiClient.put(
        ApiConstants.completeAppointment(id),
        data: {
          'resultNotes': resultNotes,
        },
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

      return CustomAppointmentEntity.fromJson(payload);
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Future<void> deleteCustomAppointment(String id) async {
    try {
      await _apiClient.delete(
        ApiConstants.appointmentById(id),
        requireAuth: true,
      );
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }
}
