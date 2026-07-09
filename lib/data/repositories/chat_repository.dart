import 'dart:convert';
import 'package:dio/dio.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_constants.dart';
import '../../domain/entities/chat_entities.dart';
import '../models/chat_models.dart';

class ChatRepository {
  final ApiClient _apiClient;

  ChatRepository(this._apiClient);

  // ── Conversations ─────────────────────────────────────────

  Future<List<ConversationEntity>> getConversations() async {
    try {
      final response = await _apiClient.get(
        ApiConstants.chatConversations,
        requireAuth: true,
      );
      final data = _extractData(response.data);
      final list = data is List ? data : [];
      return list
          .map((e) => ConversationModel.fromJson(e as Map<String, dynamic>).toEntity())
          .toList();
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Future<ConversationEntity> getOrCreateConversation(String targetUserId) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.chatConversations,
        data: {'targetUserId': targetUserId},
        requireAuth: true,
      );
      final data = _extractData(response.data);
      return ConversationModel.fromJson(data as Map<String, dynamic>).toEntity();
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  // ── Messages ──────────────────────────────────────────────

  Future<List<ChatMessageEntity>> getMessages(
    String conversationId, {
    int page = 1,
    int pageSize = 30,
  }) async {
    try {
      final response = await _apiClient.get(
        ApiConstants.chatMessages(conversationId),
        queryParameters: {'page': page, 'pageSize': pageSize},
        requireAuth: true,
      );
      final data = _extractData(response.data);
      final items = data['items'] as List? ?? [];
      return items
          .map((e) => ChatMessageModel.fromJson(e as Map<String, dynamic>).toEntity())
          .toList();
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Future<void> markRead(String conversationId) async {
    try {
      await _apiClient.post(
        ApiConstants.chatMarkRead(conversationId),
        requireAuth: true,
      );
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  // ── Search Users ──────────────────────────────────────────

  Future<List<ParticipantEntity>> searchUsers(String keyword, {int page = 1}) async {
    try {
      final response = await _apiClient.get(
        ApiConstants.chatUserSearch,
        queryParameters: {'keyword': keyword, 'page': page},
        requireAuth: true,
      );
      final data = _extractData(response.data) as List? ?? [];
      return data
          .map((e) => ParticipantModel.fromJson(e as Map<String, dynamic>).toEntity())
          .toList();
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
