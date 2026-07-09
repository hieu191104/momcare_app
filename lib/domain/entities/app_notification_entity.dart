class AppNotificationEntity {
  final String id;
  final String title;
  final String? body;
  final String notificationType;
  final String? referenceId;
  final bool isRead;
  final DateTime createdAt;

  const AppNotificationEntity({
    required this.id,
    required this.title,
    this.body,
    required this.notificationType,
    this.referenceId,
    required this.isRead,
    required this.createdAt,
  });

  factory AppNotificationEntity.fromJson(Map<String, dynamic> json) {
    final utcDateStr = json['createdAt'] as String;
    final normalizedDateStr = utcDateStr.endsWith('Z') ? utcDateStr : '${utcDateStr}Z';
    return AppNotificationEntity(
      id: json['id'] as String,
      title: json['title'] as String,
      body: json['body'] as String?,
      notificationType: json['notificationType'] as String? ?? 'APPOINTMENT_REMINDER',
      referenceId: json['referenceId'] as String?,
      isRead: json['isRead'] as bool? ?? false,
      createdAt: DateTime.parse(normalizedDateStr).toLocal(),
    );
  }

  AppNotificationEntity copyWith({bool? isRead}) {
    return AppNotificationEntity(
      id: id,
      title: title,
      body: body,
      notificationType: notificationType,
      referenceId: referenceId,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
    );
  }
}
