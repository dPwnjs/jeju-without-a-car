import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_without_a_car/privacy.dart';
import 'package:jeju_without_a_car/api/api_client.dart';
import 'package:jeju_without_a_car/models/place.dart';

import 'support.dart';

void main() {
  test('여행지: /places 의 items 를 Place 로 바꾼다 (한국어 · 정류장 · 우도처럼 걷는 거리 없는 곳)', () async {
    final server = FakeServer();
    final places = await server.client().places();
    expect(places.map((p) => p.id), ['dongmun-market', 'jeongbang-falls', 'udo']);
    expect(places[1].nameKo, '정방폭포');
    expect(places[1].stop.ids, ['406001505', '406001506']);
    expect(places[1].stop.walkM, 138);
    expect(places[2].stop.walkM, isNull);
    expect(places[2].stop.note, contains('ferry'));
    expect(places[0].drama, isTrue);
  });

  test('사진: 있으면 Photo, 없거나 모양이 틀리면 null (목록은 깨지지 않음)', () {
    final photo = Photo.fromJson({'url': 'https://example.org/a.jpg', 'credit': 'Me', 'license': 'CC BY 4.0'});
    expect(photo?.url, 'https://example.org/a.jpg');
    expect(photo?.credit, 'Me');
    expect(photo?.license, 'CC BY 4.0');
    expect(Photo.fromJson(null), isNull);
    expect(Photo.fromJson('https://example.org/a.jpg'), isNull);
    expect(Photo.fromJson({'credit': 'Me'}), isNull);
  });

  test('가까운 정류장: 좌표는 소수점 5자리로 보낸다', () async {
    final server = FakeServer();
    final stop = await server.client().nearestStop(33.2480812345, 126.5635698765);
    expect(stop.nameEn, 'Jeju Bank');
    expect(stop.distanceM, 76);
    expect(server.calls.single.queryParameters, {'lat': '33.24808', 'lng': '126.56357', 'lang': 'en'});
  });

  test('고른 언어를 ?lang= 으로 보낸다 (기본은 영어)', () async {
    final server = FakeServer();
    await server.client().places();
    await server.client().places(lang: 'ja');
    await server.client().nearestStop(33.2, 126.5, lang: 'ar');
    expect(server.calls.map((u) => u.queryParameters['lang']), ['en', 'ja', 'ar']);
  });

  test('실시간 버스: 정류장 번호를 쉼표로 묶어 보내고, 모르는 값은 null', () async {
    final server = FakeServer();
    final a = await server.client().arrivals(['406001505', '406001506']);
    expect(server.calls.single.path, '/arrivals');
    expect(server.calls.single.queryParameters['stations'], '406001505,406001506');
    expect(a.buses.first.route, '201');
    expect(a.buses.first.towardEn, 'Seogwipo Bus Terminal');
    expect(a.buses.first.lowFloor, isTrue);
    expect(a.buses[1].minutes, isNull);
  });

  test('서버 오류(503)는 번호가 든 ApiException', () async {
    final server = FakeServer(status: {'/arrivals': 503});
    await expectLater(
      server.client().arrivals(['1']),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 503)),
    );
  });

  test('서버가 꺼져 있으면 안내 문구가 든 ApiException (앱이 죽지 않음)', () async {
    await expectLater(
      deadServer().places(),
      throwsA(isA<ApiException>().having((e) => e.message, 'message', contains('Can\'t reach the server'))),
    );
  });

  test('챗봇: 로그인 토큰 · 본인 키를 헤더로, 답과 남은 무료 횟수', () async {
    final server = FakeServer();
    final api = server.client();
    final r = await api.chat('hi', const [ChatMessage(role: 'user', content: 'a')], lang: 'ja', token: 'saved-access');
    expect((r.response, r.freeLeft), ('Answer to: hi [ja]', 2));
    final req = server.requests.single;
    expect(req.headers['Authorization'], 'Bearer saved-access');
    expect(req.headers.containsKey('X-Gemini-Key'), isFalse);
    final own = await api.chat('hi', const [], token: 'saved-access', ownKey: FakeServer.goodKey);
    expect(own.freeLeft, isNull);
    expect(server.requests.last.headers['X-Gemini-Key'], FakeServer.goodKey);
  });

  test('오류의 detail 을 꺼냄(정해진 이름만), 서버에 못 닿으면 status 0', () async {
    final api = FakeServer().client();
    await expectLater(
      api.chat('hi', const [], token: 'old'),
      throwsA(isA<ApiException>().having((e) => (e.status, e.detail), 'status, detail', (401, 'login_required'))),
    );
    // 어떤 오류 번호든 {"detail": "이름"} 이면 꺼냄
    final server = FakeServer(status: {'/chat/quota': 422});
    await expectLater(server.client().quota('x'), throwsA(isA<ApiException>().having((e) => e.detail, 'detail', 'no')));
    await expectLater(deadServer().quota('x'), throwsA(isA<ApiException>().having((e) => (e.status, e.detail), 'offline', (0, null))));
  });

  test('로그인: 메일은 redirect_to 없이(204), 코드로 토큰, 연장 · 남은 횟수 · 키 확인', () async {
    final server = FakeServer();
    final api = server.client();
    await api.loginEmail('a@b.co', privacyVersion);
    expect(jsonDecode(server.requests.single.body), {'email': 'a@b.co', 'consent': privacyVersion});
    // 동의 버전이 없거나 옛것이면 진짜 서버처럼 400 consent_required
    await expectLater(api.loginEmail('a@b.co', '2020-01-01'),
        throwsA(isA<ApiException>().having((e) => (e.status, e.detail), 'consent', (400, 'consent_required'))));
    expect((await api.verifyCode('a@b.co', FakeServer.goodCode))['access_token'], 'access-1');
    await expectLater(api.verifyCode('a@b.co', '000000'),
        throwsA(isA<ApiException>().having((e) => (e.status, e.detail), 'bad code', (400, 'code_invalid'))));
    expect((await api.refresh('saved-refresh'))['access_token'], 'access-r1');
    expect(await api.quota('saved-access'), 3);
    await api.keyCheck('saved-access', FakeServer.goodKey);
    await expectLater(api.keyCheck('saved-access', 'AIzaWRONG-key-0123456789abcdef'),
        throwsA(isA<ApiException>().having((e) => e.detail, 'detail', 'own_key_invalid')));
  });

  test('계정 삭제: DELETE /auth/me 에 로그인 토큰(204), 틀린 토큰은 401, 못 닿으면 0', () async {
    final server = FakeServer();
    final api = server.client();
    await api.deleteAccount('saved-access');
    expect((server.requests.single.method, server.requests.single.url.path), ('DELETE', '/auth/me'));
    expect(server.requests.single.headers['Authorization'], 'Bearer saved-access');
    expect(server.deleted, 1);
    await expectLater(api.deleteAccount('saved-access'),
        throwsA(isA<ApiException>().having((e) => (e.status, e.detail), 'gone', (401, 'login_required'))));
    await expectLater(deadServer().deleteAccount('x'), throwsA(isA<ApiException>().having((e) => e.status, 'status', 0)));
  });
}
