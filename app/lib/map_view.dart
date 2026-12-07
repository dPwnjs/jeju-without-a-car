// 지도 보기 범위 계산 — 화면 없이 테스트할 수 있게 순수 함수로 뺐습니다. (web/src/lib/mapView.ts 를 옮긴 것)
import 'dart:math' as math;

import 'coast.dart';
import 'geo.dart';
import 'models/place.dart';

/// 지도에서 지금 보이는 사각형(지도 좌표). web 의 SVG viewBox 와 같은 뜻.
class MapView {
  final double x, y, w, h;
  const MapView(this.x, this.y, this.w, this.h);

  @override
  bool operator ==(Object other) => other is MapView && other.x == x && other.y == y && other.w == w && other.h == h;
  @override
  int get hashCode => Object.hash(x, y, w, h);
  @override
  String toString() => 'MapView($x, $y, $w, $h)';
}

const MapView fullView = MapView(0, 0, mapW, mapH);
const double _minW = mapW / 40; // 가장 크게 확대했을 때 폭 (약 2km)

/// 너무 확대·축소하거나 섬 밖으로 멀리 나가지 않게 맞춥니다.
MapView clampView(MapView v) {
  var (x, y, w, h) = (v.x, v.y, v.w, v.h);
  if (w > mapW) return fullView;
  if (w < _minW) {
    final cx = x + w / 2, cy = y + h / 2;
    w = _minW;
    h = _minW * mapH / mapW;
    x = cx - w / 2;
    y = cy - h / 2;
  }
  x = math.min(math.max(x, -w / 2), mapW - w / 2);
  y = math.min(math.max(y, -h / 2), mapH - h / 2);
  return MapView(x, y, w, h);
}

/// (cx, cy) 를 중심으로 s 배 (s<1 이면 확대).
MapView zoomAt(MapView v, double cx, double cy, double s) =>
    clampView(MapView(cx - (cx - v.x) * s, cy - (cy - v.y) * s, v.w * s, v.h * s));

MapView centerOn(double x, double y, double w) {
  final h = w * mapH / mapW;
  return clampView(MapView(x - w / 2, y - h / 2, w, h));
}

/// 점들이 모두 보이는 범위. 점이 없으면 섬 전체.
MapView fitPoints(List<({double x, double y})> points, {double pad = 40}) {
  if (points.isEmpty) return fullView;
  final xs = points.map((p) => p.x), ys = points.map((p) => p.y);
  final x0 = xs.reduce(math.min), x1 = xs.reduce(math.max), y0 = ys.reduce(math.min), y1 = ys.reduce(math.max);
  var w = math.max(x1 - x0 + pad * 2, mapW / 8);
  var h = math.max(y1 - y0 + pad * 2, mapH / 8);
  if (w / h > mapW / mapH) {
    h = w * mapH / mapW;
  } else {
    w = h * mapW / mapH;
  }
  return clampView(MapView((x0 + x1) / 2 - w / 2, (y0 + y1) / 2 - h / 2, w, h));
}

typedef MapLabel = ({String id, double x, double y, String text, bool priority});

/// 겹치지 않는 이름표만 고릅니다. 우선(선택된 곳)부터 자리를 잡습니다. u = 화면 1px 당 지도 단위.
// 한글 · 한자 · 가나 · 전각 글자. 13px 글자에서 한 자가 약 13px(라틴 글자는 약 7.4px)이라 따로 셉니다.
final _wide = RegExp(r'[\u1100-\u11ff\u2e80-\u9fff\uac00-\ud7af\uf900-\ufaff\uff00-\uff60\uffe0-\uffe6]');

/// 13px 이름표 글자의 폭 어림(화면 px). 고른 언어의 이름이 오므로 글자 종류에 따라 다르게 셉니다(web 의 labelWidth).
double labelWidth(String text) {
  var w = 0.0;
  for (final ch in text.runes) {
    w += _wide.hasMatch(String.fromCharCode(ch)) ? 13 : 7.4;
  }
  return w;
}

Set<String> visibleLabels(List<MapLabel> labels, double u) {
  final taken = <List<double>>[];
  final shown = <String>{};
  final ordered = [...labels]..sort((a, b) => (b.priority ? 1 : 0) - (a.priority ? 1 : 0));
  for (final l in ordered) {
    final box = [l.x + 9 * u, l.y - 9 * u, l.x + (13 + labelWidth(l.text)) * u, l.y + 9 * u];
    if (taken.any((b) => box[0] < b[2] && box[2] > b[0] && box[1] < b[3] && box[3] > b[1])) continue;
    taken.add(box);
    shown.add(l.id);
  }
  return shown;
}

/// 바깥에서 "여기를 보여 줘"라고 할 때 쓰는 요청. (web JejuMap.tsx 의 FocusRequest)
sealed class FocusRequest {
  const FocusRequest();
}

class FocusAll extends FocusRequest {
  const FocusAll();
}

class FocusPlaces extends FocusRequest {
  const FocusPlaces(this.ids);
  final List<String> ids;
}

class FocusPlace extends FocusRequest {
  const FocusPlace(this.id);
  final String id;
}

class FocusPoint extends FocusRequest {
  const FocusPoint(this.at);
  final LatLng at; // 위도 · 경도(지도는 이제 MapLibre 라 투영하지 않고 그대로 넘김)
}

/// 요청 → 새 보기 범위. [points] 는 여행지 id → 지도 좌표.
MapView viewFor(FocusRequest req, MapView current, Map<String, ({double x, double y})> points) => switch (req) {
      FocusAll() => fullView,
      FocusPlaces(:final ids) => fitPoints([for (final id in ids) ?points[id]]),
      FocusPlace(:final id) =>
        points[id] == null ? current : centerOn(points[id]!.x, points[id]!.y, math.min(current.w, mapW / 9)),
      FocusPoint(:final at) => centerOn(project(at).x, project(at).y, mapW / 2.2),
    };
