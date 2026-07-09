import '../../domain/entities/chat_entities.dart';

DateTime _parseUtcDateTime(String dateStr) {
  if (!dateStr.endsWith('Z') && !dateStr.contains('+')) {
    return DateTime.parse('${dateStr}Z').toLocal();
  }
  return DateTime.parse(dateStr).toLocal();
}

class ParticipantModel {
  final String userId;
  final String name;
  final String? avatarUrl;

  ParticipantModel({required this.userId, required this.name, this.avatarUrl});

  factory ParticipantModel.fromJson(Map<String, dynamic> json) {
    return ParticipantModel(
      userId: json['userId'] ?? '',
      name: json['name'] ?? '',
      avatarUrl: json['avatarUrl'],
    );
  }

  ParticipantEntity toEntity() =>
      ParticipantEntity(userId: userId, name: name, avatarUrl: avatarUrl);
}

class ConversationModel {
  final String id;
  final List<ParticipantModel> participants;
  final String? lastMessagePreview;
  final DateTime? lastMessageAt;
  final int unreadCount;
  final DateTime createdAt;

  ConversationModel({
    required this.id,
    required this.participants,
    this.lastMessagePreview,
    this.lastMessageAt,
    required this.unreadCount,
    required this.createdAt,
  });

  factory ConversationModel.fromJson(Map<String, dynamic> json) {
    return ConversationModel(
      id: json['id'] ?? '',
      participants: (json['participants'] as List? ?? [])
          .map((p) => ParticipantModel.fromJson(p))
          .toList(),
      lastMessagePreview: json['lastMessagePreview'],
      lastMessageAt: json['lastMessageAt'] != null
          ? _parseUtcDateTime(json['lastMessageAt'])
          : null,
      unreadCount: json['unreadCount'] ?? 0,
      createdAt: _parseUtcDateTime(json['createdAt']),
    );
  }

  ConversationEntity toEntity() => ConversationEntity(
        id: id,
        participants: participants.map((p) => p.toEntity()).toList(),
        lastMessagePreview: lastMessagePreview,
        lastMessageAt: lastMessageAt,
        unreadCount: unreadCount,
        createdAt: createdAt,
      );
}

class ChatMessageModel {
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

  ChatMessageModel({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.senderName,
    this.senderAvatarUrl,
    required this.content,
    required this.messageType,
    required this.isRead,
    required this.sentAt,
    required this.isRecalled,
    this.editedAt,
    this.replyToMessageId,
    this.replyToContent,
    this.replyToSenderName,
  });

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) {
    return ChatMessageModel(
      id: json['id'] ?? '',
      conversationId: json['conversationId'] ?? '',
      senderId: json['senderId'] ?? '',
      senderName: json['senderName'] ?? '',
      senderAvatarUrl: json['senderAvatarUrl'],
      content: json['content'] ?? '',
      messageType: json['messageType'] ?? 'TEXT',
      isRead: json['isRead'] ?? false,
      sentAt: _parseUtcDateTime(json['sentAt']),
      isRecalled: json['isRecalled'] ?? false,
      editedAt: json['editedAt'] != null ? _parseUtcDateTime(json['editedAt']) : null,
      replyToMessageId: json['replyToMessageId'],
      replyToContent: json['replyToContent'],
      replyToSenderName: json['replyToSenderName'],
    );
  }

  ChatMessageEntity toEntity() => ChatMessageEntity(
        id: id,
        conversationId: conversationId,
        senderId: senderId,
        senderName: senderName,
        senderAvatarUrl: senderAvatarUrl,
        content: content,
        messageType: messageType,
        isRead: isRead,
        sentAt: sentAt,
        isRecalled: isRecalled,
        editedAt: editedAt,
        replyToMessageId: replyToMessageId,
        replyToContent: replyToContent,
        replyToSenderName: replyToSenderName,
      );
}
