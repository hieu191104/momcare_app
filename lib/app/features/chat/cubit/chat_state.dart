import 'package:equatable/equatable.dart';
import '../../../../domain/entities/chat_entities.dart';

// ── Conversation List States ───────────────────────────────

abstract class ConversationState extends Equatable {
  const ConversationState();
  @override
  List<Object?> get props => [];
}

class ConversationInitial extends ConversationState {
  const ConversationInitial();
}

class ConversationLoading extends ConversationState {
  const ConversationLoading();
}

class ConversationsLoaded extends ConversationState {
  final List<ConversationEntity> conversations;
  const ConversationsLoaded(this.conversations);
  @override
  List<Object?> get props => [conversations];
}

class ConversationError extends ConversationState {
  final String message;
  const ConversationError(this.message);
  @override
  List<Object?> get props => [message];
}

// ── Chat Room States ───────────────────────────────────────

abstract class ChatState extends Equatable {
  const ChatState();
  @override
  List<Object?> get props => [];
}

class ChatInitial extends ChatState {
  const ChatInitial();
}

class ChatLoading extends ChatState {
  const ChatLoading();
}

class ChatLoaded extends ChatState {
  final List<ChatMessageEntity> messages;
  final bool hasMore;
  final bool isSending;
  final bool isTyping;

  const ChatLoaded({
    required this.messages,
    required this.hasMore,
    this.isSending = false,
    this.isTyping = false,
  });

  ChatLoaded copyWith({List<ChatMessageEntity>? messages, bool? isSending, bool? hasMore, bool? isTyping}) {
    return ChatLoaded(
      messages: messages ?? this.messages,
      hasMore: hasMore ?? this.hasMore,
      isSending: isSending ?? this.isSending,
      isTyping: isTyping ?? this.isTyping,
    );
  }

  @override
  List<Object?> get props => [messages, hasMore, isSending, isTyping];
}

class ChatError extends ChatState {
  final String message;
  const ChatError(this.message);
  @override
  List<Object?> get props => [message];
}
