import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/theme/app_theme.dart';
import '../../core/di/injection_container.dart';
import '../../core/storage/token_storage.dart';
import '../../core/services/analytics_service.dart';
import '../features/tracking/cubit/tracking_cubit.dart';
import '../features/tracking/screens/tracking_home_screen.dart';
import '../features/tracking/screens/pre_pregnancy_home_screen.dart';
import '../features/knowledge/cubit/knowledge_cubit.dart';
import '../features/knowledge/screens/knowledge_home_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/profile/profile_cubit.dart';
import '../features/pregnancy/screens/pregnancy_home_screen.dart';
import '../features/mom_health/screens/mom_health_screen.dart';
import '../features/community/cubit/community_cubit.dart';
import '../features/community/screens/community_home_screen.dart';
import '../features/chat/cubit/conversation_cubit.dart';
import '../features/chat/screens/conversations_screen.dart';
import '../features/family/screens/linked_family_tab.dart';

/// Shell chinh cua app — Bottom Navigation 3 hoac 4 tab
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  List<_TabInfo> _getTabs(String? stage) {
    final baseTabs = <_TabInfo>[
      const _TabInfo(label: 'Cộng đồng', activeEmoji: '👥', inactiveEmoji: '👥'),
      const _TabInfo(label: 'Nhắn tin', activeEmoji: '💬', inactiveEmoji: '💬'),
    ];

    if (stage == 'POSTPARTUM') {
      return [
        const _TabInfo(label: 'Bé yêu', activeEmoji: '🍼', inactiveEmoji: '🍼'),
        const _TabInfo(label: 'Mẹ yêu', activeEmoji: '💖', inactiveEmoji: '💖'),
        const _TabInfo(label: 'Kiến thức', activeEmoji: '📚', inactiveEmoji: '📚'),
        ...baseTabs,
        const _TabInfo(label: 'Gia đình', activeEmoji: '👨‍👩‍👧', inactiveEmoji: '👨‍👩‍👧'),
        const _TabInfo(label: 'Hồ sơ', activeEmoji: '👤', inactiveEmoji: '👤'),
      ];
    }

    String homeLabel = 'Theo dõi';
    String emoji = '🍼';
    if (stage == 'PREGNANCY') {
      homeLabel = 'Thai kỳ';
      emoji = '🤰';
    } else if (stage == 'PRE_PREGNANCY' || stage == 'GENERAL' || stage == null || stage.isEmpty) {
      homeLabel = 'Chuẩn bị';
      emoji = '🌸';
    }
    return [
      _TabInfo(
        label: homeLabel,
        activeEmoji: emoji,
        inactiveEmoji: emoji,
      ),
      const _TabInfo(label: 'Kiến thức', activeEmoji: '📚', inactiveEmoji: '📚'),
      ...baseTabs,
      const _TabInfo(label: 'Gia đình', activeEmoji: '👨‍👩‍👧', inactiveEmoji: '👨‍👩‍👧'),
      const _TabInfo(label: 'Hồ sơ', activeEmoji: '👤', inactiveEmoji: '👤'),
    ];
  }

  Widget _buildHomeTab(String? stage, String babyId) {
    if (stage == 'PREGNANCY') {
      return const PregnancyHomeScreen();
    } else if (stage == 'POSTPARTUM') {
      return BlocProvider(
        key: ValueKey(babyId),
        create: (_) => TrackingCubit(
          repository: sl(),
          babyId: babyId,
        ),
        child: const TrackingHomeScreen(),
      );
    } else {
      return const PrePregnancyHomeScreen();
    }
  }

  List<Widget> _buildScreens(String? stage, String babyId) {
    const communityScreen = CommunityHomeScreen();
    const chatScreen = ConversationsScreen();

    final familyTabScreen = const LinkedFamilyTab();

    if (stage == 'POSTPARTUM') {
      return [
        _buildHomeTab(stage, babyId),
        const MomHealthScreen(),
        const KnowledgeHomeScreen(),
        communityScreen,
        chatScreen,
        familyTabScreen,
        const ProfileScreen(),
      ];
    } else {
      return [
        _buildHomeTab(stage, babyId),
        const KnowledgeHomeScreen(),
        communityScreen,
        chatScreen,
        familyTabScreen,
        const ProfileScreen(),
      ];
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokenStorage = sl<TokenStorage>();
    final babyId = tokenStorage.babyId ?? '';
    final currentStage = tokenStorage.currentStage;
    final tabs = _getTabs(currentStage);

    // Dam bao selectedIndex khong vuot qua gioi han cua so luong tab moi
    if (_selectedIndex >= tabs.length) {
      _selectedIndex = tabs.length - 1;
    }

    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => KnowledgeCubit(sl()),
        ),
        BlocProvider(
          create: (_) => sl<ProfileCubit>()..loadProfile(),
        ),
        BlocProvider(
          create: (_) => sl<CommunityCubit>(),
        ),
        BlocProvider(
          create: (_) => sl<ConversationCubit>(),
        ),
      ],
      child: BlocListener<ProfileCubit, ProfileState>(
        listener: (context, state) {
          if (state is ProfileUpdated) {
            // Khi profile được cập nhật, rebuild lại shell để cập nhật tab và giao diện theo stage mới
            setState(() {});
          }
        },
        child: Scaffold(
          body: IndexedStack(
            index: _selectedIndex,
            children: _buildScreens(currentStage, babyId),
          ),
          bottomNavigationBar: _buildBottomNav(tabs),
        ),
      ),
    );
  }

  Widget _buildBottomNav(List<_TabInfo> tabs) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: List.generate(tabs.length, (index) {
              final tab = tabs[index];
              final isSelected = _selectedIndex == index;
              return GestureDetector(
                onTap: () {
                  setState(() => _selectedIndex = index);
                  // Ghi nhận analytics khi người dùng chuyển tab
                  final stage = sl<TokenStorage>().currentStage;
                  final List<String> eventNames;
                  if (stage == 'POSTPARTUM') {
                    // [Bé yêu, Mẹ yêu, Kiến thức, Cộng đồng, Nhắn tin, Gia đình, Hồ sơ]
                    eventNames = [
                      'view_home',
                      'view_mom_health',
                      'view_knowledge',
                      'view_community',
                      'view_chat',
                      'view_family',
                      'view_profile',
                    ];
                  } else {
                    // [Thai kỳ/Chuẩn bị, Kiến thức, Cộng đồng, Nhắn tin, Gia đình, Hồ sơ]
                    eventNames = [
                      'view_home',
                      'view_knowledge',
                      'view_community',
                      'view_chat',
                      'view_family',
                      'view_profile',
                    ];
                  }
                  final eventName = index < eventNames.length
                      ? eventNames[index]
                      : 'view_tab_$index';
                  sl<AnalyticsService>().trackEvent(eventName);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  padding: EdgeInsets.symmetric(
                      horizontal: isSelected ? 10 : 6, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primaryPastel
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        isSelected ? tab.activeEmoji : tab.inactiveEmoji,
                        style: TextStyle(
                          fontSize: isSelected ? 18 : 16,
                        ),
                      ),
                      if (isSelected) ...[
                        const SizedBox(width: 4),
                        Text(
                          tab.label,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _TabInfo {
  final String label;
  final String activeEmoji;
  final String inactiveEmoji;
  const _TabInfo({
    required this.label,
    required this.activeEmoji,
    required this.inactiveEmoji,
  });
}
