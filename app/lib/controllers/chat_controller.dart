// 챗봇 대화 상태. web hooks/useChat.ts 와 같은 규칙입니다.
// 대화 목록 하나만 들고, 실패해도 앞 대화는 지우지 않습니다(다시 시도로 같은 질문을 또 보냄).
import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../chat.dart';
import '../models/place.dart';
import 'auth_controller.dart';
import 'safe_notifier.dart';

class ChatController extends ChangeNotifier with SafeNotifier {
  ChatController({required ApiClient api, required String Function() lang, required AuthController auth})
      : _api = api,
        _lang = lang,
        _auth = auth;

  final ApiClient _api;
  // 언어를 바꾸면 다음 질문부터 그 언어로 답하게, 값이 아니라 함수로 받습니다.
  final String Function() _lang;
  final AuthController _auth;

  final List<ChatMessage> _messages = [];
  List<ChatMessage> get messages => List.unmodifiable(_messages);

  bool busy = false;

  /// 마지막 질문이 실패했을 때 오류 문구 키. 그 질문은 messages 끝에 남아 있습니다.
  String? errorKey;

  /// 오류 뒤에 할 일: 다시 로그인 · 본인 키 넣기 · 다시 시도.
  ChatErrorAction? errorAction;

  /// 남은 무료 질문. 본인 키로 물었거나 아직 모르면 null.
  int? freeLeft;

  /// 로그인이 만료돼 로그인 칸으로 돌아갔는지(그 칸에 이유를 보여 줌).
  bool loginExpired = false;

  Future<void> _ask(String question, List<ChatMessage> before, String? key) async {
    busy = true;
    _messages
      ..clear()
      ..addAll(before)
      ..add(ChatMessage(role: 'user', content: question));
    errorKey = null;
    errorAction = null;
    notifyListeners();
    try {
      final token = await _auth.getToken();
      if (token == null) throw const ApiException('Sign in first.', statusCode: 401, detail: 'login_required');
      final r = await _api.chat(question, historyForRequest(before), lang: _lang(), token: token, ownKey: key);
      _messages.add(ChatMessage(role: 'model', content: r.response));
      freeLeft = r.freeLeft;
    } on ApiException catch (e) {
      _fail(e.status, e.detail);
    } catch (_) {
      _fail(0, null);
    }
    busy = false;
    notifyListeners();
  }

  void _fail(int status, String? detail) {
    errorKey = chatErrorKey(status, detail);
    errorAction = chatErrorAction(detail);
    if (detail == 'free_used_up') freeLeft = 0;
    if (detail == 'login_required') expireLogin();
    // 틀린 키를 기기에 계속 두지 않게 지움
    if (detail == 'own_key_invalid') _auth.clearKey();
  }

  /// 서버가 로그인이 만료됐다고 답했을 때: 로그인 칸으로 돌아가 이유를 보여 줌.
  void expireLogin() {
    loginExpired = true;
    _auth.signOut();
    notifyListeners();
  }

  /// 보낼 수 있으면 보내고 true(화면은 입력칸을 비움).
  bool send(String text) {
    if (!canSend(text, busy)) return false;
    _ask(text.trim(), List.of(_messages), _auth.ownKey);
    return true;
  }

  /// 실패한 마지막 질문을 다시 보냄. 본인 키를 막 저장했으면 그 키로.
  void retry([String? keyNow]) {
    if (errorKey == null || busy || _messages.isEmpty || _messages.last.role != 'user') return;
    final last = _messages.last;
    _ask(last.content, _messages.sublist(0, _messages.length - 1), keyNow ?? _auth.ownKey);
  }

  /// 남은 무료 횟수를 서버에 물어봄(창을 열 때 · 로그인 직후). 실패해도 질문은 할 수 있으니 조용히 넘어갑니다.
  Future<void> loadQuota() async {
    final token = await _auth.getToken();
    if (token == null) return;
    try {
      freeLeft = await _api.quota(token);
      notifyListeners();
    } on ApiException catch (e) {
      if (e.detail == 'login_required') expireLogin();
    }
  }

  /// 키 칸에서 취소: 키 오류를 지워 질문 칸으로 돌아감(무료가 남았으면 그대로 물을 수 있게). web useChat 의 dismissError.
  void dismissKeyError() {
    errorKey = null;
    errorAction = null;
    notifyListeners();
  }

  /// 로그인 · 로그아웃 때: 앞 사람의 오류 · 남은 횟수가 남지 않게 지웁니다(대화는 그대로).
  void resetAccount() {
    errorKey = null;
    errorAction = null;
    freeLeft = null;
    loginExpired = false;
    notifyListeners();
  }
}
