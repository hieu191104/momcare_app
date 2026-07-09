import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/storage/token_storage.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../data/repositories/family_repository_impl.dart';
import '../../../../data/models/family_models.dart';
import '../cubit/family_dashboard_cubit.dart';
import 'family_login_screen.dart';
import 'family_dashboard_screen.dart';

class LinkedFamilyTab extends StatefulWidget {
  const LinkedFamilyTab({super.key});

  @override
  State<LinkedFamilyTab> createState() => _LinkedFamilyTabState();
}

class _LinkedFamilyTabState extends State<LinkedFamilyTab> {
  final _codeController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  late final TokenStorage _tokenStorage;
  bool _connecting = false;
  int _heartsSent = 0;
  bool _isHeartBeating = false;

  @override
  void initState() {
    super.initState();
    _tokenStorage = sl<TokenStorage>();
    _checkAndAutoConnect();
  }

  Future<void> _checkAndAutoConnect() async {
    setState(() => _connecting = true);
    try {
      final repo = sl<FamilyRepositoryImpl>();
      final grants = await repo.getConnectedGrants();
      if (grants.isNotEmpty) {
        final ConnectedGrantModel activeGrant = grants.first;
        final response = await repo.getFamilyTokenForGrant(activeGrant.grantId);

        final List<String> activePermissions = [];
        if (response.permissions.viewMood) activePermissions.add('viewMood');
        if (response.permissions.viewAppointments) activePermissions.add('viewAppointments');
        if (response.permissions.viewBabyTracking) activePermissions.add('viewBabyTracking');
        if (response.permissions.viewPostpartumHealth) activePermissions.add('viewPostpartumHealth');

        await _tokenStorage.saveLinkedFamilySession(
          accessToken: response.accessToken,
          refreshToken: response.refreshToken,
          familyDisplayName: response.familyDisplayName,
          motherFullName: response.motherFullName,
          relationship: response.relationship,
          permissions: activePermissions,
        );
        debugPrint('[LinkedFamilyTab] Connected to Mother: ${response.motherFullName}');
      } else {
        await _tokenStorage.clearLinkedFamilySession();
        debugPrint('[LinkedFamilyTab] No active connection on server, cleared local session.');
      }
    } catch (e) {
      debugPrint('[LinkedFamilyTab] Auto-connect check error: $e');
      if (!_tokenStorage.hasLinkedFamilySession) {
        await _tokenStorage.clearLinkedFamilySession();
      }
    } finally {
      if (mounted) {
        setState(() => _connecting = false);
      }
    }
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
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

  Future<void> _connectFamily() async {
    if (!_formKey.currentState!.validate()) return;
    
    setState(() => _connecting = true);
    try {
      final code = _codeController.text.trim();
      final userId = _tokenStorage.userId;
      
      final repo = sl<FamilyRepositoryImpl>();
      final response = await repo.loginFamily(code, familyUserId: userId);
      
      final List<String> activePermissions = [];
      if (response.permissions.viewMood) activePermissions.add('viewMood');
      if (response.permissions.viewAppointments) activePermissions.add('viewAppointments');
      if (response.permissions.viewBabyTracking) activePermissions.add('viewBabyTracking');
      if (response.permissions.viewPostpartumHealth) activePermissions.add('viewPostpartumHealth');

      await _tokenStorage.saveLinkedFamilySession(
        accessToken: response.accessToken,
        refreshToken: response.refreshToken,
        familyDisplayName: response.familyDisplayName,
        motherFullName: response.motherFullName,
        relationship: response.relationship,
        permissions: activePermissions,
      );
      
      _codeController.clear();
      _showSnackBar('Đã kết nối thành công với Mẹ ${response.motherFullName}! 👨‍👩‍👧', isError: false);
    } catch (e) {
      _showSnackBar(e.toString().replaceAll('Exception: ', ''), isError: true);
    } finally {
      if (mounted) {
        setState(() => _connecting = false);
      }
    }
  }

  Future<void> _disconnectFamily(BuildContext context) async {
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
        debugPrint('[LinkedFamilyTab] Self revoke failed: $e');
      }
      await _tokenStorage.clearLinkedFamilySession();
      setState(() {});
    }
  }

  void _showSnackBar(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: GoogleFonts.beVietnamPro(color: Colors.white),
              ),
            ),
          ],
        ),
        backgroundColor: isError ? Colors.red.shade800 : FamilyColors.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_connecting) {
      return const Scaffold(
        backgroundColor: FamilyColors.background,
        body: Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(FamilyColors.primary),
          ),
        ),
      );
    }

    final hasLinked = _tokenStorage.hasLinkedFamilySession;

    if (!hasLinked) {
      return _buildConnectForm();
    }

    return FamilyDashboardScreen(
      onDisconnected: () {
        setState(() {});
      },
    );
  }

  Widget _buildConnectForm() {
    return Scaffold(
      backgroundColor: FamilyColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Kết nối Gia đình',
          style: GoogleFonts.beVietnamPro(
            fontWeight: FontWeight.w700,
            color: FamilyColors.textPrimary,
          ),
        ),
        centerTitle: true,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: FamilyColors.backgroundGradient,
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 24),
                  Center(
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        gradient: FamilyColors.primaryGradient,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: FamilyColors.primary.withValues(alpha: 0.25),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.people_alt_rounded,
                          color: Colors.white,
                          size: 38,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Text(
                    'Đồng hành cùng Mẹ 👨‍👩‍👧',
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: FamilyColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Nhập mã liên kết gồm 6 chữ số được Mẹ bầu chia sẻ để theo dõi và hỗ trợ chăm sóc sức khỏe của Mẹ ngay trên tài khoản của bạn.',
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 14,
                      color: FamilyColors.textSecondary,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 36),
                  
                  // Input Card
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: FamilyColors.primaryPastel.withValues(alpha: 0.6),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'MÃ TRUY CẬP CỦA MẸ',
                          style: GoogleFonts.beVietnamPro(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: FamilyColors.textSecondary,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _codeController,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.beVietnamPro(
                            fontSize: 32,
                            fontWeight: FontWeight.w700,
                            color: FamilyColors.textPrimary,
                            letterSpacing: 8,
                          ),
                          enabled: !_connecting,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: InputDecoration(
                            counterText: '',
                            hintText: '000000',
                            hintStyle: GoogleFonts.beVietnamPro(
                              color: Colors.grey.shade300,
                              letterSpacing: 8,
                            ),
                            fillColor: FamilyColors.background,
                            filled: true,
                            contentPadding: const EdgeInsets.symmetric(vertical: 18),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: const BorderSide(color: FamilyColors.border, width: 1.5),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: const BorderSide(color: FamilyColors.primary, width: 2),
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Vui lòng nhập mã kết nối.';
                            }
                            if (value.trim().length != 6) {
                              return 'Mã kết nối phải gồm 6 chữ số.';
                            }
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 36),
                  
                  // Submit Button
                  ElevatedButton(
                    onPressed: _connecting ? null : _connectFamily,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: FamilyColors.primary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 56),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 0,
                    ),
                    child: _connecting
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : Text(
                            'Kết nối ngay',
                            style: GoogleFonts.beVietnamPro(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildConnectionHeaderCard() {
    final familyDisplayName = _tokenStorage.linkedFamilyDisplayName ?? 'Người thân';
    final relationship = _tokenStorage.linkedFamilyRelationship ?? 'Gia đình';
    final motherFullName = _tokenStorage.linkedMotherFullName ?? 'Mẹ bầu';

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

    final moodData = state.mood;
    if (moodData == null || !moodData.hasData) {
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

    final list = state.reminders ?? [];

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCardTitle('Lịch hẹn của Mẹ', Icons.calendar_month_outlined),
          const SizedBox(height: 16),
          if (list.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24.0),
              child: Center(
                child: Text(
                  'Mẹ không có lịch hẹn sắp tới nào.',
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
              itemCount: list.length,
              separatorBuilder: (context, index) => const Divider(height: 24),
              itemBuilder: (context, index) {
                final item = list[index];
                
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

    final summaryResponse = state.babySummary;
    final list = summaryResponse?.items ?? [];

    if (list.isEmpty) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.all(20),
        decoration: _cardDecoration(),
        child: Column(
          children: [
            _buildCardTitle('Nhật ký Bé yêu', Icons.baby_changing_station_rounded),
            const SizedBox(height: 20),
            Text(
              'Mẹ chưa cập nhật nhật ký của bé hôm nay.',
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

    // Get the latest summary
    final latest = list.first;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCardTitle('Nhật ký Bé yêu', Icons.baby_changing_station_rounded),
          const SizedBox(height: 16),
          
          // Latest day title
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Tổng hợp ngày: ${DateFormat('dd/MM/yyyy').format(latest.summaryDate.toLocal())}',
                style: GoogleFonts.beVietnamPro(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: FamilyColors.textPrimary,
                ),
              ),
              if (latest.weightKg > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: FamilyColors.primaryPastel,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '⚖️ ${latest.weightKg} kg',
                    style: GoogleFonts.beVietnamPro(
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                      color: FamilyColors.primary,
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
              _buildStatItem('🍼 Lượng sữa', '${latest.totalMilkMl} ml', Colors.blue.shade50, Colors.blue.shade900),
              _buildStatItem('🥣 Ăn dặm', '${latest.totalSolidFoodGram} g', Colors.orange.shade50, Colors.orange.shade900),
              _buildStatItem('😴 Thời gian ngủ', '${(latest.totalSleepMinutes / 60).toStringAsFixed(1)} giờ', Colors.indigo.shade50, Colors.indigo.shade900),
              _buildStatItem('🏃 Vận động', '${latest.totalActivityMinutes} phút', Colors.teal.shade50, Colors.teal.shade900),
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
        ],
      ),
    );
  }

  Widget _buildPostpartumHealthCard(FamilyDashboardLoaded state) {
    if (state.postpartumHealthError != null) {
      return _buildErrorSection('Sức khỏe sau sinh', state.postpartumHealthError!);
    }

    final summary = state.postpartumHealth;
    if (summary == null || summary.totalLogs == 0) {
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
              if (summary.currentWeight != null)
                _buildStatItem('⚖️ Cân nặng', '${summary.currentWeight} kg', Colors.teal.shade50, Colors.teal.shade900)
              else
                _buildStatItem('⚖️ Cân nặng', 'Chưa có', Colors.teal.shade50, Colors.teal.shade900),
              
              _buildStatItem('💧 Lượng nước uống', '${summary.averageFluidIntakeMl} ml', Colors.blue.shade50, Colors.blue.shade900),
              
              if (summary.averageSleepHours != null)
                _buildStatItem('😴 Ngủ trung bình', '${summary.averageSleepHours!.toStringAsFixed(1)} giờ', Colors.indigo.shade50, Colors.indigo.shade900)
              else
                _buildStatItem('😴 Ngủ trung bình', 'Chưa có', Colors.indigo.shade50, Colors.indigo.shade900),
              
              _buildStatItem('📝 Tổng nhật ký', '${summary.totalLogs} lần ghi', Colors.purple.shade50, Colors.purple.shade900),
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
}
