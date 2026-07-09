import 'package:equatable/equatable.dart';
import '../../../../domain/entities/community_entities.dart';

abstract class CommunityState extends Equatable {
  const CommunityState();
  @override
  List<Object?> get props => [];
}

class CommunityInitial extends CommunityState {
  const CommunityInitial();
}

class CommunityLoading extends CommunityState {
  const CommunityLoading();
}

class CommunityFeedLoaded extends CommunityState {
  final List<CommunityPostEntity> posts;
  final bool hasMore;
  final int page;

  const CommunityFeedLoaded({
    required this.posts,
    required this.hasMore,
    required this.page,
  });

  @override
  List<Object?> get props => [posts, hasMore, page];
}

class CommunityPostCreated extends CommunityState {
  final CommunityPostEntity post;
  const CommunityPostCreated(this.post);
  @override
  List<Object?> get props => [post];
}

class CommunityCommentsLoaded extends CommunityState {
  final String postId;
  final List<CommunityCommentEntity> comments;
  final bool hasMore;

  const CommunityCommentsLoaded({
    required this.postId,
    required this.comments,
    required this.hasMore,
  });

  @override
  List<Object?> get props => [postId, comments, hasMore];
}

class CommunityCommentAdded extends CommunityState {
  final CommunityCommentEntity comment;
  const CommunityCommentAdded(this.comment);
  @override
  List<Object?> get props => [comment];
}

class CommunityError extends CommunityState {
  final String message;
  const CommunityError(this.message);
  @override
  List<Object?> get props => [message];
}

class CommunitySearchLoading extends CommunityState {
  const CommunitySearchLoading();
}

class CommunitySearchLoaded extends CommunityState {
  final List<CommunityPostEntity> posts;
  final bool hasMore;
  final String? keyword;
  final String? tag;

  const CommunitySearchLoaded({
    required this.posts,
    required this.hasMore,
    this.keyword,
    this.tag,
  });

  @override
  List<Object?> get props => [posts, hasMore, keyword, tag];
}
