// 진짜 지도: OpenStreetMap 자료를 OpenFreeMap 이 무료로 내주는 벡터 지도(positron, 어두운 화면은 dark)를
// maplibre_gl 로 그립니다. (web components/JejuMap.tsx 와 같은 지도 · 같은 층)
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as ml;

import '../map_camera.dart';
import '../map_labels.dart';
import '../map_surface.dart';
import '../models/place.dart';

String _styleUrl(bool dark) => 'https://tiles.openfreemap.org/styles/${dark ? 'dark' : 'positron'}';

const _ourLayers = {'walk', 'stops', 'pins', 'pin-labels', 'me-halo', 'me'};

Widget maplibreSurface(MapSurfaceArgs args) => MapLibreSurface(args: args);

class MapLibreSurface extends StatefulWidget {
  const MapLibreSurface({super.key, required this.args});
  final MapSurfaceArgs args;

  @override
  State<MapLibreSurface> createState() => _MapLibreSurfaceState();
}

class _MapLibreSurfaceState extends State<MapLibreSurface> implements MapSurface {
  ml.MapLibreMapController? _c;
  // 글자 언어를 바꾸려면 스타일 JSON 을 고쳐 다시 넣어야 해서(map_labels.dart), 주소에서 받은 원본을 들고 있습니다.
  String? _base;
  bool _fromUrl = true; // 지금 불러온 스타일이 주소에서 온 원본인지
  String? _loadedLang; // 지금 스타일에 들어간 글자 언어

  MapSurfaceArgs get _a => widget.args;

  @override
  void didUpdateWidget(MapLibreSurface old) {
    super.didUpdateWidget(old);
    final c = _c;
    if (c == null) return;
    if (old.args.dark != _a.dark) {
      _fromUrl = true;
      c.setStyle(_styleUrl(_a.dark));
    } else if (old.args.lang != _a.lang && _base != null) {
      _loadedLang = _a.lang;
      c.setStyle(localizeStyle(_base!, _a.lang, keep: _ourLayers));
    }
  }

  Future<void> _onStyleLoaded() async {
    final c = _c;
    if (c == null || !mounted) return;
    if (_fromUrl) {
      _fromUrl = false;
      _base = await c.getStyle();
      _loadedLang = null;
    }
    if (_base != null && _loadedLang != _a.lang) {
      // 원본 글자 → 고른 언어. 다시 불러오면 이 함수가 한 번 더 불리고 그때 층을 얹습니다.
      _loadedLang = _a.lang;
      await c.setStyle(localizeStyle(_base!, _a.lang, keep: _ourLayers));
      return;
    }
    // iOS 지도는 화면의 안전 영역(위 상태 표시줄 · 아래 홈 막대) 여백을 지도 안에도 넣어 가운데가 어긋나서,
    // 목록 가운데 놓인 이 지도에서는 여백을 없앱니다(섬 전체가 가운데 오도록).
    await c.updateContentInsets(EdgeInsets.zero);
    await _addLayers(c);
    if (mounted) _a.onReady(this);
  }

  Future<void> _addLayers(ml.MapLibreMapController c) async {
    final p = _a.palette;
    String hex(Color x) => x.toHexStringRGB();
    for (final id in ['walk', 'stops', 'pins', 'me']) {
      await c.addGeoJsonSource(id, _collection(const []));
    }
    await c.addLineLayer('walk', 'walk', ml.LineLayerProperties(lineColor: hex(p.sea), lineWidth: 2.5, lineDasharray: [2, 1.6]),
        enableInteraction: false);
    await c.addCircleLayer(
        'stops',
        'stops',
        ml.CircleLayerProperties(circleRadius: 5, circleColor: hex(p.paper), circleStrokeColor: hex(p.sea), circleStrokeWidth: 2.5),
        enableInteraction: false);
    await c.addCircleLayer(
      'pins',
      'pins',
      ml.CircleLayerProperties(
        circleRadius: ['case', ['get', 'sel'], 9, 7],
        circleColor: ['case', ['get', 'sel'], hex(p.basalt), ['get', 'drama'], hex(p.sea), hex(p.tangerine)],
        circleStrokeColor: hex(p.paper),
        circleStrokeWidth: 2,
        circleOpacity: ['case', ['get', 'dim'], 0.18, 1],
        circleStrokeOpacity: ['case', ['get', 'dim'], 0.18, 1],
      ),
    );
    // 이름은 가까이 볼 때(또는 고른 곳)만. 겹치면 MapLibre 가 알아서 뺍니다(고른 곳이 먼저).
    await c.addSymbolLayer(
      'pins',
      'pin-labels',
      ml.SymbolLayerProperties(
        textField: ['get', 'name'],
        textFont: ['Noto Sans Bold'],
        textSize: 13,
        textAnchor: 'left',
        textOffset: ['literal', [0.9, 0]],
        textOptional: true,
        symbolSortKey: ['case', ['get', 'sel'], 0, 1],
        textColor: hex(p.basalt),
        textHaloColor: hex(p.paper),
        textHaloWidth: 2,
      ),
      filter: ['all', ['!', ['get', 'dim']], ['any', ['get', 'sel'], ['>=', ['zoom'], 10.5]]],
      enableInteraction: false,
    );
    await c.addCircleLayer('me', 'me-halo', ml.CircleLayerProperties(circleRadius: 16, circleColor: hex(p.me), circleOpacity: 0.18),
        enableInteraction: false);
    await c.addCircleLayer(
        'me', 'me', ml.CircleLayerProperties(circleRadius: 6, circleColor: hex(p.me), circleStrokeColor: '#ffffff', circleStrokeWidth: 2.5),
        enableInteraction: false);
  }

  // ---- MapSurface ----
  @override
  Future<void> show(MapLayers l) async {
    final c = _c;
    if (c == null) return;
    await c.setGeoJsonSource('pins', _collection([
      for (final p in l.pins)
        _point(p.at, id: p.id, props: {'id': p.id, 'name': p.name, 'dim': p.dim, 'sel': p.sel, 'drama': p.drama}),
    ]));
    final w = l.walk;
    await c.setGeoJsonSource('walk', _collection([
      if (w != null)
        {
          'type': 'Feature',
          'properties': <String, Object>{},
          'geometry': {
            'type': 'LineString',
            'coordinates': [
              [w.$1.lng, w.$1.lat],
              [w.$2.lng, w.$2.lat],
            ],
          },
        },
    ]));
    await c.setGeoJsonSource('stops', _collection([for (final s in l.stops) _point(s)]));
    await c.setGeoJsonSource('me', _collection([if (l.me != null) _point(l.me!)]));
  }

  @override
  Future<void> move(Camera camera, {bool animate = true}) async {
    final c = _c;
    if (c == null) return;
    final update = switch (camera) {
      FitBounds(:final bounds) => ml.CameraUpdate.newLatLngBounds(
          ml.LatLngBounds(southwest: ml.LatLng(bounds.south, bounds.west), northeast: ml.LatLng(bounds.north, bounds.east)),
          left: 36,
          top: 36,
          right: 36,
          bottom: 36,
        ),
      CenterAt(:final lat, :final lng, :final zoom) => ml.CameraUpdate.newLatLngZoom(ml.LatLng(lat, lng), zoom),
    };
    animate ? await c.animateCamera(update) : await c.moveCamera(update);
  }

  @override
  Future<void> zoomBy(double delta) async => _c?.animateCamera(ml.CameraUpdate.zoomBy(delta));

  @override
  Widget build(BuildContext context) {
    return ml.MapLibreMap(
      styleString: _styleUrl(_a.dark),
      initialCameraPosition: const ml.CameraPosition(target: ml.LatLng(33.385, 126.56), zoom: 8.5),
      cameraTargetBounds: ml.CameraTargetBounds(ml.LatLngBounds(
        southwest: ml.LatLng(maxBounds.south, maxBounds.west),
        northeast: ml.LatLng(maxBounds.north, maxBounds.east),
      )),
      minMaxZoomPreference: const ml.MinMaxZoomPreference(7, 18),
      rotateGesturesEnabled: false,
      tiltGesturesEnabled: false,
      compassEnabled: false,
      logoEnabled: false,
      // OpenStreetMap 이용 조건: 출처(ⓘ)를 꼭 보여 줍니다.
      attributionButtonPosition: ml.AttributionButtonPosition.topRight,
      trackCameraPosition: true,
      // 바깥 목록의 세로 스크롤이 지도 끌기를 빼앗지 않게 지도가 손가락을 바로 가져갑니다(web 의 touch-action: none).
      gestureRecognizers: {Factory<OneSequenceGestureRecognizer>(EagerGestureRecognizer.new)},
      onMapCreated: (c) {
        _c = c;
        c.onFeatureTapped.add((point, latLng, id, layerId, annotation) {
          if (layerId == 'pins') _a.onPinTap(id);
        });
      },
      onStyleLoadedCallback: _onStyleLoaded,
      onCameraMove: (pos) => _a.onCamera(pos.target.latitude, pos.zoom),
      onCameraIdle: () {
        final pos = _c?.cameraPosition;
        if (pos != null) _a.onCamera(pos.target.latitude, pos.zoom);
      },
    );
  }
}

Map<String, dynamic> _point(LatLng p, {String? id, Map<String, Object> props = const {}}) => {
      'type': 'Feature',
      'id': ?id,
      'properties': props,
      'geometry': {
        'type': 'Point',
        'coordinates': [p.lng, p.lat],
      },
    };

Map<String, dynamic> _collection(List<Map<String, dynamic>> features) => {'type': 'FeatureCollection', 'features': features};
