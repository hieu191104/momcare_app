import 'dart:convert';
import 'package:dio/dio.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_constants.dart';
import '../../domain/entities/knowledge_entities.dart';
import '../models/api_models.dart';

/// Repository thuc te cho Knowledge
class KnowledgeRepositoryImpl {
  final ApiClient _apiClient;

  KnowledgeRepositoryImpl(this._apiClient);

  Future<List<KnowledgeCategoryEntity>> getCategories() async {
    try {
      final response = await _apiClient.get(
        ApiConstants.knowledgeCategories,
        requireAuth: false,
      );
      // API tra ve { success, message, data: [...] }
      var data = response.data;
      if (data is String) {
        try { data = jsonDecode(data); } catch (_) {}
      }
      List<dynamic> list;
      if (data is Map<String, dynamic> && data['data'] is List) {
        list = data['data'] as List<dynamic>;
      } else if (data is List) {
        list = data;
      } else {
        return [];
      }
      return list
          .map((e) => KnowledgeCategoryModel.fromJson(e as Map<String, dynamic>)
              .toEntity())
          .toList();
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Future<List<KnowledgeCategoryEntity>> getSubCategories(
    String categoryId,
  ) async {
    try {
      final response = await _apiClient.get(
        ApiConstants.knowledgeSubCategories(categoryId),
        requireAuth: false,
      );
      var data = response.data;
      if (data is String) {
        try { data = jsonDecode(data); } catch (_) {}
      }
      List<dynamic> list;
      if (data is Map<String, dynamic> && data['data'] is List) {
        list = data['data'] as List<dynamic>;
      } else if (data is List) {
        list = data;
      } else {
        return [];
      }
      return list
          .map((e) => KnowledgeCategoryModel.fromJson(e as Map<String, dynamic>)
              .toEntity())
          .toList();
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Future<List<KnowledgeArticleEntity>> getArticlesBySubCategory(
    String subCategoryId,
  ) async {
    try {
      final response = await _apiClient.get(
        ApiConstants.knowledgeBySubCategory(subCategoryId),
        requireAuth: false,
      );
      var data = response.data;
      if (data is String) {
        try { data = jsonDecode(data); } catch (_) {}
      }
      List<dynamic> list;
      if (data is Map<String, dynamic> && data['data'] is List) {
        list = data['data'] as List<dynamic>;
      } else if (data is List) {
        list = data;
      } else {
        return [];
      }
      return list
          .map((e) =>
              KnowledgeArticleModel.fromJson(e as Map<String, dynamic>)
                  .toEntity())
          .toList();
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Future<KnowledgeArticleEntity> getArticleById(String id) async {
    try {
      final response = await _apiClient.get(
        ApiConstants.knowledgeById(id),
        requireAuth: false,
      );
      var data = response.data;
      if (data is String) {
        try { data = jsonDecode(data); } catch (_) {}
      }
      Map<String, dynamic> articleJson;
      if (data is Map<String, dynamic> && data['data'] is Map) {
        articleJson = data['data'] as Map<String, dynamic>;
      } else {
        articleJson = data as Map<String, dynamic>;
      }
      return KnowledgeArticleModel.fromJson(articleJson).toEntity();
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Future<List<KnowledgeArticleEntity>> searchArticles(String keyword) async {
    try {
      final response = await _apiClient.get(
        ApiConstants.knowledgeSearch,
        queryParameters: {'keyword': keyword},
        requireAuth: false,
      );
      var data = response.data;
      if (data is String) {
        try { data = jsonDecode(data); } catch (_) {}
      }
      List<dynamic> list;
      if (data is Map<String, dynamic> && data['data'] is List) {
        list = data['data'] as List<dynamic>;
      } else if (data is List) {
        list = data;
      } else {
        return [];
      }
      return list
          .map((e) =>
              KnowledgeArticleModel.fromJson(e as Map<String, dynamic>)
                  .toEntity())
          .toList();
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Future<bool> toggleLike(String articleId) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.knowledgeLike(articleId),
      );
      var data = response.data;
      if (data is String) {
        try { data = jsonDecode(data); } catch (_) {}
      }
      if (data is Map<String, dynamic> && data['data'] != null) {
        return data['data']['isLiked'] as bool? ?? false;
      }
      return false;
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Future<List<KnowledgeCommentEntity>> getComments(String articleId) async {
    try {
      final response = await _apiClient.get(
        ApiConstants.knowledgeComments(articleId),
        requireAuth: false,
      );
      var data = response.data;
      if (data is String) {
        try { data = jsonDecode(data); } catch (_) {}
      }
      List<dynamic> list;
      if (data is Map<String, dynamic> && data['data'] is List) {
        list = data['data'] as List<dynamic>;
      } else if (data is List) {
        list = data;
      } else {
        return [];
      }
      return list
          .map((e) =>
              KnowledgeCommentModel.fromJson(e as Map<String, dynamic>)
                  .toEntity())
          .toList();
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Future<KnowledgeCommentEntity> addComment(String articleId, String content) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.knowledgeComments(articleId),
        data: {'content': content},
      );
      var data = response.data;
      if (data is String) {
        try { data = jsonDecode(data); } catch (_) {}
      }
      Map<String, dynamic> commentJson;
      if (data is Map<String, dynamic> && data['data'] is Map) {
        commentJson = data['data'] as Map<String, dynamic>;
      } else {
        commentJson = data as Map<String, dynamic>;
      }
      return KnowledgeCommentModel.fromJson(commentJson).toEntity();
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }
}
