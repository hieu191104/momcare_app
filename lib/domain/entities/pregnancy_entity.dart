class PregnancyStatusEntity {
  final String pregnancyProfileId;
  final int currentWeek;
  final int currentDays;
  final DateTime? expectedDueDate;
  final DateTime? lastPeriodDate;
  final int daysRemaining;
  final String fetalSizeText;
  final String fetalDevelopmentText;

  PregnancyStatusEntity({
    required this.pregnancyProfileId,
    required this.currentWeek,
    required this.currentDays,
    this.expectedDueDate,
    this.lastPeriodDate,
    required this.daysRemaining,
    required this.fetalSizeText,
    required this.fetalDevelopmentText,
  });

  factory PregnancyStatusEntity.fromJson(Map<String, dynamic> json) {
    return PregnancyStatusEntity(
      pregnancyProfileId: json['pregnancyProfileId'] ?? '',
      currentWeek: json['currentWeek'] ?? 1,
      currentDays: json['currentDays'] ?? 0,
      expectedDueDate: json['expectedDueDate'] != null
          ? DateTime.parse(json['expectedDueDate'])
          : null,
      lastPeriodDate: json['lastPeriodDate'] != null
          ? DateTime.parse(json['lastPeriodDate'])
          : null,
      daysRemaining: json['daysRemaining'] ?? 0,
      fetalSizeText: json['fetalSizeText'] ?? '',
      fetalDevelopmentText: json['fetalDevelopmentText'] ?? '',
    );
  }
}

class AppointmentEntity {
  final String id;
  final String pregnancyProfileId;
  final String title;
  final String? description;
  final int weekNumber;
  final DateTime appointmentDate;
  final bool isCompleted;
  final bool isNotified;

  AppointmentEntity({
    required this.id,
    required this.pregnancyProfileId,
    required this.title,
    this.description,
    required this.weekNumber,
    required this.appointmentDate,
    required this.isCompleted,
    required this.isNotified,
  });

  factory AppointmentEntity.fromJson(Map<String, dynamic> json) {
    return AppointmentEntity(
      id: json['id'] ?? '',
      pregnancyProfileId: json['pregnancyProfileId'] ?? '',
      title: json['title'] ?? '',
      description: json['description'],
      weekNumber: json['weekNumber'] ?? 0,
      appointmentDate: DateTime.parse(json['appointmentDate']),
      isCompleted: json['isCompleted'] ?? false,
      isNotified: json['isNotified'] ?? false,
    );
  }
}
