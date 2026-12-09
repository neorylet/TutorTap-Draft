import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/chat.dart';
import '../models/message.dart';
import '../services/firestore_service.dart';

class ChatProvider extends ChangeNotifier {
  ChatProvider(this._firestoreService);

  final FirestoreService _firestoreService;

  final List<Chat> _chats = <Chat>[];
  final List<Message> _messages = <Message>[];

  StreamSubscription<List<Chat>>? _chatsSubscription;
  StreamSubscription<List<Message>>? _messagesSubscription;

  String _uid = '';
  String? _activeChatId;
  bool _isLoading = false;
  String? _error;
  bool _disposed = false;

  List<Chat> get chats => List<Chat>.unmodifiable(_chats);
  List<Message> get messages => List<Message>.unmodifiable(_messages);
  bool get isLoading => _isLoading;
  String? get error => _error;
  int get unreadChatCount => _chats.where((Chat c) => c.hasUnreadFor(_uid)).length;

  void watchChats(String uid) {
    if (_uid == uid && _chatsSubscription != null) return;
    _chatsSubscription?.cancel();
    _uid = uid;
    _isLoading = true;
    _error = null;
    scheduleMicrotask(_notify);
    _chatsSubscription = _firestoreService.watchChatsForUser(uid).listen(
      (List<Chat> chats) {
        _chats
          ..clear()
          ..addAll(chats);
        _isLoading = false;
        _error = null;
        _notify();
      },
      onError: (Object error) {
        debugPrint('[STREAM] watchChats failed: $error');
        scheduleMicrotask(() {
          _chats.clear();
          _isLoading = false;
          _error = error.toString();
          _notify();
        });
      },
    );
  }

  void watchMessages(String chatId, String uid) {
    _messagesSubscription?.cancel();
    _activeChatId = chatId;
    _uid = uid;
    _isLoading = true;
    _error = null;
    scheduleMicrotask(_notify);
    _messagesSubscription = _firestoreService.watchMessagesForChat(chatId, uid).listen(
      (List<Message> messages) {
        _messages
          ..clear()
          ..addAll(messages);
        _isLoading = false;
        _error = null;
        _notify();
      },
      onError: (Object error) {
        debugPrint('[STREAM] watchMessages failed: $error');
        scheduleMicrotask(() {
          _messages.clear();
          _isLoading = false;
          _error = error.toString();
          _notify();
        });
      },
    );
  }

  Future<bool> ensureChat({
    required String myUid,
    required String myName,
    String? myAvatar,
    required String peerUid,
    required String peerName,
    String? peerAvatar,
  }) async {
    try {
      await _firestoreService.ensureChat(
        myUid: myUid,
        myName: myName,
        myAvatar: myAvatar,
        peerUid: peerUid,
        peerName: peerName,
        peerAvatar: peerAvatar,
      );
      return true;
    } catch (error) {
      _error = error.toString();
      _notify();
      return false;
    }
  }

  Future<bool> sendMessage(String text) async {
    final String chatId = _activeChatId ?? '';
    if (chatId.isEmpty || _uid.isEmpty) {
      _error = 'Conversation is not ready.';
      _notify();
      return false;
    }
    final List<String> parts = chatId.split('_');
    final List<String> participants =
        parts.length == 2 && parts.contains(_uid)
            ? (List<String>.from(parts)..sort())
            : <String>[];
    if (participants.isEmpty) {
      _error = 'Conversation is not ready.';
      _notify();
      return false;
    }
    try {
      await _firestoreService.sendMessage(
        chatId: chatId,
        participants: participants,
        senderId: _uid,
        text: text,
      );
      return true;
    } catch (error) {
      _error = error.toString();
      _notify();
      return false;
    }
  }

  void clearError() {
    if (_error == null) return;
    _error = null;
    _notify();
  }

  void stopWatching() {
    _chatsSubscription?.cancel();
    _chatsSubscription = null;
    _messagesSubscription?.cancel();
    _messagesSubscription = null;
    _chats.clear();
    _messages.clear();
    _uid = '';
    _activeChatId = null;
    _isLoading = false;
    _error = null;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _chatsSubscription?.cancel();
    _messagesSubscription?.cancel();
    _disposed = true;
    super.dispose();
  }
}
