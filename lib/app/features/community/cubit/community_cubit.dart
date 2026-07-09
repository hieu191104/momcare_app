import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../data/repositories/community_repository.dart';
import '../../../../domain/entities/community_entities.dart';
import 'community_state.dart';

class CommunityCubit extends Cubit<CommunityState> {
  final CommunityRepository _repository;

  // Cache danh sách bài đăng để có thể cập nhật optimistically
  List<CommunityPostEntity> _posts = [];
  int _currentPage = 1;
  bool _hasMore = true;
  static const int _pageSize = 20;

  CommunityCubit(this._repository) : super(const CommunityInitial());

  // ── Feed ──────────────────────────────────────────────────

  Future<void> loadFeed({bool refresh = false}) async {
    if (refresh) {
      _currentPage = 1;
      _hasMore = true;
      _posts = [];
    }

    if (!_hasMore && !refresh) return;

    if (_posts.isEmpty || refresh) {
      emit(const CommunityLoading());
    }

    try {
      final newPosts = await _repository.getFeed(
        page: _currentPage,
        pageSize: _pageSize,
      );

      if (refresh) {
        _posts = newPosts;
      } else {
        _posts = [..._posts, ...newPosts];
      }

      _hasMore = newPosts.length >= _pageSize;
      if (_hasMore) _currentPage++;

      emit(CommunityFeedLoaded(
        posts: List.unmodifiable(_posts),
        hasMore: _hasMore,
        page: _currentPage,
      ));
    } catch (e) {
      emit(CommunityError(e.toString().replaceAll('Exception: ', '')));
    }
  }

  Future<void> loadMore() => loadFeed(refresh: false);

  // ── Create Post ───────────────────────────────────────────

  Future<void> createPost({
    required String content,
    List<String>? imageUrls,
    List<String>? tags,
  }) async {
    try {
      final post = await _repository.createPost(
        content: content,
        imageUrls: imageUrls,
        tags: tags,
      );

      // Thêm lên đầu feed ngay lập tức
      _posts = [post, ..._posts];
      emit(CommunityPostCreated(post));
      emit(CommunityFeedLoaded(
        posts: List.unmodifiable(_posts),
        hasMore: _hasMore,
        page: _currentPage,
      ));
    } catch (e) {
      rethrow;
    }
  }

  Future<void> toggleLike(String postId) async {
    // Optimistic update
    final index = _posts.indexWhere((p) => p.id == postId);
    if (index == -1) return;

    final post = _posts[index];
    final optimisticPost = post.copyWith(
      isLiked: !post.isLiked,
      likeCount: post.isLiked ? post.likeCount - 1 : post.likeCount + 1,
    );
    _posts = [..._posts]..[index] = optimisticPost;
    emit(CommunityFeedLoaded(
      posts: List.unmodifiable(_posts),
      hasMore: _hasMore,
      page: _currentPage,
    ));

    try {
      await _repository.toggleLike(postId);
    } catch (_) {
      // Rollback nếu lỗi
      _posts = [..._posts]..[index] = post;
      emit(CommunityFeedLoaded(
        posts: List.unmodifiable(_posts),
        hasMore: _hasMore,
        page: _currentPage,
      ));
    }
  }

  // ── Comments ──────────────────────────────────────────────

  Future<List<CommunityCommentEntity>> getComments(String postId) async {
    try {
      return await _repository.getComments(postId);
    } catch (_) {
      return [];
    }
  }

  Future<CommunityCommentEntity?> addComment(
    String postId,
    String content, {
    String? parentCommentId,
  }) async {
    try {
      final comment = await _repository.createComment(
        postId,
        content: content,
        parentCommentId: parentCommentId,
      );
      return comment;
    } catch (_) {
      return null;
    }
  }

  Future<void> deletePost(String postId) async {
    try {
      await _repository.deletePost(postId);
      _posts.removeWhere((p) => p.id == postId);
      emit(CommunityFeedLoaded(
        posts: List.unmodifiable(_posts),
        hasMore: _hasMore,
        page: _currentPage,
      ));
    } catch (e) {
      emit(CommunityError(e.toString().replaceAll('Exception: ', '')));
    }
  }

  Future<void> updatePost(
    String postId, {
    String? content,
    List<String>? imageUrls,
    List<String>? tags,
  }) async {
    try {
      final updatedPost = await _repository.updatePost(
        postId,
        content: content,
        imageUrls: imageUrls,
        tags: tags,
      );

      final index = _posts.indexWhere((p) => p.id == postId);
      if (index != -1) {
        _posts = [..._posts]..[index] = updatedPost;
      }
      emit(CommunityFeedLoaded(
        posts: List.unmodifiable(_posts),
        hasMore: _hasMore,
        page: _currentPage,
      ));
    } catch (e) {
      rethrow;
    }
  }

  Future<void> searchPosts({String? keyword, String? tag}) async {
    emit(const CommunitySearchLoading());
    try {
      final posts = await _repository.searchPosts(
        keyword: keyword,
        tag: tag,
        page: 1,
        pageSize: 100,
      );
      emit(CommunitySearchLoaded(
        posts: posts,
        hasMore: false,
        keyword: keyword,
        tag: tag,
      ));
    } catch (e) {
      emit(CommunityError(e.toString().replaceAll('Exception: ', '')));
    }
  }

  Future<CommunityCommentEntity?> editComment(String commentId, String newContent) async {
    try {
      return await _repository.updateComment(commentId, content: newContent);
    } catch (_) {
      return null;
    }
  }

  Future<bool> deleteComment(String commentId, String postId) async {
    try {
      await _repository.deleteComment(commentId);
      final index = _posts.indexWhere((p) => p.id == postId);
      if (index != -1) {
        final post = _posts[index];
        _posts = [..._posts]..[index] = post.copyWith(
          commentCount: post.commentCount > 0 ? post.commentCount - 1 : 0,
        );
        emit(CommunityFeedLoaded(
          posts: List.unmodifiable(_posts),
          hasMore: _hasMore,
          page: _currentPage,
        ));
      }
      return true;
    } catch (_) {
      return false;
    }
  }
}
