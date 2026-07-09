import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../network/api_client.dart';

class AnalyticsService {
  final ApiClient _apiClient;
  final SharedPreferences _prefs;

  static const String _keyDeviceId = 'analytics_device_id';
  static const String _keyFirstOpenRecorded = 'analytics_first_open_recorded';

  AnalyticsService(this._apiClient, this._prefs);

  /// Khởi tạo và ghi nhận lượt mở app đầu tiên (App Install)
  Future<void> initAndRecordFirstOpen() async {
    try {
      final isRecorded = _prefs.getBool(_keyFirstOpenRecorded) ?? false;
      if (isRecorded) {
        return; // Đã ghi nhận rồi, bỏ qua
      }

      // Tạo Device ID ngẫu nhiên nếu chưa có
      String? deviceId = _prefs.getString(_keyDeviceId);
      if (deviceId == null || deviceId.isEmpty) {
        deviceId = _generateRandomDeviceId();
        await _prefs.setString(_keyDeviceId, deviceId);
      }

      String platform = 'unknown';
      if (kIsWeb) {
        platform = 'web';
      } else if (Platform.isAndroid) {
        platform = 'android';
      } else if (Platform.isIOS) {
        platform = 'ios';
      }

      // Gọi API ghi nhận lần đầu tiên mở ứng dụng
      final response = await _apiClient.post(
        '/analytics/first-open',
        requireAuth: false,
        data: {
          'deviceId': deviceId,
          'platform': platform,
          'appVersion': '1.0.0',
          'country': 'VN',
        },
      );

      if (response.statusCode == 200) {
        await _prefs.setBool(_keyFirstOpenRecorded, true);
        debugPrint('Analytics: Ghi nhận lượt tải (first-open) thành công.');
      }
    } catch (e) {
      debugPrint('Analytics Error: Không thể ghi nhận lượt tải: $e');
    }
  }

  /// Ghi nhận hành động sử dụng tính năng/màn hình
  Future<void> trackEvent(String eventName, [Map<String, dynamic>? eventData]) async {
    try {
      String platform = 'unknown';
      if (kIsWeb) {
        platform = 'web';
      } else if (Platform.isAndroid) {
        platform = 'android';
      } else if (Platform.isIOS) {
        platform = 'ios';
      }

      // API backend tự động giải mã JWT và lấy UserId nếu đã đăng nhập
      await _apiClient.post(
        '/analytics/track',
        requireAuth: false, // Để tất cả mọi người (kể cả chưa login) đều track được
        data: {
          'eventName': eventName,
          'eventData': eventData != null ? jsonEncode(eventData) : null,
          'appVersion': '1.0.0',
          'platform': platform,
        },
      );
      debugPrint('Analytics: Tracked event [$eventName]');
    } catch (e) {
      debugPrint('Analytics Error: Không thể ghi nhận event [$eventName]: $e');
    }
  }

  String _generateRandomDeviceId() {
    final random = Random();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final randVal = random.nextInt(900000) + 100000;
    return 'device_${timestamp}_$randVal';
  }
}
