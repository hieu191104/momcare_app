import 'dart:convert';
import 'package:dio/dio.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_constants.dart';
import '../../domain/entities/app_notification_entity.dart';

class NotificationRepository {
  final ApiClient _apiClient;

  NotificationRepository(this._apiClient);

  Future<List<AppNotificationEntity>> getNotifications({
    int page = 1,
    int pageSize = 20,
  }) async {
    try {
      final response = await _apiClient.get(
        ApiConstants.notifications,
        queryParameters: {'page': page, 'pageSize': pageSize},
        requireAuth: true,
      );

      var data = response.data;
      if (data is String) {
        try { data = jsonDecode(data); } catch (_) {}
      }

      List<dynamic> list = [];
      if (data is Map<String, dynamic>) {
        if (data['data'] is List) {
          list = data['data'] as List<dynamic>;
        } else if (data['items'] is List) {
          list = data['items'] as List<dynamic>;
        }
      } else if (data is List) {
        list = data;
      }

      return list
          .map((e) => AppNotificationEntity.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Future<int> getUnreadCount() async {
    try {
      final response = await _apiClient.get(
        ApiConstants.notificationsUnreadCount,
        requireAuth: true,
      );
      var data = response.data;
      if (data is String) {
        try { data = jsonDecode(data); } catch (_) {}
      }
      if (data is Map<String, dynamic> && data['data'] is int) {
        return data['data'] as int;
      }
      return 0;
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Future<void> markAsRead(String notificationId) async {
    try {
      await _apiClient.put(
        ApiConstants.notificationMarkRead(notificationId),
        requireAuth: true,
      );
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Future<void> markAllAsRead() async {
    try {
      await _apiClient.put(
        ApiConstants.notificationsReadAll,
        requireAuth: true,
      );
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }
}
