import 'package:equatable/equatable.dart';

/// Domain Entity - Danh muc kien thuc y te
class KnowledgeCategoryEntity extends Equatable {
  final String id;
  final String name;
  final String? description;
  final String? iconUrl;

  const KnowledgeCategoryEntity({
    required this.id,
    required this.name,
    this.description,
    this.iconUrl,
  });

  @override
  List<Object?> get props => [id, name];
}

/// Domain Entity - Bai viet kien thuc y te
class KnowledgeArticleEntity extends Equatable {
  final String id;
  final String title;
  final String content;
  final String status;
  final List<String> tags;
  final int viewCount;
  final int likeCount;
  final bool isLiked;
  final String? thumbnailUrl;

  const KnowledgeArticleEntity({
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

  @override
  List<Object?> get props => [id, title, status, thumbnailUrl, viewCount, likeCount, isLiked];
}

class KnowledgeCommentEntity extends Equatable {
  final String id;
  final String articleId;
  final String userId;
  final String authorName;
  final String? authorAvatarUrl;
  final String content;
  final DateTime createdAt;

  const KnowledgeCommentEntity({
    required this.id,
    required this.articleId,
    required this.userId,
    required this.authorName,
    this.authorAvatarUrl,
    required this.content,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [id, articleId, userId, authorName, content, createdAt];
}
