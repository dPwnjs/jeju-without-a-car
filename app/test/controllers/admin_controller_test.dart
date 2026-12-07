import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_without_a_car/admin.dart';
import 'package:jeju_without_a_car/controllers/admin_controller.dart';
import 'package:jeju_without_a_car/controllers/auth_controller.dart';
import 'package:jeju_without_a_car/models/place.dart';

import '../support.dart';

void main() {
  var now = 1000000;
  int clock() => now;
  setUp(() => now = 1000000);
  String saved(int expiresAt) => jsonEncode({'access_token': 'saved-access', 'refresh_token': 'saved-refresh', 'expires_at': expiresAt});

  // 저장해 둔 로그인이 있는 상태(load 를 부르기 전)
  AuthController signedIn(FakeServer server, {int ttl = 3600000}) =>
      AuthController(server.client(), SecretStore.memory({sessionStoreKey: saved(now + ttl)}), now: clock);

  int meCalls(FakeServer s) => s.calls.where((u) => u.path == '/admin/me').length;

  group('관리자 확인(/admin/me)', () {
    test('관리자면 admin + 이메일, 아니면 notAdmin, 로그인 안 했으면 묻지 않음', () async {
      final server = FakeServer()..admin = true;
      final auth = signedIn(server);
      final access = AdminAccessController(server.client(), auth);
      expect(access.kind, AccessKind.signedOut); // 저장소를 읽기 전
      await auth.load();
      await pumpEventQueue();
      expect((access.kind, access.email), (AccessKind.admin, 'a@b.co'));

      final other = FakeServer();
      final a2 = signedIn(other);
      final acc2 = AdminAccessController(other.client(), a2);
      await a2.load();
      await pumpEventQueue();
      expect(acc2.kind, AccessKind.notAdmin);

      final none = FakeServer();
      final a3 = AuthController(none.client(), SecretStore.memory(), now: clock);
      final acc3 = AdminAccessController(none.client(), a3);
      await a3.load();
      await pumpEventQueue();
      expect((acc3.kind, meCalls(none)), (AccessKind.signedOut, 0));
    });

    test('토큰을 연장해도 다시 묻지 않고, 로그아웃하면 바로 관리자가 아님', () async {
      final server = FakeServer()..admin = true;
      final auth = signedIn(server, ttl: 30000); // 곧 만료 → getToken 이 연장
      final access = AdminAccessController(server.client(), auth);
      await auth.load();
      await pumpEventQueue();
      expect((access.kind, server.refreshes, meCalls(server)), (AccessKind.admin, 1, 1));

      await auth.signOut();
      expect((access.kind, access.email), (AccessKind.signedOut, ''));
      expect(meCalls(server), 1);
    });

    test('서버가 꺼져 있으면 error + 문구, retry 로 다시', () async {
      final server = FakeServer(status: {'/admin/me': 503}, detail: {'/admin/me': 'admin_unavailable'})..admin = true;
      final auth = signedIn(server);
      final access = AdminAccessController(server.client(), auth);
      await auth.load();
      await pumpEventQueue();
      expect((access.kind, access.errorKey), (AccessKind.error, 'admin.error.unavailable'));
      server.status = {};
      await access.retry();
      expect(access.kind, AccessKind.admin);
    });
  });

  group('커서 목록', () {
    CursorPage<String> page(List<String> items, String? next) => CursorPage(items, next);

    test('더 보기는 다음 커서부터 붙이고, 끝이면 hasMore 꺼짐', () async {
      final cursors = <String?>[];
      final list = CursorListController<String>(
        getToken: () async => 't',
        idOf: (s) => s,
        fetch: (_, q, c) async {
          cursors.add(c);
          return c == null ? page(['a', 'b'], 'b') : page(['c'], null);
        },
      );
      await pumpEventQueue();
      expect((list.status, list.items.join(','), list.hasMore), (ListStatus.ready, 'a,b', true));
      list.loadMore();
      await pumpEventQueue();
      expect((list.items.join(','), list.hasMore, cursors.join(',')), ('a,b,c', false, 'null,b'));
    });

    test('늦게 온 옛 검색 답은 버림, 같은 검색어로 다시 눌러도 다시 받음', () async {
      final waits = <String, Completer<CursorPage<String>>>{};
      var calls = 0;
      final list = CursorListController<String>(
        getToken: () async => 't',
        idOf: (s) => s,
        fetch: (_, q, c) {
          calls++;
          return (waits[q] = Completer()).future;
        },
      );
      await pumpEventQueue();
      list.search(' slow ');
      await pumpEventQueue();
      final slow = waits['slow']!;
      list.search('fast');
      await pumpEventQueue();
      waits['fast']!.complete(page(['f'], null));
      await pumpEventQueue();
      slow.complete(page(['s'], null));
      await pumpEventQueue();
      expect((list.query, list.items.join(',')), ('fast', 'f'));
      final before = calls;
      list.search('fast');
      await pumpEventQueue();
      expect(calls, before + 1);
    });

    test('첫 쪽 오류는 status, 더 보기 오류는 moreStatus 로 따로(목록은 남음)', () async {
      var fail = true;
      final list = CursorListController<String>(
        getToken: () async => 't',
        idOf: (s) => s,
        fetch: (_, q, c) async {
          if (fail) throw Exception('down');
          return c == null ? page(['a'], 'a') : throw Exception('down');
        },
      );
      await pumpEventQueue();
      expect((list.status, list.errorKey), (ListStatus.error, 'admin.error.offline'));
      fail = false;
      list.reload();
      await pumpEventQueue();
      list.loadMore();
      await pumpEventQueue();
      expect((list.status, list.moreStatus, list.items.join(',')), (ListStatus.ready, MoreStatus.error, 'a'));
    });

    test('로그인이 없으면 로그인 문구', () async {
      final list = CursorListController<String>(getToken: () async => null, idOf: (s) => s, fetch: (_, _, _) async => page([], null));
      await pumpEventQueue();
      expect(list.errorKey, 'admin.error.login');
    });
  });

  group('여행지 탭', () {
    test('거르기를 바꾸면 그 값으로 처음부터, 숨기기는 그 줄만 바꿔 끼움, 번역은 언어 수', () async {
      final server = FakeServer()..admin = true;
      final ctl = AdminSpotsController(server.client(), () async => 'saved-access');
      await pumpEventQueue();
      expect(ctl.list.items.map((s) => (s.id, s.hidden)), [('dongmun-market', false), ('jeongbang-falls', false), ('udo', true)]);

      ctl.setShown(HiddenChoice.hidden);
      await pumpEventQueue();
      expect(ctl.list.items.map((s) => s.id), ['udo']);
      expect(server.calls.last.queryParameters, {'limit': '20', 'hidden': 'true'});

      ctl.setArea('jeju');
      ctl.setShown(HiddenChoice.all);
      await pumpEventQueue();
      expect(ctl.list.items.map((s) => s.id), ['dongmun-market']);

      await ctl.toggleHidden(ctl.list.items.single);
      expect(ctl.list.items.single.hidden, isTrue);
      expect(server.requests.last.headers['Authorization'], 'Bearer saved-access');

      await ctl.translate(ctl.list.items.single);
      expect(ctl.translated['dongmun-market'], 9);
    });

    test('숨기기 · 번역 실패는 그 줄 아래 문구', () async {
      final server = FakeServer(
        status: {'/admin/spots/udo/show': 404, '/admin/ai/translate/udo': 429},
        detail: {'/admin/spots/udo/show': 'not_found', '/admin/ai/translate/udo': 'ai_busy'},
      )..admin = true;
      final ctl = AdminSpotsController(server.client(), () async => 'saved-access');
      await pumpEventQueue();
      final udo = ctl.list.items.last;
      await ctl.toggleHidden(udo);
      expect(ctl.rowError, (id: 'udo', key: 'admin.error.notFound'));
      await ctl.translate(udo);
      expect((ctl.rowError, ctl.translating), ((id: 'udo', key: 'admin.ai.error.busy'), null));
    });
  });
}
