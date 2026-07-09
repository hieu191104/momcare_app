import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:timeago/timeago.dart' as timeago;

import 'package:firebase_core/firebase_core.dart';
import 'core/di/injection_container.dart';
import 'core/theme/app_theme.dart';
import 'core/storage/token_storage.dart';
import 'core/services/notification_service.dart';
import 'core/services/analytics_service.dart';
import 'data/repositories/auth_repository_impl.dart';
import 'app/features/auth/cubit/auth_cubit.dart';
import 'app/features/auth/screens/login_screen.dart';
import 'app/features/auth/screens/onboarding_screen.dart';
import 'app/shell/main_shell.dart';
import 'app/features/family/screens/family_dashboard_screen.dart';

class MyHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return super.createHttpClient(context)
      ..badCertificateCallback = (X509Certificate cert, String host, int port) => true;
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Bỏ qua lỗi SSL localhost
  HttpOverrides.global = MyHttpOverrides();

  // Khởi tạo định dạng ngày tháng tiếng Việt
  await initializeDateFormatting('vi', null);
  timeago.setLocaleMessages('vi', timeago.ViMessages());

  // Khởi tạo Dependency Injection
  await setupDependencies();

  // Đặt status bar trong suốt để UI đẹp hơn
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  // Xác định màn hình khởi đầu dựa trên trạng thái đăng nhập
  final tokenStorage = sl<TokenStorage>();
  final bool isLoggedIn = tokenStorage.isLoggedIn;
  final bool isOnboardingDone = tokenStorage.isOnboardingDone;
  final bool isFamilySession = tokenStorage.isFamilySession;

  Widget initialScreen;
  if (isLoggedIn) {
    if (isFamilySession) {
      initialScreen = const FamilyDashboardScreen();
    } else if (isOnboardingDone) {
      initialScreen = const MainShell();
    } else {
      initialScreen = const OnboardingScreen();
    }
  } else {
    initialScreen = const LoginScreen();
  }

  // Khởi chạy giao diện chính ngay lập tức để tránh màn hình đen
  runApp(MomCareApp(initialScreen: initialScreen));

  // Khởi tạo Firebase và Notification ở background (không chặn main thread)
  Future.microtask(() async {
    try {
      await Firebase.initializeApp();
      NotificationService().initialize().catchError((e) {
        debugPrint('Lỗi khởi tạo Firebase Messaging: $e');
      });
    } catch (e) {
      debugPrint('Lỗi khởi tạo Firebase: $e');
    }

    // Ghi nhận lượt tải app (mở lần đầu tiên)
    sl<AnalyticsService>().initAndRecordFirstOpen();
  });
}

class MomCareApp extends StatelessWidget {
  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
  final Widget initialScreen;

  const MomCareApp({super.key, required this.initialScreen});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      // Tạo AuthCubit ở root, nhận AuthRepositoryImpl từ DI
      create: (_) => AuthCubit(sl<AuthRepositoryImpl>()),
      child: MaterialApp(
        navigatorKey: navigatorKey,
        title: 'MomCare — Chăm Sóc Mẹ & Bé',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: initialScreen,
      ),
    );
  }
}
