import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_without_a_car/coast.dart';
import 'package:jeju_without_a_car/geo.dart';
import 'package:jeju_without_a_car/models/place.dart';

class _P extends LatLng {
  const _P(this.id, super.lat, super.lng);
  final String id;
}

/// web/src/lib/geo.test.ts 와 같은 경우.
void main() {
  test('제주시청 ↔ 서귀포시청 약 27km (서버와 같은 값)', () {
    final d = km(const LatLng(33.4996, 126.5312), const LatLng(33.2541, 126.56));
    expect(d, greaterThan(26));
    expect(d, lessThan(29));
  });
  test('섬 안의 점은 지도 안에 그려짐', () {
    final p = project(const LatLng(33.38, 126.55));
    expect(p.x, inExclusiveRange(0, mapW));
    expect(p.y, inExclusiveRange(0, mapH));
  });
  test('제주 안팎 구분', () {
    expect(onJeju(const LatLng(33.25, 126.56)), isTrue);
    expect(onJeju(const LatLng(37.56, 126.97)), isFalse);
  });
  test('가까운 순 정렬', () {
    const here = LatLng(33.25, 126.56);
    final sorted = sortByDistance([const _P('far', 33.5, 126.5), const _P('near', 33.251, 126.561)], here);
    expect(sorted.map((p) => p.id), ['near', 'far']);
  });
  test('해안선 경로를 섬 조각으로 풀고, 모든 점이 지도 안에 있음', () {
    for (final path in [jejuCityPath, seogwipoPath]) {
      final rings = parsePath(path);
      expect(rings, isNotEmpty);
      for (final r in rings) {
        expect(r.length, greaterThanOrEqualTo(3));
        for (final o in r) {
          expect(o.dx, inInclusiveRange(0, mapW));
          expect(o.dy, inInclusiveRange(0, mapH));
        }
      }
    }
  });
}
