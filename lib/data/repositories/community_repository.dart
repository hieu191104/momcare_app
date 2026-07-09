import 'dart:convert';
import 'package:dio/dio.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_constants.dart';
import '../../domain/entities/community_entities.dart';
import '../models/community_models.dart';

class CommunityRepository {
  final ApiClient _apiClient;

  CommunityRepository(this._apiClient);

  // ── Feed ──────────────────────────────────────────────────

  Future<List<CommunityPostEntity>> getFeed({int page = 1, int pageSize = 20}) async {
    try {
      final response = await _apiClient.get(
        ApiConstants.communityFeed,
        queryParameters: {'page': page, 'pageSize': pageSize},
        requireAuth: true,
      );
      final data = _extractData(response.data);
      final items = data['items'] as List? ?? [];
      return items
          .map((e) => CommunityPostModel.fromJson(e as Map<String, dynamic>).toEntity())
          .toList();
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  // ── Create Post ───────────────────────────────────────────

  Future<CommunityPostEntity> createPost({
    required String content,
    List<String>? imageUrls,
    List<String>? tags,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.communityPosts,
        data: {
          'content': content,
          if (imageUrls != null) 'imageUrls': imageUrls,
          if (tags != null) 'tags': tags,
        },
        requireAuth: true,
      );
      final data = _extractData(response.data);
      return CommunityPostModel.fromJson(data).toEntity();
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  // ── Like / Unlike ─────────────────────────────────────────

  Future<Map<String, dynamic>> toggleLike(String postId) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.communityPostLike(postId),
        requireAuth: true,
      );
      return _extractData(response.data) as Map<String, dynamic>;
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  // ── Comments ──────────────────────────────────────────────

  Future<List<CommunityCommentEntity>> getComments(
    String postId, {
    int page = 1,
    int pageSize = 30,
  }) async {
    try {
      final response = await _apiClient.get(
        ApiConstants.communityPostComments(postId),
        queryParameters: {'page': page, 'pageSize': pageSize},
        requireAuth: true,
      );
      final data = _extractData(response.data);
      final items = data['items'] as List? ?? [];
      return items
          .map((e) => CommunityCommentModel.fromJson(e as Map<String, dynamic>).toEntity())
          .toList();
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Future<CommunityCommentEntity> createComment(
    String postId, {
    required String content,
    String? parentCommentId,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.communityPostComments(postId),
        data: {
          'content': content,
          if (parentCommentId != null) 'parentCommentId': parentCommentId,
        },
        requireAuth: true,
      );
      final data = _extractData(response.data);
      return CommunityCommentModel.fromJson(data).toEntity();
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  // ── Delete Post ───────────────────────────────────────────

  Future<void> deletePost(String postId) async {
    try {
      await _apiClient.delete(
        ApiConstants.communityPostDelete(postId),
        requireAuth: true,
      );
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  // ── Search & Update ───────────────────────────────────────

  Future<List<CommunityPostEntity>> searchPosts({
    String? keyword,
    String? tag,
    int page = 1,
    int pageSize = 20,
  }) async {
    try {
      final response = await _apiClient.get(
        ApiConstants.communitySearch,
        queryParameters: {
          if (keyword != null && keyword.isNotEmpty) 'keyword': keyword,
          if (tag != null && tag.isNotEmpty) 'tag': tag,
          'page': page,
          'pageSize': pageSize,
        },
        requireAuth: true,
      );
      final data = _extractData(response.data);
      final items = data['items'] as List? ?? [];
      return items
          .map((e) => CommunityPostModel.fromJson(e as Map<String, dynamic>).toEntity())
          .toList();
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Future<CommunityPostEntity> updatePost(
    String postId, {
    String? content,
    List<String>? imageUrls,
    List<String>? tags,
  }) async {
    try {
      final response = await _apiClient.put(
        ApiConstants.communityPostUpdate(postId),
        data: {
          if (content != null) 'content': content,
          if (imageUrls != null) 'imageUrls': imageUrls,
          if (tags != null) 'tags': tags,
        },
        requireAuth: true,
      );
      final data = _extractData(response.data);
      return CommunityPostModel.fromJson(data).toEntity();
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Future<CommunityCommentEntity> updateComment(
    String commentId, {
    required String content,
  }) async {
    try {
      final response = await _apiClient.put(
        ApiConstants.communityCommentUpdate(commentId),
        data: {
          'content': content,
        },
        requireAuth: true,
      );
      final data = _extractData(response.data);
      return CommunityCommentModel.fromJson(data).toEntity();
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Future<void> deleteComment(String commentId) async {
    try {
      await _apiClient.delete(
        ApiConstants.communityCommentDelete(commentId),
        requireAuth: true,
      );
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  // ── Helper ────────────────────────────────────────────────

  dynamic _extractData(dynamic raw) {
    if (raw is String) {
      try { raw = jsonDecode(raw); } catch (_) {}
    }
    if (raw is Map<String, dynamic> && raw.containsKey('data')) {
      return raw['data'];
    }
    return raw;
  }
}
