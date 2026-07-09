import '../../domain/entities/community_entities.dart';

class CommunityPostModel {
  final String id;
  final String userId;
  final String authorName;
  final String? authorAvatarUrl;
  final String content;
  final List<String> imageUrls;
  final List<String> tags;
  final int likeCount;
  final int commentCount;
  final bool isLiked;
  final String status;
  final DateTime createdAt;
  final DateTime? updatedAt;

  CommunityPostModel({
    required this.id,
    required this.userId,
    required this.authorName,
    this.authorAvatarUrl,
    required this.content,
    required this.imageUrls,
    required this.tags,
    required this.likeCount,
    required this.commentCount,
    required this.isLiked,
    required this.status,
    required this.createdAt,
    this.updatedAt,
  });

  factory CommunityPostModel.fromJson(Map<String, dynamic> json) {
    return CommunityPostModel(
      id: json['id'] ?? '',
      userId: json['userId'] ?? '',
      authorName: json['authorName'] ?? '',
      authorAvatarUrl: json['authorAvatarUrl'],
      content: json['content'] ?? '',
      imageUrls: List<String>.from(json['imageUrls'] ?? []),
      tags: List<String>.from(json['tags'] ?? []),
      likeCount: json['likeCount'] ?? 0,
      commentCount: json['commentCount'] ?? 0,
      isLiked: json['isLiked'] ?? false,
      status: json['status'] ?? 'ACTIVE',
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: json['updatedAt'] != null ? DateTime.parse(json['updatedAt']) : null,
    );
  }

  CommunityPostEntity toEntity() => CommunityPostEntity(
        id: id,
        userId: userId,
        authorName: authorName,
        authorAvatarUrl: authorAvatarUrl,
        content: content,
        imageUrls: imageUrls,
        tags: tags,
        likeCount: likeCount,
        commentCount: commentCount,
        isLiked: isLiked,
        status: status,
        createdAt: createdAt,
        updatedAt: updatedAt,
      );
}

class CommunityCommentModel {
  final String id;
  final String postId;
  final String userId;
  final String authorName;
  final String? authorAvatarUrl;
  final String content;
  final String? parentCommentId;
  final DateTime createdAt;

  CommunityCommentModel({
    required this.id,
    required this.postId,
    required this.userId,
    required this.authorName,
    this.authorAvatarUrl,
    required this.content,
    this.parentCommentId,
    required this.createdAt,
  });

  factory CommunityCommentModel.fromJson(Map<String, dynamic> json) {
    return CommunityCommentModel(
      id: json['id'] ?? '',
      postId: json['postId'] ?? '',
      userId: json['userId'] ?? '',
      authorName: json['authorName'] ?? '',
      authorAvatarUrl: json['authorAvatarUrl'],
      content: json['content'] ?? '',
      parentCommentId: json['parentCommentId'],
      createdAt: DateTime.parse(json['createdAt']),
    );
  }

  CommunityCommentEntity toEntity() => CommunityCommentEntity(
        id: id,
        postId: postId,
        userId: userId,
        authorName: authorName,
        authorAvatarUrl: authorAvatarUrl,
        content: content,
        parentCommentId: parentCommentId,
        createdAt: createdAt,
      );
}
