import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../../../../core/theme/app_theme.dart';
import '../../../../core/storage/token_storage.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../domain/entities/chat_entities.dart';
import '../cubit/chat_cubit.dart';
import '../cubit/chat_state.dart';

class ChatRoomScreen extends StatefulWidget {
  final String conversationId;
  final String recipientName;
  final String? recipientAvatar;

  const ChatRoomScreen({
    super.key,
    required this.conversationId,
    required this.recipientName,
    this.recipientAvatar,
  });

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  late final String _currentUserId;

  ChatMessageEntity? _replyingToMessage;
  ChatMessageEntity? _editingMessage;

  Timer? _typingDebounce;
  bool _isTypingSent = false;

  @override
  void initState() {
    super.initState();
    _currentUserId = sl<TokenStorage>().userId ?? '';
    context.read<ChatCubit>().openConversation(widget.conversationId);
    _scrollController.addListener(_onScroll);
    _messageController.addListener(_onTextChanged);
  }

  void _onScroll() {
    if (_scrollController.position.pixels == _scrollController.position.minScrollExtent) {
      context.read<ChatCubit>().loadMoreMessages();
    }
  }

  void _onTextChanged() {
    if (_editingMessage != null) return; // Không báo typing khi đang sửa
    if (_messageController.text.trim().isNotEmpty && !_isTypingSent) {
      _isTypingSent = true;
      context.read<ChatCubit>().sendTyping(true);
    }
    _typingDebounce?.cancel();
    _typingDebounce = Timer(const Duration(seconds: 2), () {
      if (_isTypingSent) {
        _isTypingSent = false;
        context.read<ChatCubit>().sendTyping(false);
      }
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage() async {
    final content = _messageController.text.trim();
    if (content.isEmpty) return;

    if (_editingMessage != null) {
      final msgId = _editingMessage!.id;
      setState(() {
        _editingMessage = null;
        _messageController.clear();
      });
      await context.read<ChatCubit>().editMessage(msgId, content);
      return;
    }

    final replyId = _replyingToMessage?.id;
    setState(() {
      _replyingToMessage = null;
    });

    _messageController.clear();
    context.read<ChatCubit>().sendTyping(false);

    final success = await context.read<ChatCubit>().sendMessage(content, replyToMessageId: replyId);
    if (!success) {
      _messageController.text = content;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Không thể gửi tin nhắn. Vui lòng kiểm tra kết nối!'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } else {
      _scrollToBottom();
    }
  }

  void _startReply(ChatMessageEntity msg) {
    setState(() {
      _editingMessage = null;
      _replyingToMessage = msg;
    });
  }

  void _startEdit(ChatMessageEntity msg) {
    setState(() {
      _replyingToMessage = null;
      _editingMessage = msg;
      _messageController.text = msg.content;
    });
  }

  void _cancelEditOrReply() {
    setState(() {
      _replyingToMessage = null;
      _editingMessage = null;
      _messageController.clear();
    });
  }

  @override
  void dispose() {
    _messageController.removeListener(_onTextChanged);
    _messageController.dispose();
    _scrollController.dispose();
    _typingDebounce?.cancel();
    context.read<ChatCubit>().closeConversation();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded, color: AppColors.textPrimary, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.primaryPastel,
              backgroundImage: widget.recipientAvatar != null
                  ? NetworkImage(widget.recipientAvatar!)
                  : null,
              child: widget.recipientAvatar == null
                  ? Text(
                      widget.recipientName.isNotEmpty
                          ? widget.recipientName[0].toUpperCase()
                          : '?',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.recipientName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: AppColors.textPrimary,
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                  const Text(
                    'Đang hoạt động',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.success,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: BlocBuilder<ChatCubit, ChatState>(
              builder: (context, state) {
                if (state is ChatLoading) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  );
                }

                if (state is ChatError) {
                  return Center(
                    child: Text(
                      state.message,
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  );
                }

                if (state is ChatLoaded) {
                  WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());

                  if (state.messages.isEmpty) {
                    return const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('👋', style: TextStyle(fontSize: 48)),
                          const SizedBox(height: 16),
                          Text(
                            'Hãy bắt đầu cuộc trò chuyện!',
                            style: TextStyle(color: AppColors.textSecondary, fontSize: 16),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    itemCount: state.messages.length + (state.isTyping ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == state.messages.length && state.isTyping) {
                        return Padding(
                          padding: const EdgeInsets.only(left: 40, top: 4, bottom: 8),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              '${widget.recipientName} đang nhập...',
                              style: const TextStyle(
                                fontSize: 12,
                                fontStyle: FontStyle.italic,
                                color: AppColors.textHint,
                              ),
                            ),
                          ),
                        );
                      }

                      final msg = state.messages[index];
                      final isMe = msg.senderId == _currentUserId;
                      final showAvatar = !isMe &&
                          (index == 0 ||
                              state.messages[index - 1].senderId != msg.senderId);

                      return _MessageBubble(
                        message: msg,
                        isMe: isMe,
                        showAvatar: showAvatar,
                        onReply: _startReply,
                        onEdit: _startEdit,
                        onRecall: (m) => context.read<ChatCubit>().recallMessage(m.id),
                      );
                    },
                  );
                }

                return const SizedBox();
              },
            ),
          ),

          // Context bars (Reply preview or Edit preview)
          if (_replyingToMessage != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: Colors.grey.shade100,
              child: Row(
                children: [
                  const Icon(Icons.reply_rounded, color: AppColors.primary, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Đang trả lời ${_replyingToMessage!.senderName}',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.primary),
                        ),
                        Text(
                          _replyingToMessage!.isRecalled ? 'Tin nhắn đã bị thu hồi' : _replyingToMessage!.content,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: _cancelEditOrReply,
                  ),
                ],
              ),
            ),

          if (_editingMessage != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: AppColors.primaryPastel,
              child: Row(
                children: [
                  const Icon(Icons.edit_rounded, color: AppColors.primary, size: 20),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Đang chỉnh sửa tin nhắn của bạn',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.primary),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: _cancelEditOrReply,
                  ),
                ],
              ),
            ),

          // Input bar
          Container(
            color: Colors.white,
            child: SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 10,
                      offset: const Offset(0, -3),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: TextField(
                          controller: _messageController,
                          maxLines: null,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: InputDecoration(
                            hintText: _editingMessage != null ? 'Sửa tin nhắn...' : 'Nhập tin nhắn...',
                            border: InputBorder.none,
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                          ),
                          onSubmitted: (_) => _sendMessage(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    GestureDetector(
                      onTap: _sendMessage,
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          gradient: AppColors.primaryGradient,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.4),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Icon(
                          _editingMessage != null ? Icons.check_rounded : Icons.send_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Message Bubble Widget ──────────────────────────────────

class _MessageBubble extends StatelessWidget {
  final ChatMessageEntity message;
  final bool isMe;
  final bool showAvatar;
  final Function(ChatMessageEntity) onReply;
  final Function(ChatMessageEntity) onEdit;
  final Function(ChatMessageEntity) onRecall;

  const _MessageBubble({
    required this.message,
    required this.isMe,
    required this.showAvatar,
    required this.onReply,
    required this.onEdit,
    required this.onRecall,
  });

  void _showOptions(BuildContext context) {
    if (message.isRecalled) return;

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.reply_rounded, color: AppColors.primary),
                title: const Text('Trả lời'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  onReply(message);
                },
              ),
              if (isMe) ...[
                ListTile(
                  leading: const Icon(Icons.edit_outlined, color: AppColors.primary),
                  title: const Text('Sửa tin nhắn'),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    onEdit(message);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.delete_outline_rounded, color: Colors.red),
                  title: const Text('Thu hồi', style: TextStyle(color: Colors.red)),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    onRecall(message);
                  },
                ),
              ],
              ListTile(
                leading: const Icon(Icons.copy_rounded, color: AppColors.textSecondary),
                title: const Text('Sao chép tin nhắn'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  Clipboard.setData(ClipboardData(text: message.content));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Đã sao chép vào bộ nhớ tạm')),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPress: () => _showOptions(context),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (!isMe) ...[
              if (showAvatar)
                CircleAvatar(
                  radius: 16,
                  backgroundColor: AppColors.primaryPastel,
                  backgroundImage: message.senderAvatarUrl != null
                      ? NetworkImage(message.senderAvatarUrl!)
                      : null,
                  child: message.senderAvatarUrl == null
                      ? Text(
                          message.senderName.isNotEmpty
                              ? message.senderName[0].toUpperCase()
                              : '?',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        )
                      : null,
                )
              else
                const SizedBox(width: 32),
              const SizedBox(width: 8),
            ],

            Flexible(
              child: Column(
                crossAxisAlignment:
                    isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.72,
                    ),
                    decoration: BoxDecoration(
                      gradient: isMe && !message.isRecalled ? AppColors.primaryGradient : null,
                      color: isMe
                          ? (message.isRecalled ? Colors.grey.shade300 : null)
                          : Colors.white,
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(18),
                        topRight: const Radius.circular(18),
                        bottomLeft: Radius.circular(isMe ? 18 : 4),
                        bottomRight: Radius.circular(isMe ? 4 : 18),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: (isMe ? AppColors.primary : Colors.black)
                              .withValues(alpha: 0.08),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Trích dẫn reply (Quote preview)
                        if (message.replyToMessageId != null) ...[
                          Container(
                            margin: const EdgeInsets.only(bottom: 6),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: isMe
                                  ? Colors.white.withValues(alpha: 0.15)
                                  : Colors.grey.shade200,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  message.replyToSenderName ?? 'Người dùng',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 11,
                                    color: isMe ? Colors.white70 : AppColors.primary,
                                  ),
                                ),
                                Text(
                                  message.replyToContent ?? '',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: isMe ? Colors.white60 : AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],

                        // Content
                        Text(
                          message.content,
                          style: TextStyle(
                            color: isMe
                                ? (message.isRecalled ? AppColors.textSecondary : Colors.white)
                                : (message.isRecalled ? AppColors.textHint : AppColors.textPrimary),
                            fontSize: 15,
                            height: 1.4,
                            fontStyle: message.isRecalled ? FontStyle.italic : null,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        timeago.format(message.sentAt, locale: 'vi'),
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.textHint,
                        ),
                      ),
                      if (message.editedAt != null && !message.isRecalled) ...[
                        const SizedBox(width: 4),
                        const Text(
                          '• Đã sửa',
                          style: TextStyle(
                            fontSize: 10,
                            color: AppColors.textHint,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                      if (isMe) ...[
                        const SizedBox(width: 4),
                        Icon(
                          message.isRead
                              ? Icons.done_all_rounded
                              : Icons.done_rounded,
                          size: 12,
                          color: message.isRead ? AppColors.primary : AppColors.textHint,
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),

            if (isMe) const SizedBox(width: 4),
          ],
        ),
      ),
    );
  }
}
