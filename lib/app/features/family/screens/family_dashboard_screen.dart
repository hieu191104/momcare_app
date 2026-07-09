import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../../core/storage/token_storage.dart';
import '../../../../core/di/injection_container.dart';
import '../../auth/screens/login_screen.dart';
import '../cubit/family_dashboard_cubit.dart';
import '../cubit/family_login_cubit.dart';
import 'family_login_screen.dart';
import '../../../../domain/entities/tracking_entities.dart';
import '../../../../data/models/family_models.dart';
import '../../../../data/models/mom_health_models.dart';
import '../../../../data/repositories/family_repository_impl.dart';

class FamilyDashboardScreen extends StatefulWidget {
  final VoidCallback? onDisconnected;
  const FamilyDashboardScreen({super.key, this.onDisconnected});

  @override
  State<FamilyDashboardScreen> createState() => _FamilyDashboardScreenState();
}

class _FamilyDashboardScreenState extends State<FamilyDashboardScreen> with SingleTickerProviderStateMixin {
  int _heartsSent = 0;
  bool _isHeartBeating = false;
  int _selectedTabIndex = 0;
  bool _showCompletedAppts = false;
  DateTime _selectedBabyDate = DateTime.now();
  late final TokenStorage _tokenStorage;

  @override
  void initState() {
    super.initState();
    _tokenStorage = sl<TokenStorage>();
  }

  void _onSendHeart() {
    setState(() {
      _heartsSent++;
      _isHeartBeating = true;
    });
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) {
        setState(() {
          _isHeartBeating = false;
        });
      }
    });
  }

  void _onLogout(BuildContext context, FamilyDashboardCubit cubit) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Đăng xuất',
          style: GoogleFonts.beVietnamPro(fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Bạn có chắc chắn muốn ngắt kết nối và đăng xuất không?',
          style: GoogleFonts.beVietnamPro(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              'Hủy',
              style: GoogleFonts.beVietnamPro(color: Colors.grey),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: FamilyColors.primary),
            child: Text(
              'Đăng xuất',
              style: GoogleFonts.beVietnamPro(color: Colors.white),
            ),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await cubit.selfRevokeAndLogout();
      if (context.mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
        );
      }
    }
  }

  void _onDisconnect(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Hủy kết nối',
          style: GoogleFonts.beVietnamPro(fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Bạn có muốn ngắt kết nối với tài khoản của Mẹ không?',
          style: GoogleFonts.beVietnamPro(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              'Hủy',
              style: GoogleFonts.beVietnamPro(color: Colors.grey),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: FamilyColors.primary),
            child: Text(
              'Xác nhận',
              style: GoogleFonts.beVietnamPro(color: Colors.white),
            ),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        final repo = sl<FamilyRepositoryImpl>();
        await repo.selfRevokeGrant();
      } catch (e) {
        debugPrint('[FamilyDashboardScreen] Self revoke failed: $e');
      }
      await _tokenStorage.clearLinkedFamilySession();
      if (widget.onDisconnected != null) {
        widget.onDisconnected!();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isFamily = _tokenStorage.isFamilySession;

    return BlocProvider<FamilyDashboardCubit>(
      create: (_) => sl<FamilyDashboardCubit>()..loadDashboardData()..startAutoRefresh(),
      child: BlocListener<FamilyDashboardCubit, FamilyDashboardState>(
        listener: (context, state) {
          if (state is FamilyDashboardUnauthorized) {
            final wasFamilySession = _tokenStorage.isFamilySession;
            _tokenStorage.clearLinkedFamilySession();
            _tokenStorage.clearFamilySession();
            if (wasFamilySession) {
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            } else {
              if (widget.onDisconnected != null) {
                widget.onDisconnected!();
              }
            }
          }
        },
        child: Builder(
          builder: (context) {
            final cubit = context.read<FamilyDashboardCubit>();

          return Scaffold(
            backgroundColor: FamilyColors.background,
            appBar: AppBar(
              backgroundColor: FamilyColors.primary,
              elevation: 0,
              title: Text(
                isFamily ? 'Bảng tin Người thân' : 'Sức khỏe của Mẹ',
                style: GoogleFonts.beVietnamPro(
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              centerTitle: true,
              actions: [
                IconButton(
                  icon: Icon(isFamily ? Icons.logout_rounded : Icons.link_off_rounded, color: Colors.white),
                  tooltip: isFamily ? 'Đăng xuất' : 'Hủy kết nối',
                  onPressed: () {
                    if (isFamily) {
                      _onLogout(context, cubit);
                    } else {
                      _onDisconnect(context);
                    }
                  },
                ),
              ],
            ),
            body: RefreshIndicator(
              color: FamilyColors.primary,
              onRefresh: () => cubit.loadDashboardData(),
              child: BlocBuilder<FamilyDashboardCubit, FamilyDashboardState>(
                builder: (context, state) {
                  if (state is FamilyDashboardLoading) {
                    return const Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(FamilyColors.primary),
                      ),
                    );
                  }

                  if (state is FamilyDashboardError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(28.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.error_outline_rounded, color: Colors.red, size: 64),
                            const SizedBox(height: 16),
                            Text(
                              state.message,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.beVietnamPro(
                                fontSize: 16,
                                color: FamilyColors.textPrimary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 24),
                            ElevatedButton.icon(
                              onPressed: () => cubit.loadDashboardData(),
                              style: ElevatedButton.styleFrom(backgroundColor: FamilyColors.primary),
                              icon: const Icon(Icons.refresh_rounded, color: Colors.white),
                              label: Text(
                                'Thử lại',
                                style: GoogleFonts.beVietnamPro(color: Colors.white),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  if (state is FamilyDashboardLoaded) {
                    return SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildConnectionHeaderCard(context),
                          _buildSendLoveCard(),
                          _buildInPageTabBar(),
                          const SizedBox(height: 8),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 250),
                            transitionBuilder: (Widget child, Animation<double> animation) {
                              return FadeTransition(opacity: animation, child: child);
                            },
                            child: KeyedSubtree(
                              key: ValueKey<int>(_selectedTabIndex),
                              child: _buildActiveTabContent(state),
                            ),
                          ),
                          const SizedBox(height: 40),
                        ],
                      ),
                    );
                  }

                  return const SizedBox();
                },
              ),
            ),
          );
        },
      ),
      ),
    );
  }

  Widget _buildActiveTabContent(FamilyDashboardLoaded state) {
    final permissions = _tokenStorage.isFamilySession
        ? _tokenStorage.familyPermissions
        : _tokenStorage.linkedFamilyPermissions;

    switch (_selectedTabIndex) {
      case 0:
        if (permissions.contains('viewMood')) {
          return _buildMoodCard(state);
        }
        return _buildNoPermissionCard(
          title: 'Thông tin tâm lý & tinh thần',
          icon: Icons.psychology_outlined,
        );
      case 1:
        if (permissions.contains('viewAppointments')) {
          return _buildAppointmentsCard(state);
        }
        return _buildNoPermissionCard(
          title: 'Lịch hẹn chăm sóc thai kỳ',
          icon: Icons.calendar_month_outlined,
        );
      case 2:
        if (permissions.contains('viewBabyTracking')) {
          return _buildBabySummaryCard(state);
        }
        return _buildNoPermissionCard(
          title: 'Nhật ký Bé yêu',
          icon: Icons.baby_changing_station_rounded,
        );
      case 3:
        if (permissions.contains('viewPostpartumHealth')) {
          return _buildPostpartumHealthCard(state);
        }
        return _buildNoPermissionCard(
          title: 'Sức khỏe sau sinh',
          icon: Icons.health_and_safety_outlined,
        );
      default:
        return const SizedBox();
    }
  }

  Widget _buildInPageTabBar() {
    final permissions = _tokenStorage.isFamilySession
        ? _tokenStorage.familyPermissions
        : _tokenStorage.linkedFamilyPermissions;
    
    final tabs = [
      _TabItem(index: 0, label: 'Tâm trạng', icon: Icons.psychology_outlined, permission: 'viewMood'),
      _TabItem(index: 1, label: 'Lịch hẹn', icon: Icons.calendar_month_outlined, permission: 'viewAppointments'),
      _TabItem(index: 2, label: 'Nhật ký Bé', icon: Icons.baby_changing_station_rounded, permission: 'viewBabyTracking'),
      _TabItem(index: 3, label: 'Sức khỏe', icon: Icons.health_and_safety_outlined, permission: 'viewPostpartumHealth'),
    ];

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: tabs.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, idx) {
          final tab = tabs[idx];
          final isSelected = _selectedTabIndex == tab.index;
          final hasPermission = permissions.contains(tab.permission);
          
          return InkWell(
            onTap: () {
              setState(() {
                _selectedTabIndex = tab.index;
              });
              context.read<FamilyDashboardCubit>().loadDashboardData(isSilent: true);
            },
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: isSelected 
                    ? FamilyColors.primary 
                    : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected 
                      ? FamilyColors.primary 
                      : Colors.grey.shade200,
                  width: 1,
                ),
                boxShadow: isSelected ? [
                  BoxShadow(
                    color: FamilyColors.primary.withValues(alpha: 0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ] : null,
              ),
              child: Row(
                children: [
                  Icon(
                    tab.icon,
                    color: isSelected ? Colors.white : Colors.grey.shade600,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    tab.label,
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                      color: isSelected ? Colors.white : Colors.grey.shade700,
                    ),
                  ),
                  if (!hasPermission) ...[
                    const SizedBox(width: 4),
                    Icon(
                      Icons.lock_outline_rounded,
                      color: isSelected ? Colors.white70 : Colors.grey.shade400,
                      size: 12,
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildConnectionHeaderCard(BuildContext context) {
    final isFamily = _tokenStorage.isFamilySession;
    final familyDisplayName = isFamily
        ? (_tokenStorage.familyDisplayName ?? 'Người thân')
        : (_tokenStorage.linkedFamilyDisplayName ?? 'Người thân');
    final relationship = isFamily
        ? (_tokenStorage.familyRelationship ?? 'Gia đình')
        : (_tokenStorage.linkedFamilyRelationship ?? 'Gia đình');
    final motherFullName = isFamily
        ? (_tokenStorage.motherFullName ?? 'Mẹ bầu')
        : (_tokenStorage.linkedMotherFullName ?? 'Mẹ bầu');

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: FamilyColors.primaryGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: FamilyColors.primary.withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.favorite_rounded,
              color: Colors.white,
              size: 32,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Xin chào, $familyDisplayName!',
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Mối quan hệ: $relationship',
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 14,
                    color: Colors.white70,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Đang đồng hành cùng Mẹ: $motherFullName',
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 14,
                    color: Colors.white.withValues(alpha: 0.9),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.info_outline_rounded, color: Colors.white, size: 26),
            onPressed: () => _showConnectionDetails(context),
          ),
        ],
      ),
    );
  }

  Widget _buildSendLoveCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            'Gửi yêu thương & Động viên 💖',
            style: GoogleFonts.beVietnamPro(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: FamilyColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Nhấn tim để gửi ngàn lời chúc sức khỏe và niềm vui đến Mẹ hôm nay!',
            textAlign: TextAlign.center,
            style: GoogleFonts.beVietnamPro(
              fontSize: 13,
              color: FamilyColors.textSecondary,
            ),
          ),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: _onSendHeart,
            child: AnimatedScale(
              scale: _isHeartBeating ? 1.3 : 1.0,
              duration: const Duration(milliseconds: 150),
              curve: Curves.bounceOut,
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.red.withValues(alpha: 0.15),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Center(
                  child: Icon(
                    Icons.favorite_rounded,
                    color: Colors.red.shade600,
                    size: 40,
                  ),
                ),
              ),
            ),
          ),
          if (_heartsSent > 0) ...[
            const SizedBox(height: 12),
            Text(
              'Đã gửi $_heartsSent tim yêu thương!',
              style: GoogleFonts.beVietnamPro(
                fontSize: 13,
                color: Colors.red.shade700,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNoPermissionCard({required String title, required IconData icon}) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.shade300, width: 1),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.grey.shade500, size: 28),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Chưa được mẹ bầu cấp quyền xem thông tin này.',
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 12,
                    color: Colors.grey.shade500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMoodCard(FamilyDashboardLoaded state) {
    if (state.moodError != null) {
      return _buildErrorSection('Tinh thần của Mẹ', state.moodError!);
    }

    if (state.mood == null) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.all(20),
        decoration: _cardDecoration(),
        height: 150,
        child: Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(FamilyColors.primary),
          ),
        ),
      );
    }

    final moodData = state.mood!;
    if (!moodData.hasData) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.all(20),
        decoration: _cardDecoration(),
        child: Column(
          children: [
            _buildCardTitle('Tinh thần của Mẹ', Icons.psychology_outlined),
            const SizedBox(height: 20),
            Text(
              moodData?.message ?? 'Mẹ chưa thực hiện check-in tâm lý gần đây.',
              textAlign: TextAlign.center,
              style: GoogleFonts.beVietnamPro(
                color: FamilyColors.textSecondary,
                fontSize: 14,
              ),
            ),
          ],
        ),
      );
    }

    // Determine mood card styling based on analysis severity
    Color moodBadgeColor = Colors.green.shade600;
    Color moodBgColor = Colors.green.shade50;
    if (moodData.aiStatusAnalysis != null) {
      final analysisLower = moodData.aiStatusAnalysis!.toLowerCase();
      if (analysisLower.contains('nguy cơ') || analysisLower.contains('báo động')) {
        moodBadgeColor = Colors.red.shade700;
        moodBgColor = Colors.red.shade50;
      } else if (analysisLower.contains('căng thẳng') || analysisLower.contains('xuống dốc') || analysisLower.contains('lo âu')) {
        moodBadgeColor = Colors.orange.shade700;
        moodBgColor = Colors.orange.shade50;
      }
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCardTitle('Tinh thần của Mẹ', Icons.psychology_outlined),
          const SizedBox(height: 16),
          
          // Mood check-in details
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: moodBgColor,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Tâm trạng check-in:',
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: FamilyColors.textSecondary,
                      ),
                    ),
                    if (moodData.loggedAt != null)
                      Text(
                        DateFormat('dd/MM/yyyy HH:mm').format(moodData.loggedAt!.toLocal()),
                        style: GoogleFonts.beVietnamPro(
                          fontSize: 11,
                          color: Colors.grey.shade600,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  moodData.mood ?? 'Bình thường',
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: moodBadgeColor,
                  ),
                ),
                if (moodData.notes != null && moodData.notes!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Ghi chú của Mẹ: "${moodData.notes}"',
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 13,
                      fontStyle: FontStyle.italic,
                      color: Colors.black87,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),

          // AI Assessment
          Text(
            'Phân tích tâm lý:',
            style: GoogleFonts.beVietnamPro(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: FamilyColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.analytics_outlined, color: FamilyColors.primary, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  moodData.aiStatusAnalysis ?? 'Bình thường',
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 14,
                    color: FamilyColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Recommendations
          Text(
            'Khuyên dùng dành cho người thân:',
            style: GoogleFonts.beVietnamPro(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: FamilyColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.amber.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.amber.shade200),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.lightbulb_outline_rounded, color: Colors.amber.shade800, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    moodData.aiRecommendation ?? '',
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 13,
                      color: Colors.amber.shade900,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          if (moodData.actionSteps.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              'Gợi ý hành động trợ giúp:',
              style: GoogleFonts.beVietnamPro(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: FamilyColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            ...moodData.actionSteps.map((step) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.check_box_outlined, color: FamilyColors.primary, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          step,
                          style: GoogleFonts.beVietnamPro(
                            fontSize: 13,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                    ],
                  ),
                )),
          ],
        ],
      ),
    );
  }

  Widget _buildAppointmentsCard(FamilyDashboardLoaded state) {
    if (state.remindersError != null) {
      return _buildErrorSection('Lịch hẹn của Mẹ', state.remindersError!);
    }

    if (state.reminders == null) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.all(20),
        decoration: _cardDecoration(),
        height: 150,
        child: Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(FamilyColors.primary),
          ),
        ),
      );
    }

    final list = state.reminders!;
    final filteredList = list.where((item) => item.isCompleted == _showCompletedAppts).toList();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCardTitle('Lịch hẹn của Mẹ', Icons.calendar_month_outlined),
          const SizedBox(height: 16),
          Row(
            children: [
              ChoiceChip(
                label: const Text('Sắp tới'),
                selected: !_showCompletedAppts,
                selectedColor: FamilyColors.primaryPastel,
                labelStyle: GoogleFonts.beVietnamPro(
                  fontSize: 12,
                  color: !_showCompletedAppts ? FamilyColors.primary : Colors.grey.shade700,
                  fontWeight: !_showCompletedAppts ? FontWeight.bold : FontWeight.w500,
                ),
                onSelected: (selected) {
                  if (selected) {
                    setState(() {
                      _showCompletedAppts = false;
                    });
                  }
                },
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('Đã xong'),
                selected: _showCompletedAppts,
                selectedColor: FamilyColors.primaryPastel,
                labelStyle: GoogleFonts.beVietnamPro(
                  fontSize: 12,
                  color: _showCompletedAppts ? FamilyColors.primary : Colors.grey.shade700,
                  fontWeight: _showCompletedAppts ? FontWeight.bold : FontWeight.w500,
                ),
                onSelected: (selected) {
                  if (selected) {
                    setState(() {
                      _showCompletedAppts = true;
                    });
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (filteredList.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24.0),
              child: Center(
                child: Text(
                  _showCompletedAppts ? 'Chưa có lịch hẹn nào đã hoàn thành.' : 'Mẹ không có lịch hẹn sắp tới nào.',
                  style: GoogleFonts.beVietnamPro(
                    color: FamilyColors.textSecondary,
                    fontSize: 14,
                  ),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filteredList.length,
              separatorBuilder: (context, index) => const Divider(height: 24),
              itemBuilder: (context, index) {
                final item = filteredList[index];
                
                // Determine icon based on category/title
                IconData catIcon = Icons.event_note_rounded;
                Color catColor = FamilyColors.primary;
                if (item.category != null) {
                  final catLower = item.category!.toLowerCase();
                  if (catLower.contains('kham') || catLower.contains('bác sĩ')) {
                    catIcon = Icons.medical_services_outlined;
                    catColor = Colors.teal;
                  } else if (catLower.contains('mua') || catLower.contains('shop')) {
                    catIcon = Icons.shopping_bag_outlined;
                    catColor = Colors.blue;
                  } else if (catLower.contains('an') || catLower.contains('dinh duong')) {
                    catIcon = Icons.restaurant_rounded;
                    catColor = Colors.orange;
                  }
                }

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: catColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(catIcon, color: catColor, size: 20),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            style: GoogleFonts.beVietnamPro(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: FamilyColors.textPrimary,
                            ),
                          ),
                          if (item.description != null && item.description!.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              item.description!,
                              style: GoogleFonts.beVietnamPro(
                                fontSize: 13,
                                color: FamilyColors.textSecondary,
                              ),
                            ),
                          ],
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Icon(Icons.access_time_rounded, size: 14, color: Colors.grey),
                              const SizedBox(width: 4),
                              Text(
                                DateFormat('dd/MM/yyyy HH:mm').format(item.scheduledAt.toLocal()),
                                style: GoogleFonts.beVietnamPro(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                          if (item.location != null && item.location!.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                const Icon(Icons.location_on_outlined, size: 14, color: Colors.grey),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: Text(
                                            item.location!,
                                            style: GoogleFonts.beVietnamPro(
                                              fontSize: 12,
                                              color: Colors.grey.shade600,
                                            ),
                                          ),
                                        ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: item.isCompleted ? Colors.green.shade50 : Colors.amber.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: item.isCompleted ? Colors.green.shade200 : Colors.amber.shade200,
                        ),
                      ),
                      child: Text(
                        item.isCompleted ? 'Đã xong' : 'Sắp tới',
                        style: GoogleFonts.beVietnamPro(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: item.isCompleted ? Colors.green.shade800 : Colors.amber.shade800,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildErrorSection(String title, String error) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCardTitle(title, Icons.warning_amber_rounded),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.red.shade200),
            ),
            child: Row(
              children: [
                Icon(Icons.error_outline_rounded, color: Colors.red.shade800, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    error,
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 13,
                      color: Colors.red.shade900,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCardTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: FamilyColors.primary, size: 24),
        const SizedBox(width: 10),
        Text(
          title,
          style: GoogleFonts.beVietnamPro(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: FamilyColors.textPrimary,
          ),
        ),
      ],
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.03),
          blurRadius: 10,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  Widget _buildBabySummaryCard(FamilyDashboardLoaded state) {
    if (state.babySummaryError != null) {
      return _buildErrorSection('Nhật ký Bé yêu', state.babySummaryError!);
    }

    if (state.babySummary == null) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.all(20),
        decoration: _cardDecoration(),
        height: 150,
        child: Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(FamilyColors.primary),
          ),
        ),
      );
    }

    final summaryResponse = state.babySummary!;
    final list = summaryResponse.items;

    // Find the summary item for _selectedBabyDate
    final latest = list.firstWhere(
      (item) {
        final d1 = item.summaryDate.toLocal();
        final d2 = _selectedBabyDate.toLocal();
        return d1.year == d2.year &&
            d1.month == d2.month &&
            d1.day == d2.day;
      },
      orElse: () => FamilyBabySummaryModel(
        id: '',
        babyId: '',
        summaryDate: _selectedBabyDate,
        totalMilkMl: -1,
        totalSolidFoodGram: -1,
        totalSleepMinutes: -1,
        totalActivityMinutes: -1,
        weightKg: -1.0,
        aiLevel: null,
        aiSummary: null,
      ),
    );

    int clientTotalMilk = 0;
    if (state.feedings != null) {
      clientTotalMilk = state.feedings!
          .where((f) => _isSameDay(f.startTime, _selectedBabyDate))
          .fold(0, (sum, f) => sum + (f.amountML ?? 0));
    }

    int clientTotalFood = 0;
    if (state.solidFoods != null) {
      clientTotalFood = state.solidFoods!
          .where((sf) => _isSameDay(sf.mealTime, _selectedBabyDate))
          .fold(0, (sum, sf) => sum + (sf.amountGram ?? 0));
    }

    int clientTotalSleep = 0;
    if (state.sleepLogs != null) {
      clientTotalSleep = state.sleepLogs!
          .where((s) => _isSameDay(s.sleepStart, _selectedBabyDate))
          .fold(0, (sum, s) {
            if (s.sleepEnd != null) {
              return sum + s.sleepEnd!.difference(s.sleepStart).inMinutes;
            }
            return sum;
          });
    }

    double clientWeight = latest.weightKg;
    if (state.weights != null) {
      final todayWeights = state.weights!.where((w) => w.measuredAt != null && _isSameDay(w.measuredAt!, _selectedBabyDate));
      if (todayWeights.isNotEmpty) {
        clientWeight = todayWeights.first.weightKg ?? 0.0;
      } else {
        if (state.weights!.isNotEmpty) {
          clientWeight = state.weights!.first.weightKg ?? 0.0;
        }
      }
    }

    final displayWeight = clientWeight > 0 ? clientWeight : (latest.weightKg > 0 ? latest.weightKg : -1.0);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCardTitle('Nhật ký Bé yêu', Icons.baby_changing_station_rounded),
          const SizedBox(height: 16),

          // Date Picker Bar
          _buildBabyDatePicker(),
          const SizedBox(height: 8),
          
          // Latest day title
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Tổng hợp ngày:',
                style: GoogleFonts.beVietnamPro(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: FamilyColors.textPrimary,
                ),
              ),
              if (displayWeight > 0)
                GestureDetector(
                  onTap: () => _showWeightDetailsDialog(context, state.weights),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: FamilyColors.primaryPastel,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '⚖️ $displayWeight kg',
                          style: GoogleFonts.beVietnamPro(
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                            color: FamilyColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),

           // Grid of stats
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.2,
            children: [
              _buildTappableStatItem(
                label: '🍼 Lượng sữa',
                value: state.feedings != null 
                    ? '$clientTotalMilk ml'
                    : (latest.totalMilkMl == -1 ? '0 ml' : '${latest.totalMilkMl} ml'),
                bgColor: Colors.blue.shade50,
                textColor: Colors.blue.shade900,
                onTap: () => _showMilkDetailsDialog(context, state.feedings),
              ),
              _buildTappableStatItem(
                label: '🥣 Ăn dặm',
                value: state.solidFoods != null 
                    ? '$clientTotalFood g'
                    : (latest.totalSolidFoodGram == -1 ? '0 g' : '${latest.totalSolidFoodGram} g'),
                bgColor: Colors.orange.shade50,
                textColor: Colors.orange.shade900,
                onTap: () => _showSolidFoodDetailsDialog(context, state.solidFoods),
              ),
              _buildTappableStatItem(
                label: '😴 Thời gian ngủ',
                value: state.sleepLogs != null 
                    ? '${(clientTotalSleep / 60).toStringAsFixed(1)} giờ'
                    : (latest.totalSleepMinutes == -1 ? '0 giờ' : '${(latest.totalSleepMinutes / 60).toStringAsFixed(1)} giờ'),
                bgColor: Colors.indigo.shade50,
                textColor: Colors.indigo.shade900,
                onTap: () => _showSleepDetailsDialog(context, state.sleepLogs),
              ),
              _buildTappableStatItem(
                label: '🏃 Vận động',
                value: latest.totalActivityMinutes == -1 ? '0 phút' : '${latest.totalActivityMinutes} phút',
                bgColor: Colors.teal.shade50,
                textColor: Colors.teal.shade900,
                onTap: () {},
              ),
            ],
          ),

          if (latest.aiSummary != null && latest.aiSummary!.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              'Đánh giá sức khỏe của bé từ AI:',
              style: GoogleFonts.beVietnamPro(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: FamilyColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.amber.shade200),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.insights_rounded, color: Colors.amber.shade800, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      latest.aiSummary!,
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 13,
                        color: Colors.amber.shade900,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 20),
          Text(
            'Lịch sử hoạt động của Bé:',
            style: GoogleFonts.beVietnamPro(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: FamilyColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          _buildBabyActivityList(state),
        ],
      ),
    );
  }

  Widget _buildPostpartumHealthCard(FamilyDashboardLoaded state) {
    if (state.postpartumHealthError != null) {
      return _buildErrorSection('Sức khỏe sau sinh', state.postpartumHealthError!);
    }

    if (state.postpartumHealth == null) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.all(20),
        decoration: _cardDecoration(),
        height: 150,
        child: Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(FamilyColors.primary),
          ),
        ),
      );
    }

    final summary = state.postpartumHealth!;
    if (summary.totalLogs == 0) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.all(20),
        decoration: _cardDecoration(),
        child: Column(
          children: [
            _buildCardTitle('Sức khỏe sau sinh', Icons.health_and_safety_outlined),
            const SizedBox(height: 20),
            Text(
              'Mẹ chưa cập nhật chỉ số sức khỏe sau sinh gần đây.',
              textAlign: TextAlign.center,
              style: GoogleFonts.beVietnamPro(
                color: FamilyColors.textSecondary,
                fontSize: 14,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCardTitle('Sức khỏe sau sinh', Icons.health_and_safety_outlined),
          const SizedBox(height: 16),

          // Overview row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Trạng thái hồi phục:',
                style: GoogleFonts.beVietnamPro(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: FamilyColors.textSecondary,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.green.shade200),
                ),
                child: Text(
                  summary.recoveryStatus,
                  style: GoogleFonts.beVietnamPro(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    color: Colors.green.shade800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Stats grid
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.2,
            children: [
              _buildTappableStatItem(
                label: '⚖️ Cân nặng',
                value: summary.currentWeight != null ? '${summary.currentWeight} kg' : 'Chưa có',
                bgColor: Colors.teal.shade50,
                textColor: Colors.teal.shade900,
                onTap: () => _showPostpartumWeightDialog(context, summary),
              ),
              _buildTappableStatItem(
                label: '💧 Lượng nước uống',
                value: '${summary.averageFluidIntakeMl} ml',
                bgColor: Colors.blue.shade50,
                textColor: Colors.blue.shade900,
                onTap: () => _showPostpartumFluidDialog(context, summary),
              ),
              _buildTappableStatItem(
                label: '😴 Ngủ trung bình',
                value: summary.averageSleepHours != null ? '${summary.averageSleepHours!.toStringAsFixed(1)} giờ' : 'Chưa có',
                bgColor: Colors.indigo.shade50,
                textColor: Colors.indigo.shade900,
                onTap: () => _showPostpartumSleepDialog(context, summary),
              ),
              _buildTappableStatItem(
                label: '📝 Tổng nhật ký',
                value: '${summary.totalLogs} lần ghi',
                bgColor: Colors.purple.shade50,
                textColor: Colors.purple.shade900,
                onTap: () => _showPostpartumLogsDialog(context, summary),
              ),
            ],
          ),

          // Warnings if any
          if (summary.warnings.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              'Cảnh báo sức khỏe phát hiện:',
              style: GoogleFonts.beVietnamPro(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Colors.red.shade900,
              ),
            ),
            const SizedBox(height: 8),
            ...summary.warnings.map((w) {
              Color cardBg = Colors.amber.shade50;
              Color borderCol = Colors.amber.shade200;
              Color textCol = Colors.amber.shade900;
              IconData icon = Icons.warning_amber_rounded;
              if (w.severity.toLowerCase() == 'high') {
                cardBg = Colors.red.shade50;
                borderCol = Colors.red.shade200;
                textCol = Colors.red.shade900;
                icon = Icons.gpp_bad_outlined;
              }
              return Container(
                margin: const EdgeInsets.symmetric(vertical: 4),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderCol),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(icon, color: textCol, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            w.title,
                            style: GoogleFonts.beVietnamPro(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              color: textCol,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            w.description,
                            style: GoogleFonts.beVietnamPro(
                              fontSize: 12,
                              color: textCol.withValues(alpha: 0.9),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Lời khuyên: ${w.advice}',
                            style: GoogleFonts.beVietnamPro(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: textCol,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color bgColor, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: GoogleFonts.beVietnamPro(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: textColor.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: GoogleFonts.beVietnamPro(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  void _showConnectionDetails(BuildContext context) {
    final familyDisplayName = _tokenStorage.familyDisplayName ?? 'Người thân';
    final relationship = _tokenStorage.familyRelationship ?? 'Gia đình';
    final motherFullName = _tokenStorage.motherFullName ?? 'Mẹ bầu';
    final permissions = _tokenStorage.isFamilySession
        ? _tokenStorage.familyPermissions
        : _tokenStorage.linkedFamilyPermissions;

    final hasMood = permissions.contains('viewMood');
    final hasAppointments = permissions.contains('viewAppointments');
    final hasBaby = permissions.contains('viewBabyTracking');
    final hasHealth = permissions.contains('viewPostpartumHealth');

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Row(
            children: [
              const Icon(Icons.info_outline_rounded, color: FamilyColors.primary),
              const SizedBox(width: 10),
              Text(
                'Chi tiết kết nối đồng hành',
                style: GoogleFonts.beVietnamPro(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: FamilyColors.primaryPastel,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Tài khoản mẹ bầu', style: GoogleFonts.beVietnamPro(fontSize: 11, color: Colors.grey.shade600)),
                    Text(motherFullName, style: GoogleFonts.beVietnamPro(fontSize: 14, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(
                      'Vai trò liên kết: ${relationship == 'SPOUSE' ? 'Vợ chồng' : relationship == 'GRANDPARENT' ? 'Ông bà' : 'Người thân khác'}',
                      style: GoogleFonts.beVietnamPro(fontSize: 12, color: FamilyColors.primary, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text('Quyền hạn truy cập đã được cấp:', style: GoogleFonts.beVietnamPro(fontSize: 13, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              _buildPermissionRow('Xem nhật ký sinh hoạt em bé', hasBaby),
              _buildPermissionRow('Xem chỉ số thai kỳ & lịch hẹn', hasAppointments),
              _buildPermissionRow('Xem tâm trạng của mẹ', hasMood),
              _buildPermissionRow('Xem sức khỏe sau sinh của mẹ', hasHealth),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Đóng', style: GoogleFonts.beVietnamPro(color: FamilyColors.primary, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  Widget _buildPermissionRow(String title, bool isGranted) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          Text(isGranted ? '✅' : '❌', style: const TextStyle(fontSize: 14)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: GoogleFonts.beVietnamPro(
                fontSize: 12,
                color: isGranted ? Colors.black87 : Colors.grey.shade500,
                fontWeight: isGranted ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBabyActivityList(FamilyDashboardLoaded state) {
    final List<CombinedActivity> activities = [];
    final targetDate = _selectedBabyDate;
    bool isSameDay(DateTime dt) {
      final localDt = dt.toLocal();
      return localDt.year == targetDate.year &&
          localDt.month == targetDate.month &&
          localDt.day == targetDate.day;
    }

    if (state.feedings == null && state.sleepLogs == null && state.solidFoods == null && state.weights == null) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: Text(
            'Chi tiết nhật ký hoạt động có sẵn trên tài khoản Mẹ.',
            style: GoogleFonts.beVietnamPro(fontSize: 12, color: Colors.grey.shade500),
          ),
        ),
      );
    }

    if (state.feedings != null) {
      for (final f in state.feedings!) {
        if (isSameDay(f.startTime)) {
          activities.add(CombinedActivity(
            id: f.id,
            title: '🍼 Cữ bú: ${f.feedingType}',
            subtitle: f.amountML != null ? '${f.amountML} ml' : 'Bú trực tiếp',
            timestamp: f.startTime,
            icon: Icons.baby_changing_station,
            color: Colors.blue,
            type: 'feed',
            originalData: f,
          ));
        }
      }
    }

    if (state.sleepLogs != null) {
      for (final s in state.sleepLogs!) {
        if (isSameDay(s.sleepStart)) {
          final duration = s.sleepEnd != null ? s.sleepEnd!.difference(s.sleepStart).inMinutes : null;
          activities.add(CombinedActivity(
            id: s.id,
            title: '😴 Giấc ngủ',
            subtitle: duration != null ? 'Thời lượng: $duration phút' : 'Đang ngủ...',
            timestamp: s.sleepStart,
            icon: Icons.bedtime_rounded,
            color: Colors.indigo,
            type: 'sleep',
            originalData: s,
          ));
        }
      }
    }

    if (state.solidFoods != null) {
      for (final sf in state.solidFoods!) {
        if (isSameDay(sf.mealTime)) {
          activities.add(CombinedActivity(
            id: sf.id,
            title: '🥣 Ăn dặm: ${sf.foodName ?? "Cháo"}',
            subtitle: '${sf.foodType} • ${sf.amountGram ?? 0}g',
            timestamp: sf.mealTime,
            icon: Icons.lunch_dining_rounded,
            color: Colors.orange,
            type: 'food',
            originalData: sf,
          ));
        }
      }
    }

    if (state.weights != null) {
      for (final w in state.weights!) {
        if (w.measuredAt != null && isSameDay(w.measuredAt!)) {
          activities.add(CombinedActivity(
            id: w.id,
            title: '⚖️ Cân nặng bé',
            subtitle: '${w.weightKg} kg',
            timestamp: w.measuredAt ?? DateTime.now(),
            icon: Icons.scale_rounded,
            color: Colors.teal,
            type: 'weight',
            originalData: w,
          ));
        }
      }
    }

    // Sort by timestamp desc
    activities.sort((a, b) => b.timestamp.compareTo(a.timestamp));

    if (activities.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: Text(
            'Chưa có hoạt động nào được ghi nhận gần đây.',
            style: GoogleFonts.beVietnamPro(fontSize: 12, color: Colors.grey.shade500),
          ),
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: activities.length > 10 ? 10 : activities.length,
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final act = activities[index];
        return InkWell(
          onTap: () => _showActivityDetailPopup(context, act),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: act.color.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: act.color.withValues(alpha: 0.15)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: act.color.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(act.icon, color: act.color, size: 18),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        act.title,
                        style: GoogleFonts.beVietnamPro(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black87),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        act.subtitle,
                        style: GoogleFonts.beVietnamPro(fontSize: 12, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ),
                Text(
                  DateFormat('HH:mm').format(act.timestamp.toLocal()),
                  style: GoogleFonts.beVietnamPro(fontSize: 11, color: Colors.grey.shade500, fontWeight: FontWeight.w500),
                ),
                const SizedBox(width: 4),
                Icon(Icons.chevron_right_rounded, color: Colors.grey.shade400, size: 18),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showActivityDetailPopup(BuildContext context, CombinedActivity act) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Row(
            children: [
              Icon(act.icon, color: act.color),
              const SizedBox(width: 10),
              Text(
                'Chi tiết hoạt động',
                style: GoogleFonts.beVietnamPro(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: _buildActivityDetailContent(act),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(
                'Đóng',
                style: GoogleFonts.beVietnamPro(color: FamilyColors.primary, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildActivityDetailContent(CombinedActivity act) {
    final timeFormat = DateFormat('HH:mm dd/MM/yyyy');
    
    if (act.type == 'feed') {
      final f = act.originalData as FeedingLogEntity;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildDetailItem('Loại cữ bú', f.feedingType),
          if (f.amountML != null) _buildDetailItem('Lượng sữa uống', '${f.amountML} ml'),
          _buildDetailItem('Bắt đầu lúc', timeFormat.format(f.startTime.toLocal())),
          if (f.endTime != null) _buildDetailItem('Kết thúc lúc', timeFormat.format(f.endTime!.toLocal())),
          if (f.note != null && f.note!.isNotEmpty) _buildDetailItem('Ghi chú', f.note!),
        ],
      );
    }
    
    if (act.type == 'sleep') {
      final s = act.originalData as SleepLogEntity;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildDetailItem('Bắt đầu ngủ', timeFormat.format(s.sleepStart.toLocal())),
          if (s.sleepEnd != null) ...[
            _buildDetailItem('Thức dậy lúc', timeFormat.format(s.sleepEnd!.toLocal())),
            _buildDetailItem('Thời lượng ngủ', '${s.sleepEnd!.difference(s.sleepStart).inMinutes} phút'),
          ] else ...[
            _buildDetailItem('Trạng thái', 'Đang ngủ... 😴'),
          ],
          if (s.quality != null && s.quality!.isNotEmpty) _buildDetailItem('Chất lượng giấc ngủ', s.quality!),
          if (s.note != null && s.note!.isNotEmpty) _buildDetailItem('Ghi chú', s.note!),
        ],
      );
    }
    
    if (act.type == 'food') {
      final sf = act.originalData as SolidFoodLogEntity;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildDetailItem('Món ăn dặm', sf.foodName ?? 'Cháo'),
          _buildDetailItem('Dạng thức ăn', sf.foodType ?? 'Chưa xác định'),
          if (sf.amountGram != null) _buildDetailItem('Lượng ăn', '${sf.amountGram} gram'),
          _buildDetailItem('Bắt đầu lúc', timeFormat.format(sf.mealTime.toLocal())),
          if (sf.reaction != null && sf.reaction!.isNotEmpty) _buildDetailItem('Phản ứng của bé', sf.reaction!),
          if (sf.note != null && sf.note!.isNotEmpty) _buildDetailItem('Ghi chú', sf.note!),
        ],
      );
    }

    if (act.type == 'weight') {
      final w = act.originalData as WeightLogEntity;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildDetailItem('Cân nặng bé', '${w.weightKg ?? 0.0} kg'),
          _buildDetailItem('Thời điểm đo', w.measuredAt != null ? timeFormat.format(w.measuredAt!.toLocal()) : 'Chưa xác định'),
        ],
      );
    }

    return const SizedBox();
  }

  Widget _buildDetailItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.beVietnamPro(fontSize: 11, color: Colors.grey.shade500, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: GoogleFonts.beVietnamPro(fontSize: 13, color: Colors.black87, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildBabyDatePicker() {
    final dateStr = DateFormat('dd/MM/yyyy').format(_selectedBabyDate);
    final weekdayMap = {
      1: 'Thứ Hai',
      2: 'Thứ Ba',
      3: 'Thứ Tư',
      4: 'Thứ Năm',
      5: 'Thứ Sáu',
      6: 'Thứ Bảy',
      7: 'Chủ Nhật',
    };
    final dayLabel = weekdayMap[_selectedBabyDate.weekday] ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: FamilyColors.primaryPastel.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: FamilyColors.primaryPastel),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left_rounded, color: FamilyColors.primary),
            onPressed: () {
              setState(() {
                _selectedBabyDate = _selectedBabyDate.subtract(const Duration(days: 1));
              });
            },
          ),
          Column(
            children: [
              Text(
                dayLabel,
                style: GoogleFonts.beVietnamPro(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: FamilyColors.primary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                dateStr,
                style: GoogleFonts.beVietnamPro(
                  fontSize: 11,
                  color: FamilyColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right_rounded, color: FamilyColors.primary),
            onPressed: () {
              setState(() {
                _selectedBabyDate = _selectedBabyDate.add(const Duration(days: 1));
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTappableStatItem({
    required String label,
    required String value,
    required Color bgColor,
    required Color textColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  label,
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: textColor.withValues(alpha: 0.8),
                  ),
                ),
                Icon(Icons.info_outline_rounded, size: 12, color: textColor.withValues(alpha: 0.6)),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: GoogleFonts.beVietnamPro(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _isSameDay(DateTime dt, DateTime target) {
    final localDt = dt.toLocal();
    final localTarget = target.toLocal();
    return localDt.year == localTarget.year &&
        localDt.month == localTarget.month &&
        localDt.day == localTarget.day;
  }

  void _showMilkDetailsDialog(BuildContext context, List<FeedingLogEntity>? feedingLogs) {
    final list = (feedingLogs ?? []).where((f) => _isSameDay(f.startTime, _selectedBabyDate)).toList();
    
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Row(
            children: [
              const Icon(Icons.baby_changing_station, color: Colors.blue),
              const SizedBox(width: 10),
              Text(
                'Chi tiết cữ bú',
                style: GoogleFonts.beVietnamPro(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: list.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24.0),
                    child: Text(
                      'Không có cữ sữa nào được ghi nhận trong ngày này.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.beVietnamPro(color: Colors.grey.shade600),
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const Divider(),
                    itemBuilder: (context, idx) {
                      final f = list[idx];
                      final timeStr = DateFormat('HH:mm').format(f.startTime.toLocal());
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'Cữ bú lúc $timeStr (${f.feedingType})',
                          style: GoogleFonts.beVietnamPro(fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (f.amountML != null)
                              Text('Lượng sữa: ${f.amountML} ml', style: GoogleFonts.beVietnamPro(fontSize: 12))
                            else
                              Text('Bú trực tiếp', style: GoogleFonts.beVietnamPro(fontSize: 12)),
                            if (f.note != null && f.note!.isNotEmpty)
                              Text('Ghi chú: ${f.note}', style: GoogleFonts.beVietnamPro(fontSize: 12, fontStyle: FontStyle.italic)),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Đóng', style: GoogleFonts.beVietnamPro(color: FamilyColors.primary, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  void _showSolidFoodDetailsDialog(BuildContext context, List<SolidFoodLogEntity>? solidFoodLogs) {
    final list = (solidFoodLogs ?? []).where((sf) => _isSameDay(sf.mealTime, _selectedBabyDate)).toList();
    
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Row(
            children: [
              const Icon(Icons.lunch_dining_rounded, color: Colors.orange),
              const SizedBox(width: 10),
              Text(
                'Chi tiết ăn dặm',
                style: GoogleFonts.beVietnamPro(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: list.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24.0),
                    child: Text(
                      'Không có cữ ăn dặm nào được ghi nhận trong ngày này.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.beVietnamPro(color: Colors.grey.shade600),
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const Divider(),
                    itemBuilder: (context, idx) {
                      final sf = list[idx];
                      final timeStr = DateFormat('HH:mm').format(sf.mealTime.toLocal());
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'Ăn lúc $timeStr (${sf.foodName ?? "Cháo"})',
                          style: GoogleFonts.beVietnamPro(fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Dạng thức ăn: ${sf.foodType ?? "Chưa xác định"}', style: GoogleFonts.beVietnamPro(fontSize: 12)),
                            if (sf.amountGram != null)
                              Text('Lượng ăn: ${sf.amountGram} g', style: GoogleFonts.beVietnamPro(fontSize: 12)),
                            if (sf.reaction != null && sf.reaction!.isNotEmpty)
                              Text('Phản ứng: ${sf.reaction}', style: GoogleFonts.beVietnamPro(fontSize: 12)),
                            if (sf.note != null && sf.note!.isNotEmpty)
                              Text('Ghi chú: ${sf.note}', style: GoogleFonts.beVietnamPro(fontSize: 12, fontStyle: FontStyle.italic)),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Đóng', style: GoogleFonts.beVietnamPro(color: FamilyColors.primary, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  void _showSleepDetailsDialog(BuildContext context, List<SleepLogEntity>? sleepLogs) {
    final list = (sleepLogs ?? []).where((s) => _isSameDay(s.sleepStart, _selectedBabyDate)).toList();
    
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Row(
            children: [
              const Icon(Icons.bedtime_rounded, color: Colors.indigo),
              const SizedBox(width: 10),
              Text(
                'Chi tiết giấc ngủ',
                style: GoogleFonts.beVietnamPro(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: list.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24.0),
                    child: Text(
                      'Không có giấc ngủ nào được ghi nhận trong ngày này.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.beVietnamPro(color: Colors.grey.shade600),
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const Divider(),
                    itemBuilder: (context, idx) {
                      final s = list[idx];
                      final startStr = DateFormat('HH:mm').format(s.sleepStart.toLocal());
                      final endStr = s.sleepEnd != null ? DateFormat('HH:mm').format(s.sleepEnd!.toLocal()) : 'Đang ngủ';
                      final duration = s.sleepEnd != null ? '${s.sleepEnd!.difference(s.sleepStart).inMinutes} phút' : '---';
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'Ngủ: $startStr - $endStr ($duration)',
                          style: GoogleFonts.beVietnamPro(fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (s.quality != null && s.quality!.isNotEmpty)
                              Text('Chất lượng: ${s.quality}', style: GoogleFonts.beVietnamPro(fontSize: 12)),
                            if (s.note != null && s.note!.isNotEmpty)
                              Text('Ghi chú: ${s.note}', style: GoogleFonts.beVietnamPro(fontSize: 12, fontStyle: FontStyle.italic)),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Đóng', style: GoogleFonts.beVietnamPro(color: FamilyColors.primary, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  void _showActivityDurationDialog(BuildContext context, FamilyBabySummaryModel summary) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Row(
            children: [
              const Icon(Icons.directions_run_rounded, color: Colors.teal),
              const SizedBox(width: 10),
              Text(
                'Chi tiết vận động',
                style: GoogleFonts.beVietnamPro(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Tổng thời gian vận động của bé trong ngày:',
                style: GoogleFonts.beVietnamPro(fontSize: 13, color: Colors.grey.shade700),
              ),
              const SizedBox(height: 8),
              Text(
                '${summary.totalActivityMinutes} phút',
                style: GoogleFonts.beVietnamPro(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.teal.shade800),
              ),
              const SizedBox(height: 12),
              Text(
                'Vận động nhẹ nhàng và tắm nắng giúp bé ngủ ngon hơn và phát triển hệ xương cứng cáp.',
                style: GoogleFonts.beVietnamPro(fontSize: 12, color: Colors.grey.shade600, fontStyle: FontStyle.italic),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Đóng', style: GoogleFonts.beVietnamPro(color: FamilyColors.primary, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  void _showWeightDetailsDialog(BuildContext context, List<WeightLogEntity>? weightLogs) {
    final list = (weightLogs ?? []).where((w) => w.measuredAt != null && _isSameDay(w.measuredAt!, _selectedBabyDate)).toList();
    
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Row(
            children: [
              const Icon(Icons.scale_rounded, color: Colors.teal),
              const SizedBox(width: 10),
              Text(
                'Cân nặng bé',
                style: GoogleFonts.beVietnamPro(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: list.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24.0),
                    child: Text(
                      'Không có cữ đo cân nặng nào được ghi nhận trong ngày này.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.beVietnamPro(color: Colors.grey.shade600),
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const Divider(),
                    itemBuilder: (context, idx) {
                      final w = list[idx];
                      final timeStr = DateFormat('HH:mm').format(w.measuredAt!.toLocal());
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'Đo lúc $timeStr',
                          style: GoogleFonts.beVietnamPro(fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                        subtitle: Text('Cân nặng: ${w.weightKg ?? 0.0} kg', style: GoogleFonts.beVietnamPro(fontSize: 12)),
                      );
                    },
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Đóng', style: GoogleFonts.beVietnamPro(color: FamilyColors.primary, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  void _showPostpartumWeightDialog(BuildContext context, MomHealthSummaryModel summary) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Row(
            children: [
              const Icon(Icons.scale_rounded, color: Colors.teal),
              const SizedBox(width: 10),
              Text(
                'Cân nặng sau sinh',
                style: GoogleFonts.beVietnamPro(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Cân nặng hiện tại của Mẹ:',
                style: GoogleFonts.beVietnamPro(fontSize: 13, color: Colors.grey.shade700),
              ),
              const SizedBox(height: 4),
              Text(
                summary.currentWeight != null ? '${summary.currentWeight} kg' : 'Chưa ghi nhận',
                style: GoogleFonts.beVietnamPro(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.teal.shade800),
              ),
              const SizedBox(height: 12),
              Text(
                'Lời khuyên: Phục hồi cân nặng sau sinh là một hành trình từ từ. Mẹ nên duy trì chế độ ăn đầy đủ dinh dưỡng cho bé bú và kết hợp tập luyện nhẹ nhàng khi cơ thể đã hồi phục hoàn toàn.',
                style: GoogleFonts.beVietnamPro(fontSize: 12, color: Colors.grey.shade600, height: 1.4),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Đóng', style: GoogleFonts.beVietnamPro(color: FamilyColors.primary, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  void _showPostpartumFluidDialog(BuildContext context, MomHealthSummaryModel summary) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Row(
            children: [
              const Icon(Icons.local_drink_rounded, color: Colors.blue),
              const SizedBox(width: 10),
              Text(
                'Lượng nước uống',
                style: GoogleFonts.beVietnamPro(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Lượng nước uống trung bình:',
                style: GoogleFonts.beVietnamPro(fontSize: 13, color: Colors.grey.shade700),
              ),
              const SizedBox(height: 4),
              Text(
                '${summary.averageFluidIntakeMl} ml/ngày',
                style: GoogleFonts.beVietnamPro(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.blue.shade800),
              ),
              const SizedBox(height: 12),
              Text(
                'Lời khuyên: Mẹ sau sinh và nuôi con bằng sữa mẹ cần uống khoảng 2.5 - 3 lít nước mỗi ngày để đảm bảo sản xuất đủ sữa và duy trì năng lượng cơ thể.',
                style: GoogleFonts.beVietnamPro(fontSize: 12, color: Colors.grey.shade600, height: 1.4),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Đóng', style: GoogleFonts.beVietnamPro(color: FamilyColors.primary, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  void _showPostpartumSleepDialog(BuildContext context, MomHealthSummaryModel summary) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Row(
            children: [
              const Icon(Icons.bedtime_rounded, color: Colors.indigo),
              const SizedBox(width: 10),
              Text(
                'Thời gian ngủ của Mẹ',
                style: GoogleFonts.beVietnamPro(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Thời gian ngủ trung bình:',
                style: GoogleFonts.beVietnamPro(fontSize: 13, color: Colors.grey.shade700),
              ),
              const SizedBox(height: 4),
              Text(
                summary.averageSleepHours != null ? '${summary.averageSleepHours!.toStringAsFixed(1)} giờ/ngày' : 'Chưa ghi nhận',
                style: GoogleFonts.beVietnamPro(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.indigo.shade800),
              ),
              const SizedBox(height: 12),
              Text(
                'Lời khuyên: Giấc ngủ của mẹ sau sinh thường bị ngắt quãng do chăm bé. Hãy tranh thủ chợp mắt khi bé ngủ để đảm bảo sức khỏe và tinh thần tốt nhất.',
                style: GoogleFonts.beVietnamPro(fontSize: 12, color: Colors.grey.shade600, height: 1.4),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Đóng', style: GoogleFonts.beVietnamPro(color: FamilyColors.primary, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  void _showPostpartumLogsDialog(BuildContext context, MomHealthSummaryModel summary) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Row(
            children: [
              const Icon(Icons.note_alt_rounded, color: Colors.purple),
              const SizedBox(width: 10),
              Text(
                'Nhật ký sức khỏe',
                style: GoogleFonts.beVietnamPro(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Tổng số lần ghi nhận:',
                style: GoogleFonts.beVietnamPro(fontSize: 13, color: Colors.grey.shade700),
              ),
              const SizedBox(height: 4),
              Text(
                '${summary.totalLogs} lần',
                style: GoogleFonts.beVietnamPro(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.purple.shade800),
              ),
              const SizedBox(height: 12),
              Text(
                'Người thân hãy luôn đồng hành, trò chuyện và nhắc nhở mẹ ghi chép nhật ký sức khỏe đều đặn nhé!',
                style: GoogleFonts.beVietnamPro(fontSize: 12, color: Colors.grey.shade600, height: 1.4),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Đóng', style: GoogleFonts.beVietnamPro(color: FamilyColors.primary, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }
}

class CombinedActivity {
  final String id;
  final String title;
  final String subtitle;
  final DateTime timestamp;
  final IconData icon;
  final Color color;
  final String type;
  final dynamic originalData;

  CombinedActivity({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.timestamp,
    required this.icon,
    required this.color,
    required this.type,
    required this.originalData,
  });
}

class _TabItem {
  final int index;
  final String label;
  final IconData icon;
  final String permission;

  _TabItem({
    required this.index,
    required this.label,
    required this.icon,
    required this.permission,
  });
}
