// web lib/dramaFilter.test.ts 와 같은 경우.
import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_without_a_car/drama_filter.dart';
import 'package:jeju_without_a_car/models/place.dart';

import 'support.dart';

Place place(String id, String area, List<String> dramas) => Place.fromJson(placeJson(id: id, area: area, dramas: dramas));

void main() {
  final a = place('a', 'jeju', ['tangerines', 'blues']);
  final b = place('b', 'seogwipo', ['blues']);
  final c = place('c', 'seogwipo', []);
  final old = Place.fromJson(placeJson(id: 'old', area: 'jeju')..remove('dramas')); // 옛 서버: dramas 없음
  final all = [a, b, c, old];
  const blues = Drama(id: 'blues', title: 'Our Blues', titleKo: '우리들의 블루스', places: 2);
  List<String> ids(PlaceFilter f, String? id) => [for (final p in all) if (matchesFilter(p, f, id)) p.id];

  test('전체 · 지역은 그대로', () {
    expect(ids(PlaceFilter.all, null).length, 4);
    expect(ids(PlaceFilter.seogwipo, null), ['b', 'c']);
  });

  test('드라마를 고르기 전에는 아무 곳도 보이지 않고, 고르면 그 드라마 촬영지만(여러 드라마인 곳 포함)', () {
    expect(ids(PlaceFilter.drama, null), isEmpty);
    expect(ids(PlaceFilter.drama, 'blues'), ['a', 'b']);
    expect(ids(PlaceFilter.drama, 'tangerines'), ['a']);
  });

  test('드라마 이름표는 고른 드라마의 촬영지에만, 드라마 필터일 때만', () {
    expect(dramaBadge(a, PlaceFilter.drama, blues), 'Our Blues');
    expect(dramaBadge(c, PlaceFilter.drama, blues), isNull);
    expect(dramaBadge(a, PlaceFilter.all, blues), isNull);
    expect(dramaBadge(a, PlaceFilter.drama, null), isNull);
  });

  test('고른 드라마가 목록에서 사라지면 고르지 않은 상태', () {
    expect(pickedDrama([blues], 'blues'), same(blues));
    expect(pickedDrama([], 'blues'), isNull);
  });
}
