// 지도 엔진과 이야기하는 통로. 진짜는 MapLibre(widgets/maplibre_surface.dart), 테스트는 가짜(test/support.dart).
// flutter test 안에서는 진짜 지도(폰의 지도 화면)를 그릴 수 없어서, 위치(Locator)처럼 주입해 바꿉니다.
import 'package:flutter/widgets.dart';

import 'map_camera.dart';
import 'models/place.dart';
import 'theme.dart';

/// 지도 위 핀 하나. (web JejuMap 의 pins 층 속성과 같음)
class MapPin {
  const MapPin({required this.id, required this.name, required this.at, this.dim = false, this.sel = false, this.drama = false});
  final String id, name;
  final LatLng at;
  final bool dim, sel, drama;
}

/// 지도 위에 얹는 것 전부. 그리는 순서: 걷는 길 → 정류장 → 핀 → 이름 → 내 위치
class MapLayers {
  const MapLayers({this.pins = const [], this.walk, this.stops = const [], this.me});
  final List<MapPin> pins;
  final (LatLng, LatLng)? walk; // 내릴 정류장 → 여행지
  final List<LatLng> stops;
  final LatLng? me;
}

abstract class MapSurface {
  Future<void> show(MapLayers layers);
  Future<void> move(Camera camera, {bool animate = true});
  Future<void> zoomBy(double delta);
}

class MapSurfaceArgs {
  const MapSurfaceArgs({
    required this.dark,
    required this.lang,
    required this.palette,
    required this.onReady,
    required this.onPinTap,
    required this.onCamera,
  });
  final bool dark; // 어두운 화면이면 어두운 지도
  final String lang; // 바탕 지도 글자 언어
  final Palette palette; // 핀 · 길 색(theme.dart 한 곳에서)
  /// 지도 스타일이 (다시) 준비될 때마다 부릅니다. 받은 쪽은 층을 다시 채웁니다.
  final ValueChanged<MapSurface> onReady;
  final ValueChanged<String> onPinTap;
  /// 카메라가 움직이면(가운데 위도, 확대). 축척 막대에 씁니다.
  final void Function(double lat, double zoom) onCamera;
}

typedef MapSurfaceBuilder = Widget Function(MapSurfaceArgs args);
