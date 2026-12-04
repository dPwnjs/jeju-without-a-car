import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_without_a_car/privacy.dart';
import 'package:jeju_without_a_car/chat.dart';
import 'package:jeju_without_a_car/controllers/auth_controller.dart';
import 'package:jeju_without_a_car/controllers/chat_controller.dart';

import '../support.dart';

// web hooks/useChat.ts 와 같은 흐름을 컨트롤러만으로 봅니다(가짜 서버).
void main() {
  late FakeServer server;
  late AuthController auth;
  var lang = 'en';
  ChatController make() => ChatController(api: server.client(), lang: () => lang, auth: auth);

  Future<void> signIn() async {
    await auth.sendCode('a@b.co', privacyVersion);
    await auth.verifyCode('a@b.co', FakeServer.goodCode);
  }

  Future<void> settle(ChatController c) async {
    while (c.busy) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  setUp(() {
    server = FakeServer();
    auth = AuthController(server.client(), SecretStore.memory());
    lang = 'en';
  });

  test('로그인 없이 보내면: 질문은 남기고 로그인 칸으로(로그인 만료 안내)', () async {
    final c = make();
    expect(c.send('hi'), isTrue);
    await settle(c);
    expect(c.messages.single.content, 'hi');
    expect((c.errorKey, c.errorAction, c.loginExpired), ('chat.error.login', ChatErrorAction.login, true));
  });

  test('보내면 답 · 남은 무료 횟수, 언어는 보내는 순간의 것', () async {
    await signIn();
    final c = make();
    await c.loadQuota();
    expect(c.freeLeft, 3);
    c.send('  hi  ');
    expect(c.busy, isTrue);
    expect(c.send('again'), isFalse); // 기다리는 중에는 못 보냄
    await settle(c);
    expect(c.messages.map((m) => m.content), ['hi', 'Answer to: hi [en]']);
    expect(c.freeLeft, 2);
    lang = 'ar';
    c.send('two');
    await settle(c);
    expect(c.messages.last.content, 'Answer to: two [ar]');
    // 앞 대화가 함께 감
    expect((jsonDecode(server.requests.last.body)['history'] as List).length, 2);
  });

  test('무료 3번을 다 쓰면 키 칸으로, 키를 넣고 다시 시도하면 같은 질문을 키로 한 번만', () async {
    await signIn();
    server.freeLeft = 0;
    final c = make();
    c.send('q');
    await settle(c);
    expect((c.errorKey, c.errorAction, c.freeLeft), ('chat.key.title', ChatErrorAction.key, 0));
    await auth.saveKey(FakeServer.goodKey);
    c.retry(FakeServer.goodKey);
    await settle(c);
    expect(c.messages.map((m) => m.content), ['q', 'Answer (own key) to: q [en]']);
    expect(c.errorKey, isNull);
    expect(c.freeLeft, isNull); // 본인 키로 물으면 횟수 모름
  });

  test('본인 키가 거절되면 기기에서 지움', () async {
    await signIn();
    await auth.saveKey('AIzaWRONG-key-0123456789abcdef');
    final c = make();
    c.send('q');
    await settle(c);
    expect((c.errorKey, c.errorAction), ('chat.key.invalid', ChatErrorAction.key));
    expect(auth.ownKey, isNull);
  });

  test('서버가 꺼졌거나 바쁘면 다시 시도할 오류, 대화는 그대로', () async {
    await signIn();
    final c = make();
    c.send('first');
    await settle(c);
    server.status = {'/chat': 429};
    server.detail = {'/chat': 'too_fast'};
    c.send('second');
    await settle(c);
    expect((c.errorKey, c.errorAction), ('chat.error.tooFast', ChatErrorAction.retry));
    expect(c.messages.map((m) => m.content), ['first', 'Answer to: first [en]', 'second']);
    server.status = {};
    c.retry();
    await settle(c);
    expect(c.messages.map((m) => m.content), ['first', 'Answer to: first [en]', 'second', 'Answer to: second [en]']);
  });

  test('로그아웃 · 로그인 때 앞 사람의 오류 · 횟수를 지움(대화는 남김)', () async {
    await signIn();
    final c = make();
    server.freeLeft = 0;
    c.send('q');
    await settle(c);
    c.resetAccount();
    expect((c.errorKey, c.errorAction, c.freeLeft, c.loginExpired), (null, null, null, false));
    expect(c.messages, hasLength(1));
  });
}
