import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../network/api_client.dart';
import '../storage/token_storage.dart';
import '../services/chat_hub_service.dart';
import '../services/upload_service.dart';
import '../services/analytics_service.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../data/repositories/tracking_repository_impl.dart';
import '../../data/repositories/knowledge_repository_impl.dart';
import '../../data/repositories/pregnancy_repository_impl.dart';
import '../../data/repositories/profile_repository_impl.dart';
import '../../data/repositories/subscription_repository_impl.dart';
import '../../data/repositories/mom_health_repository_impl.dart';
import '../../data/repositories/mental_health_repository_impl.dart';
import '../../data/repositories/custom_appointment_repository.dart';
import '../../data/repositories/notification_repository.dart';
import '../../data/repositories/community_repository.dart';
import '../../data/repositories/chat_repository.dart';
import '../../data/repositories/family_repository_impl.dart';
import '../../app/features/profile/profile_cubit.dart';
import '../../app/features/family/cubit/family_login_cubit.dart';
import '../../app/features/family/cubit/family_dashboard_cubit.dart';
import '../../app/features/family/cubit/family_cubit.dart';
import '../../app/features/pregnancy/cubit/pregnancy_cubit.dart';
import '../../app/features/mom_health/cubit/mom_health_cubit.dart';
import '../../app/features/pregnancy/cubit/custom_appointment_cubit.dart';
import '../../app/features/pregnancy/cubit/notification_cubit.dart';
import '../../app/features/community/cubit/community_cubit.dart';
import '../../app/features/chat/cubit/conversation_cubit.dart';
import '../../app/features/chat/cubit/chat_cubit.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/usercases/login_use_case.dart';
import '../../domain/usercases/register_use_case.dart';

/// Service Locator — quan ly Dependency Injection toan app
final sl = GetIt.instance;

/// Khoi tao tat ca dependencies (bao gom async: SharedPreferences)
/// Goi trong main() truoc runApp()
Future<void> setupDependencies() async {
  // ─── Core: Storage ────────────────────────────────────────────────
  final prefs = await SharedPreferences.getInstance();
  sl.registerSingleton<TokenStorage>(TokenStorage(prefs));

  // ─── Core: Network ────────────────────────────────────────────────
  sl.registerLazySingleton<ApiClient>(
    () => ApiClient(sl<TokenStorage>()),
  );

  // ─── Core: Services ───────────────────────────────────────────────
  sl.registerSingleton<ChatHubService>(
    ChatHubService(sl<TokenStorage>()),
  );
  sl.registerLazySingleton<UploadService>(
    () => UploadService(sl<ApiClient>()),
  );
  sl.registerLazySingleton<AnalyticsService>(
    () => AnalyticsService(sl<ApiClient>(), prefs),
  );

  // ─── Data: Repositories ───────────────────────────────────────────
  // Auth — Real API
  sl.registerLazySingleton<AuthRepositoryImpl>(
    () => AuthRepositoryImpl(sl<ApiClient>(), sl<TokenStorage>()),
  );

  // Giutu AuthRepository interface de tuong thich voi AuthCubit cu
  sl.registerLazySingleton<AuthRepository>(
    () => sl<AuthRepositoryImpl>(),
  );

  // Tracking
  sl.registerLazySingleton<TrackingRepositoryImpl>(
    () => TrackingRepositoryImpl(sl<ApiClient>()),
  );

  // Knowledge
  sl.registerLazySingleton<KnowledgeRepositoryImpl>(
    () => KnowledgeRepositoryImpl(sl<ApiClient>()),
  );

  // Pregnancy
  sl.registerLazySingleton<PregnancyRepositoryImpl>(
    () => PregnancyRepositoryImpl(sl<ApiClient>()),
  );

  // Custom Appointments
  sl.registerLazySingleton<CustomAppointmentRepository>(
    () => CustomAppointmentRepository(sl<ApiClient>()),
  );

  // Notifications
  sl.registerLazySingleton<NotificationRepository>(
    () => NotificationRepository(sl<ApiClient>()),
  );

  // Profile
  sl.registerLazySingleton<ProfileRepositoryImpl>(
    () => ProfileRepositoryImpl(sl<ApiClient>()),
  );

  // Subscription
  sl.registerLazySingleton<SubscriptionRepositoryImpl>(
    () => SubscriptionRepositoryImpl(sl<ApiClient>()),
  );

  // Mom Health & Mental Health
  sl.registerLazySingleton<MomHealthRepositoryImpl>(
    () => MomHealthRepositoryImpl(sl<ApiClient>()),
  );
  sl.registerLazySingleton<MentalHealthRepositoryImpl>(
    () => MentalHealthRepositoryImpl(sl<ApiClient>()),
  );

  // Community
  sl.registerLazySingleton<CommunityRepository>(
    () => CommunityRepository(sl<ApiClient>()),
  );

  // Chat
  sl.registerLazySingleton<ChatRepository>(
    () => ChatRepository(sl<ApiClient>()),
  );

  // Family Access
  sl.registerLazySingleton<FamilyRepositoryImpl>(
    () => FamilyRepositoryImpl(sl<ApiClient>()),
  );

  // ─── App: Cubits ──────────────────────────────────────────────────
  sl.registerFactory<PregnancyCubit>(
    () => PregnancyCubit(sl<PregnancyRepositoryImpl>()),
  );
  sl.registerFactory<CustomAppointmentCubit>(
    () => CustomAppointmentCubit(sl<CustomAppointmentRepository>()),
  );
  sl.registerFactory<NotificationCubit>(
    () => NotificationCubit(sl<NotificationRepository>()),
  );
  sl.registerFactory<ProfileCubit>(
    () => ProfileCubit(sl<ProfileRepositoryImpl>(), sl<TokenStorage>()),
  );
  sl.registerFactory<MomHealthCubit>(
    () => MomHealthCubit(
      momHealthRepo: sl<MomHealthRepositoryImpl>(),
      mentalHealthRepo: sl<MentalHealthRepositoryImpl>(),
      tokenStorage: sl<TokenStorage>(),
    ),
  );

  // Community — Factory (new instance per screen)
  sl.registerFactory<CommunityCubit>(
    () => CommunityCubit(sl<CommunityRepository>()),
  );

  // Conversation — Factory (new instance per session)
  sl.registerFactory<ConversationCubit>(
    () => ConversationCubit(sl<ChatRepository>(), sl<ChatHubService>()),
  );

  // ChatCubit — Factory (new per conversation room)
  sl.registerFactory<ChatCubit>(
    () => ChatCubit(sl<ChatRepository>(), sl<ChatHubService>()),
  );

  // Family Cubits
  sl.registerFactory<FamilyLoginCubit>(
    () => FamilyLoginCubit(sl<FamilyRepositoryImpl>(), sl<TokenStorage>()),
  );
  sl.registerFactory<FamilyDashboardCubit>(
    () => FamilyDashboardCubit(sl<FamilyRepositoryImpl>(), sl<TokenStorage>(), sl<TrackingRepositoryImpl>()),
  );
  sl.registerFactory<FamilyCubit>(
    () => FamilyCubit(sl<FamilyRepositoryImpl>()),
  );

  // ─── Domain: Use Cases ────────────────────────────────────────────
  sl.registerLazySingleton(
    () => LoginUseCase(sl<AuthRepository>()),
  );
  sl.registerLazySingleton(
    () => RegisterUseCase(sl<AuthRepository>()),
  );
}
