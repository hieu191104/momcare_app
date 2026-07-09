import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/services/app_event_bus.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/services/analytics_service.dart';
import '../../../../data/repositories/subscription_repository_impl.dart';
import '../../../../data/repositories/knowledge_repository_impl.dart';
import '../../profile/subscription_packages_screen.dart';
import '../../knowledge/cubit/knowledge_cubit.dart';
import '../../knowledge/screens/article_detail_screen.dart';

class AiChatbotScreen extends StatefulWidget {
  const AiChatbotScreen({super.key});

  @override
  State<AiChatbotScreen> createState() => _AiChatbotScreenState();
}

class _AiChatbotScreenState extends State<AiChatbotScreen> {
  final TextEditingController _messageCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  final List<_ChatMessage> _messages = [];
  final Map<String, String> _actionStatuses = {}; // actionId -> 'pending' | 'loading' | 'confirmed' | 'rejected' | 'error'
  
  bool _loading = true;
  bool _sending = false;
  String _subPlan = 'FREE';
  int? _remainingQueries;
  String? _error;
  String _conversationId = '';

  @override
  void initState() {
    super.initState();
    // Default welcome message
    _messages.add(
      _ChatMessage(
        text: 'Xin chào mẹ! Em là Bác sĩ AI hỗ trợ từ MomCare. Mẹ có câu hỏi nào về chế độ dinh dưỡng, giấc ngủ hay sức khỏe của mẹ và bé yêu cần em giải đáp không ạ? 🌸',
        isUser: false,
        time: DateTime.now(),
      ),
    );
    _loadStatus();
    sl<AnalyticsService>().trackEvent('view_chatbot');
  }

  @override
  void dispose() {
    _messageCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadStatus() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repo = sl<SubscriptionRepositoryImpl>();
      final data = await repo.getSubscriptionStatus();
      final plan = (data['subscriptionType'] ?? 'FREE').toString().toUpperCase();
      if (!mounted) return;
      setState(() {
        _subPlan = plan;
        if (plan == 'PREMIUM') {
          _remainingQueries = 30; // Default count, updated on ask API call response
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Future<void> _sendMessage() async {
    final text = _messageCtrl.text.trim();
    if (text.isEmpty || _sending) return;

    _messageCtrl.clear();
    setState(() {
      _messages.add(_ChatMessage(text: text, isUser: true, time: DateTime.now()));
      _sending = true;
      _error = null;
    });
    _scrollToBottom();

    sl<AnalyticsService>().trackEvent('ask_chatbot', {'length': text.length});

    try {
      final repo = sl<SubscriptionRepositoryImpl>();
      
      // Map history to backend format
      final historyPayload = _messages.map((m) => {
        'role': m.isUser ? 'user' : 'model',
        'content': m.text,
      }).toList();

      final result = await repo.askAiAgent(
        message: text,
        conversationId: _conversationId,
        history: historyPayload,
      );
      
      final reply = result['reply']?.toString() ?? 'Không nhận được phản hồi.';
      final newConvId = result['conversationId']?.toString() ?? '';
      final pendingAction = result['pendingAction'] as Map<String, dynamic>?;
      final action = result['action'] as Map<String, dynamic>?;
      final metadata = result['metadata'] as Map<String, dynamic>?;

      if (!mounted) return;
      setState(() {
        if (newConvId.isNotEmpty) {
          _conversationId = newConvId;
        }
        _messages.add(_ChatMessage(
          text: reply,
          isUser: false,
          time: DateTime.now(),
          pendingAction: pendingAction,
          action: action,
        ));
        
        if (metadata != null && metadata['remainingQueries'] != null) {
          _remainingQueries = int.tryParse(metadata['remainingQueries'].toString());
        }
      });
    } catch (e) {
      final errStr = e.toString();
      String userFriendlyError = 'Lỗi hệ thống, vui lòng thử lại sau.';
      
      if (errStr.contains('LIMIT_EXHAUSTED')) {
        _remainingQueries = 0;
        userFriendlyError = 'Bạn đã hết lượt hỏi hôm nay. Vui lòng nâng cấp gói PLUS để trò chuyện vô hạn!';
      } else if (errStr.contains('UPGRADE_REQUIRED')) {
        userFriendlyError = 'Gói hiện tại của bạn không hỗ trợ tính năng này. Vui lòng nâng cấp!';
      } else {
        userFriendlyError = errStr.replaceAll('Exception: ', '');
      }

      if (!mounted) return;
      setState(() {
        _error = userFriendlyError;
      });
    } finally {
      if (mounted) {
        setState(() {
          _sending = false;
        });
        _scrollToBottom();
      }
    }
  }

  Future<void> _handleConfirmAction(
    String actionId,
    String toolName,
    Map<String, dynamic> args,
    bool confirmed,
    String displayText,
  ) async {
    setState(() {
      _actionStatuses[actionId] = 'loading';
    });

    try {
      final repo = sl<SubscriptionRepositoryImpl>();
      if (!confirmed) {
        await repo.confirmAiAction(toolName: toolName, args: args, confirmed: false);
        if (!mounted) return;
        setState(() {
          _actionStatuses[actionId] = 'rejected';
          _messages.add(_ChatMessage(
            text: '❌ Đã hủy yêu cầu: $displayText',
            isUser: false,
            time: DateTime.now(),
          ));
        });
        _scrollToBottom();
        return;
      }

      final res = await repo.confirmAiAction(toolName: toolName, args: args, confirmed: true);
      if (!mounted) return;
      if (res['success'] == true) {
        final data = res['data'] as Map<String, dynamic>?;
        final detailsMsg = data?['message'] ?? data?['Message'] ?? res['message'] ?? 'Đã thực hiện hành động thành công.';
        
        // Fire global events to update other screens without manual reloading
        if (toolName == 'action__create_reminder') {
          AppEventBus().fire(AppointmentUpdatedEvent());
        } else if (toolName == 'action__log_baby_feeding' || toolName == 'action__log_baby_sleep') {
          AppEventBus().fire(TrackingUpdatedEvent());
        }

        setState(() {
          _actionStatuses[actionId] = 'confirmed';
          _messages.add(_ChatMessage(
            text: '✅ $detailsMsg\n($displayText)',
            isUser: false,
            time: DateTime.now(),
          ));
        });
        _scrollToBottom();
        
        // Navigation redirect check
        final actionType = data?['actionType'] ?? data?['ActionType'];
        if (actionType == 'NAVIGATE') {
          final payload = data?['payload'] ?? data?['Payload'];
          final pageUrl = (payload?['pageUrl'] ?? payload?['PageUrl'])?.toString() ?? '';
          if (pageUrl.isNotEmpty) {
            _performNavigation(context, pageUrl);
          }
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(detailsMsg.toString()),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        setState(() {
          _actionStatuses[actionId] = 'error';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(res['message']?.toString() ?? 'Xác nhận hành động thất bại.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _actionStatuses[actionId] = 'error';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi: ${e.toString()}')),
      );
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _performNavigation(BuildContext context, String url) {
    if (url.contains('/app/kien-thuc/detail')) {
      final uri = Uri.parse(url);
      final id = uri.queryParameters['id'] ?? '';
      if (id.isNotEmpty) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => BlocProvider(
              create: (_) => KnowledgeCubit(sl<KnowledgeRepositoryImpl>()),
              child: ArticleDetailScreen(articleId: id),
            ),
          ),
        );
      }
    } else if (url.contains('/app/goi-dich-vu')) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const SubscriptionPackagesScreen()),
      ).then((_) {
        if (mounted) {
          _loadStatus();
        }
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Đang chuyển hướng tới $url'),
          backgroundColor: AppColors.primary,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Bác sĩ AI 🤖'),
        actions: [
          if (!_loading && _subPlan != 'FREE')
            Padding(
              padding: const EdgeInsets.only(right: 16.0),
              child: GestureDetector(
                onTap: () async {
                  final newPlan = await Navigator.push<String>(
                    context,
                    MaterialPageRoute(builder: (_) => const SubscriptionPackagesScreen()),
                  );
                  if (newPlan != null && mounted) {
                    _loadStatus();
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.primary.withValues(alpha: 0.15)),
                  ),
                  child: Text(
                    _subPlan == 'PLUS'
                        ? 'Gói PLUS'
                        : ' PREMIUM' + (_remainingQueries != null ? ' ($_remainingQueries/30)' : ''),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : _subPlan == 'FREE'
              ? _buildLockScreen()
              : _buildChatScreen(),
    );
  }

  Widget _buildLockScreen() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 30),
          Center(
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: AppColors.primarySoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.lock_outline_rounded,
                color: AppColors.primary,
                size: 64,
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Bác sĩ AI Hỏi nhanh 🩺',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Trò chuyện trực tiếp 1-1 với AI Gemini để nhận tư vấn sức khỏe, dinh dưỡng và chế độ ngủ nghỉ khoa học cho bé ngay lập tức.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 32),
          
          // Benefits list
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.grey.shade100),
            ),
            child: const Column(
              children: [
                _BenefitRow(text: 'Phản hồi cực nhanh trong vòng 3 giây'),
                SizedBox(height: 14),
                _BenefitRow(text: 'Dành riêng cho gói Premium (30 câu/ngày)'),
                SizedBox(height: 14),
                _BenefitRow(text: 'Hỏi đáp không giới hạn ở gói Plus'),
              ],
            ),
          ),
          const SizedBox(height: 48),

          ElevatedButton.icon(
            onPressed: () async {
              final newPlan = await Navigator.push<String>(
                context,
                MaterialPageRoute(builder: (_) => const SubscriptionPackagesScreen()),
              );
              if (newPlan != null && mounted) {
                _loadStatus();
              }
            },
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 54),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            icon: const Icon(Icons.workspace_premium_rounded, size: 20),
            label: const Text('Nâng cấp gói ngay'),
          ),
        ],
      ),
    );
  }

  Widget _buildChatScreen() {
    return Column(
      children: [
        // Message list
        Expanded(
          child: ListView.builder(
            controller: _scrollCtrl,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            itemCount: _messages.length,
            itemBuilder: (ctx, i) {
              final msg = _messages[i];
              if (!msg.isUser && (msg.pendingAction != null || msg.action != null)) {
                String status = 'pending';
                if (msg.pendingAction != null) {
                  final pa = msg.pendingAction!;
                  final actionId = (pa['id'] ?? pa['Id'])?.toString() ?? '';
                  status = _actionStatuses[actionId] ?? 'pending';
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _ChatBubble(message: msg),
                    if (msg.pendingAction != null) ...[
                      _buildConfirmActionCard(msg.pendingAction!, status),
                    ],
                    if (msg.action != null) ...[
                      _buildActionCard(msg.action!),
                    ],
                    const SizedBox(height: 12),
                  ],
                );
              }
              return _ChatBubble(message: msg);
            },
          ),
        ),

        if (_sending)
          const Padding(
            padding: EdgeInsets.only(left: 16.0, bottom: 8),
            child: Row(
              children: [
                SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                ),
                SizedBox(width: 8),
                Text(
                  'Bác sĩ AI đang trả lời...',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),

        if (_error != null)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.error.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.error.withValues(alpha: 0.2)),
            ),
            child: Column(
              children: [
                Text(
                  _error!,
                  style: const TextStyle(color: AppColors.error, fontSize: 12, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                if (_error!.contains('hạn mức') || _error!.contains('nâng cấp') || _error!.contains('hết lượt')) ...[
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () async {
                      final newPlan = await Navigator.push<String>(
                        context,
                        MaterialPageRoute(builder: (_) => const SubscriptionPackagesScreen()),
                      );
                      if (newPlan != null && mounted) {
                        setState(() {
                          _error = null;
                        });
                        _loadStatus();
                      }
                    },
                    icon: const Icon(Icons.workspace_premium_rounded, color: AppColors.error, size: 16),
                    label: const Text(
                      'Nâng cấp lên gói PLUS ngay 🚀',
                      style: TextStyle(
                        color: AppColors.error,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

        // Bottom input bar
        Container(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, -3),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _messageCtrl,
                  maxLines: null,
                  style: const TextStyle(fontSize: 13.5, color: AppColors.textPrimary, fontWeight: FontWeight.w500),
                  decoration: InputDecoration(
                    hintText: 'Mẹ cần hỏi bác sĩ AI điều gì?...',
                    filled: true,
                    fillColor: AppColors.primarySoft,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onSubmitted: (_) => _sendMessage(),
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: _sendMessage,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.send_rounded, color: Colors.white, size: 18),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildConfirmActionCard(Map<String, dynamic> pa, String status) {
    final tool = (pa['tool'] ?? pa['Tool'])?.toString() ?? '';
    final displayText = (pa['displayText'] ?? pa['DisplayText'])?.toString() ?? '';
    final args = Map<String, dynamic>.from(pa['args'] ?? pa['Args'] ?? {});
    final actionId = (pa['id'] ?? pa['Id'])?.toString() ?? '';

    if (status == 'confirmed') {
      return Container(
        margin: const EdgeInsets.only(left: 16, bottom: 12, right: 16),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.green.shade50,
          border: Border.all(color: Colors.green.shade200),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.green, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Đã thực hiện: $displayText',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.green.shade800,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (status == 'rejected') {
      return Container(
        margin: const EdgeInsets.only(left: 16, bottom: 12, right: 16),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          border: Border.all(color: Colors.grey.shade200),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            const Icon(Icons.cancel_rounded, color: Colors.grey, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Đã từ chối: $displayText',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade700,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(left: 16, bottom: 12, right: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.15)),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Yêu cầu xác nhận hành động ⚡',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              if (status == 'loading')
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primarySoft.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.05)),
            ),
            child: Text(
              displayText,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (status == 'pending')
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => _handleConfirmAction(actionId, tool, args, false, displayText),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  ),
                  child: const Text(
                    'Từ chối',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () => _handleConfirmAction(actionId, tool, args, true, displayText),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    minimumSize: const Size(0, 0),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'Xác nhận',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            )
        ],
      ),
    );
  }

  Widget _buildActionCard(Map<String, dynamic> action) {
    final actionType = (action['actionType'] ?? action['ActionType'])?.toString().toUpperCase() ?? '';
    final payload = Map<String, dynamic>.from(action['payload'] ?? action['Payload'] ?? {});

    if (actionType == 'NAVIGATE') {
      final pageUrl = (payload['pageUrl'] ?? payload['PageUrl'])?.toString() ?? '';
      final reason = (payload['reason'] ?? payload['Reason'])?.toString() ?? 'Chuyển hướng màn hình';
      if (pageUrl.isEmpty) return const SizedBox.shrink();

      return Container(
        margin: const EdgeInsets.only(left: 16, bottom: 12, right: 16),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.15)),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                color: AppColors.primarySoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.near_me_rounded, color: AppColors.primary, size: 16),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    reason,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              onPressed: () => _performNavigation(context, pageUrl),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                minimumSize: const Size(0, 0),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Đi tiếp ➔',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      );
    }

    if (actionType == 'SUGGEST_UPGRADE') {
      final name = (payload['name'] ?? payload['Name'])?.toString() ?? 'PREMIUM';
      final price = (payload['price'] ?? payload['Price'])?.toString() ?? '';

      return Container(
        margin: const EdgeInsets.only(left: 16, bottom: 12, right: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFFFECEF), Color(0xFFFFF5F6)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.workspace_premium_rounded, color: AppColors.primary, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Gợi ý nâng cấp gói $name 🌟',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            if (price.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                'Chỉ với $price',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () async {
                final newPlan = await Navigator.push<String>(
                  context,
                  MaterialPageRoute(builder: (_) => const SubscriptionPackagesScreen()),
                );
                if (newPlan != null && mounted) {
                  _loadStatus();
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                minimumSize: const Size(double.infinity, 38),
              ),
              child: const Text(
                'Nâng cấp ngay 🚀',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }
}

class _ChatMessage {
  final String text;
  final bool isUser;
  final DateTime time;
  final Map<String, dynamic>? pendingAction;
  final Map<String, dynamic>? action;

  const _ChatMessage({
    required this.text,
    required this.isUser,
    required this.time,
    this.pendingAction,
    this.action,
  });
}

class _ArticleLink {
  final String id;
  final String title;
  const _ArticleLink({required this.id, required this.title});
}

class _ChatBubble extends StatelessWidget {
  final _ChatMessage message;
  const _ChatBubble({required this.message});

  List<_ArticleLink> _extractArticleLinks(String text) {
    final List<_ArticleLink> list = [];
    final regExp = RegExp(r'\[([^\]]+)\]\(([^)]+)\)');
    final matches = regExp.allMatches(text);
    for (final m in matches) {
      final linkText = m.group(1) ?? '';
      final url = m.group(2) ?? '';
      if (url.contains('/app/kien-thuc/detail')) {
        final uri = Uri.parse(url);
        final id = uri.queryParameters['id'] ?? '';
        if (id.isNotEmpty) {
          final title = linkText
              .replaceAll('**', '')
              .replaceAll('Đến trang xem chi tiết bài viết:', '')
              .trim();
          list.add(_ArticleLink(id: id, title: title));
        }
      }
    }
    return list;
  }

  String _cleanText(String text) {
    // Hide markdown links from main body text
    return text.replaceAll(RegExp(r'\[([^\]]+)\]\(([^)]+)\)'), '').trim();
  }

  @override
  Widget build(BuildContext context) {
    final links = _extractArticleLinks(message.text);
    final cleanedText = _cleanText(message.text);

    return Align(
      alignment: message.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Column(
        crossAxisAlignment: message.isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            margin: const EdgeInsets.only(bottom: 4),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: message.isUser ? AppColors.primary : Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(16),
                topRight: const Radius.circular(16),
                bottomLeft: Radius.circular(message.isUser ? 16 : 0),
                bottomRight: Radius.circular(message.isUser ? 0 : 16),
              ),
              border: message.isUser ? null : Border.all(color: Colors.grey.shade200),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Text(
              cleanedText,
              style: TextStyle(
                fontSize: 13,
                color: message.isUser ? Colors.white : AppColors.textPrimary,
                height: 1.4,
              ),
            ),
          ),
          if (!message.isUser && links.isNotEmpty)
            ...links.map((link) => _buildArticleLinkCard(context, link)),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildArticleLinkCard(BuildContext context, _ArticleLink link) {
    return Container(
      margin: const EdgeInsets.only(top: 6, bottom: 4),
      constraints: const BoxConstraints(maxWidth: 290),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => BlocProvider(
                  create: (_) => KnowledgeCubit(sl<KnowledgeRepositoryImpl>()),
                  child: ArticleDetailScreen(articleId: link.id),
                ),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                    color: AppColors.primarySoft,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.menu_book_rounded, color: AppColors.primary, size: 14),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'BÀI VIẾT TỪ MOMCARE',
                        style: TextStyle(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                          letterSpacing: 0.3,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        link.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_ios_rounded, size: 10, color: AppColors.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BenefitRow extends StatelessWidget {
  final String text;
  const _BenefitRow({required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.check_circle_rounded, color: AppColors.primary, size: 18),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
