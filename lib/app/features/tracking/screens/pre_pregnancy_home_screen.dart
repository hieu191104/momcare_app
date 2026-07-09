import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:momcareapp/app/features/profile/profile_cubit.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/storage/token_storage.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../data/repositories/profile_repository_impl.dart';
import '../../pregnancy/screens/custom_appointment_screen.dart';
import '../../pregnancy/cubit/custom_appointment_cubit.dart';
import '../../pregnancy/screens/notification_history_screen.dart';
import '../../pregnancy/cubit/notification_cubit.dart';
import '../../chat/screens/ai_chatbot_screen.dart';

/// Màn hình chính dành cho người chưa có con / chuẩn bị mang thai (Stage: PRE_PREGNANCY)
class PrePregnancyHomeScreen extends StatefulWidget {
  const PrePregnancyHomeScreen({super.key});

  @override
  State<PrePregnancyHomeScreen> createState() => _PrePregnancyHomeScreenState();
}

class _PrePregnancyHomeScreenState extends State<PrePregnancyHomeScreen> {
  // Trạng thái checklist lưu tạm ở local
  final Map<String, bool> _checklist = {
    'Bổ sung Acid Folic mỗi ngày (trước 1-3 tháng)': true,
    'Tiêm vaccine phòng cúm, sởi, quai bị, rubella': false,
    'Khám sức khỏe tiền sản cho cả vợ và chồng': false,
    'Duy trì chế độ ăn giàu dinh dưỡng và vận động nhẹ': true,
    'Hạn chế căng thẳng, ngủ đủ giấc từ 7-8 tiếng': false,
    'Tính ngày rụng trứng để tăng cơ hội thụ thai': false,
  };

  Future<void> _switchToPregnancy(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 120)),
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 280)),
      helpText: 'Chọn ngày dự sinh (ước tính)',
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(
            primary: AppColors.primary,
            onPrimary: Colors.white,
            onSurface: AppColors.textPrimary,
          ),
        ),
        child: child!,
      ),
    );

    if (picked == null) return;

    if (!context.mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Xác nhận mang thai? 🤰'),
        content: Text(
          'Chúc mừng bạn! Bạn có muốn chuyển trạng thái ứng dụng sang "Thai kỳ" với ngày dự sinh là ${DateFormat('dd/MM/yyyy').format(picked)} không?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Xác nhận'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      context.read<ProfileCubit>().updateProfile(
            UpdateProfileRequest(
              currentStage: 'PREGNANCY',
              expectedDueDate: picked,
              lastPeriodDate: picked.subtract(const Duration(days: 280)),
            ),
          );
    }
  }

  Future<void> _switchToPostpartum(BuildContext context) async {
    final nameCtrl = TextEditingController();
    String gender = 'Boy';
    DateTime? birthDate = DateTime.now();

    final formKey = GlobalKey<FormState>();

    if (!context.mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: const Text(
            'Chào đón bé yêu! 👶',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Vui lòng điền thông tin của em bé để bắt đầu ghi chép nhật ký:'),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: nameCtrl,
                    decoration: InputDecoration(
                      labelText: 'Tên của bé',
                      hintText: 'Ví dụ: Cà Rốt, Susu, Minh Anh',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      prefixIcon: const Icon(Icons.child_care_rounded),
                    ),
                    validator: (v) => v == null || v.trim().isEmpty ? 'Vui lòng nhập tên bé' : null,
                  ),
                  const SizedBox(height: 14),
                  const Text('Giới tính', style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          label: const Center(child: Text('Bé Trai ♂')),
                          selected: gender == 'Boy',
                          selectedColor: Colors.blue.shade100,
                          onSelected: (val) {
                            if (val) setDialogState(() => gender = 'Boy');
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ChoiceChip(
                          label: const Center(child: Text('Bé Gái ♀')),
                          selected: gender == 'Girl',
                          selectedColor: Colors.pink.shade100,
                          onSelected: (val) {
                            if (val) setDialogState(() => gender = 'Girl');
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text('Ngày sinh của bé', style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: birthDate ?? DateTime.now(),
                        firstDate: DateTime.now().subtract(const Duration(days: 365)),
                        lastDate: DateTime.now(),
                        builder: (ctx, child) => Theme(
                          data: Theme.of(ctx).copyWith(
                            colorScheme: const ColorScheme.light(primary: AppColors.primary),
                          ),
                          child: child!,
                        ),
                      );
                      if (picked != null) {
                        setDialogState(() => birthDate = picked);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade400),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            birthDate == null
                                ? 'Chọn ngày sinh'
                                : DateFormat('dd/MM/yyyy').format(birthDate!),
                            style: const TextStyle(fontSize: 16),
                          ),
                          const Icon(Icons.calendar_month_rounded, color: AppColors.primary),
                        ],
                      ),
                    ),
                  )
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx, false),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: () {
                if (formKey.currentState?.validate() ?? false) {
                  Navigator.pop(dialogCtx, true);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Xác nhận'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true && context.mounted) {
      context.read<ProfileCubit>().updateProfile(
            UpdateProfileRequest(
              currentStage: 'POSTPARTUM',
              babyName: nameCtrl.text.trim(),
              babyGender: gender,
              babyBirthDate: birthDate,
            ),
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokenStorage = sl<TokenStorage>();
    final userName = tokenStorage.fullName.isNotEmpty ? tokenStorage.fullName : 'Mẹ yêu';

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
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // ── Premium App Bar ──────────────────────────────────────────
          SliverAppBar(
            expandedHeight: 180,
            pinned: true,
            backgroundColor: Colors.transparent,
            elevation: 0,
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
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color(0xFFFFEEF0), // Hồng nhạt dịu dàng
                      Color(0xFFE8F0FE), // Xanh nhạt tươi sáng
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(24, 60, 24, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.8)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('🌸 ', style: TextStyle(fontSize: 14)),
                          Text(
                            'Chuẩn bị mang thai',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Xin chào, $userName!',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Hãy chuẩn bị những điều tốt nhất để đón bé yêu.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── Content ──────────────────────────────────────────────────
          SliverPadding(
            padding: const EdgeInsets.all(20),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // 🃏 Card Gợi ý Chuyển Trạng thái
                const Text(
                  'Bắt đầu hành trình của bạn 🚀',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    // Card Mang thai
                    Expanded(
                      child: _buildGradientSwitchCard(
                        context: context,
                        title: 'Tôi đã mang thai',
                        subtitle: 'Theo dõi tuần thai & lịch khám định kỳ',
                        emoji: '🤰',
                        colors: [const Color(0xFFFF9A9E), const Color(0xFFFECFEF)],
                        onTap: () => _switchToPregnancy(context),
                      ),
                    ),
                    const SizedBox(width: 14),
                    // Card Có bé
                    Expanded(
                      child: _buildGradientSwitchCard(
                        context: context,
                        title: 'Tôi đã sinh bé',
                        subtitle: 'Nhật ký cho con bú, giấc ngủ, cân nặng',
                        emoji: '👶',
                        colors: [const Color(0xFFA1C4FD), const Color(0xFFC2E9FB)],
                        onTap: () => _switchToPostpartum(context),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 28),

                // 📝 Checklist tiền sản
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Checklist chuẩn bị tiền sản 📋',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      '${_checklist.values.where((v) => v).length}/${_checklist.length} hoàn thành',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                        backgroundColor: AppColors.primaryPastel.withValues(alpha: 0.5),
                        // padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: _checklist.keys.map((item) {
                      final isDone = _checklist[item] ?? false;
                      return CheckboxListTile(
                        value: isDone,
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _checklist[item] = val);
                          }
                        },
                        activeColor: AppColors.primary,
                        title: Text(
                          item,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: isDone ? AppColors.textSecondary : AppColors.textPrimary,
                            decoration: isDone ? TextDecoration.lineThrough : null,
                          ),
                        ),
                        controlAffinity: ListTileControlAffinity.leading,
                      );
                    }).toList(),
                  ),
                ),

                const SizedBox(height: 28),

                // 📚 Kiến thức khuyên đọc
                const Text(
                  'Kiến thức hữu ích 💡',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),

                _buildKnowledgeTipCard(
                  title: 'Cần bổ sung gì trước khi mang thai?',
                  desc: 'Bổ sung axit folic tối thiểu 400mcg mỗi ngày trước khi thụ thai giúp ngăn ngừa dị tật ống thần kinh bẩm sinh ở bé hiệu quả đến 70%.',
                  category: 'Dinh dưỡng',
                  icon: '🥗',
                ),
                const SizedBox(height: 10),
                _buildKnowledgeTipCard(
                  title: 'Danh mục các loại vaccine cần tiêm phòng',
                  desc: 'Sởi - Quai bị - Rubella, Thủy đậu, Cúm là những vaccine bắt buộc cần tiêm trước khi mang thai ít nhất từ 1 đến 3 tháng để bảo vệ thai kỳ.',
                  category: 'Y tế & Tiêm chủng',
                  icon: '💉',
                ),
                const SizedBox(height: 10),
                _buildKnowledgeTipCard(
                  title: 'Chuẩn bị tài chính và tâm lý làm mẹ',
                  desc: 'Lập kế hoạch ngân sách khám thai, sinh nở và nuôi dạy bé giúp cả gia đình chủ động, tránh căng thẳng trong thời gian đón chào thành viên mới.',
                  category: 'Tâm lý & Chia sẻ',
                  icon: '💵',
                ),
                const SizedBox(height: 24),
              ]),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildGradientSwitchCard({
    required BuildContext context,
    required String title,
    required String subtitle,
    required String emoji,
    required List<Color> colors,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 150,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: colors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: colors.first.withValues(alpha: 0.3),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              width: 42,
              height: 42,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.3),
                shape: BoxShape.circle,
              ),
              child: Text(
                emoji,
                style: const TextStyle(fontSize: 22),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 10,
                    color: Colors.black54,
                    fontWeight: FontWeight.w500,
                    height: 1.2,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            )
          ],
        ),
      ),
    );
  }

  Widget _buildKnowledgeTipCard({
    required String title,
    required String desc,
    required String category,
    required String icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.primaryPastel.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(icon, style: const TextStyle(fontSize: 22)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.primaryPastel.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    category,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  desc,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }
}
