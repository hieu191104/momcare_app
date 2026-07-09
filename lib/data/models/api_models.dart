import '../../domain/entities/user_entity.dart';
import '../../domain/entities/tracking_entities.dart';
import '../../domain/entities/knowledge_entities.dart';

// ============================================================
// AUTH MODELS
// ============================================================

/// Map tu LoginResponse API
class LoginResponseModel {
  final UserModel userResponse;
  final String accessToken;
  final String refreshToken;

  const LoginResponseModel({
    required this.userResponse,
    required this.accessToken,
    required this.refreshToken,
  });

  factory LoginResponseModel.fromJson(Map<String, dynamic> json) {
    final userJson = json['userResponse'] ?? json['UserResponse'] ?? json['user'] ?? json['User'];
    return LoginResponseModel(
      userResponse: UserModel.fromJson(
        userJson is Map<String, dynamic> ? userJson : {},
      ),
      accessToken: (json['accessToken'] ?? json['AccessToken'] ?? '').toString(),
      refreshToken: (json['refreshToken'] ?? json['RefreshToken'] ?? '').toString(),
    );
  }

  UserEntity toEntity() => UserEntity(
        id: userResponse.id,
        firstName: userResponse.firstName,
        lastName: userResponse.lastName,
        email: userResponse.email,
        phoneNumber: userResponse.phoneNumber,
        profileUrl: userResponse.profileUrl,
        isActive: userResponse.isActive ?? true,
        accessToken: accessToken,
        refreshToken: refreshToken,
        onboardingCompleted: userResponse.onboardingCompleted ?? false,
      );
}

class UserModel {
  final String id;
  final String firstName;
  final String lastName;
  final String email;
  final String? phoneNumber;
  final String? profileUrl;
  final bool? isActive;
  final bool? onboardingCompleted;

  const UserModel({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    this.phoneNumber,
    this.profileUrl,
    this.isActive,
    this.onboardingCompleted,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
        id: (json['id'] ?? json['Id'] ?? '').toString(),
        firstName: (json['firstName'] ?? json['FirstName'] ?? '').toString(),
        lastName: (json['lastName'] ?? json['LastName'] ?? '').toString(),
        email: (json['email'] ?? json['Email'] ?? '').toString(),
        phoneNumber: (json['phoneNumber'] ?? json['PhoneNumber'])?.toString(),
        profileUrl: (json['profileUrl'] ?? json['ProfileUrl'])?.toString(),
        isActive: json['isActive'] as bool? ?? json['IsActive'] as bool? ?? true,
        onboardingCompleted: json['onboardingCompleted'] as bool? ?? json['OnboardingCompleted'] as bool? ?? false,
      );
}

// ============================================================
// TRACKING MODELS
// ============================================================

/// Map tu FeedingLogResponse API
class FeedingLogModel {
  final String id;
  final String feedingType;
  final int? amountML;
  final DateTime startTime;
  final DateTime? endTime;
  final String? note;

  const FeedingLogModel({
    required this.id,
    required this.feedingType,
    this.amountML,
    required this.startTime,
    this.endTime,
    this.note,
  });

  factory FeedingLogModel.fromJson(Map<String, dynamic> json) =>
      FeedingLogModel(
        id: (json['id'] ?? json['Id'] ?? '').toString(),
        feedingType: (json['feedingType'] ?? json['FeedingType'] ?? '').toString(),
        amountML: (json['amountML'] ?? json['AmountML']) != null
            ? int.tryParse((json['amountML'] ?? json['AmountML']).toString())
            : null,
        startTime: DateTime.parse(
            (json['startTime'] ?? json['StartTime']).toString()),
        endTime: (json['endTime'] ?? json['EndTime']) != null
            ? DateTime.parse((json['endTime'] ?? json['EndTime']).toString())
            : null,
        note: (json['note'] ?? json['Note'])?.toString(),
      );

  FeedingLogEntity toEntity() => FeedingLogEntity(
        id: id,
        feedingType: feedingType,
        amountML: amountML,
        startTime: startTime,
        endTime: endTime,
        note: note,
      );
}

/// Map tu SleepLogResponse API
class SleepLogModel {
  final String id;
  final String babyId;
  final DateTime sleepStart;
  final DateTime? sleepEnd;
  final String? quality;
  final String? note;
  final DateTime? createdAt;

  const SleepLogModel({
    required this.id,
    required this.babyId,
    required this.sleepStart,
    this.sleepEnd,
    this.quality,
    this.note,
    this.createdAt,
  });

  factory SleepLogModel.fromJson(Map<String, dynamic> json) => SleepLogModel(
        id: (json['id'] ?? json['Id'] ?? '').toString(),
        babyId: (json['babyId'] ?? json['BabyId'] ?? '').toString(),
        sleepStart: DateTime.parse(
            (json['sleepStart'] ?? json['SleepStart']).toString()),
        sleepEnd: (json['sleepEnd'] ?? json['SleepEnd']) != null
            ? DateTime.parse((json['sleepEnd'] ?? json['SleepEnd']).toString())
            : null,
        quality: (json['quality'] ?? json['Quality'])?.toString(),
        note: (json['note'] ?? json['Note'])?.toString(),
        createdAt: (json['createdAt'] ?? json['CreatedAt']) != null
            ? DateTime.parse(
                (json['createdAt'] ?? json['CreatedAt']).toString())
            : null,
      );

  SleepLogEntity toEntity() => SleepLogEntity(
        id: id,
        babyId: babyId,
        sleepStart: sleepStart,
        sleepEnd: sleepEnd,
        quality: quality,
        note: note,
        createdAt: createdAt,
      );
}

/// Map tu SolidFoodLogResponse API
class SolidFoodLogModel {
  final String id;
  final String babyId;
  final DateTime mealTime;
  final String? foodName;
  final String? foodType;
  final int? amountGram;
  final String? reaction;
  final String? allergyNote;
  final String? note;
  final DateTime? createdAt;

  const SolidFoodLogModel({
    required this.id,
    required this.babyId,
    required this.mealTime,
    this.foodName,
    this.foodType,
    this.amountGram,
    this.reaction,
    this.allergyNote,
    this.note,
    this.createdAt,
  });

  factory SolidFoodLogModel.fromJson(Map<String, dynamic> json) =>
      SolidFoodLogModel(
        id: (json['id'] ?? json['Id'] ?? '').toString(),
        babyId: (json['babyId'] ?? json['BabyId'] ?? '').toString(),
        mealTime: DateTime.parse(
            (json['mealTime'] ?? json['MealTime']).toString()),
        foodName: (json['foodName'] ?? json['FoodName'])?.toString(),
        foodType: (json['foodType'] ?? json['FoodType'])?.toString(),
        amountGram: (json['amountGram'] ?? json['AmountGram']) != null
            ? int.tryParse(
                (json['amountGram'] ?? json['AmountGram']).toString())
            : null,
        reaction: (json['reaction'] ?? json['Reaction'])?.toString(),
        allergyNote: (json['allergyNote'] ?? json['AllergyNote'])?.toString(),
        note: (json['note'] ?? json['Note'])?.toString(),
        createdAt: (json['createdAt'] ?? json['CreatedAt']) != null
            ? DateTime.parse(
                (json['createdAt'] ?? json['CreatedAt']).toString())
            : null,
      );

  SolidFoodLogEntity toEntity() => SolidFoodLogEntity(
        id: id,
        babyId: babyId,
        mealTime: mealTime,
        foodName: foodName,
        foodType: foodType,
        amountGram: amountGram,
        reaction: reaction,
        allergyNote: allergyNote,
        note: note,
        createdAt: createdAt,
      );
}

/// Map tu WeightLogResponse API
class WeightLogModel {
  final String id;
  final String babyId;
  final double? weightKg;
  final DateTime? measuredAt;
  final DateTime? createdAt;

  const WeightLogModel({
    required this.id,
    required this.babyId,
    this.weightKg,
    this.measuredAt,
    this.createdAt,
  });

  factory WeightLogModel.fromJson(Map<String, dynamic> json) => WeightLogModel(
        id: (json['id'] ?? json['Id'] ?? '').toString(),
        babyId: (json['babyId'] ?? json['BabyId'] ?? '').toString(),
        weightKg: (json['weightKg'] ?? json['WeightKg']) != null
            ? double.tryParse(
                (json['weightKg'] ?? json['WeightKg']).toString())
            : null,
        measuredAt: (json['measuredAt'] ?? json['MeasuredAt']) != null
            ? DateTime.parse(
                (json['measuredAt'] ?? json['MeasuredAt']).toString())
            : null,
        createdAt: (json['createdAt'] ?? json['CreatedAt']) != null
            ? DateTime.parse(
                (json['createdAt'] ?? json['CreatedAt']).toString())
            : null,
      );

  WeightLogEntity toEntity() => WeightLogEntity(
        id: id,
        babyId: babyId,
        weightKg: weightKg,
        measuredAt: measuredAt,
        createdAt: createdAt,
      );
}

// ============================================================
// KNOWLEDGE MODELS
// ============================================================

/// Map tu KnowledgeCategory API
class KnowledgeCategoryModel {
  final String id;
  final String name;
  final String? description;
  final String? imageUrl;

  const KnowledgeCategoryModel({
    required this.id,
    required this.name,
    this.description,
    this.imageUrl,
  });

  factory KnowledgeCategoryModel.fromJson(Map<String, dynamic> json) =>
      KnowledgeCategoryModel(
        id: json['id'] as String,
        name: json['name'] as String,
        description: json['description'] as String?,
        imageUrl: (json['imageUrl'] ?? json['ImageUrl']) as String?,
      );

  KnowledgeCategoryEntity toEntity() => KnowledgeCategoryEntity(
        id: id,
        name: name,
        description: description,
        iconUrl: imageUrl,
      );
}

/// Map tu KnowledgeArticleResponse API
class KnowledgeArticleModel {
  final String id;
  final String title;
  final String content;
  final String status;
  final List<String> tags;
  final int viewCount;
  final int likeCount;
  final bool isLiked;
  final String? thumbnailUrl;

  const KnowledgeArticleModel({
    required this.id,
    required this.title,
    required this.content,
    required this.status,
    this.tags = const [],
    this.viewCount = 0,
    this.likeCount = 0,
    this.isLiked = false,
    this.thumbnailUrl,
  });

  factory KnowledgeArticleModel.fromJson(Map<String, dynamic> json) =>
      KnowledgeArticleModel(
        id: json['id'] as String,
        title: json['title'] as String,
        content: json['content'] as String,
        status: json['status'] as String,
        tags: (json['tags'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            [],
        viewCount: json['viewCount'] as int? ?? 0,
        likeCount: json['likeCount'] as int? ?? 0,
        isLiked: json['isLiked'] as bool? ?? false,
        thumbnailUrl: (json['thumbnailUrl'] ?? json['ThumbnailUrl']) as String?,
      );

  KnowledgeArticleEntity toEntity() => KnowledgeArticleEntity(
        id: id,
        title: title,
        content: content,
        status: status,
        tags: tags,
        viewCount: viewCount,
        likeCount: likeCount,
        isLiked: isLiked,
        thumbnailUrl: thumbnailUrl,
      );
}

class KnowledgeCommentModel {
  final String id;
  final String articleId;
  final String userId;
  final String authorName;
  final String? authorAvatarUrl;
  final String content;
  final DateTime createdAt;

  const KnowledgeCommentModel({
    required this.id,
    required this.articleId,
    required this.userId,
    required this.authorName,
    this.authorAvatarUrl,
    required this.content,
    required this.createdAt,
  });

  factory KnowledgeCommentModel.fromJson(Map<String, dynamic> json) {
    final rawDate = json['createdAt'] as String;
    final utcDateStr = rawDate.endsWith('Z') || rawDate.contains('+') ? rawDate : '${rawDate}Z';
    return KnowledgeCommentModel(
      id: json['id'] as String,
      articleId: json['articleId'] as String,
      userId: json['userId'] as String,
      authorName: json['authorName'] as String,
      authorAvatarUrl: (json['authorAvatarUrl'] ?? json['AuthorAvatarUrl']) as String?,
      content: json['content'] as String,
      createdAt: DateTime.parse(utcDateStr).toLocal(),
    );
  }

  KnowledgeCommentEntity toEntity() => KnowledgeCommentEntity(
        id: id,
        articleId: articleId,
        userId: userId,
        authorName: authorName,
        authorAvatarUrl: authorAvatarUrl,
        content: content,
        createdAt: createdAt,
      );
}
