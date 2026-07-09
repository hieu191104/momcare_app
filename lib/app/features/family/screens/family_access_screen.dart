import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../data/models/family_models.dart';
import '../../../../data/repositories/subscription_repository_impl.dart';
import '../cubit/family_cubit.dart';

class FamilyAccessScreen extends StatefulWidget {
  const FamilyAccessScreen({super.key});

  @override
  State<FamilyAccessScreen> createState() => _FamilyAccessScreenState();
}

class _FamilyAccessScreenState extends State<FamilyAccessScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _relationshipController = TextEditingController();
  
  bool _canViewMood = true;
  bool _canViewAppointments = true;
  bool _canViewBabyTracking = false;
  bool _canViewPostpartumHealth = false;

  String _subType = 'FREE';

  @override
  void initState() {
    super.initState();
    _loadSubscription();
  }

  Future<void> _loadSubscription() async {
    try {
      final repo = sl<SubscriptionRepositoryImpl>();
      final data = await repo.getSubscriptionStatus();
      if (mounted) {
        setState(() {
          _subType = (data['subscriptionType'] ?? 'FREE').toString().toUpperCase().trim();
        });
      }
    } catch (_) {
      // Fail silently, default to FREE
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _relationshipController.dispose();
    super.dispose();
  }

  void _onCreateGrant(BuildContext context, FamilyCubit cubit) {
    if (_formKey.currentState?.validate() ?? false) {
      int activeCount = 0;
      final currentState = cubit.state;
      if (currentState is FamilyGrantsLoaded) {
        activeCount = currentState.grants.where((g) => g.isActive).length;
      }

      if (_subType == 'FREE' && activeCount >= 1) {
        _showErrorSnackBar(context, 'Tài khoản Miễn phí (FREE) chỉ được kết nối tối đa 1 người thân. Vui lòng nâng cấp gói để thêm kết nối!');
        return;
      }
      if (_subType == 'PREMIUM' && activeCount >= 3) {
        _showErrorSnackBar(context, 'Tài khoản PREMIUM chỉ được kết nối tối đa 3 người thân. Vui lòng nâng cấp lên gói PLUS để kết nối nhiều hơn!');
        return;
      }

      cubit.createGrant(
        displayName: _nameController.text.trim(),
        relationship: _relationshipController.text.trim(),
        canViewMood: _canViewMood,
        canViewAppointments: _canViewAppointments,
        canViewBabyTracking: _canViewBabyTracking,
        canViewPostpartumHealth: _canViewPostpartumHealth,
      );
    }
  }

  void _onRevokeGrant(BuildContext context, FamilyCubit cubit, FamilyGrantModel grant) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Thu hồi liên kết',
          style: GoogleFonts.beVietnamPro(fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Bạn có chắc chắn muốn ngừng chia sẻ dữ liệu với "${grant.displayName}" (${grant.relationship}) không? Người này sẽ bị đăng xuất ngay lập tức.',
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
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            child: Text(
              'Thu hồi',
              style: GoogleFonts.beVietnamPro(color: Colors.white),
            ),
          ),
        ],
      ),
    );

    if (confirm == true) {
      cubit.revokeGrant(grant.id);
    }
  }

  void _showCodeDialog(BuildContext context, FamilyCubit cubit, FamilyGrantModel grant) {
    final code = grant.accessCode ?? '';
    
    // Clear newly created grant state in cubit so it doesn't trigger the dialog again
    cubit.clearNewlyCreatedGrant();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.check_circle_rounded,
                  color: Colors.green.shade600,
                  size: 40,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Mã kết nối đã được tạo!',
                style: GoogleFonts.beVietnamPro(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Gửi mã gồm 6 chữ số này cho người thân của bạn. Mã này chỉ hiển thị duy nhất một lần này.',
                textAlign: TextAlign.center,
                style: GoogleFonts.beVietnamPro(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border, width: 1),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      code,
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                        letterSpacing: 4,
                      ),
                    ),
                    const SizedBox(width: 16),
                    IconButton(
                      icon: const Icon(Icons.copy_rounded, color: AppColors.primary),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: code));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Đã sao chép mã liên kết!',
                              style: GoogleFonts.beVietnamPro(),
                            ),
                            behavior: SnackBarBehavior.floating,
                            backgroundColor: AppColors.success,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () {
                  // Reset form fields
                  _nameController.clear();
                  _relationshipController.clear();
                  setState(() {
                    _canViewMood = true;
                    _canViewAppointments = true;
                    _canViewBabyTracking = false;
                    _canViewPostpartumHealth = false;
                  });
                  Navigator.of(ctx).pop();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  minimumSize: const Size(double.infinity, 48),
                ),
                child: Text(
                  'Đồng ý',
                  style: GoogleFonts.beVietnamPro(color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<FamilyCubit>(
      create: (_) => sl<FamilyCubit>()..loadGrants(),
      child: Builder(
        builder: (context) {
          final cubit = context.read<FamilyCubit>();

          return Scaffold(
            backgroundColor: AppColors.background,
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              title: Text(
                'Chia sẻ với Gia đình 👨‍👩‍👧',
                style: GoogleFonts.beVietnamPro(
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.textPrimary),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            body: BlocConsumer<FamilyCubit, FamilyState>(
              listener: (context, state) {
                if (state is FamilyGrantsLoaded && state.newlyCreatedGrant != null) {
                  _showCodeDialog(context, cubit, state.newlyCreatedGrant!);
                }
                if (state is FamilyError) {
                  _showErrorSnackBar(context, state.message);
                }
              },
              builder: (context, state) {
                final isLoading = state is FamilyLoading;

                return Column(
                  children: [
                    Expanded(
                      child: RefreshIndicator(
                        color: AppColors.primary,
                        onRefresh: () => cubit.loadGrants(),
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const SizedBox(height: 12),
                              _buildFormCard(context, cubit, isLoading),
                              const SizedBox(height: 24),
                              _buildGrantsListHeader(state),
                              const SizedBox(height: 12),
                              _buildGrantsList(context, cubit, state),
                              const SizedBox(height: 40),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildFormCard(BuildContext context, FamilyCubit cubit, bool isLoading) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryPastel.withValues(alpha: 0.4),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Tạo mã kết nối mới',
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _subType == 'PLUS'
                        ? Colors.purple.shade50
                        : _subType == 'PREMIUM'
                            ? Colors.amber.shade50
                            : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _subType == 'PLUS'
                          ? Colors.purple.shade200
                          : _subType == 'PREMIUM'
                              ? Colors.amber.shade300
                              : Colors.grey.shade300,
                    ),
                  ),
                  child: Text(
                    _subType == 'PLUS'
                        ? 'Gói PLUS: Không giới hạn'
                        : _subType == 'PREMIUM'
                            ? 'Gói PREMIUM: Tối đa 3'
                            : 'Gói FREE: Tối đa 1',
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: _subType == 'PLUS'
                          ? Colors.purple.shade800
                          : _subType == 'PREMIUM'
                              ? Colors.amber.shade800
                              : Colors.grey.shade700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // Name field
            TextFormField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: 'Tên hiển thị',
                hintText: 'ví dụ: Chồng yêu, Bà ngoại, Bố bé...',
                prefixIcon: const Icon(Icons.person_outline_rounded),
                fillColor: AppColors.background,
              ),
              enabled: !isLoading,
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Vui lòng nhập tên người kết nối.' : null,
            ),
            const SizedBox(height: 12),

            // Relationship field
            TextFormField(
              controller: _relationshipController,
              decoration: InputDecoration(
                labelText: 'Quan hệ',
                hintText: 'ví dụ: Chồng, Mẹ đẻ, Em gái...',
                prefixIcon: const Icon(Icons.handshake_outlined),
                fillColor: AppColors.background,
              ),
              enabled: !isLoading,
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Vui lòng nhập mối quan hệ.' : null,
            ),
            const SizedBox(height: 16),

            // Permissions list
            Text(
              'Quyền truy cập dữ liệu',
              style: GoogleFonts.beVietnamPro(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),

            _buildPermissionSwitch(
              title: 'Xem tinh thần & tâm trạng',
              value: _canViewMood,
              enabled: !isLoading,
              onChanged: (val) => setState(() => _canViewMood = val),
            ),
            _buildPermissionSwitch(
              title: 'Xem lịch hẹn chăm sóc',
              value: _canViewAppointments,
              enabled: !isLoading,
              onChanged: (val) => setState(() => _canViewAppointments = val),
            ),
            _buildPermissionSwitch(
              title: 'Xem nhật ký bé',
              value: _canViewBabyTracking,
              enabled: !isLoading,
              onChanged: (val) => setState(() => _canViewBabyTracking = val),
            ),
            _buildPermissionSwitch(
              title: 'Xem sức khỏe sau sinh',
              value: _canViewPostpartumHealth,
              enabled: !isLoading,
              onChanged: (val) => setState(() => _canViewPostpartumHealth = val),
            ),

            const SizedBox(height: 20),

            // Submit button
            ElevatedButton(
              onPressed: isLoading ? null : () => _onCreateGrant(context, cubit),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                minimumSize: const Size(double.infinity, 52),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: isLoading
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Text(
                      'Tạo mã kết nối',
                      style: GoogleFonts.beVietnamPro(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPermissionSwitch({
    required String title,
    required bool value,
    required bool enabled,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile.adaptive(
      title: Text(
        title,
        style: GoogleFonts.beVietnamPro(
          fontSize: 13,
          color: enabled ? AppColors.textPrimary : Colors.grey,
        ),
      ),
      value: value,
      activeColor: AppColors.primary,
      onChanged: enabled ? onChanged : null,
      contentPadding: EdgeInsets.zero,
      dense: true,
    );
  }

  Widget _buildGrantsListHeader(FamilyState state) {
    int count = 0;
    if (state is FamilyGrantsLoaded) {
      count = state.grants.length;
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'Đang kết nối ($count)',
          style: GoogleFonts.beVietnamPro(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildGrantsList(BuildContext context, FamilyCubit cubit, FamilyState state) {
    if (state is FamilyLoading && state is! FamilyGrantsLoaded) {
      return const SizedBox(
        height: 100,
        child: Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
          ),
        ),
      );
    }

    if (state is FamilyGrantsLoaded) {
      final list = state.grants;
      if (list.isEmpty) {
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Center(
            child: Text(
              'Chưa có người thân nào kết nối.',
              style: GoogleFonts.beVietnamPro(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          ),
        );
      }

      return ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: list.length,
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final item = list[index];
          return GestureDetector(
            onTap: () => _onEditGrant(context, cubit, item),
            behavior: HitTestBehavior.opaque,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  )
                ],
              ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.family_restroom_rounded, color: AppColors.primary, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.displayName,
                        style: GoogleFonts.beVietnamPro(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'Vai trò: ${item.relationship}',
                        style: GoogleFonts.beVietnamPro(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          _buildPermissionBadge('Tâm trạng', item.canViewMood),
                          const SizedBox(width: 6),
                          _buildPermissionBadge('Lịch hẹn', item.canViewAppointments),
                        ],
                      ),
                      if (item.lastUsedAt != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Hoạt động cuối: ${DateFormat('dd/MM/yyyy HH:mm').format(item.lastUsedAt!.toLocal())}',
                          style: GoogleFonts.beVietnamPro(
                            fontSize: 11,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                  onPressed: () => _onRevokeGrant(context, cubit, item),
                ),
              ],
            ),
          ),
          );
        },
      );
    }

    return const SizedBox();
  }

  Widget _buildPermissionBadge(String label, bool isGranted) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isGranted ? Colors.green.shade50 : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isGranted ? Colors.green.shade200 : Colors.grey.shade300,
        ),
      ),
      child: Text(
        label,
        style: GoogleFonts.beVietnamPro(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: isGranted ? Colors.green.shade800 : Colors.grey.shade500,
        ),
      ),
    );
  }

  void _showErrorSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  void _onEditGrant(BuildContext context, FamilyCubit cubit, FamilyGrantModel grant) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return _EditGrantBottomSheet(
          grant: grant,
          cubit: cubit,
        );
      },
    );
  }
}

class _EditGrantBottomSheet extends StatefulWidget {
  final FamilyGrantModel grant;
  final FamilyCubit cubit;

  const _EditGrantBottomSheet({
    required this.grant,
    required this.cubit,
  });

  @override
  State<_EditGrantBottomSheet> createState() => _EditGrantBottomSheetState();
}

class _EditGrantBottomSheetState extends State<_EditGrantBottomSheet> {
  late final TextEditingController _nameController;
  late String _relationship;
  late bool _canViewMood;
  late bool _canViewAppointments;
  late bool _canViewBabyTracking;
  late bool _canViewPostpartumHealth;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.grant.displayName);
    _relationship = widget.grant.relationship;
    if (_relationship != 'SPOUSE' && _relationship != 'GRANDPARENT' && _relationship != 'OTHER') {
      _relationship = 'OTHER';
    }
    _canViewMood = widget.grant.canViewMood;
    _canViewAppointments = widget.grant.canViewAppointments;
    _canViewBabyTracking = widget.grant.canViewBabyTracking;
    _canViewPostpartumHealth = widget.grant.canViewPostpartumHealth;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '✏️ Chỉnh sửa quyền truy cập',
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              
              // Display name input
              Text(
                'Tên hiển thị người thân',
                style: GoogleFonts.beVietnamPro(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _nameController,
                style: GoogleFonts.beVietnamPro(fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'Ví dụ: Bố bé Đậu, Ông ngoại...',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                validator: (val) => val == null || val.trim().isEmpty ? 'Vui lòng nhập tên hiển thị' : null,
              ),
              const SizedBox(height: 16),

              // Relationship dropdown
              Text(
                'Vai trò / Quan hệ',
                style: GoogleFonts.beVietnamPro(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                value: _relationship,
                items: [
                  DropdownMenuItem(value: 'SPOUSE', child: Text('Chồng / Vợ', style: GoogleFonts.beVietnamPro(fontSize: 14))),
                  DropdownMenuItem(value: 'GRANDPARENT', child: Text('Ông / Bà', style: GoogleFonts.beVietnamPro(fontSize: 14))),
                  DropdownMenuItem(value: 'OTHER', child: Text('Người thân khác', style: GoogleFonts.beVietnamPro(fontSize: 14))),
                ],
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _relationship = val);
                  }
                },
                decoration: InputDecoration(
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 16),

              // Permissions Checklist
              Text(
                'Quyền hạn thông tin chia sẻ',
                style: GoogleFonts.beVietnamPro(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              
              CheckboxListTile(
                title: Text('Nhật ký bé yêu', style: GoogleFonts.beVietnamPro(fontSize: 14)),
                value: _canViewBabyTracking,
                onChanged: (val) => setState(() => _canViewBabyTracking = val ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: AppColors.primary,
              ),
              CheckboxListTile(
                title: Text('Tâm trạng mẹ', style: GoogleFonts.beVietnamPro(fontSize: 14)),
                value: _canViewMood,
                onChanged: (val) => setState(() => _canViewMood = val ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: AppColors.primary,
              ),
              CheckboxListTile(
                title: Text('Sức khỏe sau sinh', style: GoogleFonts.beVietnamPro(fontSize: 14)),
                value: _canViewPostpartumHealth,
                onChanged: (val) => setState(() => _canViewPostpartumHealth = val ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: AppColors.primary,
              ),
              CheckboxListTile(
                title: Text('Lịch hẹn & nhắc nhở', style: GoogleFonts.beVietnamPro(fontSize: 14)),
                value: _canViewAppointments,
                onChanged: (val) => setState(() => _canViewAppointments = val ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: AppColors.primary,
              ),

              const SizedBox(height: 24),
              
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: Text('Huỷ', style: GoogleFonts.beVietnamPro(fontSize: 14, color: AppColors.textSecondary)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () {
                        if (_formKey.currentState?.validate() ?? false) {
                          widget.cubit.updateGrant(
                            id: widget.grant.id,
                            displayName: _nameController.text.trim(),
                            relationship: _relationship,
                            canViewMood: _canViewMood,
                            canViewAppointments: _canViewAppointments,
                            canViewBabyTracking: _canViewBabyTracking,
                            canViewPostpartumHealth: _canViewPostpartumHealth,
                          );
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Đang cập nhật quyền truy cập...', style: GoogleFonts.beVietnamPro()),
                              backgroundColor: AppColors.primary,
                            ),
                          );
                        }
                      },
                      child: Text('Cập nhật', style: GoogleFonts.beVietnamPro(fontSize: 14, color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
