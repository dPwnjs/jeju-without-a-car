import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_without_a_car/api/api_client.dart';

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
}
