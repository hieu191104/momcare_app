import 'package:equatable/equatable.dart';

class ParticipantEntity extends Equatable {
  final String userId;
  final String name;
  final String? avatarUrl;

  const ParticipantEntity({
    required this.userId,
    required this.name,
    this.avatarUrl,
  });

  @override
  List<Object?> get props => [userId];
}

class ConversationEntity extends Equatable {
  final String id;
  final List<ParticipantEntity> participants;
  final String? lastMessagePreview;
  final DateTime? lastMessageAt;
  final int unreadCount;
  final DateTime createdAt;

  const ConversationEntity({
    required this.id,
    required this.participants,
    this.lastMessagePreview,
    this.lastMessageAt,
    required this.unreadCount,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [id, unreadCount, lastMessagePreview];
}

class ChatMessageEntity extends Equatable {
  final String id;
  final String conversationId;
  final String senderId;
  final String senderName;
  final String? senderAvatarUrl;
  final String content;
  final String messageType;
  final bool isRead;
  final DateTime sentAt;
  final bool isRecalled;
  final DateTime? editedAt;
  final String? replyToMessageId;
  final String? replyToContent;
  final String? replyToSenderName;

  const ChatMessageEntity({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.senderName,
    this.senderAvatarUrl,
    required this.content,
    required this.messageType,
    required this.isRead,
    required this.sentAt,
    this.isRecalled = false,
    this.editedAt,
    this.replyToMessageId,
    this.replyToContent,
    this.replyToSenderName,
  });

  @override
  List<Object?> get props => [id, isRead, isRecalled, editedAt, content];
}
