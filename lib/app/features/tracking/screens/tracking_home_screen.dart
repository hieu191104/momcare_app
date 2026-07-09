import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/storage/token_storage.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/services/analytics_service.dart';
import '../cubit/tracking_cubit.dart';
import '../cubit/tracking_state.dart';
import '../widgets/add_feeding_sheet.dart';
import '../../pregnancy/screens/custom_appointment_screen.dart';
import '../../pregnancy/cubit/custom_appointment_cubit.dart';
import '../../pregnancy/screens/notification_history_screen.dart';
import '../../pregnancy/cubit/notification_cubit.dart';
import '../widgets/add_sleep_sheet.dart';
import '../widgets/add_solid_food_sheet.dart';
import '../widgets/add_weight_sheet.dart';
import 'daily_summary_screen.dart';
import '../../chat/screens/ai_chatbot_screen.dart';

/// Dashboard chinh — hien thi tong hop hoat dong cua be hom nay
class TrackingHomeScreen extends StatefulWidget {
  const TrackingHomeScreen({super.key});

  @override
  State<TrackingHomeScreen> createState() => _TrackingHomeScreenState();
}

class _TrackingHomeScreenState extends State<TrackingHomeScreen> {
  @override
  void initState() {
    super.initState();
    context.read<TrackingCubit>().loadAll();
    // Ghi nhận analytics khi người dùng mở màn hình nhật ký bé
    sl<AnalyticsService>().trackEvent('view_home');
  }

  @override
  Widget build(BuildContext context) {
    final tokenStorage = sl<TokenStorage>();
    final babyName = tokenStorage.babyName ?? tokenStorage.firstName ?? 'Bé yêu';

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
      body: BlocConsumer<TrackingCubit, TrackingState>(
        listener: (context, state) {
          if (state is TrackingActionSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(children: [
                  const Icon(Icons.check_circle_rounded,
                      color: Colors.white, size: 18),
                  const SizedBox(width: 8),
                  Text(state.message),
                ]),
                backgroundColor: AppColors.success,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                margin: const EdgeInsets.all(16),
              ),
            );
          }
          if (state is TrackingError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: AppColors.error,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                margin: const EdgeInsets.all(16),
              ),
            );
          }
        },
        builder: (context, state) {
          TrackingLoaded? loadedData;
          if (state is TrackingLoaded) {
            loadedData = state;
          } else if (state is TrackingActionLoading) {
            loadedData = state.current;
          } else if (state is TrackingActionSuccess) {
            loadedData = state.data;
          } else if (state is TrackingError) {
            loadedData = state.current;
          }

          return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              // ── App Bar ──────────────────────────────────
              SliverAppBar(
                expandedHeight: 160,
                pinned: true,
                backgroundColor: Colors.transparent,
                flexibleSpace: FlexibleSpaceBar(
                  background: Container(
                    decoration: const BoxDecoration(
                      gradient: AppColors.primaryGradient,
                    ),
                    padding: const EdgeInsets.fromLTRB(24, 60, 24, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.25),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.today_rounded, color: Colors.white70, size: 14),
                              const SizedBox(width: 4),
                              Text(
                                'Hôm nay · ${DateFormat('dd/MM/yyyy', 'vi').format(DateTime.now())}',
                                style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Text('🍼 ', style: TextStyle(fontSize: 22)),
                            Text(
                              'Nhật ký của $babyName',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  collapseMode: CollapseMode.parallax,
                ),
                actions: [
                  IconButton(
                    tooltip: 'Lịch hẹn của tôi',
                    icon: const Icon(Icons.calendar_month_rounded, color: Colors.white),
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
                  BlocProvider(
                    create: (_) => sl<NotificationCubit>()..loadNotifications(),
                    child: BlocBuilder<NotificationCubit, NotificationState>(
                      builder: (context, notifState) {
                        final unread = notifState is NotificationLoaded ? notifState.unreadCount : 0;
                        return Stack(
                          children: [
                            IconButton(
                              tooltip: 'Thông báo',
                              icon: const Icon(Icons.notifications_rounded, color: Colors.white),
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
                    tooltip: 'Nhật ký theo ngày',
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => const DailySummaryScreen()),
                    ),
                    icon: const Icon(Icons.bar_chart_rounded,
                        color: Colors.white),
                  ),
                  IconButton(
                    onPressed: () =>
                        context.read<TrackingCubit>().loadAll(),
                    icon: const Icon(Icons.refresh_rounded,
                        color: Colors.white),
                  ),
                ],
              ),

              // ── Body ─────────────────────────────────────
              if (state is TrackingLoading)
                const SliverFillRemaining(
                  child: Center(
                    child: CircularProgressIndicator(
                        color: AppColors.primary),
                  ),
                )
              else if (state is TrackingError && loadedData == null)
                SliverFillRemaining(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.error_outline_rounded, color: AppColors.error, size: 48),
                          const SizedBox(height: 16),
                          Text(
                            state.message,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: () => context.read<TrackingCubit>().loadAll(),
                            icon: const Icon(Icons.refresh_rounded),
                            label: const Text('Thử lại'),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Summary Cards
                        _buildSummaryRow(loadedData),
                        const SizedBox(height: 24),

                        // Quick Actions
                        _buildSectionTitle('Thêm nhanh'),
                        const SizedBox(height: 12),
                        _buildQuickActions(context),
                        const SizedBox(height: 24),

                        // Recent Feedings
                        if (loadedData != null &&
                            loadedData.feedings.isNotEmpty) ...[
                          _buildSectionTitle('Bú gần đây'),
                          const SizedBox(height: 8),
                          ...loadedData.feedings
                              .take(3)
                              .map((f) => _FeedingTile(
                                    log: f,
                                    onDelete: () => context
                                        .read<TrackingCubit>()
                                        .deleteFeeding(f.id),
                                    onTap: () => _showDetailsSheet(context, f, 'feeding'),
                                  )),
                          const SizedBox(height: 16),
                        ],

                        // Recent Sleep
                        if (loadedData != null &&
                            loadedData.sleepLogs.isNotEmpty) ...[
                          _buildSectionTitle('Giấc ngủ gần đây'),
                          const SizedBox(height: 8),
                          ...loadedData.sleepLogs
                              .take(3)
                              .map((s) => _SleepTile(
                                    log: s,
                                    onDelete: () => context
                                        .read<TrackingCubit>()
                                        .deleteSleep(s.id),
                                    onTap: () => _showDetailsSheet(context, s, 'sleep'),
                                  )),
                          const SizedBox(height: 16),
                        ],

                        // Recent Solid Food
                        if (loadedData != null &&
                            loadedData.solidFoods.isNotEmpty) ...[
                          _buildSectionTitle('Ăn dặm gần đây'),
                          const SizedBox(height: 8),
                          ...loadedData.solidFoods
                              .take(3)
                              .map((sf) => _SolidFoodTile(
                                    log: sf,
                                    onDelete: () => context
                                        .read<TrackingCubit>()
                                        .deleteSolidFood(sf.id),
                                    onTap: () => _showDetailsSheet(context, sf, 'solidFood'),
                                  )),
                          const SizedBox(height: 16),
                        ],

                        // Empty state
                        if (loadedData != null &&
                            loadedData.feedings.isEmpty &&
                            loadedData.sleepLogs.isEmpty &&
                            loadedData.solidFoods.isEmpty)
                          _buildEmptyState(),

                        const SizedBox(height: 100),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildSummaryRow(TrackingLoaded? state) {
    int feedCount = 0;
    int totalML = 0;
    int sleepMinutes = 0;

    if (state != null) {
      final today = DateTime.now();
      final todayFeedings = state.feedings.where((f) =>
          f.startTime.toLocal().day == today.day &&
          f.startTime.toLocal().month == today.month &&
          f.startTime.toLocal().year == today.year);
      feedCount = todayFeedings.length;
      totalML = todayFeedings.fold(0, (sum, f) => sum + (f.amountML ?? 0));

      final todaySleep = state.sleepLogs.where((s) =>
          s.sleepStart.toLocal().day == today.day &&
          s.sleepStart.toLocal().month == today.month &&
          s.sleepStart.toLocal().year == today.year);
      sleepMinutes = todaySleep.fold(
          0, (sum, s) => sum + (s.durationMinutes ?? 0));
    }

    return Row(
      children: [
        _SummaryCard(
          emoji: '🍼',
          value: '$feedCount lần',
          label: 'Cữ bú hôm nay',
          color: const Color(0xFFFF80AB),
        ),
        const SizedBox(width: 12),
        _SummaryCard(
          emoji: '💧',
          value: '${totalML}ml',
          label: 'Tổng sữa',
          color: const Color(0xFF80DEEA),
        ),
        const SizedBox(width: 12),
        _SummaryCard(
          emoji: '😴',
          value: sleepMinutes >= 60
              ? '${(sleepMinutes / 60).toStringAsFixed(1)}h'
              : '${sleepMinutes}p',
          label: 'Giờ ngủ',
          color: const Color(0xFFB39DDB),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) => Text(
        title,
        style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 16),
      );

  Widget _buildQuickActions(BuildContext context) {
    return Row(
      children: [
        _QuickActionButton(
          emoji: '🍼',
          label: 'Bú sữa',
          color: const Color(0xFFFFCDD2),
          onTap: () => _showSheet(context, const AddFeedingSheet()),
        ),
        const SizedBox(width: 10),
        _QuickActionButton(
          emoji: '😴',
          label: 'Ngủ',
          color: const Color(0xFFE1BEE7),
          onTap: () => _showSheet(context, const AddSleepSheet()),
        ),
        const SizedBox(width: 10),
        _QuickActionButton(
          emoji: '🥣',
          label: 'Ăn dặm',
          color: const Color(0xFFFFF9C4),
          onTap: () => _showSheet(context, const AddSolidFoodSheet()),
        ),
        const SizedBox(width: 10),
        _QuickActionButton(
          emoji: '⚖️',
          label: 'Cân nặng',
          color: const Color(0xFFC8E6C9),
          onTap: () => _showSheet(context, const AddWeightSheet()),
        ),
      ],
    );
  }

  void _showSheet(BuildContext context, Widget sheet) {
    // Ghi nhận analytics khi người dùng ghi nhật ký hoạt động cho bé
    sl<AnalyticsService>().trackEvent('add_baby_log');
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider.value(
        value: context.read<TrackingCubit>(),
        child: sheet,
      ),
    );
  }

  void _showDetailsSheet(BuildContext context, dynamic log, String type) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 20,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Handle bar
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                
                // Header
                Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: _getThemeColor(type).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Center(
                        child: Text(
                          _getEmoji(log, type),
                          style: const TextStyle(fontSize: 26),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _getTitle(log, type),
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            _getSubtitleTime(log, type),
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Divider(color: AppColors.border, height: 1),
                const SizedBox(height: 20),
                
                // Detail Fields
                ..._buildDetailFields(log, type),
                
                const SizedBox(height: 20),
                // Close Button
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primarySoft,
                      foregroundColor: AppColors.primary,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Đóng',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Color _getThemeColor(String type) {
    switch (type) {
      case 'feeding': return const Color(0xFFFFCDD2);
      case 'sleep': return const Color(0xFFE1BEE7);
      case 'solidFood': return const Color(0xFFFFF9C4);
      default: return AppColors.primary;
    }
  }

  String _getEmoji(dynamic log, String type) {
    if (type == 'feeding') {
      switch (log.feedingType) {
        case 'Breast': return '🤱';
        case 'Bottle': return '🍼';
        case 'Formula': return '🥛';
        default: return '🍼';
      }
    } else if (type == 'sleep') {
      return '😴';
    } else if (type == 'solidFood') {
      return '🥣';
    }
    return '📝';
  }

  String _getTitle(dynamic log, String type) {
    if (type == 'feeding') {
      switch (log.feedingType) {
        case 'Breast': return 'Bú mẹ trực tiếp';
        case 'Bottle': return 'Bú bình';
        case 'Formula': return 'Sữa công thức';
        default: return log.feedingType;
      }
    } else if (type == 'sleep') {
      return 'Giấc ngủ của bé';
    } else if (type == 'solidFood') {
      return log.foodName ?? 'Bữa ăn dặm';
    }
    return 'Chi tiết hoạt động';
  }

  String _getSubtitleTime(dynamic log, String type) {
    final start = type == 'solidFood' ? log.mealTime : (type == 'sleep' ? log.sleepStart : log.startTime);
    final timeStr = DateFormat('HH:mm').format(start);
    final dateStr = DateFormat('dd/MM/yyyy').format(start);
    return '$timeStr ngày $dateStr';
  }

  List<Widget> _buildDetailFields(dynamic log, String type) {
    final fields = <Widget>[];

    Widget buildRow(String label, String value, IconData icon, Color color) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 14.0),
        child: Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 12),
            Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
            const Spacer(),
            Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      );
    }

    if (type == 'feeding') {
      if (log.amountML != null) {
        fields.add(buildRow('Lượng sữa', '${log.amountML} ml', Icons.local_drink_rounded, const Color(0xFF1565C0)));
      }
      final startStr = DateFormat('HH:mm').format(log.startTime);
      fields.add(buildRow('Thời gian bắt đầu', startStr, Icons.play_circle_outline_rounded, AppColors.primary));
      
      if (log.endTime != null) {
        final endStr = DateFormat('HH:mm').format(log.endTime!);
        fields.add(buildRow('Thời gian kết thúc', endStr, Icons.stop_circle_outlined, const Color(0xFFE91E63)));
        
        final dur = log.durationMinutes;
        if (dur != null) {
          fields.add(buildRow('Thời gian bú', '$dur phút', Icons.access_time_rounded, Colors.orange));
        }
      }
    } else if (type == 'sleep') {
      final startStr = DateFormat('HH:mm').format(log.sleepStart);
      fields.add(buildRow('Bắt đầu ngủ', startStr, Icons.play_circle_outline_rounded, const Color(0xFF9C27B0)));
      
      if (log.sleepEnd != null) {
        final endStr = DateFormat('HH:mm').format(log.sleepEnd!);
        fields.add(buildRow('Dậy lúc', endStr, Icons.wb_sunny_outlined, Colors.amber));
        
        final dur = log.durationMinutes;
        if (dur != null) {
          fields.add(buildRow('Tổng thời gian ngủ', dur >= 60 ? '${dur ~/ 60}h ${dur % 60}m' : '$dur phút', Icons.access_time_rounded, Colors.teal));
        }
      } else {
        fields.add(buildRow('Trạng thái', 'Đang ngủ...', Icons.bedtime_rounded, const Color(0xFF9C27B0)));
      }
      
      if (log.quality != null) {
        String qLabel = log.quality!;
        switch (log.quality!) {
          case 'Good': qLabel = 'Ngủ ngon 😊'; break;
          case 'Fair': qLabel = 'Bình thường 😐'; break;
          case 'Poor': qLabel = 'Hay thức giấc 😫'; break;
        }
        fields.add(buildRow('Chất lượng giấc ngủ', qLabel, Icons.star_outline_rounded, Colors.purple));
      }
    } else if (type == 'solidFood') {
      if (log.foodType != null) {
        fields.add(buildRow('Loại thức ăn', log.foodType!, Icons.category_outlined, Colors.green));
      }
      if (log.amountGram != null) {
        fields.add(buildRow('Khối lượng', '${log.amountGram} g', Icons.scale_outlined, Colors.blue));
      }
      final timeStr = DateFormat('HH:mm').format(log.mealTime);
      fields.add(buildRow('Thời gian ăn', timeStr, Icons.access_time_rounded, Colors.orange));
      
      if (log.reaction != null) {
        fields.add(buildRow('Phản ứng của bé', log.reaction!, Icons.emoji_emotions_outlined, Colors.amber));
      }
    }

    final note = log.note;
    if (note != null && note.isNotEmpty) {
      fields.add(
        Padding(
          padding: const EdgeInsets.only(top: 8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.notes_rounded, color: AppColors.textHint, size: 18),
                  SizedBox(width: 8),
                  Text(
                    'Ghi chú',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  note,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textPrimary,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return fields;
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Column(
          children: [
            const Text('🌸', style: TextStyle(fontSize: 56)),
            const SizedBox(height: 16),
            Text(
              'Chưa có hoạt động nào hôm nay',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Nhấn "Thêm nhanh" để bắt đầu ghi nhật ký!',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(fontSize: 12),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Sub Widgets ───────────────────────────────────────────────────────────────

class _SummaryCard extends StatelessWidget {
  final String emoji;
  final String value;
  final String label;
  final Color color;

  const _SummaryCard({
    required this.emoji,
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 20)),
            const SizedBox(height: 6),
            Text(
              value,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              label,
              style: const TextStyle(
                fontSize: 10,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  final String emoji;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionButton({
    required this.emoji,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 24)),
              const SizedBox(height: 4),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeedingTile extends StatefulWidget {
  final dynamic log;
  final VoidCallback onDelete;
  final VoidCallback? onTap;
  const _FeedingTile({required this.log, required this.onDelete, this.onTap});

  @override
  State<_FeedingTile> createState() => _FeedingTileState();
}

class _FeedingTileState extends State<_FeedingTile> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.log.endTime == null) {
      _timer = Timer.periodic(const Duration(seconds: 30), (_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _elapsed(DateTime start) {
    final diff = DateTime.now().difference(start);
    final totalMinutes = diff.inMinutes;
    final h = diff.inHours;
    final m = totalMinutes.remainder(60);
    final s = diff.inSeconds.remainder(60);

    if (h > 0) return '${h}h ${m}p';
    if (totalMinutes > 0) return '${totalMinutes}p';
    return '${s}s';
  }

  String get _title {
    switch (widget.log.feedingType) {
      case 'Breast':
        return 'Bú mẹ';
      case 'Bottle':
        return 'Bú bình';
      case 'Formula':
        return 'Sữa công thức';
      default:
        return widget.log.feedingType;
    }
  }

  String get _emoji {
    switch (widget.log.feedingType) {
      case 'Breast':
        return '🤱';
      case 'Bottle':
        return '🍼';
      case 'Formula':
        return '🥛';
      default:
        return '🍼';
    }
  }

  void _showAmountDialog(BuildContext context) {
    final controller = TextEditingController(text: '120');
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text(
            'Nhập lượng sữa',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Bé đã bú được bao nhiêu ml?',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                autofocus: true,
                decoration: InputDecoration(
                  suffixText: 'ml',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Hủy', style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
            ),
            ElevatedButton(
              onPressed: () {
                final ml = int.tryParse(controller.text);
                if (ml != null && ml > 0) {
                  Navigator.pop(ctx);
                  context.read<TrackingCubit>().finishFeeding(
                    feedingId: widget.log.id,
                    endTime: DateTime.now(),
                    amountML: ml,
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Xác nhận', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final log = widget.log;
    final bool isOngoing = log.endTime == null;
    final duration = log.durationMinutes;

    return GestureDetector(
      onTap: widget.onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: isOngoing
              ? Border.all(color: const Color(0xFFFF80AB).withValues(alpha: 0.4), width: 1.5)
              : Border.all(color: AppColors.border, width: 1),
          boxShadow: [
            BoxShadow(
              color: isOngoing
                  ? const Color(0xFFFF80AB).withValues(alpha: 0.08)
                  : Colors.black.withValues(alpha: 0.04),
              blurRadius: isOngoing ? 12 : 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              // Icon
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: isOngoing
                      ? const Color(0xFFFF80AB).withValues(alpha: 0.1)
                      : const Color(0xFFFFCDD2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    isOngoing ? '🍼' : _emoji,
                    style: const TextStyle(fontSize: 22),
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          isOngoing ? 'Đang bú...' : _title,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: isOngoing
                                ? const Color(0xFFFF4081)
                                : AppColors.textPrimary,
                          ),
                        ),
                        if (isOngoing) ...[
                          const SizedBox(width: 6),
                          _PulsingDot(),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isOngoing
                          ? 'Bắt đầu lúc ${log.startTime.hour.toString().padLeft(2, '0')}:${log.startTime.minute.toString().padLeft(2, '0')} • đã ${_elapsed(log.startTime)}'
                          : log.feedingType == 'Breast'
                              ? duration != null
                                  ? 'Bú trực tiếp (${duration} phút) — ${log.startTime.hour.toString().padLeft(2, '0')}:${log.startTime.minute.toString().padLeft(2, '0')}'
                                  : 'Bú trực tiếp — ${log.startTime.hour.toString().padLeft(2, '0')}:${log.startTime.minute.toString().padLeft(2, '0')}'
                              : duration != null
                                  ? '${log.amountML ?? 0}ml (${duration} phút) — ${log.startTime.hour.toString().padLeft(2, '0')}:${log.startTime.minute.toString().padLeft(2, '0')}'
                                  : '${log.amountML ?? 0}ml — ${log.startTime.hour.toString().padLeft(2, '0')}:${log.startTime.minute.toString().padLeft(2, '0')}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),

              // Actions
              if (isOngoing)
                GestureDetector(
                  onTap: () {
                    if (log.feedingType == 'Breast') {
                      context.read<TrackingCubit>().finishFeeding(
                        feedingId: log.id,
                        endTime: DateTime.now(),
                      );
                    } else {
                      _showAmountDialog(context);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFF4081), Color(0xFFF50057)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFFF4081).withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('🍼', style: TextStyle(fontSize: 14)),
                        SizedBox(width: 4),
                        Text(
                          'Xong rồi!',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded,
                      color: AppColors.textHint, size: 20),
                  onPressed: widget.onDelete,
                  constraints: const BoxConstraints(),
                  padding: EdgeInsets.zero,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SleepTile extends StatefulWidget {
  final dynamic log;
  final VoidCallback onDelete;
  final VoidCallback? onTap;
  const _SleepTile({required this.log, required this.onDelete, this.onTap});

  @override
  State<_SleepTile> createState() => _SleepTileState();
}

class _SleepTileState extends State<_SleepTile> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Chỉ chạy timer khi bé đang ngủ (chưa có sleepEnd)
    if (widget.log.sleepEnd == null) {
      // Cập nhật mỗi 30 giây để hiển thị thời gian chính xác
      _timer = Timer.periodic(const Duration(seconds: 30), (_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _elapsed(DateTime start) {
    final diff = DateTime.now().difference(start);
    final totalMinutes = diff.inMinutes;
    final h = diff.inHours;
    final m = totalMinutes.remainder(60);
    final s = diff.inSeconds.remainder(60);

    if (h > 0) return '${h}h ${m}p';
    if (totalMinutes > 0) return '${totalMinutes}p';
    // Dưới 1 phút → hiển thị giây
    return '${s}s';
  }

  @override
  Widget build(BuildContext context) {
    final log = widget.log;
    final bool isOngoing = log.sleepEnd == null;
    final dur = log.durationMinutes;

    return GestureDetector(
      onTap: widget.onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: isOngoing
              ? Border.all(color: AppColors.primary.withValues(alpha: 0.4), width: 1.5)
              : Border.all(color: AppColors.border, width: 1),
          boxShadow: [
            BoxShadow(
              color: isOngoing
                  ? AppColors.primary.withValues(alpha: 0.08)
                  : Colors.black.withValues(alpha: 0.04),
              blurRadius: isOngoing ? 12 : 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              // Icon
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: isOngoing
                      ? AppColors.primary.withValues(alpha: 0.1)
                      : const Color(0xFFE1BEE7),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    isOngoing ? '😴' : '✅',
                    style: const TextStyle(fontSize: 22),
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          isOngoing ? 'Đang ngủ...' : 'Giấc ngủ',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: isOngoing
                                ? AppColors.primary
                                : AppColors.textPrimary,
                          ),
                        ),
                        if (isOngoing) ...[
                          const SizedBox(width: 6),
                          _PulsingDot(),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isOngoing
                          ? 'Bắt đầu lúc ${log.sleepStart.hour.toString().padLeft(2, '0')}:${log.sleepStart.minute.toString().padLeft(2, '0')} • đã ${_elapsed(log.sleepStart)}'
                          : dur != null
                              ? dur >= 60
                                  ? '${(dur / 60).toStringAsFixed(1)}h  —  ${log.sleepStart.hour.toString().padLeft(2, '0')}:${log.sleepStart.minute.toString().padLeft(2, '0')}'
                                  : '${dur}p  —  ${log.sleepStart.hour.toString().padLeft(2, '0')}:${log.sleepStart.minute.toString().padLeft(2, '0')}'
                              : '',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),

              // Actions
              if (isOngoing)
                // Nút BÉ ĐÃ DẬY
                GestureDetector(
                  onTap: () => context.read<TrackingCubit>().wakeUpSleep(log.id),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFFB300), Color(0xFFFF8F00)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFFFB300).withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('🌞', style: TextStyle(fontSize: 14)),
                        SizedBox(width: 4),
                        Text(
                          'Dậy rồi!',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                // Nút xóa
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded,
                      color: AppColors.textHint, size: 20),
                  onPressed: widget.onDelete,
                  constraints: const BoxConstraints(),
                  padding: EdgeInsets.zero,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Chấm nhấp nháy để chỉ trạng thái đang ngủ
class _PulsingDot extends StatefulWidget {
  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _anim = Tween<double>(begin: 0.3, end: 1.0).animate(_ctrl);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _anim,
      child: Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(
          color: AppColors.primary,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}


class _SolidFoodTile extends StatelessWidget {
  final dynamic log;
  final VoidCallback onDelete;
  final VoidCallback? onTap;
  const _SolidFoodTile({required this.log, required this.onDelete, this.onTap});

  @override
  Widget build(BuildContext context) {
    return _LogTile(
      emoji: '🥣',
      title: log.foodName ?? 'Ăn dặm',
      subtitle: log.amountGram != null ? '${log.amountGram}g' : '',
      time: log.mealTime,
      color: const Color(0xFFFFF9C4),
      onDelete: onDelete,
      onTap: onTap,
    );
  }
}

class _LogTile extends StatelessWidget {
  final String emoji;
  final String title;
  final String subtitle;
  final DateTime time;
  final Color color;
  final VoidCallback onDelete;
  final VoidCallback? onTap;

  const _LogTile({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.time,
    required this.color,
    required this.onDelete,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(emoji, style: const TextStyle(fontSize: 22)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (subtitle.isNotEmpty)
                    Text(
                      subtitle,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textSecondary),
                    ),
                ],
              ),
            ),
            Text(
              DateFormat('HH:mm').format(time),
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: onDelete,
              child: const Icon(Icons.delete_outline_rounded,
                  color: AppColors.textHint, size: 18),
            ),
          ],
        ),
      ),
    );
  }
}
