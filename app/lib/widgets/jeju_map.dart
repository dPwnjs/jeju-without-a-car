// 제주 지도. OpenStreetMap 자료를 OpenFreeMap 이 무료로 내주는 벡터 지도(positron, 어두운 화면은 dark)를
// MapLibre 로 그립니다. (web components/JejuMap.tsx) 끌기 · 확대는 지도 엔진이 하고, 카메라 계산은 map_camera.dart,
// 글자 언어는 map_labels.dart(둘 다 테스트 있음). 지도 엔진은 AppScope 로 주입해서 테스트에서는 가짜를 씁니다.
import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../coast.dart';
import '../format.dart';
import '../i18n_scope.dart';
import '../map_camera.dart';
import '../map_surface.dart';
import '../map_view.dart';
import '../models/place.dart';
import '../theme.dart';

class JejuMap extends StatefulWidget {
  const JejuMap({
    super.key,
    required this.places,
    required this.shownIds,
    this.dramaIds = const {},
    required this.selectedId,
    required this.onSelect,
    required this.me,
    required this.myStop,
    required this.focus,
    required this.focusN,
  });

  final List<Place> places;
  final Set<String> shownIds; // 필터에 맞는 곳 (나머지는 흐리게)
  final Set<String> dramaIds; // 고른 드라마의 촬영지(바다색 핀). 드라마를 고르지 않으면 비어 있음
  final String? selectedId;
  final ValueChanged<String> onSelect;
  final LatLng? me;
  final NearStop? myStop;
  final FocusRequest focus;
  final int focusN; // 바뀔 때마다 focus 로 한 번 움직입니다

  @override
  State<JejuMap> createState() => _JejuMapState();
}

/// 요청 → 카메라 (web JejuMap.tsx 의 cameraFor)
Camera cameraFor(FocusRequest req, double zoom, Map<String, Place> byId) => switch (req) {
      FocusAll() => const FitBounds(jejuBounds),
      FocusPlaces(:final ids) => fitLatLngs([for (final id in ids) ?byId[id]], zoom),
      FocusPlace(:final id) => fitLatLngs([?byId[id]], zoom),
      FocusPoint(:final at) => centerAt(at, pointZoom),
    };

class _JejuMapState extends State<JejuMap> {
  MapSurface? _surface;
  late int _seenFocus = widget.focusN;
  double _lat = 33.385, _zoom = 8.5; // 지금 카메라(축척 막대와 "이미 더 가까우면 그대로"에 씀)
  bool _placed = false; // 처음 한 번 섬 전체로 맞췄는지

  MapLayers _layers() {
    final w = widget;
    final byId = {for (final p in w.places) p.id: p};
    final selected = w.selectedId == null ? null : byId[w.selectedId];
    return MapLayers(
      pins: [
        for (final p in w.places)
          MapPin(id: p.id, name: p.nameEn, at: p, dim: !w.shownIds.contains(p.id), sel: p.id == w.selectedId, drama: w.dramaIds.contains(p.id)),
      ],
      walk: selected != null && selected.stop.walkM != null ? (selected.stop, selected) : null,
      stops: [?selected?.stop, ?w.myStop],
      me: w.me,
    );
  }

  void _onReady(MapSurface s) {
    _surface = s;
    s.show(_layers());
    if (!_placed) {
      _placed = true;
      s.move(const FitBounds(jejuBounds), animate: false);
    }
  }

  @override
  void didUpdateWidget(JejuMap old) {
    super.didUpdateWidget(old);
    final s = _surface;
    if (s == null) return;
    final w = widget;
    if (w.places != old.places ||
        w.shownIds != old.shownIds ||
        !setEquals(w.dramaIds, old.dramaIds) ||
        w.selectedId != old.selectedId ||
        w.me != old.me ||
        w.myStop != old.myStop) {
      s.show(_layers());
    }
    // 바깥의 요청(필터, "Show on map", 내 위치)이 새로 오면 카메라를 옮깁니다.
    if (w.focusN != _seenFocus) {
      _seenFocus = w.focusN;
      s.move(cameraFor(w.focus, _zoom, {for (final p in w.places) p.id: p}));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final tr = context.tr;
    final scale = scaleBar(kmPerPx(_lat, _zoom), tr);
    // 지도는 아랍어 화면에서도 뒤집지 않습니다(web 의 dir="ltr"). 글자(축척)만 화면 방향으로 씁니다.
    final screenDir = Directionality.of(context);
    final surface = AppScope.of(context).mapSurface(MapSurfaceArgs(
      dark: Theme.of(context).brightness == Brightness.dark,
      lang: tr.lang,
      palette: c,
      onReady: _onReady,
      onPinTap: widget.onSelect,
      onCamera: (lat, zoom) {
        if (!mounted || (lat == _lat && zoom == _zoom)) return;
        setState(() {
          _lat = lat;
          _zoom = zoom;
        });
      },
    ));
    return Directionality(
      textDirection: TextDirection.ltr,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.water,
            border: Border.all(color: c.line),
            borderRadius: BorderRadius.circular(AppRadius.card),
          ),
          child: AspectRatio(
            aspectRatio: mapW / mapH,
            child: Stack(
              children: [
                Positioned.fill(child: Semantics(label: tr.t('map.aria'), child: surface)),
                Positioned(
                  left: 10,
                  bottom: 10,
                  child: Row(
                    children: [
                      _MapButton(label: tr.t('map.zoomIn'), text: '+', onTap: () => _surface?.zoomBy(1)),
                      _MapButton(label: tr.t('map.zoomOut'), text: '−', onTap: () => _surface?.zoomBy(-1)),
                      _MapButton(label: tr.t('map.whole'), text: '⤢', onTap: () => _surface?.move(const FitBounds(jejuBounds))),
                    ],
                  ),
                ),
                // 축척: 막대 길이가 실제 거리
                Positioned(
                  right: 12,
                  bottom: 12,
                  child: IgnorePointer(
                    child: ExcludeSemantics(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            scale.label,
                            textDirection: screenDir,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: c.basalt,
                              shadows: [Shadow(color: c.paper, blurRadius: 3)],
                            ),
                          ),
                          Container(
                            width: scale.px,
                            height: 7,
                            decoration: BoxDecoration(
                              border: Border(
                                left: BorderSide(color: c.basalt, width: 2),
                                right: BorderSide(color: c.basalt, width: 2),
                                bottom: BorderSide(color: c.basalt, width: 2),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MapButton extends StatelessWidget {
  const _MapButton({required this.label, required this.text, required this.onTap});
  final String label, text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: Semantics(
        button: true,
        label: label,
        child: Tooltip(
          message: label,
          child: Material(
            color: c.paper,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: BorderSide(color: c.line)),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 40,
                height: 40,
                child: Center(
                  child: ExcludeSemantics(
                    child: Text(text, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: c.basalt)),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
