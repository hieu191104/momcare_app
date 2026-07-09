// Mom Health & Mental Health DTOs / Models for Flutter

class MomHealthLogModel {
  final String id;
  final String motherId;
  final int? bloodPressureSystolic;
  final int? bloodPressureDiastolic;
  final int? heartRate;
  final double? temperature;
  final double? weight;
  final String? lochiaAmount;
  final String? lochiaColor;
  final int? woundPainLevel;
  final String? mood;
  final int? fluidIntakeMl;
  final double? sleepHours;
  final String? symptoms;
  final String? activities;
  final String? events;
  final String? note;
  final DateTime loggedAt;
  final DateTime createdAt;

  MomHealthLogModel({
    required this.id,
    required this.motherId,
    this.bloodPressureSystolic,
    this.bloodPressureDiastolic,
    this.heartRate,
    this.temperature,
    this.weight,
    this.lochiaAmount,
    this.lochiaColor,
    this.woundPainLevel,
    this.mood,
    this.fluidIntakeMl,
    this.sleepHours,
    this.symptoms,
    this.activities,
    this.events,
    this.note,
    required this.loggedAt,
    required this.createdAt,
  });

  factory MomHealthLogModel.fromJson(Map<String, dynamic> json) {
    return MomHealthLogModel(
      id: (json['id'] ?? json['Id'] ?? '').toString(),
      motherId: (json['motherId'] ?? json['MotherId'] ?? '').toString(),
      bloodPressureSystolic: json['bloodPressureSystolic'] as int? ?? json['BloodPressureSystolic'] as int?,
      bloodPressureDiastolic: json['bloodPressureDiastolic'] as int? ?? json['BloodPressureDiastolic'] as int?,
      heartRate: json['heartRate'] as int? ?? json['HeartRate'] as int?,
      temperature: (json['temperature'] ?? json['Temperature']) != null
          ? double.tryParse((json['temperature'] ?? json['Temperature']).toString())
          : null,
      weight: (json['weight'] ?? json['Weight']) != null
          ? double.tryParse((json['weight'] ?? json['Weight']).toString())
          : null,
      lochiaAmount: (json['lochiaAmount'] ?? json['LochiaAmount'])?.toString(),
      lochiaColor: (json['lochiaColor'] ?? json['LochiaColor'])?.toString(),
      woundPainLevel: json['woundPainLevel'] as int? ?? json['WoundPainLevel'] as int?,
      mood: (json['mood'] ?? json['Mood'])?.toString(),
      fluidIntakeMl: json['fluidIntakeMl'] as int? ?? json['FluidIntakeMl'] as int?,
      sleepHours: (json['sleepHours'] ?? json['SleepHours']) != null
          ? double.tryParse((json['sleepHours'] ?? json['SleepHours']).toString())
          : null,
      symptoms: (json['symptoms'] ?? json['Symptoms'])?.toString(),
      activities: (json['activities'] ?? json['Activities'])?.toString(),
      events: (json['events'] ?? json['Events'])?.toString(),
      note: (json['note'] ?? json['Note'])?.toString(),
      loggedAt: DateTime.parse((json['loggedAt'] ?? json['LoggedAt'] ?? DateTime.now().toString()).toString()),
      createdAt: DateTime.parse((json['createdAt'] ?? json['CreatedAt'] ?? DateTime.now().toString()).toString()),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (bloodPressureSystolic != null) 'bloodPressureSystolic': bloodPressureSystolic,
      if (bloodPressureDiastolic != null) 'bloodPressureDiastolic': bloodPressureDiastolic,
      if (heartRate != null) 'heartRate': heartRate,
      if (temperature != null) 'temperature': temperature,
      if (weight != null) 'weight': weight,
      if (lochiaAmount != null) 'lochiaAmount': lochiaAmount,
      if (lochiaColor != null) 'lochiaColor': lochiaColor,
      if (woundPainLevel != null) 'woundPainLevel': woundPainLevel,
      if (mood != null) 'mood': mood,
      if (fluidIntakeMl != null) 'fluidIntakeMl': fluidIntakeMl,
      if (sleepHours != null) 'sleepHours': sleepHours,
      if (symptoms != null) 'symptoms': symptoms,
      if (activities != null) 'activities': activities,
      if (events != null) 'events': events,
      if (note != null) 'note': note,
      'loggedAt': loggedAt.toIso8601String(),
    };
  }
}

class MomHealthSummaryModel {
  final int totalLogs;
  final double? currentWeight;
  final double? averageSleepHours;
  final int averageFluidIntakeMl;
  final String recoveryStatus;
  final List<HealthWarningMessageModel> warnings;
  final List<MoodSummaryItemModel> moodDistribution;
  final List<PainTrendItemModel> painTrends;

  MomHealthSummaryModel({
    required this.totalLogs,
    this.currentWeight,
    this.averageSleepHours,
    required this.averageFluidIntakeMl,
    required this.recoveryStatus,
    required this.warnings,
    required this.moodDistribution,
    required this.painTrends,
  });

  factory MomHealthSummaryModel.fromJson(Map<String, dynamic> json) {
    return MomHealthSummaryModel(
      totalLogs: json['totalLogs'] as int? ?? json['TotalLogs'] as int? ?? 0,
      currentWeight: (json['currentWeight'] ?? json['CurrentWeight']) != null
          ? double.tryParse((json['currentWeight'] ?? json['CurrentWeight']).toString())
          : null,
      averageSleepHours: (json['averageSleepHours'] ?? json['AverageSleepHours']) != null
          ? double.tryParse((json['averageSleepHours'] ?? json['AverageSleepHours']).toString())
          : null,
      averageFluidIntakeMl: json['averageFluidIntakeMl'] as int? ?? json['AverageFluidIntakeMl'] as int? ?? 0,
      recoveryStatus: (json['recoveryStatus'] ?? json['RecoveryStatus'] ?? 'Bình thường').toString(),
      warnings: ((json['warnings'] ?? json['Warnings']) as List?)
              ?.map((e) => HealthWarningMessageModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      moodDistribution: ((json['moodDistribution'] ?? json['MoodDistribution']) as List?)
              ?.map((e) => MoodSummaryItemModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      painTrends: ((json['painTrends'] ?? json['PainTrends']) as List?)
              ?.map((e) => PainTrendItemModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}

class HealthWarningMessageModel {
  final String severity; // High, Medium, Low
  final String title;
  final String description;
  final String advice;

  HealthWarningMessageModel({
    required this.severity,
    required this.title,
    required this.description,
    required this.advice,
  });

  factory HealthWarningMessageModel.fromJson(Map<String, dynamic> json) {
    return HealthWarningMessageModel(
      severity: (json['severity'] ?? json['Severity'] ?? 'Low').toString(),
      title: (json['title'] ?? json['Title'] ?? '').toString(),
      description: (json['description'] ?? json['Description'] ?? '').toString(),
      advice: (json['advice'] ?? json['Advice'] ?? '').toString(),
    );
  }
}

class MoodSummaryItemModel {
  final String mood;
  final int count;
  final double percentage;

  MoodSummaryItemModel({
    required this.mood,
    required this.count,
    required this.percentage,
  });

  factory MoodSummaryItemModel.fromJson(Map<String, dynamic> json) {
    return MoodSummaryItemModel(
      mood: (json['mood'] ?? json['Mood'] ?? '').toString(),
      count: json['count'] as int? ?? json['Count'] as int? ?? 0,
      percentage: double.tryParse((json['percentage'] ?? json['Percentage'] ?? 0.0).toString()) ?? 0.0,
    );
  }
}

class PainTrendItemModel {
  final DateTime loggedAt;
  final int painLevel;

  PainTrendItemModel({
    required this.loggedAt,
    required this.painLevel,
  });

  factory PainTrendItemModel.fromJson(Map<String, dynamic> json) {
    return PainTrendItemModel(
      loggedAt: DateTime.parse((json['loggedAt'] ?? json['LoggedAt'] ?? DateTime.now().toString()).toString()),
      painLevel: json['painLevel'] as int? ?? json['PainLevel'] as int? ?? 0,
    );
  }
}

// ==========================================
// MENTAL HEALTH MODELS
// ==========================================

class MentalHealthLogModel {
  final String id;
  final String motherId;
  final String mood;
  final String? notes;
  final int? epdsScore;
  final String? epdsAnswersJson;
  final DateTime loggedAt;
  final DateTime createdAt;

  MentalHealthLogModel({
    required this.id,
    required this.motherId,
    required this.mood,
    this.notes,
    this.epdsScore,
    this.epdsAnswersJson,
    required this.loggedAt,
    required this.createdAt,
  });

  factory MentalHealthLogModel.fromJson(Map<String, dynamic> json) {
    return MentalHealthLogModel(
      id: (json['id'] ?? json['Id'] ?? '').toString(),
      motherId: (json['motherId'] ?? json['MotherId'] ?? '').toString(),
      mood: (json['mood'] ?? json['Mood'] ?? '').toString(),
      notes: (json['notes'] ?? json['Notes'])?.toString(),
      epdsScore: json['epdsScore'] as int? ?? json['EpdsScore'] as int?,
      epdsAnswersJson: (json['epdsAnswersJson'] ?? json['EpdsAnswersJson'])?.toString(),
      loggedAt: DateTime.parse((json['loggedAt'] ?? json['LoggedAt'] ?? DateTime.now().toString()).toString()),
      createdAt: DateTime.parse((json['createdAt'] ?? json['CreatedAt'] ?? DateTime.now().toString()).toString()),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'mood': mood,
      if (notes != null) 'notes': notes,
      if (epdsScore != null) 'epdsScore': epdsScore,
      if (epdsAnswersJson != null) 'epdsAnswersJson': epdsAnswersJson,
      'loggedAt': loggedAt.toIso8601String(),
    };
  }
}

class MentalHealthAnalysisModel {
  final bool hasData;
  final String? logId;
  final String? mood;
  final String? notes;
  final int? epdsScore;
  final DateTime? loggedAt;
  final String aiStatusAnalysis;
  final String aiRecommendation;
  final List<String> actionSteps;

  MentalHealthAnalysisModel({
    required this.hasData,
    this.logId,
    this.mood,
    this.notes,
    this.epdsScore,
    this.loggedAt,
    required this.aiStatusAnalysis,
    required this.aiRecommendation,
    required this.actionSteps,
  });

  factory MentalHealthAnalysisModel.fromJson(Map<String, dynamic> json) {
    return MentalHealthAnalysisModel(
      hasData: json['hasData'] as bool? ?? json['HasData'] as bool? ?? false,
      logId: (json['logId'] ?? json['LogId'])?.toString(),
      mood: (json['mood'] ?? json['Mood'])?.toString(),
      notes: (json['notes'] ?? json['Notes'])?.toString(),
      epdsScore: json['epdsScore'] as int? ?? json['EpdsScore'] as int?,
      loggedAt: (json['loggedAt'] ?? json['LoggedAt']) != null
          ? DateTime.parse((json['loggedAt'] ?? json['LoggedAt']).toString())
          : null,
      aiStatusAnalysis: (json['aiStatusAnalysis'] ?? json['AiStatusAnalysis'] ?? 'Bình thường').toString(),
      aiRecommendation: (json['aiRecommendation'] ?? json['AiRecommendation'] ?? '').toString(),
      actionSteps: ((json['actionSteps'] ?? json['ActionSteps']) as List?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
    );
  }
}
