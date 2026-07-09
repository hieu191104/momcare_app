import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/services/analytics_service.dart';
import '../../../../data/repositories/pregnancy_repository_impl.dart';
import '../cubit/pregnancy_cubit.dart';
import '../cubit/pregnancy_state.dart';
import '../widgets/pregnancy_week_card.dart';
import '../widgets/appointment_tile.dart';
import 'pregnancy_appointments_screen.dart';
import 'custom_appointment_screen.dart';
import 'notification_history_screen.dart';
import '../cubit/custom_appointment_cubit.dart';
import '../cubit/notification_cubit.dart';
import '../../chat/screens/ai_chatbot_screen.dart';

class PregnancyHomeScreen extends StatelessWidget {
  const PregnancyHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => PregnancyCubit(sl<PregnancyRepositoryImpl>())..loadPregnancyData(),
      child: const _PregnancyHomeView(),
    );
  }
}

class _PregnancyHomeView extends StatefulWidget {
  const _PregnancyHomeView();

  @override
  State<_PregnancyHomeView> createState() => _PregnancyHomeViewState();
}

class _PregnancyHomeViewState extends State<_PregnancyHomeView> {
  @override
  void initState() {
    super.initState();
    // Ghi nhận analytics khi người dùng mở màn hình Thai kỳ
    sl<AnalyticsService>().trackEvent('view_pregnancy');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AiChatbotScreen()),
          );
        },
        backgroundColor: AppColors.primary,
        icon: const Text('🤖', style: TextStyle(fontSize: 18)),
        label: const Text(
          'Hỏi nhanh Bác sĩ AI',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
      ),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Theo dõi thai kỳ',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w900,
            fontSize: 22,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Lịch hẹn của tôi',
            icon: const Icon(Icons.calendar_month_rounded, color: AppColors.primary),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => BlocProvider(
                    create: (_) => sl<CustomAppointmentCubit>(),
                    child: const CustomAppointmentScreen(),
                  ),
                ),
              );
            },
          ),
          // Nút thông báo với badge số chưa đọc
          BlocProvider(
            create: (_) => sl<NotificationCubit>()..loadNotifications(),
            child: BlocBuilder<NotificationCubit, NotificationState>(
              builder: (context, notifState) {
                final unread = notifState is NotificationLoaded ? notifState.unreadCount : 0;
                return Stack(
                  children: [
                    IconButton(
                      tooltip: 'Thông báo',
                      icon: const Icon(Icons.notifications_rounded, color: AppColors.primary),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (ctx) => BlocProvider(
                              create: (_) => sl<NotificationCubit>(),
                              child: const NotificationHistoryScreen(),
                            ),
                          ),
                        );
                      },
                    ),
                    if (unread > 0)
                      Positioned(
                        right: 6,
                        top: 6,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(
                            color: Color(0xFFE91E63),
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            unread > 9 ? '9+' : '$unread',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
            onPressed: () {
              context.read<PregnancyCubit>().loadPregnancyData();
            },
          ),
        ],
      ),
      body: BlocBuilder<PregnancyCubit, PregnancyState>(
        builder: (context, state) {
          if (state is PregnancyLoading) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }

          if (state is PregnancyError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('❌', style: TextStyle(fontSize: 48)),
                    const SizedBox(height: 16),
                    Text(
                      state.message,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () {
                        context.read<PregnancyCubit>().loadPregnancyData();
                      },
                      child: const Text(
                        'Thử lại',
                        style: TextStyle(color: Colors.white),
                      ),
                    )
                  ],
                ),
              ),
            );
          }

          if (state is PregnancyLoaded) {
            // Find the next upcoming uncompleted appointment
            final upcoming = state.appointments
                .where((a) => !a.isCompleted)
                .toList();

            final nextAppointment = upcoming.isNotEmpty ? upcoming.first : null;

            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PregnancyWeekCard(status: state.status),
                  const SizedBox(height: 28),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Lịch khám thai sắp tới',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => PregnancyAppointmentsScreen(
                                cubit: context.read<PregnancyCubit>(),
                              ),
                            ),
                          );
                        },
                        child: const Text(
                          'Xem tất cả',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  if (nextAppointment != null)
                    AppointmentTile(
                      appointment: nextAppointment,
                      onComplete: () {
                        context
                            .read<PregnancyCubit>()
                            .completeAppointment(nextAppointment.id);
                      },
                    )
                  else
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        vertical: 24,
                        horizontal: 16,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Column(
                        children: [
                          Text('🎉', style: TextStyle(fontSize: 32)),
                          SizedBox(height: 10),
                          Text(
                            'Bạn đã hoàn thành tất cả lịch khám thai!',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),

                  const SizedBox(height: 28),
                  const Text(
                    'Cẩm nang dinh dưỡng & sức khỏe',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildArticleCard(
                    context,
                    title: 'Dinh dưỡng 3 tháng đầu thai kỳ',
                    desc: 'Những thực phẩm thiết yếu giúp thai nhi phát triển não bộ và giảm triệu chứng ốm nghén.',
                    icon: '🥑',
                  ),
                  _buildArticleCard(
                    context,
                    title: 'Lưu ý khi tiêm phòng uốn ván cho bà bầu',
                    desc: 'Tại sao mẹ bầu cần tiêm phòng uốn ván? Lịch tiêm chi tiết mũi 1 và mũi 2 như thế nào?',
                    icon: '💉',
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            );
          }

          return const SizedBox();
        },
      ),
    );
  }

  Widget _buildArticleCard(
    BuildContext context, {
    required String title,
    required String desc,
    required String icon,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: AppColors.background,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              icon,
              style: const TextStyle(fontSize: 22),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  desc,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
