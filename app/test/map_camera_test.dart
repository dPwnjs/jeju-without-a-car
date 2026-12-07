// web src/lib/mapCamera.test.ts 와 같은 경우
import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_without_a_car/map_camera.dart';
import 'package:jeju_without_a_car/models/place.dart';

void main() {
  test('점이 없으면 섬 전체', () {
    expect(fitLatLngs([], 9), const FitBounds(jejuBounds));
  });

  test('점이 하나면 그곳으로 당기되, 이미 더 가까우면 그대로', () {
    const p = LatLng(33.5, 126.5);
    expect(fitLatLngs([p], 9), const CenterAt(33.5, 126.5, placeZoom));
    expect(fitLatLngs([p], 15), centerAt(p, 15));
  });

  test('점이 여럿이면 모두 담는 범위', () {
    final c = fitLatLngs([const LatLng(33.5, 126.9), const LatLng(33.25, 126.3)], 9);
    expect(c, const FitBounds((west: 126.3, south: 33.25, east: 126.9, north: 33.5)));
  });

  test('축척: 확대가 1 오르면 1px 거리는 절반', () {
    final a = kmPerPx(33.4, 10);
    expect(kmPerPx(33.4, 11), closeTo(a / 2, 1e-10));
    expect(a, inInclusiveRange(0.06, 0.07)); // 위도 33.4°, 확대 10 에서 1px ≈ 64m
  });
}
