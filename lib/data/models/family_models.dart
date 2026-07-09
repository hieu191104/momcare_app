class FamilyGrantModel {
  final String id;
  final String displayName;
  final String relationship;
  final String? accessCode;
  final bool canViewMood;
  final bool canViewAppointments;
  final bool canViewBabyTracking;
  final bool canViewPostpartumHealth;
  final bool isActive;
  final DateTime createdAt;
  final DateTime? expiresAt;
  final DateTime? lastUsedAt;

  FamilyGrantModel({
    required this.id,
    required this.displayName,
    required this.relationship,
    this.accessCode,
    required this.canViewMood,
    required this.canViewAppointments,
    required this.canViewBabyTracking,
    required this.canViewPostpartumHealth,
    required this.isActive,
    required this.createdAt,
    this.expiresAt,
    this.lastUsedAt,
  });

  factory FamilyGrantModel.fromJson(Map<String, dynamic> json) {
    return FamilyGrantModel(
      id: (json['id'] ?? json['Id'] ?? '').toString(),
      displayName: (json['displayName'] ?? json['DisplayName'] ?? '').toString(),
      relationship: (json['relationship'] ?? json['Relationship'] ?? '').toString(),
      accessCode: json['accessCode'] ?? json['AccessCode'],
      canViewMood: json['canViewMood'] as bool? ?? json['CanViewMood'] as bool? ?? false,
      canViewAppointments: json['canViewAppointments'] as bool? ?? json['CanViewAppointments'] as bool? ?? false,
      canViewBabyTracking: json['canViewBabyTracking'] as bool? ?? json['CanViewBabyTracking'] as bool? ?? false,
      canViewPostpartumHealth: json['canViewPostpartumHealth'] as bool? ?? json['CanViewPostpartumHealth'] as bool? ?? false,
      isActive: json['isActive'] as bool? ?? json['IsActive'] as bool? ?? false,
      createdAt: DateTime.parse((json['createdAt'] ?? json['CreatedAt'] ?? DateTime.now().toIso8601String()).toString()),
      expiresAt: json['expiresAt'] != null || json['ExpiresAt'] != null
          ? DateTime.parse((json['expiresAt'] ?? json['ExpiresAt']).toString())
          : null,
      lastUsedAt: json['lastUsedAt'] != null || json['LastUsedAt'] != null
          ? DateTime.parse((json['lastUsedAt'] ?? json['LastUsedAt']).toString())
          : null,
    );
  }
}

class FamilyPermissionsModel {
  final bool viewMood;
  final bool viewAppointments;
  final bool viewBabyTracking;
  final bool viewPostpartumHealth;

  FamilyPermissionsModel({
    required this.viewMood,
    required this.viewAppointments,
    required this.viewBabyTracking,
    required this.viewPostpartumHealth,
  });

  factory FamilyPermissionsModel.fromJson(Map<String, dynamic> json) {
    return FamilyPermissionsModel(
      viewMood: json['viewMood'] as bool? ?? json['ViewMood'] as bool? ?? false,
      viewAppointments: json['viewAppointments'] as bool? ?? json['ViewAppointments'] as bool? ?? false,
      viewBabyTracking: json['viewBabyTracking'] as bool? ?? json['ViewBabyTracking'] as bool? ?? false,
      viewPostpartumHealth: json['viewPostpartumHealth'] as bool? ?? json['ViewPostpartumHealth'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'viewMood': viewMood,
        'viewAppointments': viewAppointments,
        'viewBabyTracking': viewBabyTracking,
        'viewPostpartumHealth': viewPostpartumHealth,
      };
}

class FamilyLoginResponseModel {
  final String loginMode;
  final String motherUserId;
  final String motherFullName;
  final String familyDisplayName;
  final String relationship;
  final FamilyPermissionsModel permissions;
  final String accessToken;
  final String refreshToken;

  FamilyLoginResponseModel({
    required this.loginMode,
    required this.motherUserId,
    required this.motherFullName,
    required this.familyDisplayName,
    required this.relationship,
    required this.permissions,
    required this.accessToken,
    required this.refreshToken,
  });

  factory FamilyLoginResponseModel.fromJson(Map<String, dynamic> json) {
    return FamilyLoginResponseModel(
      loginMode: (json['loginMode'] ?? json['LoginMode'] ?? 'family').toString(),
      motherUserId: (json['motherUserId'] ?? json['MotherUserId'] ?? '').toString(),
      motherFullName: (json['motherFullName'] ?? json['MotherFullName'] ?? '').toString(),
      familyDisplayName: (json['familyDisplayName'] ?? json['FamilyDisplayName'] ?? '').toString(),
      relationship: (json['relationship'] ?? json['Relationship'] ?? '').toString(),
      permissions: FamilyPermissionsModel.fromJson(
        json['permissions'] ?? json['Permissions'] ?? {},
      ),
      accessToken: (json['accessToken'] ?? json['AccessToken'] ?? '').toString(),
      refreshToken: (json['refreshToken'] ?? json['RefreshToken'] ?? '').toString(),
    );
  }
}

class FamilyMoodModel {
  final bool hasData;
  final String? message;
  final String? logId;
  final String? mood;
  final String? notes;
  final int? epdsScore;
  final DateTime? loggedAt;
  final String? aiStatusAnalysis;
  final String? aiRecommendation;
  final List<String> actionSteps;

  FamilyMoodModel({
    required this.hasData,
    this.message,
    this.logId,
    this.mood,
    this.notes,
    this.epdsScore,
    this.loggedAt,
    this.aiStatusAnalysis,
    this.aiRecommendation,
    required this.actionSteps,
  });

  factory FamilyMoodModel.fromJson(Map<String, dynamic> json) {
    var rawSteps = json['actionSteps'] ?? json['ActionSteps'] ?? [];
    List<String> steps = [];
    if (rawSteps is List) {
      steps = rawSteps.map((e) => e.toString()).toList();
    }
    return FamilyMoodModel(
      hasData: json['hasData'] as bool? ?? json['HasData'] as bool? ?? false,
      message: json['message'] ?? json['Message'],
      logId: (json['logId'] ?? json['LogId'])?.toString(),
      mood: (json['mood'] ?? json['Mood'])?.toString(),
      notes: (json['notes'] ?? json['Notes'])?.toString(),
      epdsScore: json['epdsScore'] as int? ?? json['EpdsScore'] as int?,
      loggedAt: json['loggedAt'] != null || json['LoggedAt'] != null
          ? DateTime.parse((json['loggedAt'] ?? json['LoggedAt']).toString())
          : null,
      aiStatusAnalysis: (json['aiStatusAnalysis'] ?? json['AiStatusAnalysis'])?.toString(),
      aiRecommendation: (json['aiRecommendation'] ?? json['AiRecommendation'])?.toString(),
      actionSteps: steps,
    );
  }
}

class FamilyReminderModel {
  final String id;
  final String title;
  final String? description;
  final DateTime scheduledAt;
  final String? location;
  final String? category;
  final bool isCompleted;

  FamilyReminderModel({
    required this.id,
    required this.title,
    this.description,
    required this.scheduledAt,
    this.location,
    this.category,
    required this.isCompleted,
  });

  factory FamilyReminderModel.fromJson(Map<String, dynamic> json) {
    return FamilyReminderModel(
      id: (json['id'] ?? json['Id'] ?? '').toString(),
      title: (json['title'] ?? json['Title'] ?? '').toString(),
      description: (json['description'] ?? json['Description'])?.toString(),
      scheduledAt: DateTime.parse((json['scheduledAt'] ?? json['ScheduledAt'] ?? DateTime.now().toIso8601String()).toString()),
      location: (json['location'] ?? json['Location'])?.toString(),
      category: (json['category'] ?? json['Category'])?.toString(),
      isCompleted: json['isCompleted'] as bool? ?? json['IsCompleted'] as bool? ?? false,
    );
  }
}

class FamilyBabySummaryModel {
  final String id;
  final String babyId;
  final DateTime summaryDate;
  final int totalSleepMinutes;
  final int totalMilkMl;
  final int totalSolidFoodGram;
  final int totalActivityMinutes;
  final double weightKg;
  final String? aiSummary;
  final String? aiLevel;

  FamilyBabySummaryModel({
    required this.id,
    required this.babyId,
    required this.summaryDate,
    required this.totalSleepMinutes,
    required this.totalMilkMl,
    required this.totalSolidFoodGram,
    required this.totalActivityMinutes,
    required this.weightKg,
    this.aiSummary,
    this.aiLevel,
  });

  factory FamilyBabySummaryModel.fromJson(Map<String, dynamic> json) {
    return FamilyBabySummaryModel(
      id: (json['id'] ?? json['Id'] ?? '').toString(),
      babyId: (json['babyId'] ?? json['BabyId'] ?? '').toString(),
      summaryDate: DateTime.parse((json['summaryDate'] ?? json['SummaryDate'] ?? DateTime.now().toIso8601String()).toString()),
      totalSleepMinutes: json['totalSleepMinutes'] as int? ?? json['TotalSleepMinutes'] as int? ?? 0,
      totalMilkMl: json['totalMilkMl'] as int? ?? json['TotalMilkMl'] as int? ?? 0,
      totalSolidFoodGram: json['totalSolidFoodGram'] as int? ?? json['TotalSolidFoodGram'] as int? ?? 0,
      totalActivityMinutes: json['totalActivityMinutes'] as int? ?? json['TotalActivityMinutes'] as int? ?? 0,
      weightKg: double.tryParse((json['weightKg'] ?? json['WeightKg'] ?? 0.0).toString()) ?? 0.0,
      aiSummary: (json['aiSummary'] ?? json['AiSummary'])?.toString(),
      aiLevel: (json['aiLevel'] ?? json['AiLevel'])?.toString(),
    );
  }
}

class FamilyBabySummaryResponse {
  final List<FamilyBabySummaryModel> items;
  final int page;
  final int pageSize;
  final int totalItems;
  final int totalPages;
  final String? babyId;

  FamilyBabySummaryResponse({
    required this.items,
    required this.page,
    required this.pageSize,
    required this.totalItems,
    required this.totalPages,
    this.babyId,
  });

  factory FamilyBabySummaryResponse.fromJson(Map<String, dynamic> json) {
    var rawItems = json['items'] ?? json['Items'] ?? [];
    List<FamilyBabySummaryModel> itemsList = [];
    if (rawItems is List) {
      itemsList = rawItems.map((e) => FamilyBabySummaryModel.fromJson(e as Map<String, dynamic>)).toList();
    }
    return FamilyBabySummaryResponse(
      items: itemsList,
      page: json['page'] as int? ?? json['Page'] as int? ?? 1,
      pageSize: json['pageSize'] as int? ?? json['PageSize'] as int? ?? 5,
      totalItems: json['totalItems'] as int? ?? json['TotalItems'] as int? ?? 0,
      totalPages: json['totalPages'] as int? ?? json['TotalPages'] as int? ?? 0,
      babyId: (json['babyId'] ?? json['BabyId'])?.toString(),
    );
  }
}

class ConnectedGrantModel {
  final String grantId;
  final String motherId;
  final String motherFullName;
  final String displayName;
  final String relationship;
  final bool canViewMood;
  final bool canViewAppointments;
  final bool canViewBabyTracking;
  final bool canViewPostpartumHealth;
  final DateTime createdAt;

  ConnectedGrantModel({
    required this.grantId,
    required this.motherId,
    required this.motherFullName,
    required this.displayName,
    required this.relationship,
    required this.canViewMood,
    required this.canViewAppointments,
    required this.canViewBabyTracking,
    required this.canViewPostpartumHealth,
    required this.createdAt,
  });

  factory ConnectedGrantModel.fromJson(Map<String, dynamic> json) {
    return ConnectedGrantModel(
      grantId: (json['grantId'] ?? json['GrantId'] ?? '').toString(),
      motherId: (json['motherId'] ?? json['MotherId'] ?? '').toString(),
      motherFullName: (json['motherFullName'] ?? json['MotherFullName'] ?? '').toString(),
      displayName: (json['displayName'] ?? json['DisplayName'] ?? '').toString(),
      relationship: (json['relationship'] ?? json['Relationship'] ?? '').toString(),
      canViewMood: json['canViewMood'] as bool? ?? json['CanViewMood'] as bool? ?? false,
      canViewAppointments: json['canViewAppointments'] as bool? ?? json['CanViewAppointments'] as bool? ?? false,
      canViewBabyTracking: json['canViewBabyTracking'] as bool? ?? json['CanViewBabyTracking'] as bool? ?? false,
      canViewPostpartumHealth: json['canViewPostpartumHealth'] as bool? ?? json['CanViewPostpartumHealth'] as bool? ?? false,
      createdAt: DateTime.parse((json['createdAt'] ?? json['CreatedAt'] ?? DateTime.now().toIso8601String()).toString()),
    );
  }
}
