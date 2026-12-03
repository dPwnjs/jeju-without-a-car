import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_without_a_car/controllers/location_controller.dart';
import 'package:jeju_without_a_car/i18n.dart';
import 'package:jeju_without_a_car/models/place.dart';

import '../support.dart';

void main() {
  final en = Translator('en');
  const seogwipo = LatLng(33.2481, 126.5636);
  const seoul = LatLng(37.56, 126.97);

  test('제주 안 → 가까운 정류장까지 받고, 문구에 정류장과 가까운 곳', () async {
    final server = FakeServer();
    final c = LocationController(server.client(), () async => seogwipo);
    final places = await server.client().places();
    await c.locate();
    expect(c.status, LocationStatus.found);
    expect(c.onIsland, isTrue);
    expect(c.stop?.nameEn, 'Jeju Bank');
    expect(c.revision, 1);
    final text = locationStatusText(c, places, en);
    expect(text, contains('Nearest bus stop: Jeju Bank (제주은행), 80 m away.'));
    expect(text, contains('Closest place: Jeongbang Falls'));
  });

  test('제주 밖 → 정류장은 묻지 않고 몇 km 떨어졌는지', () async {
    final server = FakeServer();
    final c = LocationController(server.client(), () async => seoul);
    await c.locate();
    expect(c.onIsland, isFalse);
    expect(server.calls, isEmpty);
    expect(locationStatusText(c, const [], en), startsWith('You’re about'));
  });

  test('정류장 이름은 고른 언어로 받고, 문구는 그 언어의 문장 잇기를 따름', () async {
    final server = FakeServer(nearest: {...nearStopJson(), 'name_en': '済州銀行'});
    var lang = 'ja';
    final c = LocationController(server.client(), () async => seogwipo, lang: () => lang);
    await c.locate();
    expect(server.calls.single.queryParameters['lang'], 'ja');
    final places = await server.client().places();
    final ja = Translator('ja', {
      'en': appMessages['en']!,
      'ja': {'locate.found': '見つかりました。', 'locate.nearestStop': '最寄りのバス停：{stop}（{dist}）。'},
    });
    // 일본어 문장 끝(。) 뒤는 붙이고, 번역이 없는 문장(closestPlace)과 거리 단위는 영어로 대신 나옴
    expect(locationStatusText(c, places, ja), '見つかりました。最寄りのバス停：済州銀行 (제주은행)（80 m）。Closest place: Jeongbang Falls, 855 m away.');
    lang = 'en';
    await c.locate();
    expect(server.calls.last.queryParameters['lang'], 'en');
  });

  test('정류장 서버가 안 돼도 위치는 보여 준다', () async {
    final c = LocationController(FakeServer(status: {'/stops/nearest': 500}).client(), () async => seogwipo);
    await c.locate();
    expect(c.status, LocationStatus.found);
    expect(c.stop, isNull);
  });

  test('위치 권한을 막으면 blocked, 꺼져 있으면 failed', () async {
    final blocked = LocationController(deadServer(), () async => throw const LocationError(LocationProblem.blocked));
    await blocked.locate();
    expect(blocked.status, LocationStatus.blocked);
    expect(locationStatusText(blocked, const [], en), contains('phone settings'));

    final failed = LocationController(deadServer(), () async => throw StateError('gps'));
    await failed.locate();
    expect(failed.status, LocationStatus.failed);
  });
}
