import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_without_a_car/privacy.dart';
import 'package:jeju_without_a_car/api/api_client.dart';
import 'package:jeju_without_a_car/controllers/auth_controller.dart';

import '../support.dart';

void main() {
  var now = 1000000;
  int clock() => now;
  setUp(() => now = 1000000);

  String saved(int expiresAt) => jsonEncode({'access_token': 'saved-access', 'refresh_token': 'saved-refresh', 'expires_at': expiresAt});

  test('저장해 둔 로그인 · 본인 키를 읽음, 손상된 값은 버림', () async {
    final a = AuthController(FakeServer().client(), SecretStore.memory({sessionStoreKey: saved(now + 3600000), ownKeyStoreKey: 'k'}), now: clock);
    expect(a.loaded, isFalse);
    await a.load();
    expect((a.loaded, a.signedIn, a.ownKey), (true, true, 'k'));

    final bad = AuthController(FakeServer().client(), SecretStore.memory({sessionStoreKey: '{"x":1}'}), now: clock);
    await bad.load();
    expect((bad.loaded, bad.signedIn), (true, false));
  });

  test('보안 저장소가 고장 나도 앱은 로그인 안 된 상태로 계속', () async {
    final broken = SecretStore(read: (_) async => throw Exception('keychain'), write: (_, _) async => throw Exception('keychain'));
    final a = AuthController(FakeServer().client(), broken, now: clock);
    await a.load();
    expect((a.loaded, a.signedIn), (true, false));
    await a.saveKey('k'); // 저장 못 해도 이번 실행 동안은 씀
    expect(a.ownKey, 'k');
  });

  test('메일 → 코드로 로그인하면 기기에 저장, 틀린 코드는 400', () async {
    final server = FakeServer();
    final store = SecretStore.memory();
    final a = AuthController(server.client(), store, now: clock);
    await a.sendCode(' a@b.co ', privacyVersion);
    expect(server.emails, ['a@b.co']);
    await expectLater(a.verifyCode('a@b.co', '000000'), throwsA(isA<ApiException>().having((e) => e.status, 'status', 400)));
    expect(a.signedIn, isFalse);
    await a.verifyCode('a@b.co', '123 456'); // 띄어 붙여 넣어도
    expect(a.signedIn, isTrue);
    expect(jsonDecode((await store.read(sessionStoreKey))!), {'access_token': 'access-1', 'refresh_token': 'refresh-1', 'expires_at': now + 3600000});
    await a.signOut();
    expect(await store.read(sessionStoreKey), isNull);
  });

  test('만료 1분 전이면 연장하고, 동시에 불러도 한 번만', () async {
    final server = FakeServer();
    final a = AuthController(server.client(), SecretStore.memory({sessionStoreKey: saved(now + 30000)}), now: clock);
    await a.load();
    final tokens = await Future.wait([a.getToken(), a.getToken(), a.getToken()]);
    expect(tokens, ['access-r1', 'access-r1', 'access-r1']);
    expect(server.refreshes, 1);
    expect(await a.getToken(), 'access-r1'); // 새 토큰은 1시간짜리라 또 연장하지 않음
    expect(server.refreshes, 1);
  });

  test('연장이 거절되면(401) 로그아웃, 서버에 못 닿으면 지금 토큰으로', () async {
    final rejected = AuthController(FakeServer(status: {'/auth/refresh': 401}).client(), SecretStore.memory({sessionStoreKey: saved(now)}), now: clock);
    await rejected.load();
    expect(await rejected.getToken(), isNull);
    expect(rejected.signedIn, isFalse);

    final offline = AuthController(deadServer(), SecretStore.memory({sessionStoreKey: saved(now)}), now: clock);
    await offline.load();
    expect(await offline.getToken(), 'saved-access');
    expect(offline.signedIn, isTrue);
  });

  test('본인 키는 앞뒤 빈칸을 빼고 저장, 지우면 저장소에서도', () async {
    final store = SecretStore.memory();
    final a = AuthController(FakeServer().client(), store, now: clock);
    await a.saveKey('  key  ');
    expect((a.ownKey, await store.read(ownKeyStoreKey)), ('key', 'key'));
    await a.clearKey();
    expect((a.ownKey, await store.read(ownKeyStoreKey)), (null, null));
  });

  test('연장을 기다리는 사이 로그아웃하면 옛 로그인을 되살리지 않음', () async {
    final a = AuthController(FakeServer().client(), SecretStore.memory({sessionStoreKey: saved(now)}), now: clock);
    await a.load();
    final pending = a.getToken();
    await a.signOut();
    expect(await pending, isNull);
    expect(a.signedIn, isFalse);
  });

  test('계정 삭제: 성공하면 이 기기의 로그인 · 본인 키도 지움, 실패하면 그대로', () async {
    final server = FakeServer(status: {'/auth/me': 502}, detail: {'/auth/me': 'chat_failed'});
    final store = SecretStore.memory({sessionStoreKey: saved(now + 3600000), ownKeyStoreKey: 'k'});
    final a = AuthController(server.client(), store, now: clock);
    await a.load();
    await expectLater(a.deleteAccount(), throwsA(isA<ApiException>().having((e) => e.status, 'status', 502)));
    expect((a.signedIn, a.ownKey), (true, 'k'));

    server.status = {};
    await a.deleteAccount();
    expect((a.signedIn, a.ownKey, server.deleted), (false, null, 1));
    expect((await store.read(sessionStoreKey), await store.read(ownKeyStoreKey)), (null, null));
    // 로그인이 없으면 401 과 같게(화면은 "다시 로그인")
    await expectLater(a.deleteAccount(), throwsA(isA<ApiException>().having((e) => e.status, 'status', 401)));
  });
}
