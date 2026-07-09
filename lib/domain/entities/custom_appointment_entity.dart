class CustomAppointmentEntity {
  final String id;
  final String userId;
  final String title;
  final String? description;
  final DateTime appointmentDate;
  final String? location;
  final String category;
  final bool isCompleted;
  final String? resultNotes;
  final bool isNotified;
  final DateTime? createdAt;
  final bool isDaily;

  CustomAppointmentEntity({
    required this.id,
    required this.userId,
    required this.title,
    this.description,
    required this.appointmentDate,
    this.location,
    required this.category,
    required this.isCompleted,
    this.resultNotes,
    required this.isNotified,
    this.createdAt,
    required this.isDaily,
  });

  factory CustomAppointmentEntity.fromJson(Map<String, dynamic> json) {
    return CustomAppointmentEntity(
      id: json['id'] ?? '',
      userId: json['userId'] ?? '',
      title: json['title'] ?? '',
      description: json['description'],
      appointmentDate: json['appointmentDate'] != null
          ? DateTime.parse(json['appointmentDate'])
          : DateTime.now(),
      location: json['location'],
      category: json['category'] ?? 'KHÁC',
      isCompleted: json['isCompleted'] ?? false,
      resultNotes: json['resultNotes'],
      isNotified: json['isNotified'] ?? false,
      createdAt: json['createdAt'] != null ? DateTime.parse(json['createdAt']) : null,
      isDaily: json['isDaily'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'title': title,
      'description': description,
      'appointmentDate': appointmentDate.toIso8601String(),
      'location': location,
      'category': category,
      'isCompleted': isCompleted,
      'resultNotes': resultNotes,
      'isNotified': isNotified,
      'isDaily': isDaily,
    };
  }
}
