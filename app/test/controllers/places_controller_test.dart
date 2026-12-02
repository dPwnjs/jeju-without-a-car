import 'package:flutter_test/flutter_test.dart';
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
    c.setFilter(PlaceFilter.drama);
    expect(c.shown(null).map((p) => p.id), ['dongmun-market']);

    // 우도 근처에 있으면 우도가 먼저
    c.setFilter(PlaceFilter.all);
    expect(c.shown(const LatLng(33.49, 126.94)).first.id, 'udo');
  });

  test('서버가 꺼져 있으면 error + 문구', () async {
    final c = PlacesController(deadServer());
    await c.load();
    expect(c.status, LoadStatus.error);
    expect(c.message, isNotEmpty);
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
