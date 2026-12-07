import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jeju_without_a_car/api/api_client.dart';
import 'package:jeju_without_a_car/controllers/places_controller.dart';
import 'package:jeju_without_a_car/models/place.dart';

import '../support.dart';

void main() {
  test('불러오기 성공 → ok, 필터와 가까운 순', () async {
    final c = PlacesController(FakeServer().client());
    expect(c.status, LoadStatus.loading);
    await c.load();
    expect(c.status, LoadStatus.ok);
    expect(c.shown(null).length, 3);

    c.setFilter(PlaceFilter.seogwipo);
    expect(c.shown(null).map((p) => p.id), ['jeongbang-falls', 'udo']);
    // 드라마 촬영지: 드라마를 고르기 전에는 아무것도 안 보임(무분별하게 다 보여 주지 않음)
    c.setFilter(PlaceFilter.drama);
    expect(c.shown(null), isEmpty);
    await pumpEventQueue();
    expect(c.dramasStatus, LoadStatus.ok);
    expect(c.dramas.map((d) => d.id), [tangerines]);
    c.setDrama(tangerines);
    expect(c.drama?.title, 'When Life Gives You Tangerines');
    expect(c.shown(null).map((p) => p.id), ['dongmun-market']);

    // 우도 근처에 있으면 우도가 먼저
    c.setFilter(PlaceFilter.all);
    expect(c.shown(const LatLng(33.49, 126.94)).first.id, 'udo');
  });

  test('서버가 꺼져 있으면 error, 번호 0 (화면이 고른 언어로 "닿지 못함" 문구를 고름)', () async {
    final c = PlacesController(deadServer());
    await c.load();
    expect(c.status, LoadStatus.error);
    expect(c.errorCode, 0);
  });

  test('서버 오류면 그 번호', () async {
    final c = PlacesController(FakeServer(status: {'/places': 503}).client());
    await c.load();
    expect((c.status, c.errorCode), (LoadStatus.error, 503));
  });

  test('언어를 바꿔 다시 부르면: 받는 동안 있던 목록을 그대로 두고, 실패해도 앞 언어 목록을 둠', () async {
    final server = FakeServer();
    var lang = 'en';
    final c = PlacesController(server.client(), lang: () => lang);
    await c.load();
    lang = 'ja';
    final f = c.load();
    expect(c.status, LoadStatus.ok); // 불러오는 중 화면으로 바뀌지 않음
    await f;
    expect(server.calls.map((u) => u.queryParameters['lang']), ['en', 'ja']);

    expect(c.stale, isFalse);

    server.status = {'/places': 500};
    await c.load();
    expect((c.status, c.places.length), (LoadStatus.ok, 3));
    expect(c.stale, isTrue); // 앞 언어로 보이는 중 → 화면이 "다시 시도" 안내

    server.status = {};
    await c.load(); // 다시 시도 성공
    expect((c.status, c.stale), (LoadStatus.ok, false));
  });

  test('언어를 빨리 두 번 바꾸면 늦게 온 앞 언어 답은 버림', () async {
    final waits = <String, Completer<void>>{'ja': Completer(), 'ko': Completer()};
    final api = ApiClient(
      baseUrl: 'http://test',
      client: MockClient((req) async {
        final lang = req.url.queryParameters['lang']!;
        await waits[lang]?.future;
        final items = [placeJson(nameEn: 'name-$lang')];
        return http.Response.bytes(utf8.encode(jsonEncode({'items': items})), 200);
      }),
    );
    var lang = 'ja';
    final c = PlacesController(api, lang: () => lang);
    final first = c.load();
    lang = 'ko';
    final second = c.load();
    waits['ko']!.complete();
    await second;
    waits['ja']!.complete();
    await first;
    expect(c.places.single.nameEn, 'name-ko');
  });

  test('고른 곳', () async {
    final c = PlacesController(FakeServer().client());
    await c.load();
    c.select('udo');
    expect(c.selected?.nameEn, 'Udo Island');
    c.select('nope');
    expect(c.selected, isNull);
  });

  test('화면이 닫힌 뒤 늦게 온 응답은 무시 (오류 없음)', () async {
    final c = PlacesController(FakeServer().client());
    final f = c.load();
    c.dispose();
    await f;
  });
}
