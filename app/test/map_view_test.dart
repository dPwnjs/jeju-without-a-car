import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_without_a_car/coast.dart';
import 'package:jeju_without_a_car/map_view.dart';

/// web/src/lib/mapView.test.ts 와 같은 경우 + 앱에서 더한 focus 요청.
void main() {
  test('섬 전체보다 넓게는 축소되지 않음', () {
    expect(zoomAt(fullView, 100, 100, 2), fullView);
  });
  test('너무 크게 확대하지 않음', () {
    expect(clampView(const MapView(100, 100, 1, 1)).w, closeTo(mapW / 40, 1e-9));
  });
  test('가운데로 옮기기', () {
    final v = centerOn(400, 300, 100);
    expect(v.x + v.w / 2, closeTo(400, 1e-9));
  });
  test('점이 없으면 섬 전체', () {
    expect(fitPoints(const []), fullView);
  });
  test('겹치는 이름표는 선택된 것만 남음', () {
    final shown = visibleLabels([
      (id: 'a', x: 10, y: 10, text: 'Seogwipo Olle Market', priority: false),
      (id: 'b', x: 12, y: 11, text: 'Lee Jung-seop Street', priority: true),
      (id: 'c', x: 10, y: 400, text: 'Far away', priority: false),
    ], 1);
    expect(shown.toList()..sort(), ['b', 'c']);
  });
  test('이름표 폭: 한·중·일 글자는 넓게 셈(고른 언어의 이름이 오므로)', () {
    expect(labelWidth('Jeju'), closeTo(29.6, 1e-9));
    expect(labelWidth('城山日出峰'), 65);
    expect(labelWidth('정방폭포'), 52);
    expect(labelWidth('ソボク 1'), closeTo(13 * 3 + 7.4 * 2, 1e-9));
    // 라틴 글자 폭으로 셌다면 겹치지 않았을 두 한자 이름표가 겹치는 것으로 잡힘
    final shown = visibleLabels([
      (id: 'a', x: 0, y: 0, text: '城山日出峰', priority: false),
      (id: 'b', x: 60, y: 0, text: '牛島', priority: false),
    ], 1);
    expect(shown.toList(), ['a']);
  });

  group('viewFor (지도에 "여기 보여 줘" 요청)', () {
    final points = {'a': (x: 400.0, y: 300.0), 'b': (x: 500.0, y: 320.0)};
    test('전체', () => expect(viewFor(const FocusAll(), centerOn(1, 1, 100), points), fullView));
    test('한 곳 → 그곳이 가운데, 확대', () {
      final v = viewFor(const FocusPlace('a'), fullView, points);
      expect(v.x + v.w / 2, closeTo(400, 1e-9));
      expect(v.w, lessThan(mapW / 8));
    });
    test('모르는 곳이면 그대로', () {
      final cur = centerOn(200, 200, 300);
      expect(viewFor(const FocusPlace('zzz'), cur, points), cur);
    });
    test('여러 곳 → 모두 보이는 범위', () {
      final v = viewFor(const FocusPlaces(['a', 'b']), fullView, points);
      for (final p in points.values) {
        expect(p.x, inInclusiveRange(v.x, v.x + v.w));
        expect(p.y, inInclusiveRange(v.y, v.y + v.h));
      }
    });
  });
}
