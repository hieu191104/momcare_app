import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/storage/token_storage.dart';
import '../../../../core/services/analytics_service.dart';
import '../../../../data/repositories/tracking_repository_impl.dart';
import '../../../../data/repositories/subscription_repository_impl.dart';
import '../../../../domain/entities/tracking_entities.dart';
import '../../profile/subscription_packages_screen.dart';

/// Màn hình lịch sử tracking — 2 tab:
/// 1. Tổng hợp theo ngày (daily summary + AI)
/// 2. Danh sách cữ bú có phân trang (infinite scroll)
class DailySummaryScreen extends StatefulWidget {
  const DailySummaryScreen({super.key});

  @override
  State<DailySummaryScreen> createState() => _DailySummaryScreenState();
}

class _DailySummaryScreenState extends State<DailySummaryScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    // Ghi nhận analytics khi người dùng mở màn hình tổng kết ngày / nhật ký bé
    sl<AnalyticsService>().trackEvent('view_daily_summary');
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final babyName = sl<TokenStorage>().babyName ?? 'Bé yêu';
    return Scaffold(
      backgroundColor: AppColors.background,
      body: NestedScrollView(
        headerSliverBuilder: (ctx, _) => [
          SliverAppBar(
            expandedHeight: 140,
            pinned: true,
            backgroundColor: AppColors.primary,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_rounded,
                  color: Colors.white, size: 20),
              onPressed: () => Navigator.of(context).pop(),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                    gradient: AppColors.primaryGradient),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(height: 44),
                    const Text('📊', style: TextStyle(fontSize: 30)),
                    const SizedBox(height: 4),
                    Text(
                      'Nhật ký của $babyName',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ),
            bottom: TabBar(
              controller: _tabController,
              indicatorColor: Colors.white,
              indicatorWeight: 3,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white60,
              labelStyle: const TextStyle(
                  fontWeight: FontWeight.w700, fontSize: 13),
              tabs: const [
                Tab(text: '📆 Tổng hợp ngày'),
                Tab(text: '📋 Danh sách tổng hợp'),
              ],
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabController,
          children: const [
            _DailySummaryTab(),
            _DailySummaryListTab(),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// TAB 1 — Tổng hợp theo ngày
// ═══════════════════════════════════════════════════════════════
class _DailySummaryTab extends StatefulWidget {
  const _DailySummaryTab();

  @override
  State<_DailySummaryTab> createState() => _DailySummaryTabState();
}

class _DailySummaryTabState extends State<_DailySummaryTab>
    with AutomaticKeepAliveClientMixin {
  DateTime _selectedDate = DateTime.now();
  bool _loading = false;
  Map<String, dynamic>? _summary;
  String? _error;
  String _subType = 'FREE';
  bool _evaluating = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _loadSummary();
  }

  Future<void> _loadSummary() async {
    final babyId = sl<TokenStorage>().babyId ?? '';
    if (babyId.isEmpty) {
      setState(() => _error = 'Chưa có thông tin bé');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repo = sl<TrackingRepositoryImpl>();
      final data = await repo.getDailySummary(babyId, _selectedDate);
      
      // Fetch subscription status
      try {
        final subRepo = sl<SubscriptionRepositoryImpl>();
        final subData = await subRepo.getSubscriptionStatus();
        _subType = (subData['subscriptionType'] ?? 'FREE').toString().toUpperCase();
      } catch (_) {
        _subType = 'FREE';
      }

      setState(() {
        _summary = data;
      });
    } catch (e) {
      setState(() => _error = e.toString().replaceAll('Exception: ', ''));
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _evaluateNow() async {
    final babyId = sl<TokenStorage>().babyId ?? '';
    if (babyId.isEmpty) return;
    
    setState(() {
      _evaluating = true;
    });
    
    try {
      final repo = sl<TrackingRepositoryImpl>();
      final newSummary = await repo.evaluateDailySummaryNow(babyId, _selectedDate);
      setState(() {
        _summary = newSummary;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cập nhật phân tích AI thành công! ✨'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _evaluating = false;
        });
      }
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2024),
      lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: ColorScheme.light(
            primary: AppColors.primary,
            onPrimary: Colors.white,
            surface: Colors.white,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
      _loadSummary();
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // ─── Date picker bar ─────────────────────────────
          _DatePickerBar(
            date: _selectedDate,
            onPick: _pickDate,
            onPrev: () {
              setState(() => _selectedDate =
                  _selectedDate.subtract(const Duration(days: 1)));
              _loadSummary();
            },
            onNext: _selectedDate.isBefore(
                    DateTime.now().subtract(const Duration(days: 1)))
                ? () {
                    setState(() => _selectedDate =
                        _selectedDate.add(const Duration(days: 1)));
                    _loadSummary();
                  }
                : null,
          ),
          const SizedBox(height: 16),

          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child:
                  CircularProgressIndicator(color: AppColors.primary),
            )
          else if (_error != null)
            _ErrorCard(message: _error!)
          else
            _SummaryContent(
              summary: _summary ?? {
                'totalMilkMl': 0,
                'totalSleepMinutes': 0,
                'totalSolidFoodGram': 0,
              },
              subType: _subType,
              isEvaluating: _evaluating,
              onEvaluate: _evaluateNow,
            ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// TAB 2 — Danh sách cữ bú (infinite scroll / pagination)
// ═══════════════════════════════════════════════════════════════
class _DailySummaryListTab extends StatefulWidget {
  const _DailySummaryListTab();

  @override
  State<_DailySummaryListTab> createState() => _DailySummaryListTabState();
}

class _DailySummaryListTabState extends State<_DailySummaryListTab>
    with AutomaticKeepAliveClientMixin {
  final _scrollController = ScrollController();
  final List<Map<String, dynamic>> _items = [];
  int _page = 1;
  bool _loading = false;
  bool _hasMore = true;
  String? _error;

  static const int _pageSize = 10;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _loadMore();
    _scrollController.addListener(() {
      final pos = _scrollController.position;
      if (pos.pixels >= pos.maxScrollExtent - 200 &&
          !_loading &&
          _hasMore) {
        _loadMore();
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadMore() async {
    final babyId = sl<TokenStorage>().babyId ?? '';
    if (babyId.isEmpty) {
      setState(() => _error = 'Chưa có thông tin bé');
      return;
    }
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repo = sl<TrackingRepositoryImpl>();
      final result = await repo.getDailySummaryList(
        babyId,
        page: _page,
        pageSize: _pageSize,
      );
      final newItems = (result['items'] as List).cast<Map<String, dynamic>>();
      final totalPages = result['totalPages'] as int;
      setState(() {
        _items.addAll(newItems);
        _hasMore = _page < totalPages;
        _page++;
      });
    } catch (e) {
      setState(() => _error = e.toString().replaceAll('Exception: ', ''));
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _refresh() async {
    setState(() {
      _items.clear();
      _page = 1;
      _hasMore = true;
      _error = null;
    });
    await _loadMore();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_error != null && _items.isEmpty) {
      return Center(child: _ErrorCard(message: _error!));
    }
    if (!_loading && _items.isEmpty) {
      return const Center(child: _EmptyListCard());
    }
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _refresh,
      child: ListView.builder(
        controller: _scrollController,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        itemCount: _items.length + (_hasMore ? 1 : 0),
        itemBuilder: (ctx, i) {
          if (i == _items.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: CircularProgressIndicator(
                    color: AppColors.primary, strokeWidth: 2.5),
              ),
            );
          }
          final summary = _items[i];
          return _DailySummaryHistoryTile(summary: summary);
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Daily Summary History Tile (Expandable)
// ─────────────────────────────────────────────────────────────
class _DailySummaryHistoryTile extends StatefulWidget {
  final Map<String, dynamic> summary;
  const _DailySummaryHistoryTile({required this.summary});

  @override
  State<_DailySummaryHistoryTile> createState() => _DailySummaryHistoryTileState();
}

class _DailySummaryHistoryTileState extends State<_DailySummaryHistoryTile> {
  bool _expanded = false;

  String _formatDate(String dateStr) {
    final parsed = DateTime.tryParse(dateStr);
    if (parsed == null) return dateStr;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final itemDate = DateTime(parsed.year, parsed.month, parsed.day);
    final diff = today.difference(itemDate).inDays;
    
    final formattedDate = '${parsed.day.toString().padLeft(2, '0')}/${parsed.month.toString().padLeft(2, '0')}/${parsed.year}';
    
    if (diff == 0) return 'Hôm nay ($formattedDate)';
    if (diff == 1) return 'Hôm qua ($formattedDate)';
    
    String weekday = '';
    switch (parsed.weekday) {
      case 1: weekday = 'Thứ hai'; break;
      case 2: weekday = 'Thứ ba'; break;
      case 3: weekday = 'Thứ tư'; break;
      case 4: weekday = 'Thứ năm'; break;
      case 5: weekday = 'Thứ sáu'; break;
      case 6: weekday = 'Thứ bảy'; break;
      case 7: weekday = 'Chủ nhật'; break;
    }
    return '$weekday, $formattedDate';
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.summary;
    final dateStr = (s['summaryDate'] ?? s['SummaryDate'] ?? '').toString();
    final milk = int.tryParse((s['totalMilkMl'] ?? s['TotalMilkMl'] ?? 0).toString()) ?? 0;
    final sleep = int.tryParse((s['totalSleepMinutes'] ?? s['TotalSleepMinutes'] ?? 0).toString()) ?? 0;
    final food = int.tryParse((s['totalSolidFoodGram'] ?? s['TotalSolidFoodGram'] ?? 0).toString()) ?? 0;
    
    final aiSummary = (s['aiSummary'] ?? s['AiSummary'])?.toString();
    final aiLevel = (s['aiLevel'] ?? s['AiLevel'])?.toString();
    final hasAi = aiSummary != null && aiSummary.isNotEmpty;

    Color levelColor = AppColors.primary;
    String levelLabel = 'Phân tích AI';
    String levelEmoji = '🤖';
    
    if (aiLevel != null) {
      switch (aiLevel.toLowerCase()) {
        case 'good':
        case 'excellent':
          levelColor = const Color(0xFF2E7D32);
          levelLabel = 'Tốt';
          levelEmoji = '✅';
          break;
        case 'warning':
        case 'low':
          levelColor = const Color(0xFFF57F17);
          levelLabel = 'Cần chú ý';
          levelEmoji = '⚠️';
          break;
        case 'critical':
          levelColor = const Color(0xFFC62828);
          levelLabel = 'Nghiêm trọng';
          levelEmoji = '🚨';
          break;
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          key: PageStorageKey(dateStr),
          onExpansionChanged: (val) {
            setState(() {
              _expanded = val;
            });
          },
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          title: Text(
            _formatDate(dateStr),
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: Wrap(
              spacing: 6,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _miniStat('🍼', '${milk}ml', const Color(0xFF1565C0)),
                _miniStat('😴', '${sleep ~/ 60}h ${sleep % 60}m', const Color(0xFF6A1B9A)),
                _miniStat('🥣', '${food}g', const Color(0xFF33691E)),
                // Nút xem chi tiết tracking
                InkWell(
                  onTap: () => _showDayDetail(context, dateStr),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.2),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.analytics_outlined, size: 13, color: Colors.white),
                        SizedBox(width: 4),
                        Text(
                          'Xem chi tiết',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (hasAi)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    decoration: BoxDecoration(
                      color: levelColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: levelColor.withValues(alpha: 0.15)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(levelEmoji, style: const TextStyle(fontSize: 10)),
                        const SizedBox(width: 3),
                        Text(
                          levelLabel,
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: levelColor,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          trailing: Icon(
            _expanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
            color: AppColors.textSecondary,
          ),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Divider(height: 1, color: AppColors.border),
                  const SizedBox(height: 12),
                  if (hasAi) ...[
                    Row(
                      children: [
                        const Text('🤖', style: TextStyle(fontSize: 20)),
                        const SizedBox(width: 6),
                        const Text(
                          'Phân tích chi tiết',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: levelColor.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: levelColor.withValues(alpha: 0.15)),
                      ),
                      child: Text(
                        aiSummary,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textPrimary,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ] else ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Column(
                        children: [
                          Text('🤖', style: TextStyle(fontSize: 28)),
                          SizedBox(height: 6),
                          Text(
                            'Chưa có phân tích AI cho ngày này',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Hãy ghi lại nhiều hoạt động hơn để AI có thể phân tích.',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDayDetail(BuildContext context, String dateStr) {
    final parsed = DateTime.tryParse(dateStr);
    if (parsed == null) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _DayDetailBottomSheet(date: parsed),
    );
  }

  Widget _miniStat(String emoji, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 11)),
          const SizedBox(width: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Date Picker Bar
// ─────────────────────────────────────────────────────────────
class _DatePickerBar extends StatelessWidget {
  final DateTime date;
  final VoidCallback onPick;
  final VoidCallback onPrev;
  final VoidCallback? onNext;

  const _DatePickerBar({
    required this.date,
    required this.onPick,
    required this.onPrev,
    this.onNext,
  });

  String get _label {
    final now = DateTime.now();
    final diff = DateTime(now.year, now.month, now.day)
        .difference(DateTime(date.year, date.month, date.day))
        .inDays;
    if (diff == 0) return 'Hôm nay';
    if (diff == 1) return 'Hôm qua';
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left_rounded,
                color: AppColors.primary),
            onPressed: onPrev,
          ),
          Expanded(
            child: GestureDetector(
              onTap: onPick,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.calendar_today_rounded,
                      size: 16, color: AppColors.primary),
                  const SizedBox(width: 6),
                  Text(
                    _label,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            icon: Icon(Icons.chevron_right_rounded,
                color: onNext != null
                    ? AppColors.primary
                    : AppColors.textHint),
            onPressed: onNext,
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Summary Content (Tab 1)
// ─────────────────────────────────────────────────────────────
class _SummaryContent extends StatelessWidget {
  final Map<String, dynamic> summary;
  final String subType;
  final bool isEvaluating;
  final VoidCallback onEvaluate;

  const _SummaryContent({
    required this.summary,
    required this.subType,
    required this.isEvaluating,
    required this.onEvaluate,
  });

  int get _milk =>
      int.tryParse((summary['totalMilkMl'] ?? summary['TotalMilkMl'] ?? 0).toString()) ?? 0;
  int get _sleep =>
      int.tryParse((summary['totalSleepMinutes'] ?? summary['TotalSleepMinutes'] ?? 0).toString()) ?? 0;
  int get _food =>
      int.tryParse((summary['totalSolidFoodGram'] ?? summary['TotalSolidFoodGram'] ?? 0).toString()) ?? 0;
  String? get _aiSummary =>
      (summary['aiSummary'] ?? summary['AiSummary'])?.toString();
  String? get _aiLevel =>
      (summary['aiLevel'] ?? summary['AiLevel'])?.toString();

  @override
  Widget build(BuildContext context) {
    final hasAi = _aiSummary != null && _aiSummary!.isNotEmpty;
    final isPremium = subType == 'PREMIUM' || subType == 'PLUS';

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _StatCard(
                emoji: '🍼',
                label: 'Sữa',
                value: '${_milk}ml',
                color: const Color(0xFFE3F2FD),
                textColor: const Color(0xFF1565C0),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                emoji: '😴',
                label: 'Ngủ',
                value: '${_sleep ~/ 60}h ${_sleep % 60}m',
                color: const Color(0xFFF3E5F5),
                textColor: const Color(0xFF6A1B9A),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                emoji: '🥣',
                label: 'Ăn dặm',
                value: '${_food}g',
                color: const Color(0xFFF1F8E9),
                textColor: const Color(0xFF33691E),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (hasAi) ...[
          _AiSummaryCard(summary: _aiSummary!, level: _aiLevel),
          if (isPremium) ...[
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: isEvaluating ? null : onEvaluate,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                minimumSize: const Size(double.infinity, 48),
              ),
              icon: isEvaluating
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.5, color: Colors.white),
                    )
                  : const Icon(Icons.refresh_rounded, size: 20),
              label: Text(
                isEvaluating ? 'Đang phân tích...' : 'Cập nhật phân tích bằng AI (Gemini)',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ] else ...[
          _NoAiCard(
            subType: subType,
            isEvaluating: isEvaluating,
            onEvaluate: onEvaluate,
          ),
        ],
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String emoji;
  final String label;
  final String value;
  final Color color;
  final Color textColor;

  const _StatCard({
    required this.emoji,
    required this.label,
    required this.value,
    required this.color,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: color, borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 28)),
          const SizedBox(height: 6),
          Text(value,
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: textColor)),
          Text(label,
              style: TextStyle(
                  fontSize: 11,
                  color: textColor.withValues(alpha: 0.7))),
        ],
      ),
    );
  }
}

class _AiSummaryCard extends StatelessWidget {
  final String summary;
  final String? level;
  const _AiSummaryCard({required this.summary, this.level});

  Color get _levelColor {
    switch (level?.toLowerCase()) {
      case 'good':
      case 'excellent':
        return const Color(0xFF2E7D32);
      case 'warning':
      case 'low':
        return const Color(0xFFF57F17);
      case 'critical':
        return const Color(0xFFC62828);
      default:
        return AppColors.primary;
    }
  }

  String get _levelEmoji {
    switch (level?.toLowerCase()) {
      case 'good':
      case 'excellent':
        return '✅';
      case 'warning':
      case 'low':
        return '⚠️';
      case 'critical':
        return '🚨';
      default:
        return '🤖';
    }
  }

  String get _levelLabel {
    switch (level?.toLowerCase()) {
      case 'good':
        return 'Tốt';
      case 'excellent':
        return 'Xuất sắc';
      case 'warning':
        return 'Cần chú ý';
      case 'low':
        return 'Thấp';
      case 'critical':
        return 'Nghiêm trọng';
      default:
        return level ?? 'Phân tích AI';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: _levelColor.withValues(alpha: 0.3), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: _levelColor.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: _levelColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(children: [
                  Text(_levelEmoji,
                      style: const TextStyle(fontSize: 14)),
                  const SizedBox(width: 4),
                  Text(_levelLabel,
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _levelColor)),
                ]),
              ),
              const Spacer(),
              const Text('🤖', style: TextStyle(fontSize: 22)),
              const SizedBox(width: 6),
              const Text('Phân tích',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary)),
            ],
          ),
          const SizedBox(height: 14),
          Divider(
              color: _levelColor.withValues(alpha: 0.15), height: 1),
          const SizedBox(height: 14),
          Text(summary,
              style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textPrimary,
                  height: 1.6)),
        ],
      ),
    );
  }
}

class _NoAiCard extends StatelessWidget {
  final String subType;
  final bool isEvaluating;
  final VoidCallback onEvaluate;

  const _NoAiCard({
    required this.subType,
    required this.isEvaluating,
    required this.onEvaluate,
  });

  @override
  Widget build(BuildContext context) {
    final isPremium = subType == 'PREMIUM' || subType == 'PLUS';

    if (isPremium) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: AppColors.primary.withValues(alpha: 0.2),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            const Text('🤖', style: TextStyle(fontSize: 36)),
            const SizedBox(height: 8),
            const Text(
              'Đánh giá sức khỏe hôm nay',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 15,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Gemini AI sẽ đọc nhật ký bú sữa, giấc ngủ và thức ăn hôm nay của bé để đưa ra lời khuyên dinh dưỡng & vận động.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: isEvaluating ? null : onEvaluate,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                minimumSize: const Size(double.infinity, 48),
              ),
              icon: isEvaluating
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.auto_awesome_rounded, size: 18),
              label: Text(
                isEvaluating ? 'Đang phân tích...' : 'Phân tích ngay bằng AI (Gemini)',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      );
    }

    // Gói FREE
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          const Text('🔒', style: TextStyle(fontSize: 32)),
          const SizedBox(height: 8),
          const Text(
            'Phân tích AI Gemini tức thời',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Tính năng đánh giá sức khoẻ tức thời yêu cầu gói Premium hoặc Plus. Gói miễn phí (FREE) sẽ tự động phân tích cuối ngày vào lúc 23:59.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SubscriptionPackagesScreen()),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              minimumSize: const Size(double.infinity, 48),
            ),
            child: const Text(
              'Nâng cấp gói dịch vụ',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}


// ─────────────────────────────────────────────────────────────
// Day Detail Bottom Sheet — Xem chi tiết tracking theo ngày
// ─────────────────────────────────────────────────────────────
class _DayDetailBottomSheet extends StatefulWidget {
  final DateTime date;
  const _DayDetailBottomSheet({required this.date});

  @override
  State<_DayDetailBottomSheet> createState() => _DayDetailBottomSheetState();
}

class _DayDetailBottomSheetState extends State<_DayDetailBottomSheet>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  bool _loading = true;
  String? _error;
  List<FeedingLogEntity> _feedings = [];
  List<SleepLogEntity> _sleepLogs = [];
  List<SolidFoodLogEntity> _solidFoods = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  Future<void> _loadData() async {
    final babyId = sl<TokenStorage>().babyId ?? '';
    if (babyId.isEmpty) {
      setState(() {
        _error = 'Chưa có thông tin bé';
        _loading = false;
      });
      return;
    }
    try {
      final repo = sl<TrackingRepositoryImpl>();
      final results = await Future.wait([
        repo.getFeedings(babyId),
        repo.getSleepLogs(babyId),
        repo.getSolidFoods(babyId),
      ]);
      setState(() {
        _feedings = (results[0] as List<FeedingLogEntity>)
            .where((f) => _isSameDay(f.startTime, widget.date))
            .toList();
        _sleepLogs = (results[1] as List<SleepLogEntity>)
            .where((s) => _isSameDay(s.sleepStart, widget.date))
            .toList();
        _solidFoods = (results[2] as List<SolidFoodLogEntity>)
            .where((sf) => _isSameDay(sf.mealTime, widget.date))
            .toList();
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
        _loading = false;
      });
    }
  }

  String _formatDateTitle() {
    final now = DateTime.now();
    final diff = DateTime(now.year, now.month, now.day)
        .difference(DateTime(widget.date.year, widget.date.month, widget.date.day))
        .inDays;
    final formatted = DateFormat('dd/MM/yyyy').format(widget.date);
    if (diff == 0) return 'Hôm nay ($formatted)';
    if (diff == 1) return 'Hôm qua ($formatted)';
    return formatted;
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (_, scrollCtrl) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          children: [
            // Handle bar
            const SizedBox(height: 12),
            Center(
              child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Title
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.calendar_today_rounded,
                        color: AppColors.primary, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _formatDateTitle(),
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        if (!_loading && _error == null)
                          Text(
                            '${_feedings.length} lần bú · ${_sleepLogs.length} giấc ngủ · ${_solidFoods.length} bữa ăn',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: AppColors.textSecondary),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            // Tab bar
            TabBar(
              controller: _tabController,
              labelColor: AppColors.primary,
              unselectedLabelColor: AppColors.textSecondary,
              indicatorColor: AppColors.primary,
              labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
              tabs: [
                Tab(text: '🍼 Bú sữa (${_feedings.length})'),
                Tab(text: '😴 Ngủ (${_sleepLogs.length})'),
                Tab(text: '🥣 Ăn dặm (${_solidFoods.length})'),
              ],
            ),
            const Divider(height: 1, color: AppColors.border),
            // Content
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                  : _error != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(_error!, style: const TextStyle(color: AppColors.error)),
                          ),
                        )
                      : TabBarView(
                          controller: _tabController,
                          children: [
                            _FeedingDetailList(feedings: _feedings),
                            _SleepDetailList(sleepLogs: _sleepLogs),
                            _SolidFoodDetailList(solidFoods: _solidFoods),
                          ],
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Feeding Detail List ───────────────────────────────────────
class _FeedingDetailList extends StatelessWidget {
  final List<FeedingLogEntity> feedings;
  const _FeedingDetailList({required this.feedings});

  String _feedingTypeLabel(String type) {
    switch (type) {
      case 'Breast': return 'Bú mẹ';
      case 'Bottle': return 'Bú bình';
      case 'Formula': return 'Sữa công thức';
      default: return type;
    }
  }

  String _feedingEmoji(String type) {
    switch (type) {
      case 'Breast': return '🤱';
      case 'Bottle': return '🍼';
      case 'Formula': return '🥛';
      default: return '🍼';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (feedings.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('🍼', style: TextStyle(fontSize: 48)),
            SizedBox(height: 12),
            Text('Không có bản ghi bú sữa', style: TextStyle(color: AppColors.textSecondary)),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: feedings.length,
      itemBuilder: (_, i) {
        final f = feedings[i];
        final duration = f.durationMinutes;
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF5F7),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFFFCDD2)),
          ),
          child: Row(
            children: [
              Text(_feedingEmoji(f.feedingType), style: const TextStyle(fontSize: 24)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _feedingTypeLabel(f.feedingType),
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      DateFormat('HH:mm').format(f.startTime) +
                          (f.endTime != null ? ' → ${DateFormat('HH:mm').format(f.endTime!)}' : ' (đang bú)'),
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                    if (f.note != null && f.note!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(f.note!, style: const TextStyle(fontSize: 11, color: AppColors.textHint)),
                    ],
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (f.amountML != null)
                    Text(
                      '${f.amountML}ml',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: Color(0xFF1565C0)),
                    ),
                  if (duration != null)
                    Text(
                      '${duration}p',
                      style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

// ─── Sleep Detail List ────────────────────────────────────────
class _SleepDetailList extends StatelessWidget {
  final List<SleepLogEntity> sleepLogs;
  const _SleepDetailList({required this.sleepLogs});

  String _qualityLabel(String? q) {
    switch (q) {
      case 'Good': return 'Ngủ ngon';
      case 'Fair': return 'Bình thường';
      case 'Poor': return 'Ngủ không ngon';
      default: return q ?? 'Bình thường';
    }
  }

  Color _qualityColor(String? q) {
    switch (q) {
      case 'Good': return const Color(0xFF2E7D32);
      case 'Fair': return const Color(0xFFF57F17);
      case 'Poor': return const Color(0xFFC62828);
      default: return AppColors.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (sleepLogs.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('😴', style: TextStyle(fontSize: 48)),
            SizedBox(height: 12),
            Text('Không có bản ghi giấc ngủ', style: TextStyle(color: AppColors.textSecondary)),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: sleepLogs.length,
      itemBuilder: (_, i) {
        final s = sleepLogs[i];
        final duration = s.durationMinutes;
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF5F0FF),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE1BEE7)),
          ),
          child: Row(
            children: [
              const Text('😴', style: TextStyle(fontSize: 24)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DateFormat('HH:mm').format(s.sleepStart) +
                          (s.sleepEnd != null ? ' → ${DateFormat('HH:mm').format(s.sleepEnd!)}' : ' (đang ngủ)'),
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _qualityLabel(s.quality),
                      style: TextStyle(fontSize: 12, color: _qualityColor(s.quality), fontWeight: FontWeight.w600),
                    ),
                    if (s.note != null && s.note!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(s.note!, style: const TextStyle(fontSize: 11, color: AppColors.textHint)),
                    ],
                  ],
                ),
              ),
              if (duration != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE1BEE7),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    duration >= 60 ? '${duration ~/ 60}h${duration % 60}p' : '${duration}p',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: Color(0xFF6A1B9A)),
                  ),
                )
              else if (s.isOngoing)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    'Đang ngủ',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11, color: AppColors.primary),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

// ─── Solid Food Detail List ───────────────────────────────────
class _SolidFoodDetailList extends StatelessWidget {
  final List<SolidFoodLogEntity> solidFoods;
  const _SolidFoodDetailList({required this.solidFoods});

  @override
  Widget build(BuildContext context) {
    if (solidFoods.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('🥣', style: TextStyle(fontSize: 48)),
            SizedBox(height: 12),
            Text('Không có bản ghi ăn dặm', style: TextStyle(color: AppColors.textSecondary)),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: solidFoods.length,
      itemBuilder: (_, i) {
        final sf = solidFoods[i];
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF9FBE7),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFF0F4C3)),
          ),
          child: Row(
            children: [
              const Text('🥣', style: TextStyle(fontSize: 24)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sf.foodName ?? sf.foodType ?? 'Bữa ăn dặm',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      DateFormat('HH:mm').format(sf.mealTime),
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                    if (sf.reaction != null && sf.reaction!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text('Phản ứng: ${sf.reaction}', style: const TextStyle(fontSize: 11, color: AppColors.textHint)),
                    ],
                    if (sf.note != null && sf.note!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(sf.note!, style: const TextStyle(fontSize: 11, color: AppColors.textHint)),
                    ],
                  ],
                ),
              ),
              if (sf.amountGram != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0F4C3),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${sf.amountGram}g',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: Color(0xFF33691E)),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _EmptyListCard extends StatelessWidget {
  const _EmptyListCard();

  @override
  Widget build(BuildContext context) {
    return const Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text('🍼', style: TextStyle(fontSize: 56)),
        SizedBox(height: 16),
        Text('Chưa có cữ bú nào được ghi lại',
            style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 16,
                color: AppColors.textPrimary)),
        SizedBox(height: 8),
        Text('Thêm cữ bú từ màn hình Theo dõi\nrồi quay lại đây nhé!',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.5)),
      ],
    );
  }
}

class _ErrorCard extends StatelessWidget {
  final String message;
  const _ErrorCard({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: AppColors.error),
          const SizedBox(width: 12),
          Expanded(
            child: Text(message,
                style:
                    const TextStyle(color: AppColors.error, fontSize: 13)),
          ),
        ],
      ),
    );
  }
}
