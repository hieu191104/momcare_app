import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/di/injection_container.dart';
import '../../../core/services/upload_service.dart';
import '../../../data/repositories/auth_repository_impl.dart';
import '../../../data/repositories/profile_repository_impl.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../../data/repositories/subscription_repository_impl.dart';
import 'subscription_packages_screen.dart';
import 'profile_cubit.dart';
import '../family/screens/family_access_screen.dart';
import '../auth/screens/change_password_screen.dart';
import '../../../core/storage/token_storage.dart';
import '../../../core/network/api_client.dart';

/// Man hinh Ho so nguoi dung — voi kha nang chinh sua inline
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Thử tìm ProfileCubit từ context cha để đồng bộ trạng thái khi chuyển stage
    try {
      final cubit = BlocProvider.of<ProfileCubit>(context);
      return BlocProvider.value(
        value: cubit..loadProfile(),
        child: const _ProfileView(),
      );
    } catch (_) {
      return BlocProvider(
        create: (_) => sl<ProfileCubit>()..loadProfile(),
        child: const _ProfileView(),
      );
    }
  }
}

class _ProfileView extends StatefulWidget {
  const _ProfileView();

  @override
  State<_ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<_ProfileView> {
  bool _isEditing = false;

  final _firstNameCtrl = TextEditingController();
  final _lastNameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  String _subPlan = 'FREE';
  bool _fetchingSub = false;
  String? _feedbackFormUrl;

  @override
  void initState() {
    super.initState();
    _firstNameCtrl.text = '';
    _lastNameCtrl.text = '';
    _phoneCtrl.text = '';
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadSubscription();
      _loadFeedbackSettings();
    });
  }

  Future<void> _loadFeedbackSettings() async {
    try {
      final apiClient = sl<ApiClient>();
      final response = await apiClient.get('/system-settings', requireAuth: false);
      if (response.data != null && response.data['success'] == true) {
        if (mounted) {
          setState(() {
            _feedbackFormUrl = response.data['data']['feedbackGoogleFormUrl'];
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _loadSubscription() async {
    if (!mounted) return;
    setState(() => _fetchingSub = true);
    try {
      final repo = sl<SubscriptionRepositoryImpl>();
      final data = await repo.getSubscriptionStatus();
      if (mounted) {
        setState(() {
          _subPlan = (data['subscriptionType'] ?? 'FREE').toString().toUpperCase();
        });
      }
    } catch (_) {
      // Fail silently, default to FREE
    } finally {
      if (mounted) setState(() => _fetchingSub = false);
    }
  }

  @override
  void dispose() {
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  void _startEdit(ProfileModel profile) {
    _firstNameCtrl.text = profile.firstName;
    _lastNameCtrl.text = profile.lastName;
    _phoneCtrl.text = profile.phoneNumber ?? '';
    setState(() => _isEditing = true);
  }

  void _cancelEdit() {
    setState(() => _isEditing = false);
  }

  void _saveEdit(BuildContext context, ProfileModel current) {
    if (!_formKey.currentState!.validate()) return;
    context.read<ProfileCubit>().updateProfile(
          UpdateProfileRequest(
            firstName: _firstNameCtrl.text.trim(),
            lastName: _lastNameCtrl.text.trim(),
            phoneNumber: _phoneCtrl.text.trim().isEmpty
                ? null
                : _phoneCtrl.text.trim(),
          ),
        );
    setState(() => _isEditing = false);
  }

  Future<void> _changeStage(BuildContext context, String currentStage) async {
    // Hiển thị Bottom Sheet để người dùng chọn 1 trong 3 trạng thái
    final selectedStage = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Chọn giai đoạn của bạn 🌸',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Ứng dụng sẽ thay đổi giao diện và các tính năng phù hợp với giai đoạn được chọn.',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 20),
            _buildStageOptionTile(
              context: ctx,
              title: 'Chuẩn bị mang thai',
              subtitle: 'Tìm hiểu kiến thức, tiêm phòng tiền sản',
              emoji: '🌸',
              stageKey: 'PRE_PREGNANCY',
              isSelected: currentStage == 'PRE_PREGNANCY' || currentStage == 'GENERAL' || currentStage.isEmpty,
            ),
            const SizedBox(height: 12),
            _buildStageOptionTile(
              context: ctx,
              title: 'Đang mang thai',
              subtitle: 'Theo dõi tuần thai & lịch khám thai định kỳ',
              emoji: '🤰',
              stageKey: 'PREGNANCY',
              isSelected: currentStage == 'PREGNANCY',
            ),
            const SizedBox(height: 12),
            _buildStageOptionTile(
              context: ctx,
              title: 'Đang nuôi con',
              subtitle: 'Ghi chép sữa bú, giấc ngủ, cân nặng của bé',
              emoji: '👶',
              stageKey: 'POSTPARTUM',
              isSelected: currentStage == 'POSTPARTUM',
            ),
          ],
        ),
      ),
    );

    if (selectedStage == null || !context.mounted) return;

    if (selectedStage == 'PRE_PREGNANCY') {
      // Chuyển sang PRE_PREGNANCY
      final confirmed = await _showConfirmDialog(context, 'Chuẩn bị mang thai', 'Bạn có chắc chắn muốn chuyển sang trạng thái "Chuẩn bị mang thai"?');
      if (confirmed == true && context.mounted) {
        context.read<ProfileCubit>().updateProfile(
              const UpdateProfileRequest(currentStage: 'PRE_PREGNANCY'),
            );
      }
    } else if (selectedStage == 'PREGNANCY') {
      // Chuyển sang PREGNANCY
      _showPregnancyDetailsDialog(context);
    } else if (selectedStage == 'POSTPARTUM') {
      // Chuyển sang POSTPARTUM
      _showPostpartumDetailsDialog(context);
    }
  }

  Future<void> _showPregnancyDetailsDialog(BuildContext context) async {
    int inputType = 0; // 0: ngày dự sinh, 1: số tuần tuổi
    DateTime? expectedDueDate = DateTime.now().add(const Duration(days: 120));
    int pregnancyWeek = 12;

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: const Text('Khai báo thai kỳ 🤰', style: TextStyle(fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Vui lòng chọn hình thức khai báo thông tin thai kỳ:'),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('Ngày dự sinh')),
                      selected: inputType == 0,
                      selectedColor: AppColors.primaryPastel,
                      onSelected: (val) {
                        if (val) setStateDialog(() => inputType = 0);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('Tuần thai tuổi')),
                      selected: inputType == 1,
                      selectedColor: AppColors.primaryPastel,
                      onSelected: (val) {
                        if (val) setStateDialog(() => inputType = 1);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              if (inputType == 0) ...[
                const Text('Ngày dự sinh ước tính:', style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: expectedDueDate ?? DateTime.now().add(const Duration(days: 120)),
                      firstDate: DateTime.now().subtract(const Duration(days: 30)),
                      lastDate: DateTime.now().add(const Duration(days: 280)),
                      builder: (ctx, child) => Theme(
                        data: Theme.of(ctx).copyWith(
                          colorScheme: const ColorScheme.light(primary: AppColors.primary),
                        ),
                        child: child!,
                      ),
                    );
                    if (picked != null) {
                      setStateDialog(() => expectedDueDate = picked);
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
                          DateFormat('dd/MM/yyyy').format(expectedDueDate!),
                          style: const TextStyle(fontSize: 16),
                        ),
                        const Icon(Icons.calendar_month_rounded, color: AppColors.primary),
                      ],
                    ),
                  ),
                ),
              ] else ...[
                const Text('Tuần thai hiện tại:', style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  value: pregnancyWeek,
                  decoration: InputDecoration(
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  items: List.generate(42, (index) => index + 1)
                      .map((w) => DropdownMenuItem(
                            value: w,
                            child: Text('Tuần $w'),
                          ))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setStateDialog(() => pregnancyWeek = val);
                    }
                  },
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx, false),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogCtx, true),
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

    if (result == true && context.mounted) {
      context.read<ProfileCubit>().updateProfile(
            UpdateProfileRequest(
              currentStage: 'PREGNANCY',
              expectedDueDate: inputType == 0 ? expectedDueDate : null,
              lastPeriodDate: inputType == 0 ? expectedDueDate!.subtract(const Duration(days: 280)) : null,
              currentPregnancyWeek: inputType == 1 ? pregnancyWeek : null,
            ),
          );
    }
  }

  Future<void> _showPostpartumDetailsDialog(BuildContext context) async {
    final nameCtrl = TextEditingController();
    String gender = 'Boy';
    DateTime? birthDate = DateTime.now();
    final formKey = GlobalKey<FormState>();

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: const Text('Khai báo em bé 👶', style: TextStyle(fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Vui lòng nhập thông tin em bé để chuyển sang giai đoạn "Sau sinh":'),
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
                            if (val) setStateDialog(() => gender = 'Boy');
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ChoiceChip(
                          label: const Center(child: Text('Bé Gái ♀')),
                          selected: gender == 'Girl',
                          selectedColor: Colors.pink.shade100,
                          onSelected: (val) {
                            if (val) setStateDialog(() => gender = 'Girl');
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
                        setStateDialog(() => birthDate = picked);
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
                  ),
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

    if (result == true && context.mounted) {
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

  Widget _buildStageOptionTile({
    required BuildContext context,
    required String title,
    required String subtitle,
    required String emoji,
    required String stageKey,
    required bool isSelected,
  }) {
    return InkWell(
      onTap: isSelected ? null : () => Navigator.pop(context, stageKey),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryPastel.withValues(alpha: 0.3) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppColors.primary : Colors.grey.shade200,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 32)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: isSelected ? AppColors.primary : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: isSelected ? AppColors.primary.withValues(alpha: 0.8) : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              const Icon(Icons.check_circle_rounded, color: AppColors.primary)
            else
              const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }

  Future<bool?> _showConfirmDialog(BuildContext context, String stageName, String content) {
    return showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Chuyển sang $stageName?'),
        content: Text(content),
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
            ),
            child: const Text('Xác nhận'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ProfileCubit, ProfileState>(
      listener: (context, state) {
        if (state is ProfileUpdated) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message ?? 'Cập nhật thành công!'),
              backgroundColor: AppColors.success,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
          );
        } else if (state is ProfileError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
          );
        }
      },
      builder: (context, state) {
        if (state is ProfileLoading || state is ProfileInitial) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          );
        }

        ProfileModel? profile;
        if (state is ProfileLoaded) profile = state.profile;
        if (state is ProfileUpdated) profile = state.profile;
        if (state is ProfileUpdating) profile = state.profile;
        if (state is ProfileError && profile == null) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline,
                      color: AppColors.error, size: 48),
                  const SizedBox(height: 12),
                  Text(
                    (state).message,
                    style:
                        const TextStyle(color: AppColors.textSecondary),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () =>
                        context.read<ProfileCubit>().loadProfile(),
                    child: const Text('Thử lại'),
                  ),
                ],
              ),
            ),
          );
        }

        if (profile == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final isLoading = state is ProfileUpdating;
        final firstName = profile.firstName;
        final lastName = profile.lastName;
        final initials = firstName.isNotEmpty ? firstName[0].toUpperCase() : '👤';
        final fullName = '$firstName $lastName'.trim();

        return Scaffold(
          backgroundColor: AppColors.background,
          body: Form(
            key: _formKey,
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                // ── Header ──────────────────────────────────────
                SliverAppBar(
                  expandedHeight: 220,
                  pinned: true,
                  backgroundColor: AppColors.primary,
                  elevation: 0,
                  actions: [
                    if (!_isEditing)
                      IconButton(
                        tooltip: 'Chỉnh sửa',
                        icon: const Icon(Icons.edit_outlined,
                            color: Colors.white),
                        onPressed: () => _startEdit(profile!),
                      ),
                    if (_isEditing) ...[
                      TextButton(
                        onPressed: _cancelEdit,
                        child: const Text('Huỷ',
                            style: TextStyle(color: Colors.white70)),
                      ),
                      TextButton(
                        onPressed: isLoading
                            ? null
                            : () => _saveEdit(context, profile!),
                        child: isLoading
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white),
                              )
                            : const Text('Lưu',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ],
                  flexibleSpace: FlexibleSpaceBar(
                    background: Container(
                      decoration: const BoxDecoration(
                        gradient: AppColors.primaryGradient,
                      ),
                      child: SafeArea(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const SizedBox(height: 16),
                             // Avatar
                             GestureDetector(
                               onTap: isLoading ? null : () => _onAvatarTap(context),
                               child: Stack(
                                 children: [
                                   Container(
                                     width: 84,
                                     height: 84,
                                     decoration: BoxDecoration(
                                       color: Colors.white.withValues(alpha: 0.9),
                                       shape: BoxShape.circle,
                                       border: Border.all(
                                           color: Colors.white, width: 3),
                                       boxShadow: [
                                         BoxShadow(
                                           color:
                                               Colors.black.withValues(alpha: 0.15),
                                           blurRadius: 12,
                                           offset: const Offset(0, 4),
                                         ),
                                       ],
                                     ),
                                     child: ClipOval(
                                       child: (profile.profileUrl != null && profile.profileUrl!.isNotEmpty)
                                           ? CachedNetworkImage(
                                               imageUrl: profile.profileUrl!,
                                               fit: BoxFit.cover,
                                               placeholder: (context, url) => const Center(
                                                 child: SizedBox(
                                                   width: 24,
                                                   height: 24,
                                                   child: CircularProgressIndicator(
                                                     strokeWidth: 2,
                                                     color: AppColors.primary,
                                                   ),
                                                 ),
                                               ),
                                               errorWidget: (context, url, error) => Center(
                                                 child: Text(
                                                   initials,
                                                   style: const TextStyle(
                                                     fontSize: 34,
                                                     fontWeight: FontWeight.w700,
                                                     color: AppColors.primary,
                                                   ),
                                                 ),
                                               ),
                                             )
                                           : Center(
                                               child: Text(
                                                 initials,
                                                 style: const TextStyle(
                                                   fontSize: 34,
                                                   fontWeight: FontWeight.w700,
                                                   color: AppColors.primary,
                                                 ),
                                               ),
                                             ),
                                     ),
                                   ),
                                   Positioned(
                                     bottom: 0,
                                     right: 0,
                                     child: Container(
                                       padding: const EdgeInsets.all(4),
                                       decoration: const BoxDecoration(
                                         color: AppColors.primary,
                                         shape: BoxShape.circle,
                                       ),
                                       child: const Icon(
                                         Icons.camera_alt,
                                         size: 14,
                                         color: Colors.white,
                                       ),
                                     ),
                                   ),
                                 ],
                               ),
                             ),
                            const SizedBox(height: 12),
                            if (!_isEditing) ...[
                              Text(
                                fullName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                profile.email,
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 13),
                              ),
                            ] else
                              const Text(
                                'Đang chỉnh sửa...',
                                style: TextStyle(
                                    color: Colors.white70, fontSize: 13),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // ── Body ────────────────────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Trạng thái hiện tại
                        _StageCard(
                          currentStage: profile.currentStage,
                          onChangeStage: isLoading || _isEditing
                              ? null
                              : () => _changeStage(
                                  context, profile!.currentStage ?? 'GENERAL'),
                        ),

                        const SizedBox(height: 16),

                         // Thông tin cá nhân
                         _buildSectionTitle('Thông tin cá nhân'),
                         const SizedBox(height: 8),
                         _buildInfoCard(profile),
 
                         const SizedBox(height: 16),
 
                         // Dịch vụ & Tiện ích
                         _buildSectionTitle('Dịch vụ & Tiện ích'),
                         const SizedBox(height: 8),
                         _buildSubscriptionRow(),
                         const SizedBox(height: 12),
                         _buildFamilyAccessRow(),
                         if (!sl<TokenStorage>().isGoogleLogin) ...[
                           const SizedBox(height: 12),
                           _buildChangePasswordRow(),
                         ],
                         if (_feedbackFormUrl != null && _feedbackFormUrl!.isNotEmpty) ...[
                           const SizedBox(height: 12),
                           _buildFeedbackRow(),
                         ],
  
                         const SizedBox(height: 24),

                        // Logout
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: isLoading
                                ? null
                                : () => _logout(context),
                            icon: const Icon(Icons.logout_rounded,
                                color: AppColors.error, size: 20),
                            label: const Text(
                              'Đăng xuất',
                              style: TextStyle(
                                color: AppColors.error,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 14),
                              side: BorderSide(
                                color: AppColors.error.withValues(alpha: 0.5),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 40),
                      ],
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

  Widget _buildSubscriptionRow() {
    IconData icon = Icons.star_border_rounded;
    Color iconColor = AppColors.textSecondary;
    if (_subPlan == 'PREMIUM') {
      icon = Icons.auto_awesome_rounded;
      iconColor = AppColors.primary;
    } else if (_subPlan == 'PLUS') {
      icon = Icons.workspace_premium_rounded;
      iconColor = const Color(0xFF3F51B5);
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () async {
            final updatedPlan = await Navigator.push<String>(
              context,
              MaterialPageRoute(builder: (_) => const SubscriptionPackagesScreen()),
            );
            if (updatedPlan != null) {
              setState(() {
                _subPlan = updatedPlan;
              });
            }
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: iconColor, size: 18),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Gói dịch vụ MomCare',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _fetchingSub ? 'Đang tải...' : 'Hiện tại: Gói $_subPlan',
                        style: TextStyle(
                          fontSize: 12,
                          color: _subPlan != 'FREE' ? iconColor : AppColors.textSecondary,
                          fontWeight: _subPlan != 'FREE' ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFamilyAccessRow() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const FamilyAccessScreen()),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.people_outline_rounded, color: AppColors.primary, size: 18),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Chia sẻ với Gia đình 👨‍👩‍👧',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Cấp quyền và quản lý mã truy cập cho người thân',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChangePasswordRow() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ChangePasswordScreen()),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.lock_outline_rounded, color: AppColors.primary, size: 18),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Đổi mật khẩu 🔐',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Cập nhật mật khẩu tài khoản của bạn',
                        style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFeedbackRow() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () async {
            if (_feedbackFormUrl != null) {
              final uri = Uri.parse(_feedbackFormUrl!);
              if (await canLaunchUrl(uri)) {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              } else {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Không thể mở liên kết Khảo sát')),
                  );
                }
              }
            }
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.rate_review_outlined, color: AppColors.primary, size: 18),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Góp ý cải tiến 💬',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Gửi phản hồi giúp chúng tôi hoàn thiện ứng dụng',
                        style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 4),
        child: Text(
          title.toUpperCase(),
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary,
            letterSpacing: 0.8,
          ),
        ),
      );

  Widget _buildInfoCard(ProfileModel profile) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          if (_isEditing) ...[
            _buildTextField(
              controller: _firstNameCtrl,
              label: 'Họ',
              icon: Icons.badge_outlined,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Vui lòng nhập họ' : null,
            ),
            const SizedBox(height: 12),
            _buildTextField(
              controller: _lastNameCtrl,
              label: 'Tên',
              icon: Icons.person_outline_rounded,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Vui lòng nhập tên' : null,
            ),
            const SizedBox(height: 12),
            _buildTextField(
              controller: _phoneCtrl,
              label: 'Số điện thoại',
              icon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
            ),
          ] else ...[
            _buildReadRow(Icons.badge_outlined, 'Họ', profile.firstName),
            const Divider(height: 1, color: AppColors.border),
            _buildReadRow(Icons.person_outline_rounded, 'Tên', profile.lastName),
            const Divider(height: 1, color: AppColors.border),
            _buildReadRow(Icons.email_outlined, 'Email', profile.email),
            const Divider(height: 1, color: AppColors.border),
            _buildReadRow(
              Icons.phone_outlined,
              'Điện thoại',
              profile.phoneNumber?.isNotEmpty == true
                  ? profile.phoneNumber!
                  : 'Chưa cập nhật',
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildReadRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppColors.primary, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      style: const TextStyle(
        fontSize: 14,
        color: AppColors.textPrimary,
        fontWeight: FontWeight.w500,
      ),
      decoration: InputDecoration(
        labelText: label,
        labelStyle:
            const TextStyle(color: AppColors.textSecondary, fontSize: 13),
        prefixIcon: Icon(icon, color: AppColors.primary, size: 20),
        filled: true,
        fillColor: AppColors.primarySoft,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
              const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.error, width: 1),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }

  Future<void> _logout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Đăng xuất?'),
        content: const Text('Bạn có chắc chắn muốn đăng xuất không?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Huỷ'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
            ),
            child: const Text('Đăng xuất',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await sl<AuthRepositoryImpl>().logout();
      if (!context.mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (_) => false,
      );
    }
  }

  Future<void> _onAvatarTap(BuildContext context) async {
    final uploadService = sl<UploadService>();
    final cubit = context.read<ProfileCubit>();

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_rounded, color: AppColors.primary),
              title: const Text('Chọn từ thư viện'),
              onTap: () async {
                Navigator.pop(sheetCtx);
                _pickAndUpload(context, uploadService, cubit, ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_rounded, color: AppColors.primary),
              title: const Text('Chụp ảnh mới'),
              onTap: () async {
                Navigator.pop(sheetCtx);
                _pickAndUpload(context, uploadService, cubit, ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickAndUpload(
    BuildContext context,
    UploadService uploadService,
    ProfileCubit cubit,
    ImageSource source,
  ) async {
    try {
      _showLoadingDialog(context);
      
      final url = await uploadService.pickAndUploadImage(source: source, folder: 'avatars');
      
      if (context.mounted) Navigator.pop(context); // Close loading dialog

      if (url != null) {
        await cubit.updateAvatar(url);
      }
    } catch (e) {
      if (context.mounted) {
        // Safe check to dismiss dialog if it is still showing
        if (Navigator.canPop(context)) {
          Navigator.pop(context);
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _showLoadingDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: Card(
          child: Padding(
            padding: EdgeInsets.all(20.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: AppColors.primary),
                SizedBox(height: 12),
                Text('Đang tải ảnh lên...', style: TextStyle(fontSize: 14)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Widget hiển thị trạng thái hiện tại (PREGNANCY / POSTPARTUM)
class _StageCard extends StatelessWidget {
  final String? currentStage;
  final VoidCallback? onChangeStage;

  const _StageCard({this.currentStage, this.onChangeStage});

  @override
  Widget build(BuildContext context) {
    final isPrg = currentStage == 'PREGNANCY';
    final isPost = currentStage == 'POSTPARTUM';
    final emoji = isPrg ? '🤰' : isPost ? '👶' : '🌸';
    final label = isPrg
        ? 'Đang mang thai'
        : isPost
            ? 'Đang nuôi con'
            : 'Chuẩn bị mang thai';
    final subLabel = isPrg
        ? 'Thai kỳ — theo dõi sức khoẻ mẹ bầu'
        : isPost
            ? 'Nuôi con — theo dõi nhật ký của bé'
            : 'Chuẩn bị — tìm hiểu kiến thức bổ ích';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isPrg
              ? [const Color(0xFFFF80AB), AppColors.primary]
              : isPost
                  ? [const Color(0xFF7986CB), const Color(0xFF3F51B5)]
                  : [const Color(0xFFFFD180), const Color(0xFFFFAB40)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: (isPrg ? AppColors.primary : isPost ? const Color(0xFF3F51B5) : const Color(0xFFFFAB40))
                .withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 40)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Trạng thái hiện tại',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  subLabel,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.75),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          if (onChangeStage != null)
            GestureDetector(
              onTap: onChangeStage,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Đổi',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
