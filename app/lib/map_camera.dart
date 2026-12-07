// 지도(MapLibre) 카메라 계산. (web lib/mapCamera.ts 와 같음) 지도 없이 테스트하려고 순수 함수로 뺐습니다.
import 'dart:math' as math;

import 'models/place.dart';

typedef Bounds = ({double west, double south, double east, double north});

/// 제주 섬 전체가 들어오는 범위
const Bounds jejuBounds = (west: 126.14, south: 33.19, east: 126.98, north: 33.58);

/// 끌어서 벗어날 수 있는 한계(바다를 조금 남김)
const Bounds maxBounds = (west: 125.7, south: 32.9, east: 127.4, north: 33.9);

/// 한 곳을 보여 줄 때 최소 확대(이보다 멀리 있으면 이만큼 당김)
const double placeZoom = 12.5;

/// 내 위치를 보여 줄 때 확대
const double pointZoom = 11.5;

sealed class Camera {
  const Camera();
}

class FitBounds extends Camera {
  const FitBounds(this.bounds);
  final Bounds bounds;
  @override
  bool operator ==(Object other) => other is FitBounds && other.bounds == bounds;
  @override
  int get hashCode => bounds.hashCode;
  @override
  String toString() => 'FitBounds($bounds)';
}

class CenterAt extends Camera {
  const CenterAt(this.lat, this.lng, this.zoom);
  final double lat, lng, zoom;
  @override
  bool operator ==(Object other) => other is CenterAt && other.lat == lat && other.lng == lng && other.zoom == zoom;
  @override
  int get hashCode => Object.hash(lat, lng, zoom);
  @override
  String toString() => 'CenterAt($lat, $lng, z$zoom)';
}

/// 점들을 모두 담는 범위. 점이 하나면 그곳을 가운데로.
Camera fitLatLngs(List<LatLng> points, double currentZoom) {
  if (points.isEmpty) return const FitBounds(jejuBounds);
  if (points.length == 1) return centerAt(points.first, math.max(currentZoom, placeZoom));
  final lats = points.map((p) => p.lat);
  final lngs = points.map((p) => p.lng);
  return FitBounds((west: lngs.reduce(math.min), south: lats.reduce(math.min), east: lngs.reduce(math.max), north: lats.reduce(math.max)));
}

Camera centerAt(LatLng p, double zoom) => CenterAt(p.lat, p.lng, zoom);

/// 화면 1px 이 몇 km 인지. MapLibre 는 512px 타일 기준(웹 메르카토르).
double kmPerPx(double lat, double zoom) => 40075.016686 * math.cos(lat * math.pi / 180) / (512 * math.pow(2, zoom));
