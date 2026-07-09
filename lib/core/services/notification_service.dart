import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:momcareapp/main.dart';
import '../network/api_client.dart';
import '../di/injection_container.dart';
import '../storage/token_storage.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../app/features/pregnancy/screens/custom_appointment_screen.dart';
import '../../app/features/pregnancy/cubit/custom_appointment_cubit.dart';
import '../../app/features/pregnancy/screens/notification_history_screen.dart';
import '../../app/features/pregnancy/cubit/notification_cubit.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;

    // 1. Yêu cầu quyền thông báo (iOS & Android 13+)
    await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    // 2. Lắng nghe thông báo ở Foreground (App đang mở)
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      debugPrint('🔔 Nhận thông báo foreground: ${message.notification?.title}');
      
      final context = MomCareApp.navigatorKey.currentContext;
      if (context != null && context.mounted) {
        // Hiển thị Banner thông báo nổi trực quan bên trong App
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Text('🔔 ', style: TextStyle(fontSize: 22)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        message.notification?.title ?? 'Nhắc lịch hẹn',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        message.notification?.body ?? '',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            backgroundColor: const Color(0xFFFF7A8A), // Màu hồng chủ đạo
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            margin: const EdgeInsets.all(16),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    });

    // 3. Lắng nghe khi nhấn vào thông báo từ Background
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      debugPrint('🔔 Người dùng click thông báo từ Background: ${message.data}');
      _handleNotificationClick(message.data);
    });

    // 4. Kiểm tra xem app có được mở từ một thông báo ở trạng thái Terminated không
    final initialMessage = await _fcm.getInitialMessage();
    if (initialMessage != null) {
      debugPrint('🔔 App mở từ trạng thái Terminated qua thông báo: ${initialMessage.data}');
      _handleNotificationClick(initialMessage.data);
    }

    _initialized = true;
    debugPrint('ℹ️ NotificationService initialized.');
    
    // Đăng ký token nếu người dùng đã đăng nhập sẵn
    await requestPermissionAndRegisterToken();
  }

  Future<void> requestPermissionAndRegisterToken() async {
    try {
      final tokenStorage = sl<TokenStorage>();
      if (!tokenStorage.isLoggedIn) {
        debugPrint('⚠️ Bỏ qua đăng ký FCM token vì chưa đăng nhập.');
        return;
      }

      // Lấy FCM Token
      String? token = await _fcm.getToken();
      if (token == null) {
        debugPrint('⚠️ Không lấy được FCM Token.');
        return;
      }
      debugPrint('🔑 FCM Token: $token');

      // Gửi lên backend
      final apiClient = sl<ApiClient>();
      await apiClient.post(
        '/devices/register', // Gọi đến endpoint api/devices/register
        data: {'token': token},
      );
      debugPrint('✅ FCM Token registered successfully on backend.');
    } catch (e) {
      debugPrint('❌ Lỗi khi đăng ký FCM Token: $e');
    }
  }

  void _handleNotificationClick(Map<String, dynamic> data) {
    debugPrint('👉 Xử lý click thông báo, payload: $data');
    final context = MomCareApp.navigatorKey.currentContext;
    if (context == null) {
      debugPrint('⚠️ Không thể điều hướng vì context rỗng.');
      return;
    }

    final screen = data['screen'];
    final type = data['type'];

    if (screen == 'schedule' || type == 'APPOINTMENT_REMINDER' || type == 'custom_appointment') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (ctx) => BlocProvider(
            create: (_) => sl<CustomAppointmentCubit>(),
            child: const CustomAppointmentScreen(),
          ),
        ),
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (ctx) => BlocProvider(
            create: (_) => sl<NotificationCubit>(),
            child: const NotificationHistoryScreen(),
          ),
        ),
      );
    }
  }
}
