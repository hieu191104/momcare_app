import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:signalr_netcore/signalr_client.dart';
import '../network/api_constants.dart';
import '../storage/token_storage.dart';

/// Service quản lý kết nối SignalR với backend ChatHub.
/// Là Singleton — giữ kết nối suốt vòng đời app.
class ChatHubService {
  final TokenStorage _tokenStorage;

  HubConnection? _connection;

  // Stream controllers cho các sự kiện real-time
  final _messageController = StreamController<Map<String, dynamic>>.broadcast();
  final _readReceiptController = StreamController<Map<String, dynamic>>.broadcast();
  final _userOnlineController = StreamController<String>.broadcast();
  final _userOfflineController = StreamController<String>.broadcast();
  final _recalledController = StreamController<Map<String, dynamic>>.broadcast();
  final _editedController = StreamController<Map<String, dynamic>>.broadcast();
  final _typingController = StreamController<Map<String, dynamic>>.broadcast();

  Stream<Map<String, dynamic>> get onMessageReceived => _messageController.stream;
  Stream<Map<String, dynamic>> get onMessagesRead => _readReceiptController.stream;
  Stream<String> get onUserOnline => _userOnlineController.stream;
  Stream<String> get onUserOffline => _userOfflineController.stream;
  Stream<Map<String, dynamic>> get onMessageRecalled => _recalledController.stream;
  Stream<Map<String, dynamic>> get onMessageEdited => _editedController.stream;
  Stream<Map<String, dynamic>> get onUserTyping => _typingController.stream;

  bool get isConnected =>
      _connection?.state == HubConnectionState.Connected;

  ChatHubService(this._tokenStorage);

  /// Kết nối tới SignalR Hub với JWT token hiện tại
  Future<void> connect() async {
    if (_connection != null &&
        (_connection!.state == HubConnectionState.Connected ||
         _connection!.state == HubConnectionState.Connecting)) return;

    final token = _tokenStorage.accessToken ?? '';

    final httpOptions = HttpConnectionOptions(
      accessTokenFactory: () async => token,
      // Bỏ qua SSL certificate cho dev environment
      httpClient: kIsWeb
          ? null
          : (Platform.isAndroid || Platform.isIOS || Platform.isMacOS)
              ? null
              : null,
      logMessageContent: false,
    );

    _connection = HubConnectionBuilder()
        .withUrl(ApiConstants.chatHubUrl, options: httpOptions)
        .withAutomaticReconnect()
        .build();

    // Đăng ký listeners
    _connection!.on('ReceiveMessage', (args) {
      debugPrint('[ChatHubService] on ReceiveMessage event received: $args');
      if (args != null && args.isNotEmpty) {
        final msg = args[0];
        if (msg is Map) {
          final map = Map<String, dynamic>.from(msg);
          _messageController.add(map);
        }
      }
    });

    _connection!.on('MessagesRead', (args) {
      debugPrint('[ChatHubService] on MessagesRead event received: $args');
      if (args != null && args.isNotEmpty) {
        final data = args[0];
        if (data is Map) {
          final map = Map<String, dynamic>.from(data);
          _readReceiptController.add(map);
        }
      }
    });

    _connection!.on('UserOnline', (args) {
      debugPrint('[ChatHubService] on UserOnline event received: $args');
      if (args != null && args.isNotEmpty) {
        _userOnlineController.add(args[0].toString());
      }
    });

    _connection!.on('UserOffline', (args) {
      debugPrint('[ChatHubService] on UserOffline event received: $args');
      if (args != null && args.isNotEmpty) {
        _userOfflineController.add(args[0].toString());
      }
    });

    _connection!.on('MessageRecalled', (args) {
      debugPrint('[ChatHubService] on MessageRecalled event received: $args');
      if (args != null && args.isNotEmpty) {
        final msg = args[0];
        if (msg is Map) {
          _recalledController.add(Map<String, dynamic>.from(msg));
        }
      }
    });

    _connection!.on('MessageEdited', (args) {
      debugPrint('[ChatHubService] on MessageEdited event received: $args');
      if (args != null && args.isNotEmpty) {
        final msg = args[0];
        if (msg is Map) {
          _editedController.add(Map<String, dynamic>.from(msg));
        }
      }
    });

    _connection!.on('UserTyping', (args) {
      debugPrint('[ChatHubService] on UserTyping event received: $args');
      if (args != null && args.isNotEmpty) {
        final msg = args[0];
        if (msg is Map) {
          _typingController.add(Map<String, dynamic>.from(msg));
        }
      }
    });

    try {
      await _connection!.start();
      debugPrint('[ChatHub] Connected ✓ (State: ${_connection!.state})');
    } catch (e) {
      debugPrint('[ChatHub] Connection failed: $e');
    }
  }

  /// Tham gia vào group của conversation để nhận messages real-time
  Future<void> joinConversation(String conversationId) async {
    debugPrint('[ChatHubService] Attempting to join conversation group: $conversationId');
    if (!isConnected) {
      debugPrint('[ChatHubService] Not connected, attempting to connect...');
      await connect();
    }
    if (isConnected) {
      await _connection?.invoke('JoinConversation', args: [conversationId]);
      debugPrint('[ChatHubService] Joined conversation group: $conversationId successfully');
    } else {
      debugPrint('[ChatHubService] Cannot join conversation: Connection is not active');
      throw Exception('SignalR connection is not active');
    }
  }

  /// Rời group của conversation
  Future<void> leaveConversation(String conversationId) async {
    debugPrint('[ChatHubService] Leaving conversation group: $conversationId');
    await _connection?.invoke('LeaveConversation', args: [conversationId]);
  }

  /// Gửi tin nhắn qua SignalR
  Future<void> sendMessage(String conversationId, String content, {String? replyToMessageId}) async {
    debugPrint('[ChatHubService] Sending message via SignalR: group: $conversationId content: $content, replyTo: $replyToMessageId');
    if (!isConnected) {
      debugPrint('[ChatHubService] Not connected, attempting to connect...');
      await connect();
    }
    if (isConnected) {
      await _connection?.invoke('SendMessage', args: [
        conversationId,
        content,
        'TEXT',
        replyToMessageId ?? '',
      ]);
      debugPrint('[ChatHubService] SendMessage invoked successfully');
    } else {
      debugPrint('[ChatHubService] Cannot send message: Connection is not active');
      throw Exception('SignalR connection is not active');
    }
  }

  /// Thu hồi tin nhắn qua SignalR
  Future<void> recallMessage(String messageId) async {
    debugPrint('[ChatHubService] Recalling message: $messageId');
    if (isConnected) {
      await _connection?.invoke('RecallMessage', args: [messageId]);
    } else {
      throw Exception('SignalR connection is not active');
    }
  }

  /// Chỉnh sửa tin nhắn qua SignalR
  Future<void> editMessage(String messageId, String newContent) async {
    debugPrint('[ChatHubService] Editing message: $messageId to content: $newContent');
    if (isConnected) {
      await _connection?.invoke('EditMessage', args: [messageId, newContent]);
    } else {
      throw Exception('SignalR connection is not active');
    }
  }

  /// Gửi trạng thái đang gõ chữ qua SignalR
  Future<void> sendTyping(String conversationId, bool isTyping) async {
    if (isConnected) {
      await _connection?.invoke('SendTyping', args: [conversationId, isTyping]);
    }
  }

  /// Đánh dấu đã đọc qua SignalR
  Future<void> markRead(String conversationId) async {
    if (!isConnected) return;
    debugPrint('[ChatHubService] Marking messages as read for conversation: $conversationId');
    await _connection?.invoke('MarkRead', args: [conversationId]);
  }

  /// Ngắt kết nối và giải phóng tài nguyên
  Future<void> disconnect() async {
    await _connection?.stop();
    _connection = null;
    debugPrint('[ChatHub] Disconnected');
  }

  void dispose() {
    _messageController.close();
    _readReceiptController.close();
    _userOnlineController.close();
    _userOfflineController.close();
    _recalledController.close();
    _editedController.close();
    _typingController.close();
    disconnect();
  }
}
