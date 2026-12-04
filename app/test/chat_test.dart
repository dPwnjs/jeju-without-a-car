import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_without_a_car/chat.dart';
import 'package:jeju_without_a_car/messages.g.dart';
import 'package:jeju_without_a_car/models/place.dart';

// web/src/lib/chat.test.ts 와 같은 경우입니다.
void main() {
  test('빈 질문 · 500자 넘는 질문 · 기다리는 중에는 못 보냄', () {
    expect(canSend('  ', false), isFalse);
    expect(canSend('hi', true), isFalse);
    expect(canSend('a' * maxMessage, false), isTrue);
    expect(canSend('a' * (maxMessage + 1), false), isFalse);
    expect(canSend('  hi  ', false), isTrue);
  });

  test('앞 대화는 최근 10개만 보냄', () {
    final msgs = [for (var i = 0; i < 13; i++) ChatMessage(role: i.isOdd ? 'model' : 'user', content: '$i')];
    final sent = historyForRequest(msgs);
    expect(sent, hasLength(10));
    expect(sent.first.content, '3');
    expect(historyForRequest([]), isEmpty);
  });

  test('서버 상태 번호 · detail 마다 다른 오류 문구', () {
    expect(chatErrorKey(0, null), 'chat.error.offline');
    expect(chatErrorKey(503, 'chat_unavailable'), 'chat.error.unavailable');
    expect(chatErrorKey(429, 'chat_busy'), 'chat.error.busy');
    expect(chatErrorKey(429, 'too_fast'), 'chat.error.tooFast');
    expect(chatErrorKey(429, 'daily_limit'), 'chat.error.dailyLimit');
    expect(chatErrorKey(401, 'login_required'), 'chat.error.login');
    expect(chatErrorKey(403, 'free_used_up'), 'chat.key.title');
    expect(chatErrorKey(400, 'own_key_invalid'), 'chat.key.invalid');
    expect(chatErrorKey(502, 'chat_failed'), 'chat.error.failed');
    expect(chatErrorKey(422, null), 'chat.error.failed');
  });

  test('오류 뒤에 할 일', () {
    expect(chatErrorAction('login_required'), ChatErrorAction.login);
    expect(chatErrorAction('free_used_up'), ChatErrorAction.key);
    expect(chatErrorAction('own_key_invalid'), ChatErrorAction.key);
    expect(chatErrorAction('chat_busy'), ChatErrorAction.retry);
    expect(chatErrorAction(null), ChatErrorAction.retry);
  });

  test('로그인 메일 · 코드 · 키 확인 실패 문구', () {
    expect([for (final s in [429, 422, 400, 0, 502]) sendEmailErrorKey(s)],
        ['chat.login.limit', 'chat.login.invalid', 'chat.login.invalid', 'chat.error.offline', 'chat.login.failed']);
    expect([for (final s in [400, 422, 429, 0, 502]) verifyCodeErrorKey(s)],
        ['app.chat.code.invalid', 'app.chat.code.invalid', 'app.chat.code.tooMany', 'chat.error.offline', 'chat.login.failed']);
    expect(keyCheckErrorKey(400, 'own_key_invalid'), 'chat.key.invalid');
    expect(keyCheckErrorKey(0, null), 'chat.error.offline');
    expect(keyCheckErrorKey(429, 'chat_busy'), 'chat.error.busy');
    expect(keyCheckErrorKey(502, null), 'chat.error.failed');
  });

  test('쓰는 문구 키가 en.json 에 모두 있고, 새 앱 문구는 10개 언어 모두 번역됨', () {
    final en = generatedMessages['en']!;
    final details = ['login_required', 'free_used_up', 'own_key_invalid', 'too_fast', 'daily_limit', 'chat_busy', 'chat_unavailable', null];
    final keys = [
      ...exampleKeys,
      chatErrorKey(0, null),
      for (final d in details) chatErrorKey(400, d),
      for (final s in [429, 400, 0, 502]) ...[sendEmailErrorKey(s), verifyCodeErrorKey(s)],
    ];
    for (final k in keys) {
      expect(en.containsKey(k), isTrue, reason: k);
    }
    final appChat = en.keys.where((k) => k.startsWith('app.chat.')).toList();
    expect(appChat, hasLength(9));
    for (final lang in generatedMessages.keys) {
      for (final k in appChat) {
        expect(generatedMessages[lang]![k], isNotEmpty, reason: '$lang $k');
      }
      expect(generatedMessages[lang]!['app.chat.login.sent'], contains('{email}'), reason: lang);
    }
  });
}
