// 챗봇 계산(화면 없이 테스트). web/src/lib/chat.ts 와 같은 규칙입니다.
// 길이 제한은 서버(docs/api.md 챗봇)와 같아야 합니다. 화면에서 먼저 막아 422 를 보지 않게 하려는 것.

import 'models/place.dart';

const maxMessage = 500;
const maxHistory = 10;

/// 남은 글자 수를 보여 주기 시작하는 길이. 처음부터 보이면 시끄러워서.
const showCountFrom = 400;

/// 처음 대화창에 보여 줄 예시 질문(문구 키).
const exampleKeys = ['chat.example1', 'chat.example2', 'chat.example3'];

/// 오류 뒤에 화면이 할 일: 다시 로그인 · 본인 키 넣기 · 그냥 다시 시도.
enum ChatErrorAction { login, key, retry }

/// 보낼 수 있는 질문인지. 비었거나 길거나 답을 기다리는 중이면 안 됨.
bool canSend(String text, bool busy) {
  final t = text.trim();
  return !busy && t.isNotEmpty && t.length <= maxMessage;
}

/// 서버로 보낼 앞 대화: 최근 것만(서버 한도 10개).
List<ChatMessage> historyForRequest(List<ChatMessage> messages) =>
    messages.length <= maxHistory ? List.of(messages) : messages.sublist(messages.length - maxHistory);

/// 서버가 돌려준 상태 번호 · detail(docs/api.md 챗봇 표) → 오류 문구 키. 0 은 서버에 닿지 못함.
String chatErrorKey(int status, String? detail) {
  if (status == 0) return 'chat.error.offline';
  switch (detail) {
    case 'login_required':
      return 'chat.error.login';
    case 'free_used_up':
      return 'chat.key.title';
    case 'own_key_invalid':
      return 'chat.key.invalid';
    case 'too_fast':
      return 'chat.error.tooFast';
    case 'daily_limit':
      return 'chat.error.dailyLimit';
  }
  if (status == 503) return 'chat.error.unavailable';
  if (status == 429) return 'chat.error.busy';
  return 'chat.error.failed';
}

ChatErrorAction chatErrorAction(String? detail) {
  if (detail == 'login_required') return ChatErrorAction.login;
  if (detail == 'free_used_up' || detail == 'own_key_invalid') return ChatErrorAction.key;
  return ChatErrorAction.retry;
}

/// 로그인 메일 보내기 실패 → 문구 키. 429: 메일 한도, 422 · 400: 서버가 주소 모양을 거절.
String sendEmailErrorKey(int status) => switch (status) {
      429 => 'chat.login.limit',
      422 || 400 => 'chat.login.invalid',
      0 => 'chat.error.offline',
      _ => 'chat.login.failed',
    };

/// 코드 확인 실패 → 문구 키. 400 code_invalid · 422(모양), 429 too_many_tries.
String verifyCodeErrorKey(int status) => switch (status) {
      400 || 422 => 'app.chat.code.invalid',
      429 => 'app.chat.code.tooMany',
      0 => 'chat.error.offline',
      _ => 'chat.login.failed',
    };

/// 본인 키 확인 실패 → 문구 키(web ChatKeyForm 과 같음).
String keyCheckErrorKey(int status, String? detail) {
  if (detail == 'own_key_invalid') return 'chat.key.invalid';
  if (status == 0) return 'chat.error.offline';
  if (status == 429) return 'chat.error.busy';
  return 'chat.error.failed';
}
