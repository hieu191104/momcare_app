import 'package:equatable/equatable.dart';

class CommunityPostEntity extends Equatable {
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

  const CommunityPostEntity({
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

  CommunityPostEntity copyWith({bool? isLiked, int? likeCount, int? commentCount}) {
    return CommunityPostEntity(
      id: id,
      userId: userId,
      authorName: authorName,
      authorAvatarUrl: authorAvatarUrl,
      content: content,
      imageUrls: imageUrls,
      tags: tags,
      likeCount: likeCount ?? this.likeCount,
      commentCount: commentCount ?? this.commentCount,
      isLiked: isLiked ?? this.isLiked,
      status: status,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  @override
  List<Object?> get props => [id, likeCount, commentCount, isLiked];
}

class CommunityCommentEntity extends Equatable {
  final String id;
  final String postId;
  final String userId;
  final String authorName;
  final String? authorAvatarUrl;
  final String content;
  final String? parentCommentId;
  final DateTime createdAt;

  const CommunityCommentEntity({
    required this.id,
    required this.postId,
    required this.userId,
    required this.authorName,
    this.authorAvatarUrl,
    required this.content,
    this.parentCommentId,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [id];
}
