import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/services/analytics_service.dart';
 import '../cubit/mom_health_cubit.dart';
import '../cubit/mom_health_state.dart';
import '../widgets/add_health_log_sheet.dart';
import '../widgets/mood_checkin_sheet.dart';
import '../widgets/epds_test_sheet.dart';
import '../widgets/health_warning_card.dart';

class MomHealthScreen extends StatelessWidget {
  const MomHealthScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return BlocProvider<MomHealthCubit>(
      create: (context) => sl<MomHealthCubit>()..fetchMomHealthData(),
      child: const _MomHealthView(),
    );
  }
}

class _MomHealthView extends StatefulWidget {
  const _MomHealthView({Key? key}) : super(key: key);

  @override
  State<_MomHealthView> createState() => _MomHealthViewState();
}

class _MomHealthViewState extends State<_MomHealthView> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    // Ghi nhận analytics khi người dùng mở màn hình Sức khỏe mẹ
    sl<AnalyticsService>().trackEvent('view_mom_health');
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showAddHealthLog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => BlocProvider.value(
        value: context.read<MomHealthCubit>(),
        child: const AddHealthLogSheet(),
      ),
    );
  }

  void _showMoodCheckIn(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => BlocProvider.value(
        value: context.read<MomHealthCubit>(),
        child: const MoodCheckInSheet(),
      ),
    );
  }

  void _showEpdsTest(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => BlocProvider.value(
        value: context.read<MomHealthCubit>(),
        child: const EpdsTestSheet(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: const Color(0xFFFAF6F6), // Soft warm background
      appBar: AppBar(
        title: const Text(
          'Chăm sóc sức khỏe Mẹ',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: Colors.pink.shade400,
        elevation: 0,
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(text: 'Tổng quan & Check-in'),
            Tab(text: 'Lịch sử theo dõi'),
          ],
        ),
      ),
      body: BlocConsumer<MomHealthCubit, MomHealthState>(
        listener: (context, state) {
          if (state is MomHealthLoaded) {
            if (state.successMessage != null) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.successMessage!),
                  backgroundColor: Colors.green,
                ),
              );
              context.read<MomHealthCubit>().clearAlerts();
            }
            if (state.errorMessage != null) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.errorMessage!),
                  backgroundColor: Colors.red,
                ),
              );
              context.read<MomHealthCubit>().clearAlerts();
            }
          }
        },
        builder: (context, state) {
          if (state is MomHealthLoading) {
            return const Center(child: CircularProgressIndicator(color: Colors.pink));
          }
          if (state is MomHealthError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error_outline_rounded, size: 64, color: Colors.red[300]),
                    const SizedBox(height: 16),
                    Text(
                      'Không thể tải dữ liệu sức khỏe của mẹ.',
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      state.message,
                      style: const TextStyle(color: Colors.grey),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: () => context.read<MomHealthCubit>().fetchMomHealthData(),
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Thử lại'),
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.pink.shade400, foregroundColor: Colors.white),
                    )
                  ],
                ),
              ),
            );
          }
          if (state is MomHealthLoaded) {
            return TabBarView(
              controller: _tabController,
              children: [
                _buildOverviewTab(context, state),
                _buildHistoryTab(context, state),
              ],
            );
          }
          return const SizedBox();
        },
      ),
    );
  }

  Widget _buildOverviewTab(BuildContext context, MomHealthLoaded state) {
    final theme = Theme.of(context);
    final hasWarnings = state.summary.warnings.isNotEmpty;

    return RefreshIndicator(
      onRefresh: () => context.read<MomHealthCubit>().fetchMomHealthData(),
      color: Colors.pink,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        children: [
          // Postpartum Status Card
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.pink.shade300, Colors.pink.shade400],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.pink.shade300.withOpacity(0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.spa_rounded, color: Colors.white, size: 24),
                    SizedBox(width: 8),
                    Text(
                      'TRẠNG THÁI PHỤC HỒI',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.white70,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  state.summary.recoveryStatus,
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w400,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Hệ thống đã phân tích từ ${state.summary.totalLogs} nhật ký sức khỏe mẹ gần đây.',
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Action buttons row (Premium Cards)
          Text(
            'Nhật ký hôm nay',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: Colors.pink.shade900),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildActionButton(
                  icon: Icons.monitor_heart_rounded,
                  label: 'Sức khỏe',
                  subLabel: 'HA, Cân nặng...',
                  color: const Color(0xFFF48FB1), // light pink
                  onTap: () => _showAddHealthLog(context),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildActionButton(
                  icon: Icons.sentiment_satisfied_rounded,
                  label: 'Tâm trạng',
                  subLabel: 'Check-in nhanh',
                  color: const Color(0xFF80CBC4), // soft teal
                  onTap: () => _showMoodCheckIn(context),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildActionButton(
                  icon: Icons.psychology_rounded,
                  label: 'Test EPDS',
                  subLabel: 'Sàng lọc tâm lý',
                  color: const Color(0xFFCE93D8), // soft purple
                  onTap: () => _showEpdsTest(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Daily stats cards
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  icon: Icons.local_drink_rounded,
                  title: 'Nước uống',
                  value: '${state.summary.averageFluidIntakeMl} ml',
                  subTitle: 'Trung bình ngày',
                  iconColor: Colors.blue.shade300,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  icon: Icons.king_bed_rounded,
                  title: 'Giấc ngủ',
                  value: state.summary.averageSleepHours != null ? '${state.summary.averageSleepHours} giờ' : '-- giờ',
                  subTitle: 'Trung bình ngày',
                  iconColor: Colors.indigo.shade300,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  icon: Icons.scale_rounded,
                  title: 'Cân nặng',
                  value: state.summary.currentWeight != null ? '${state.summary.currentWeight} kg' : '-- kg',
                  subTitle: 'Cập nhật cuối',
                  iconColor: Colors.orange.shade300,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Warnings Section
          if (hasWarnings) ...[
            Text(
              'Cảnh báo lâm sàng từ bác sĩ',
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: Colors.pink.shade900),
            ),
            const SizedBox(height: 10),
            ...state.summary.warnings.map((w) => HealthWarningCard(warning: w)).toList(),
            const SizedBox(height: 20),
          ],

          // Mental Health / EPDS analysis section
          Text(
            'Phân tích trạng thái tinh thần',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: Colors.pink.shade900),
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
              border: Border.all(color: Colors.grey.shade100),
            ),
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.face_retouching_natural_rounded, color: Colors.purple.shade300, size: 24),
                        const SizedBox(width: 8),
                        const Text(
                          'Đánh giá sức khỏe tâm lý',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                      ],
                    ),
                    if (state.mentalAnalysis.hasData && state.mentalAnalysis.epdsScore != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.purple.shade50,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'EPDS: ${state.mentalAnalysis.epdsScore}/30',
                          style: TextStyle(color: Colors.purple.shade700, fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ),
                  ],
                ),
                const Divider(height: 24),
                
                // Analysis status
                Text(
                  'Tình trạng: ${state.mentalAnalysis.aiStatusAnalysis}',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: state.mentalAnalysis.aiStatusAnalysis.contains('trầm cảm') || state.mentalAnalysis.aiStatusAnalysis.contains('Nguy cơ')
                        ? Colors.red.shade600
                        : Colors.teal.shade700,
                  ),
                ),
                const SizedBox(height: 8),
                
                // Recommendations
                Text(
                  state.mentalAnalysis.aiRecommendation,
                  style: const TextStyle(fontSize: 13.5, color: Colors.black87, height: 1.35),
                ),
                
                if (state.mentalAnalysis.actionSteps.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Text(
                    'Đề xuất hành động từ MOMCARE:',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  ...state.mentalAnalysis.actionSteps.map((step) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.check_circle_outline_rounded, size: 16, color: Colors.pink.shade300),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            step,
                            style: const TextStyle(fontSize: 12.5, color: Colors.black87),
                          ),
                        ),
                      ],
                    ),
                  )).toList(),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildHistoryTab(BuildContext context, MomHealthLoaded state) {
    if (state.logs.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.receipt_long_rounded, size: 64, color: Colors.grey.shade300),
            const SizedBox(height: 12),
            const Text(
              'Chưa có dữ liệu nhật ký sức khỏe.',
              style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => context.read<MomHealthCubit>().fetchMomHealthData(),
      color: Colors.pink,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: state.logs.length,
        itemBuilder: (context, index) {
          final log = state.logs[index];
          final dateStr = '${log.loggedAt.day}/${log.loggedAt.month}/${log.loggedAt.year}';
          final timeStr = '${log.loggedAt.hour.toString().padLeft(2, '0')}:${log.loggedAt.minute.toString().padLeft(2, '0')}';
          
          return Container(
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.02),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
              border: Border.all(color: Colors.grey.shade100),
            ),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.calendar_today_rounded, size: 16, color: Colors.pink.shade300),
                        const SizedBox(width: 8),
                        Text(
                          '$dateStr lúc $timeStr',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                      ],
                    ),
                    IconButton(
                      icon: Icon(Icons.delete_outline_rounded, color: Colors.grey.shade400, size: 20),
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (dialogCtx) => AlertDialog(
                            title: const Text('Xóa nhật ký?'),
                            content: const Text('Bạn có chắc muốn xóa nhật ký sức khỏe này?'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(dialogCtx),
                                child: const Text('Hủy'),
                              ),
                              TextButton(
                                onPressed: () {
                                  context.read<MomHealthCubit>().deleteMomHealthLog(log.id);
                                  Navigator.pop(dialogCtx);
                                },
                                child: const Text('Xóa', style: TextStyle(color: Colors.red)),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
                const Divider(height: 16),
                
                // Indicators Row
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    if (log.bloodPressureSystolic != null && log.bloodPressureDiastolic != null)
                      _buildLogTag(Icons.favorite_rounded, 'HA: ${log.bloodPressureSystolic}/${log.bloodPressureDiastolic} mmHg', Colors.red),
                    if (log.temperature != null)
                      _buildLogTag(Icons.thermostat_rounded, '${log.temperature}°C', Colors.orange),
                    if (log.weight != null)
                      _buildLogTag(Icons.scale_rounded, '${log.weight} kg', Colors.teal),
                    if (log.woundPainLevel != null)
                      _buildLogTag(Icons.healing_rounded, 'Đau mổ: ${log.woundPainLevel}/10', Colors.purple),
                    if (log.sleepHours != null)
                      _buildLogTag(Icons.king_bed_rounded, 'Ngủ: ${log.sleepHours}h', Colors.indigo),
                    if (log.fluidIntakeMl != null)
                      _buildLogTag(Icons.local_drink_rounded, 'Nước: ${log.fluidIntakeMl}ml', Colors.blue),
                  ],
                ),
                
                // Lochia details
                if (log.lochiaAmount != null || log.lochiaColor != null) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Text(
                        'Sản dịch: ',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black54),
                      ),
                      Text(
                        'Lượng ${log.lochiaAmount ?? "--"}, Màu ${log.lochiaColor ?? "--"}',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ],
                  ),
                ],

                // Symptoms
                if (log.symptoms != null && log.symptoms!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Triệu chứng: ',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.red),
                      ),
                      Expanded(
                        child: Text(
                          log.symptoms!,
                          style: const TextStyle(fontSize: 13, color: Colors.red),
                        ),
                      ),
                    ],
                  ),
                ],

                // Notes
                if (log.note != null && log.note!.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'Ghi chú: ${log.note}',
                      style: TextStyle(fontSize: 12.5, color: Colors.grey.shade800, fontStyle: FontStyle.italic),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildLogTag(IconData icon, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required String subLabel,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
        decoration: BoxDecoration(
          color: color.withOpacity(0.15),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.4), width: 1.5),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: Colors.white, size: 24),
            ),
            const SizedBox(height: 10),
            Text(
              label,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: color.withOpacity(0.9) == Colors.white ? Colors.black : Colors.pink.shade900),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 2),
            Text(
              subLabel,
              style: TextStyle(fontSize: 10, color: Colors.grey.shade700),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String title,
    required String value,
    required String subTitle,
    required Color iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.01),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: iconColor, size: 22),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black87),
          ),
          const SizedBox(height: 2),
          Text(
            subTitle,
            style: TextStyle(fontSize: 9, color: Colors.grey.shade400),
          ),
        ],
      ),
    );
  }
}


