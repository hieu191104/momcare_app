import 'dart:async';

/// Global Event Bus để giao tiếp real-time giữa các màn hình trong ứng dụng.
class AppEventBus {
  // Singleton instance
  static final AppEventBus _instance = AppEventBus._internal();
  factory AppEventBus() => _instance;
  AppEventBus._internal();

  final _eventController = StreamController<AppEvent>.broadcast();

  /// Lắng nghe luồng sự kiện
  Stream<AppEvent> get onEvent => _eventController.stream;

  /// Phát ra một sự kiện mới
  void fire(AppEvent event) {
    _eventController.add(event);
  }
}

/// Base class cho các sự kiện của App
abstract class AppEvent {}

/// Sự kiện cập nhật lịch hẹn/nhắc nhở
class AppointmentUpdatedEvent extends AppEvent {}

/// Sự kiện cập nhật nhật ký tracking (bú sữa, giấc ngủ, cân nặng)
class TrackingUpdatedEvent extends AppEvent {}
