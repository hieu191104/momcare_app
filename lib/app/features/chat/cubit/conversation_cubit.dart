import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/services/chat_hub_service.dart';
import '../../../../data/repositories/chat_repository.dart';
import 'chat_state.dart';

class ConversationCubit extends Cubit<ConversationState> {
  final ChatRepository _repository;
  final ChatHubService _hubService;
  StreamSubscription? _messageSubscription;

  ConversationCubit(this._repository, this._hubService) : super(const ConversationInitial()) {
    // Tự động cập nhật lại danh sách cuộc trò chuyện khi có tin nhắn mới qua SignalR
    _messageSubscription = _hubService.onMessageReceived.listen((_) {
      loadConversationsSilent();
    });
  }

  Future<void> loadConversations() async {
    emit(const ConversationLoading());
    try {
      final conversations = await _repository.getConversations();
      emit(ConversationsLoaded(conversations));
    } catch (e) {
      emit(ConversationError(e.toString().replaceAll('Exception: ', '')));
    }
  }

  Future<void> loadConversationsSilent() async {
    try {
      final conversations = await _repository.getConversations();
      emit(ConversationsLoaded(conversations));
    } catch (_) {}
  }

  Future<String?> getOrCreateConversation(String targetUserId) async {
    try {
      final conversation = await _repository.getOrCreateConversation(targetUserId);
      return conversation.id;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> close() {
    _messageSubscription?.cancel();
    return super.close();
  }
}
