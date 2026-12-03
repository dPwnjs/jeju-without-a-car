// 챗봇 상태 관리: 메시지 보내기 · 대기 · 오류 상태.
import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../models/place.dart';

enum ChatStatus { idle, loading, error, ok }

class ChatController extends ChangeNotifier {
  final ApiClient _api;
  final String lang;

  ChatController({required ApiClient api, required this.lang}) : _api = api;

  ChatStatus _status = ChatStatus.idle;
  ChatStatus get status => _status;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  final List<ChatMessage> _messages = [];
  List<ChatMessage> get messages => List.unmodifiable(_messages);

  Future<void> send(String message) async {
    if (message.trim().isEmpty) return;

    _errorMessage = null;
    _status = ChatStatus.loading;
    notifyListeners();

    try {
      final response = await _api.chat(message.trim(), _messages, lang: lang);
      _messages.add(ChatMessage(role: 'user', content: message.trim()));
      _messages.add(ChatMessage(role: 'model', content: response));
      _status = ChatStatus.ok;
    } catch (e) {
      _errorMessage = e.toString();
      _status = ChatStatus.error;
    }
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}