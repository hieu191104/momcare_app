import 'package:flutter/material.dart';
import 'dart:async';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../data/repositories/subscription_repository_impl.dart';
import 'package:url_launcher/url_launcher.dart';

class SubscriptionPackagesScreen extends StatefulWidget {
  const SubscriptionPackagesScreen({super.key});

  @override
  State<SubscriptionPackagesScreen> createState() => _SubscriptionPackagesScreenState();
}

class _SubscriptionPackagesScreenState extends State<SubscriptionPackagesScreen> {
  bool _loading = true;
  String _currentPlan = 'FREE';
  DateTime? _expiryDate;
  String? _error;
  bool _actionLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadSubscriptionStatus();
    });
  }

  Future<void> _loadSubscriptionStatus() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final repo = sl<SubscriptionRepositoryImpl>();
      final status = await repo.getSubscriptionStatus();
      if (mounted) {
        setState(() {
          _currentPlan = (status['subscriptionType'] ?? 'FREE').toString().toUpperCase();
          final expiryStr = status['subscriptionExpiry'];
          if (expiryStr != null) {
            _expiryDate = DateTime.tryParse(expiryStr.toString());
          } else {
            _expiryDate = null;
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString().replaceAll('Exception: ', '');
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Future<void> _handleUpgrade(String planType, int durationMonths) async {
    setState(() {
      _actionLoading = true;
    });
    _showLoadingDialog();
    try {
      final repo = sl<SubscriptionRepositoryImpl>();
      if (planType == 'FREE') {
        final result = await repo.upgradeSubscription(planType, durationMonths);
        
        // Close loading dialog
        if (mounted) Navigator.pop(context);

        setState(() {
          _currentPlan = (result['subscriptionType'] ?? planType).toString().toUpperCase();
          final expiryStr = result['subscriptionExpiry'];
          if (expiryStr != null) {
            _expiryDate = DateTime.tryParse(expiryStr.toString());
          } else {
            _expiryDate = null;
          }
        });

        _showStatusDialog(
          title: 'Thành công! 🎉',
          message: 'Tài khoản của bạn đã được cập nhật lên gói $planType thành công.',
          isSuccess: true,
        );
      } else {
        // Create PayOS payment link
        final result = await repo.createPayment(
          planType,
          durationMonths,
          returnUrl: 'momcare://payment-result?status=success',
          cancelUrl: 'momcare://payment-result?status=cancelled',
        );
        
        // Close loading dialog
        if (mounted) Navigator.pop(context);

        final checkoutUrl = result['checkoutUrl']?.toString();
        final orderCode = result['orderCode']?.toString();

        if (checkoutUrl == null || orderCode == null) {
          throw 'Không thể khởi tạo liên kết thanh toán từ PayOS.';
        }

        // Launch payment URL
        final uri = Uri.parse(checkoutUrl);
        try {
          final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
          if (!launched) {
            await launchUrl(uri, mode: LaunchMode.inAppWebView);
          }
        } catch (_) {
          try {
            await launchUrl(uri, mode: LaunchMode.platformDefault);
          } catch (e) {
            throw 'Không thể mở liên kết thanh toán: ${e.toString()}';
          }
        }

        // Show verification dialog
        if (mounted) {
          _showPaymentVerifyDialog(orderCode, planType);
        }
      }
    } catch (e) {
      // Close loading dialog
      if (mounted) Navigator.pop(context);

      _showStatusDialog(
        title: 'Thất bại ❌',
        message: e.toString().replaceAll('Exception: ', ''),
        isSuccess: false,
      );
    } finally {
      setState(() {
        _actionLoading = false;
      });
    }
  }

  void _showPaymentVerifyDialog(String orderCode, String planType) {
    showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => _PayOSVerifyDialog(
        orderCode: orderCode,
        planType: planType,
      ),
    ).then((result) async {
      if (result == 'SUCCESS') {
        await _loadSubscriptionStatus();
        _showStatusDialog(
          title: 'Thành công! 🎉',
          message: 'Giao dịch thành công! Tài khoản của bạn đã được nâng cấp lên gói $planType.',
          isSuccess: true,
        );
      } else if (result == 'CANCELLED') {
        _showStatusDialog(
          title: 'Thất bại ❌',
          message: 'Giao dịch này đã bị huỷ hoặc hết hạn.',
          isSuccess: false,
        );
      }
    });
  }

  void _showLoadingDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: Card(
          elevation: 8,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 32, vertical: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: AppColors.primary),
                SizedBox(height: 16),
                Text(
                  'Đang xử lý nâng cấp gói...',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showStatusDialog({
    required String title,
    required String message,
    required bool isSuccess,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        content: Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 14),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            style: ElevatedButton.styleFrom(
              backgroundColor: isSuccess ? AppColors.success : AppColors.error,
              minimumSize: const Size(120, 44),
            ),
            child: const Text('OK', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return '';
    return DateFormat('HH:mm dd/MM/yyyy').format(dt.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Gói Dịch Vụ'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded, size: 20),
          onPressed: () => Navigator.pop(context, _currentPlan),
        ),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline_rounded,
                            color: AppColors.error, size: 48),
                        const SizedBox(height: 12),
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _loadSubscriptionStatus,
                          child: const Text('Thử lại'),
                        ),
                      ],
                    ),
                  ),
                )
              : SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Current Status Banner
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppColors.primary.withOpacity(0.2),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withOpacity(0.1),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.verified_user_rounded,
                                color: AppColors.primary,
                                size: 28,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'GÓI HIỆN TẠI CỦA BẠN',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.primary,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Gói $_currentPlan',
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  if (_expiryDate != null) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      'Hết hạn: ${_formatDate(_expiryDate)}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Promo Code Card
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.grey.shade200),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.03),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.primarySoft,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.card_giftcard_rounded,
                                color: AppColors.primary,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: const [
                                  Text(
                                    'Bạn có mã quà tặng?',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    'Nhập mã để đổi gói Premium/Plus',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ElevatedButton(
                              onPressed: () => _showRedeemPromoDialog(),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                minimumSize: const Size(0, 40),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                elevation: 0,
                              ),
                              child: const Text(
                                'Nhập mã',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      const Text(
                        'Nâng cấp trải nghiệm cùng MomCare AI 🌸',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Package Cards
                      _buildPlanCard(
                        name: 'GÓI FREE',
                        price: '0đ',
                        period: 'Vĩnh viễn',
                        desc: 'Phù hợp để trải nghiệm việc ghi chép nhật ký của bé.',
                        features: [
                          'Nhật ký bé: Sữa, ngủ, ăn dặm',
                          'Tự động chạy AI nhận xét cuối ngày (23:59)',
                          'Truy cập kiến thức cơ bản',
                          'Kết nối tối đa 1 người thân',
                        ],
                        planType: 'FREE',
                        icon: Icons.timer_outlined,
                        gradient: const LinearGradient(
                          colors: [Color(0xFFE0E0E0), Color(0xFFF5F5F5)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        accentColor: Colors.grey.shade600,
                      ),
                      const SizedBox(height: 16),

                      _buildPlanCard(
                        name: 'GÓI PREMIUM',
                        price: '99.000đ',
                        period: '/ Tháng',
                        desc: 'Hỗ trợ đắc lực cho các mẹ bận rộn cần phản hồi AI tức thời.',
                        features: [
                          'Phân tích AI Gemini tức thời khi ghi log',
                          'AI Chatbot Hỏi nhanh: 30 câu/ngày',
                          'Phân tích biểu đồ sức khỏe mẹ & bé',
                          'Kết nối tối đa 3 người thân cùng xem',
                          'Bài đăng cộng đồng kèm ảnh & tags',
                        ],
                        planType: 'PREMIUM',
                        icon: Icons.auto_awesome_rounded,
                        tag: 'PHỔ BIẾN',
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFF80AB), Color(0xFFE91E8C)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        accentColor: AppColors.primary,
                      ),
                      const SizedBox(height: 16),

                      _buildPlanCard(
                        name: 'GÓI PLUS',
                        price: '149.000đ',
                        period: '/ Tháng',
                        desc: 'Chăm sóc toàn diện, không giới hạn quyền lực của AI.',
                        features: [
                          'Phân tích AI Gemini tức thời không giới hạn',
                          'AI Chatbot Hỏi nhanh: KHÔNG GIỚI HẠN',
                          'Xuất báo cáo PDF sức khỏe (tuần/tháng)',
                          'Kết nối không giới hạn người thân',
                          'Hỗ trợ ưu tiên và Badge nổi bật',
                        ],
                        planType: 'PLUS',
                        icon: Icons.workspace_premium_rounded,
                        tag: 'TỐT NHẤT',
                        gradient: const LinearGradient(
                          colors: [Color(0xFF3F51B5), Color(0xFF1A237E)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        accentColor: const Color(0xFF3F51B5),
                      ),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
    );
  }

  Widget _buildPlanCard({
    required String name,
    required String price,
    required String period,
    required String desc,
    required List<String> features,
    required String planType,
    required IconData icon,
    String? tag,
    required Gradient gradient,
    required Color accentColor,
  }) {
    final bool isCurrent = _currentPlan == planType;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isCurrent ? accentColor : Colors.grey.shade200,
          width: isCurrent ? 2.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: accentColor.withOpacity(isCurrent ? 0.15 : 0.04),
            blurRadius: isCurrent ? 20 : 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Icon and Name
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: accentColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(icon, color: accentColor, size: 22),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      name,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: accentColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Pricing
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      price,
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      period,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Description
                Text(
                  desc,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                const Divider(height: 1, color: AppColors.border),
                const SizedBox(height: 16),

                // Feature checkmarks
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: features
                      .map((f) => Padding(
                            padding: const EdgeInsets.only(bottom: 10.0),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.check_circle_rounded,
                                  color: accentColor,
                                  size: 16,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    f,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary,
                                      height: 1.3,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 12),

                // Button Actions
                if (isCurrent)
                  Container(
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.check, color: Colors.grey, size: 16),
                        SizedBox(width: 6),
                        Text(
                          'Gói hiện tại của bạn',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  )
                else if (planType == 'FREE')
                  OutlinedButton(
                    onPressed: _actionLoading ? null : () => _handleUpgrade('FREE', 0),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: BorderSide(color: Colors.grey.shade400),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text(
                      'Trở về gói miễn phí',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  )
                else
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ElevatedButton(
                        onPressed: _actionLoading ? null : () => _handleUpgrade(planType, 1),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: accentColor,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(
                          'Đăng ký 1 tháng',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton(
                        onPressed: _actionLoading ? null : () => _handleUpgrade(planType, 12),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: BorderSide(color: accentColor.withOpacity(0.5)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(
                          'Đăng ký 1 năm (Tiết kiệm)',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: accentColor,
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          if (tag != null)
            Positioned(
              top: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: accentColor,
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(16),
                  ),
                ),
                child: Text(
                  tag,
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _showRedeemPromoDialog() {
    final textController = TextEditingController();
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setDialogState) {
          bool redeeming = false;
          String? redeemError;

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: const Row(
              children: [
                Icon(Icons.card_giftcard_rounded, color: AppColors.primary),
                SizedBox(width: 10),
                Text(
                  'Nhập mã quà tặng',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Nhập mã kích hoạt gói PREMIUM hoặc PLUS do MomCare cấp để nâng cấp tài khoản của bạn.',
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: textController,
                  autofocus: true,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                    hintText: 'VÍ DỤ: MOMCAREPREMIUM',
                    hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.primary, width: 2),
                    ),
                  ),
                  onChanged: (val) {
                    final upper = val.toUpperCase();
                    if (upper != val) {
                      textController.value = textController.value.copyWith(
                        text: upper,
                        selection: TextSelection.collapsed(offset: upper.length),
                      );
                    }
                  },
                ),
                if (redeemError != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    redeemError!,
                    style: const TextStyle(color: AppColors.error, fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ],
                if (redeeming) ...[
                  const SizedBox(height: 16),
                  const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: redeeming ? null : () => Navigator.pop(dialogCtx),
                child: const Text('Hủy', style: TextStyle(color: AppColors.textSecondary)),
              ),
              ElevatedButton(
                onPressed: redeeming
                    ? null
                    : () async {
                        final code = textController.text.trim();
                        if (code.isEmpty) {
                          setDialogState(() {
                            redeemError = 'Vui lòng nhập mã quà tặng.';
                          });
                          return;
                        }

                        setDialogState(() {
                          redeeming = true;
                          redeemError = null;
                        });

                        try {
                          final repo = sl<SubscriptionRepositoryImpl>();
                          final res = await repo.redeemPromoCode(code);
                          
                          Navigator.pop(dialogCtx);
                          await _loadSubscriptionStatus();
                          
                          final String msg = res['message'] ?? 'Kích hoạt mã thành công!';
                          _showStatusDialog(
                            title: 'Thành công! 🎉',
                            message: msg,
                            isSuccess: true,
                          );
                        } catch (e) {
                          setDialogState(() {
                            redeemError = e.toString().replaceAll('Exception: ', '');
                          });
                        } finally {
                          setDialogState(() {
                            redeeming = false;
                          });
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Áp dụng', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PayOSVerifyDialog extends StatefulWidget {
  final String orderCode;
  final String planType;

  const _PayOSVerifyDialog({
    required this.orderCode,
    required this.planType,
  });

  @override
  State<_PayOSVerifyDialog> createState() => _PayOSVerifyDialogState();
}

class _PayOSVerifyDialogState extends State<_PayOSVerifyDialog> {
  bool _verifying = false;
  String? _verifyError;
  Timer? _autoPollTimer;

  @override
  void initState() {
    super.initState();
    _autoPollTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      _checkStatus(isAuto: true);
    });
  }

  @override
  void dispose() {
    _autoPollTimer?.cancel();
    super.dispose();
  }

  Future<void> _checkStatus({bool isAuto = false}) async {
    if (_verifying) return;
    if (!isAuto) {
      setState(() {
        _verifying = true;
        _verifyError = null;
      });
    }

    try {
      final repo = sl<SubscriptionRepositoryImpl>();
      final status = await repo.checkPaymentStatus(widget.orderCode);
      final statusStr = (status['status'] ?? '').toString().toUpperCase();

      if (statusStr == 'SUCCESS') {
        _autoPollTimer?.cancel();
        if (mounted) {
          Navigator.pop(context, 'SUCCESS');
        }
      } else if (statusStr == 'CANCELLED') {
        _autoPollTimer?.cancel();
        if (mounted) {
          Navigator.pop(context, 'CANCELLED');
        }
      } else {
        if (!isAuto) {
          setState(() {
            _verifyError = 'Hệ thống chưa nhận được thanh toán. Vui lòng chuyển khoản đúng số tiền và nội dung, rồi thử lại.';
          });
        }
      }
    } catch (e) {
      if (!isAuto) {
        setState(() {
          _verifyError = 'Lỗi kết nối: ${e.toString().replaceAll('Exception: ', '')}';
        });
      }
    } finally {
      if (mounted && !isAuto) {
        setState(() {
          _verifying = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text(
        'Thanh toán PayOS 💳',
        textAlign: TextAlign.center,
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'MomCare đang mở trang thanh toán ngân hàng.\nSau khi chuyển khoản thành công, hệ thống sẽ tự động cập nhật hoặc bạn có thể nhấn nút bên dưới để kiểm tra.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, height: 1.4),
          ),
          if (_verifyError != null) ...[
            const SizedBox(height: 12),
            Text(
              _verifyError!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.error, fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2),
              ),
              const SizedBox(width: 10),
              Text(
                'Đang tự động kiểm tra...',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade500, fontStyle: FontStyle.italic),
              ),
            ],
          ),
        ],
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ElevatedButton(
              onPressed: _verifying ? null : () => _checkStatus(isAuto: false),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.success,
                minimumSize: const Size(220, 44),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: _verifying
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                  : const Text('Kiểm tra thanh toán thủ công', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _verifying ? null : () => Navigator.pop(context),
              child: const Text(
                'Đóng / Quay lại',
                style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
