import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/services/chat_hub_service.dart';
import '../../../../data/models/chat_models.dart';
import '../../../../data/repositories/chat_repository.dart';
import '../../../../domain/entities/chat_entities.dart';
import 'chat_state.dart';

class ChatCubit extends Cubit<ChatState> {
  final ChatRepository _repository;
  final ChatHubService _hubService;

  String? _currentConversationId;
  List<ChatMessageEntity> _messages = [];
  int _page = 1;
  bool _hasMore = true;
  static const int _pageSize = 30;

  StreamSubscription? _messageSubscription;
  StreamSubscription? _readSubscription;
  StreamSubscription? _recalledSubscription;
  StreamSubscription? _editedSubscription;
  StreamSubscription? _typingSubscription;

  ChatCubit(this._repository, this._hubService) : super(const ChatInitial());

  // ── Open Chat Room ─────────────────────────────────────────

  Future<void> openConversation(String conversationId) async {
    _currentConversationId = conversationId;
    _messages = [];
    _page = 1;
    _hasMore = true;

    emit(const ChatLoading());

    // Kết nối SignalR và join group
    try {
      await _hubService.connect();
      await _hubService.joinConversation(conversationId);
    } catch (e) {
      debugPrint('[ChatCubit] Error connecting to SignalR: $e');
    }

    // Lắng nghe tin nhắn mới
    _messageSubscription?.cancel();
    _messageSubscription = _hubService.onMessageReceived.listen((msgMap) {
      if (msgMap['conversationId']?.toString().toLowerCase() == conversationId.toLowerCase()) {
        try {
          final message = ChatMessageModel.fromJson(msgMap).toEntity();
          // Kiểm tra trùng tin nhắn tránh duplicate
          if (!_messages.any((m) => m.id == message.id)) {
            _messages = [..._messages, message];
            if (state is ChatLoaded) {
              emit((state as ChatLoaded).copyWith(messages: List.unmodifiable(_messages)));
            }
          }
        } catch (e) {
          debugPrint('[ChatCubit] Error parsing message: $e');
        }
      }
    });

    // Lắng nghe read receipts
    _readSubscription?.cancel();
    _readSubscription = _hubService.onMessagesRead.listen((data) {
      if (state is ChatLoaded) {
        final updatedMessages = _messages.map((m) {
          if (!m.isRead) {
            return ChatMessageEntity(
              id: m.id,
              conversationId: m.conversationId,
              senderId: m.senderId,
              senderName: m.senderName,
              senderAvatarUrl: m.senderAvatarUrl,
              content: m.content,
              messageType: m.messageType,
              isRead: true,
              sentAt: m.sentAt,
              isRecalled: m.isRecalled,
              editedAt: m.editedAt,
              replyToMessageId: m.replyToMessageId,
              replyToContent: m.replyToContent,
              replyToSenderName: m.replyToSenderName,
            );
          }
          return m;
        }).toList();
        _messages = updatedMessages;
        emit((state as ChatLoaded).copyWith(messages: List.unmodifiable(_messages)));
      }
    });

    // Lắng nghe tin nhắn bị thu hồi
    _recalledSubscription?.cancel();
    _recalledSubscription = _hubService.onMessageRecalled.listen((msgMap) {
      final msgId = msgMap['id']?.toString();
      if (msgId != null) {
        final index = _messages.indexWhere((m) => m.id == msgId);
        if (index != -1) {
          final oldMsg = _messages[index];
          final recalledMsg = ChatMessageEntity(
            id: oldMsg.id,
            conversationId: oldMsg.conversationId,
            senderId: oldMsg.senderId,
            senderName: oldMsg.senderName,
            senderAvatarUrl: oldMsg.senderAvatarUrl,
            content: 'Tin nhắn đã bị thu hồi',
            messageType: oldMsg.messageType,
            isRead: oldMsg.isRead,
            sentAt: oldMsg.sentAt,
            isRecalled: true,
            editedAt: oldMsg.editedAt,
            replyToMessageId: oldMsg.replyToMessageId,
            replyToContent: oldMsg.replyToContent,
            replyToSenderName: oldMsg.replyToSenderName,
          );
          _messages = [..._messages]..[index] = recalledMsg;
          if (state is ChatLoaded) {
            emit((state as ChatLoaded).copyWith(messages: List.unmodifiable(_messages)));
          }
        }
      }
    });

    // Lắng nghe tin nhắn đã sửa
    _editedSubscription?.cancel();
    _editedSubscription = _hubService.onMessageEdited.listen((msgMap) {
      final msgId = msgMap['id']?.toString();
      if (msgId != null) {
        final index = _messages.indexWhere((m) => m.id == msgId);
        if (index != -1) {
          final oldMsg = _messages[index];
          final editedMsg = ChatMessageEntity(
            id: oldMsg.id,
            conversationId: oldMsg.conversationId,
            senderId: oldMsg.senderId,
            senderName: oldMsg.senderName,
            senderAvatarUrl: oldMsg.senderAvatarUrl,
            content: msgMap['content'] ?? oldMsg.content,
            messageType: oldMsg.messageType,
            isRead: oldMsg.isRead,
            sentAt: oldMsg.sentAt,
            isRecalled: oldMsg.isRecalled,
            editedAt: msgMap['editedAt'] != null ? DateTime.parse(msgMap['editedAt']).toLocal() : DateTime.now(),
            replyToMessageId: oldMsg.replyToMessageId,
            replyToContent: oldMsg.replyToContent,
            replyToSenderName: oldMsg.replyToSenderName,
          );
          _messages = [..._messages]..[index] = editedMsg;
          if (state is ChatLoaded) {
            emit((state as ChatLoaded).copyWith(messages: List.unmodifiable(_messages)));
          }
        }
      }
    });

    // Lắng nghe đang gõ chữ (typing indicator)
    _typingSubscription?.cancel();
    _typingSubscription = _hubService.onUserTyping.listen((data) {
      if (data['conversationId']?.toString().toLowerCase() == conversationId.toLowerCase()) {
        final typingUserId = data['userId']?.toString();
        // Không hiển thị đang gõ nếu là chính mình
        if (typingUserId != null && state is ChatLoaded) {
          final isTyping = data['isTyping'] as bool? ?? false;
          emit((state as ChatLoaded).copyWith(isTyping: isTyping));
        }
      }
    });

    // Load lịch sử tin nhắn
    await _loadMessages();

    // Mark as read
    try {
      await _hubService.markRead(conversationId);
    } catch (e) {
      debugPrint('[ChatCubit] Error marking messages as read: $e');
    }
  }

  Future<void> _loadMessages() async {
    try {
      final newMessages = await _repository.getMessages(
        _currentConversationId!,
        page: _page,
        pageSize: _pageSize,
      );

      // Tránh duplicate tin nhắn cũ/mới
      final existingIds = _messages.map((m) => m.id).toSet();
      final filteredNew = newMessages.where((m) => !existingIds.contains(m.id)).toList();

      _messages = [...filteredNew, ..._messages];
      _hasMore = newMessages.length >= _pageSize;
      if (_hasMore) _page++;

      emit(ChatLoaded(
        messages: List.unmodifiable(_messages),
        hasMore: _hasMore,
        isTyping: state is ChatLoaded ? (state as ChatLoaded).isTyping : false,
      ));
    } catch (e) {
      emit(ChatError(e.toString().replaceAll('Exception: ', '')));
    }
  }

  Future<void> loadMoreMessages() async {
    if (!_hasMore || state is! ChatLoaded) return;
    await _loadMessages();
  }

  // ── Send Message ──────────────────────────────────────────

  Future<bool> sendMessage(String content, {String? replyToMessageId}) async {
    if (_currentConversationId == null || content.trim().isEmpty) return false;

    try {
      await _hubService.sendMessage(
        _currentConversationId!,
        content.trim(),
        replyToMessageId: replyToMessageId,
      );
      return true;
    } catch (e) {
      debugPrint('[ChatCubit] Send failed: $e');
      return false;
    }
  }

  // ── Recall Message ────────────────────────────────────────

  Future<void> recallMessage(String messageId) async {
    try {
      await _hubService.recallMessage(messageId);
    } catch (e) {
      debugPrint('[ChatCubit] Recall failed: $e');
    }
  }

  // ── Edit Message ──────────────────────────────────────────

  Future<void> editMessage(String messageId, String newContent) async {
    try {
      await _hubService.editMessage(messageId, newContent.trim());
    } catch (e) {
      debugPrint('[ChatCubit] Edit failed: $e');
    }
  }

  // ── Send Typing ───────────────────────────────────────────

  Future<void> sendTyping(bool isTyping) async {
    if (_currentConversationId != null) {
      try {
        await _hubService.sendTyping(_currentConversationId!, isTyping);
      } catch (_) {}
    }
  }

  // ── Close ─────────────────────────────────────────────────

  Future<void> closeConversation() async {
    if (_currentConversationId != null) {
      await _hubService.leaveConversation(_currentConversationId!);
    }
    _messageSubscription?.cancel();
    _readSubscription?.cancel();
    _recalledSubscription?.cancel();
    _editedSubscription?.cancel();
    _typingSubscription?.cancel();
    _currentConversationId = null;
    _messages = [];
  }

  @override
  Future<void> close() async {
    await closeConversation();
    return super.close();
  }
}
