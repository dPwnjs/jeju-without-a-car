// 거리 계산과 지도 투영. 서버의 services/geo.py, web/src/lib/geo.ts 와 같은 공식입니다.
import 'dart:math' as math;

import 'coast.dart';
import 'models/place.dart';

const double _earthKm = 6371;
double _rad(double d) => d * math.pi / 180;

/// 두 점 사이 직선 거리(km). 하버사인 공식.
double km(LatLng a, LatLng b) {
  final h = math.pow(math.sin(_rad(b.lat - a.lat) / 2), 2) +
      math.cos(_rad(a.lat)) * math.cos(_rad(b.lat)) * math.pow(math.sin(_rad(b.lng - a.lng) / 2), 2);
  return 2 * _earthKm * math.asin(math.sqrt(h));
}

/// 위도·경도 → 지도 좌표.
({double x, double y}) project(LatLng p) => (x: (p.lng - lon0) * k * cosLat, y: (lat1 - p.lat) * k);

/// 지도 1칸이 몇 km 인지. (1칸 = 위도 1/K 도)
const double kmPerUnit = 111.32 / k;

bool onJeju(LatLng p) => p.lat > 33.1 && p.lat < 33.6 && p.lng > 126.1 && p.lng < 127.0;

/// 가까운 순으로 정렬한 새 목록.
List<T> sortByDistance<T extends LatLng>(List<T> items, LatLng from) =>
    [...items]..sort((a, b) => km(from, a).compareTo(km(from, b)));
