// 제주 지도. 끌어서 옮기고, 두 손가락 · 마우스 휠 · +/− 로 확대합니다. (web components/JejuMap.tsx)
// 지도 그림은 coast.dart, 보기 범위 계산은 map_view.dart(테스트 있음)에 있고, 여기서는 그리기와 손가락 처리만 합니다.
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../coast.dart';
import '../format.dart';
import '../geo.dart';
import '../i18n_scope.dart';
import '../map_view.dart';
import '../models/place.dart';
import '../theme.dart';

typedef Pt = ({double x, double y});

// 해안선은 바뀌지 않으니 한 번만 풀어 둡니다.
final List<List<Offset>> _jejuRings = parsePath(jejuCityPath);
final List<List<Offset>> _seogwipoRings = parsePath(seogwipoPath);

/// 지도 위에 손가락이 닿으면 바로 지도가 가져가는 확대·끌기 인식기.
/// 바깥 목록(ListView)의 세로 스크롤이 지도 끌기를 빼앗지 않게 합니다(web 의 touch-action: none 과 같은 뜻).
/// 대신 탭은 직접 판단합니다: 손가락 하나로 거의 안 움직이고 떼면 탭.
class _EagerScaleRecognizer extends ScaleGestureRecognizer {
  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}

class JejuMap extends StatefulWidget {
  const JejuMap({
    super.key,
    required this.places,
    required this.shownIds,
    required this.selectedId,
    required this.onSelect,
    required this.me,
    required this.myStop,
    required this.focus,
    required this.focusN,
  });

  final List<Place> places;
  final Set<String> shownIds; // 필터에 맞는 곳 (나머지는 흐리게)
  final String? selectedId;
  final ValueChanged<String> onSelect;
  final LatLng? me;
  final NearStop? myStop;
  final FocusRequest focus;
  final int focusN; // 바뀔 때마다 focus 로 한 번 움직입니다

  @override
  State<JejuMap> createState() => _JejuMapState();
}

class _JejuMapState extends State<JejuMap> {
  MapView _view = fullView;
  late int _seenFocus = widget.focusN;
  double _widthPx = 360;

  // 두 손가락 확대를 시작한 때의 보기 범위와 손가락 사이 중심(지도 좌표)
  MapView? _startView;
  Offset? _startFocalMap;
  Offset _startFocal = Offset.zero;
  bool _moved = false;
  // 지금 닿아 있는 손가락 수와, 이번 손길에 두 손가락을 쓴 적이 있는지(그러면 탭이 아님).
  int _down = 0;
  bool _hadMulti = false;

  Map<String, Pt> get _points => {for (final p in widget.places) p.id: project(p)};

  @override
  void didUpdateWidget(JejuMap old) {
    super.didUpdateWidget(old);
    // 바깥의 요청(필터, "Show on map", 내 위치)이 새로 오면 보기 범위를 바꿉니다.
    if (widget.focusN != _seenFocus) {
      _seenFocus = widget.focusN;
      _view = viewFor(widget.focus, _view, _points);
    }
  }

  double get _u => _view.w / _widthPx; // 화면 1px 이 지도에서 몇 칸인지
  Offset _toMap(Offset local) => Offset(_view.x + local.dx * _u, _view.y + local.dy * _u);

  void _zoomCenter(double s) =>
      setState(() => _view = zoomAt(_view, _view.x + _view.w / 2, _view.y + _view.h / 2, s));

  void _onScaleStart(ScaleStartDetails d) {
    _startView = _view;
    _startFocal = d.localFocalPoint;
    _startFocalMap = _toMap(d.localFocalPoint);
    _moved = false;
  }

  void _onScaleUpdate(ScaleUpdateDetails d) {
    final start = _startView, fm = _startFocalMap;
    if (start == null || fm == null) return;
    // (손가락 수가 바뀌면 인식기가 onEnd → onStart 를 다시 불러 그 순간이 새 시작이 되므로 지도가 튀지 않습니다.)
    if (!_moved && (d.localFocalPoint - _startFocal).distance <= 3 && d.scale == 1) return;
    _moved = true;
    // 시작할 때 손가락 아래 있던 지도 위 점이 계속 손가락 아래 있도록 범위를 정합니다(끌기 + 확대를 한 번에).
    final w = start.w / d.scale;
    final h = start.h / d.scale;
    final u = w / _widthPx;
    setState(() => _view = clampView(MapView(fm.dx - d.localFocalPoint.dx * u, fm.dy - d.localFocalPoint.dy * u, w, h)));
  }

  void _onScaleEnd(ScaleEndDetails d) {
    if (d.pointerCount == 0 && !_moved && !_hadMulti) _tapAt(_startFocal);
    _startView = null;
  }

  void _tapAt(Offset local) {
    // 손가락 끝에서 16px 안의 가장 가까운 핀을 고릅니다(web 의 투명한 큰 원과 같은 역할).
    String? best;
    var bestD = 16.0;
    for (final p in widget.places) {
      final pt = project(p);
      final dist = (Offset((pt.x - _view.x) / _u, (pt.y - _view.y) / _u) - local).distance;
      if (dist <= bestD) {
        bestD = dist;
        best = p.id;
      }
    }
    if (best != null) widget.onSelect(best);
  }

  void _onPointerSignal(PointerSignalEvent e) {
    if (e is! PointerScrollEvent) return;
    // 휠은 지도가 가져가서 페이지가 같이 스크롤되지 않게 합니다.
    GestureBinding.instance.pointerSignalResolver.register(e, (event) {
      final s = event as PointerScrollEvent;
      final c = _toMap(s.localPosition);
      setState(() => _view = zoomAt(_view, c.dx, c.dy, s.scrollDelta.dy > 0 ? 1.2 : 1 / 1.2));
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final tr = context.tr;
    final scale = scaleBar(_u * kmPerUnit, tr);
    // 지도는 아랍어 화면에서도 뒤집지 않습니다(web 의 dir="ltr"). 글자(축척)만 화면 방향으로 씁니다.
    final screenDir = Directionality.of(context);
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
            child: LayoutBuilder(
              builder: (context, box) {
                _widthPx = math.max(1, box.maxWidth);
                return Stack(
                  children: [
                    Positioned.fill(
                      child: Semantics(
                        label: tr.t('map.aria'),
                        image: true,
                        child: Listener(
                          onPointerSignal: _onPointerSignal,
                          onPointerDown: (_) {
                            if (_down == 0) _hadMulti = false;
                            _down++;
                            if (_down > 1) _hadMulti = true;
                          },
                          onPointerUp: (_) => _down = math.max(0, _down - 1),
                          onPointerCancel: (_) => _down = math.max(0, _down - 1),
                          child: RawGestureDetector(
                            gestures: {
                              _EagerScaleRecognizer: GestureRecognizerFactoryWithHandlers<_EagerScaleRecognizer>(
                                _EagerScaleRecognizer.new,
                                (r) => r
                                  ..onStart = _onScaleStart
                                  ..onUpdate = _onScaleUpdate
                                  ..onEnd = _onScaleEnd,
                              ),
                            },
                            child: CustomPaint(
                              painter: _MapPainter(
                                view: _view,
                                palette: c,
                                places: widget.places,
                                shownIds: widget.shownIds,
                                selectedId: widget.selectedId,
                                me: widget.me,
                                myStop: widget.myStop,
                                regions: (tr.t('map.regionJeju'), tr.t('map.regionSeogwipo')),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 10,
                      bottom: 10,
                      child: Row(
                        children: [
                          _MapButton(label: tr.t('map.zoomIn'), text: '+', onTap: () => _zoomCenter(1 / 1.5)),
                          _MapButton(label: tr.t('map.zoomOut'), text: '−', onTap: () => _zoomCenter(1.5)),
                          _MapButton(label: tr.t('map.whole'), text: '⤢', onTap: () => setState(() => _view = fullView)),
                        ],
                      ),
                    ),
                    // 축척: 막대 길이가 실제 거리
                    Positioned(
                      right: 12,
                      bottom: 12,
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
                  ],
                );
              },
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

class _MapPainter extends CustomPainter {
  _MapPainter({
    required this.view,
    required this.palette,
    required this.places,
    required this.shownIds,
    required this.selectedId,
    required this.me,
    required this.myStop,
    required this.regions,
  });

  final MapView view;
  final Palette palette;
  final List<Place> places;
  final Set<String> shownIds;
  final String? selectedId;
  final LatLng? me;
  final NearStop? myStop;

  /// 지역 이름(제주 · 서귀포)을 고른 언어로.
  final (String, String) regions;

  @override
  void paint(Canvas canvas, Size size) {
    final c = palette;
    final s = size.width / view.w; // 지도 1칸 → 화면 px
    final u = 1 / s;
    Offset screen(Pt p) => Offset((p.x - view.x) * s, (p.y - view.y) * s);
    final zoomedIn = view.w < mapW * 0.5;
    Place? selected;
    for (final p in places) {
      if (p.id == selectedId) selected = p;
    }

    // 1) 땅: 지도 좌표 그대로 그리고 캔버스를 옮기고 키웁니다. 해안선 두께는 화면에서 1px 로 맞춥니다.
    canvas.save();
    canvas.scale(s);
    canvas.translate(-view.x, -view.y);
    for (final (rings, fill) in [(_jejuRings, c.landJeju), (_seogwipoRings, c.landSeogwipo)]) {
      final path = Path();
      for (final r in rings) {
        path.addPolygon(r, true);
      }
      canvas.drawPath(path, Paint()..color = fill);
      canvas.drawPath(path, Paint()..color = c.coast..style = PaintingStyle.stroke..strokeWidth = u);
    }
    canvas.restore();

    if (!zoomedIn) {
      _text(canvas, regions.$1, screen((x: 310, y: 190)), 30 * s, c.stone.withValues(alpha: 0.55));
      _text(canvas, regions.$2, screen((x: 300, y: 330)), 30 * s, c.stone.withValues(alpha: 0.55));
    }

    // 2) 선택한 곳의 내릴 정류장과 걷는 길(점선)
    if (selected != null && selected.stop.walkM != null) {
      _dashed(canvas, screen(project(selected.stop)), screen(project(selected)), Paint()
        ..color = c.sea
        ..strokeWidth = 2.5);
    }
    void stopMark(LatLng at) {
      final r = RRect.fromRectAndRadius(Rect.fromCenter(center: screen(project(at)), width: 11, height: 11), const Radius.circular(2.5));
      canvas.drawRRect(r, Paint()..color = c.paper);
      canvas.drawRRect(r, Paint()..color = c.sea..style = PaintingStyle.stroke..strokeWidth = 2.5);
    }

    if (selected != null) stopMark(selected.stop);
    if (myStop != null) stopMark(myStop!);

    // 3) 핀과 이름표. 흐린 핀 → 보통 핀 → 선택한 핀 순으로 그려서 선택한 핀이 위에 옵니다.
    final ordered = [...places]..sort((a, b) {
        int rank(Place p) => p.id == selectedId ? 2 : (shownIds.contains(p.id) ? 1 : 0);
        return rank(a) - rank(b);
      });
    final labels = visibleLabels([
      for (final p in places)
        if ((zoomedIn || p.id == selectedId) && shownIds.contains(p.id))
          (id: p.id, x: project(p).x, y: project(p).y, text: p.nameEn, priority: p.id == selectedId),
    ], u);
    for (final p in ordered) {
      final at = screen(project(p));
      final dim = !shownIds.contains(p.id);
      final sel = p.id == selectedId;
      final alpha = dim ? 0.18 : 1.0;
      final fill = sel ? c.basalt : (p.drama ? c.sea : c.tangerine);
      final r = sel ? 9.0 : 7.0;
      canvas.drawCircle(at, r, Paint()..color = fill.withValues(alpha: alpha));
      canvas.drawCircle(at, r, Paint()
        ..color = c.paper.withValues(alpha: alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2);
      if (labels.contains(p.id)) _label(canvas, p.nameEn, at + const Offset(11, 4.5));
    }

    // 4) 내 위치(파란 점)
    if (me != null) {
      final at = screen(project(me!));
      canvas.drawCircle(at, 16, Paint()..color = c.me.withValues(alpha: 0.18));
      canvas.drawCircle(at, 6, Paint()..color = c.me);
      canvas.drawCircle(at, 6, Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5);
    }
  }

  /// [at] 은 글자의 밑줄 위치.
  void _text(Canvas canvas, String text, Offset at, double size, Color color) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: TextStyle(fontFamily: 'Pretendard', fontSize: size, fontWeight: FontWeight.w700, color: color)),
      textDirection: TextDirection.ltr,
    )..layout();
    // SVG 의 text 처럼 [at] 을 글자의 밑줄(baseline)로 봅니다.
    tp.paint(canvas, at - Offset(0, tp.computeDistanceToActualBaseline(TextBaseline.alphabetic)));
  }

  /// 핀 옆 이름표. 바탕색 테두리를 둘러 지도 위에서도 읽히게 합니다(web 의 paint-order: stroke).
  void _label(Canvas canvas, String text, Offset at) {
    const style = TextStyle(fontFamily: 'Pretendard', fontSize: 13, fontWeight: FontWeight.w700);
    final outline = TextPainter(
      text: TextSpan(
        text: text,
        style: style.copyWith(
          foreground: Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.5
            ..strokeJoin = StrokeJoin.round
            ..color = palette.paper,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final fill = TextPainter(text: TextSpan(text: text, style: style.copyWith(color: palette.basalt)), textDirection: TextDirection.ltr)
      ..layout();
    final top = at - Offset(0, fill.computeDistanceToActualBaseline(TextBaseline.alphabetic));
    outline.paint(canvas, top);
    fill.paint(canvas, top);
  }

  void _dashed(Canvas canvas, Offset a, Offset b, Paint paint) {
    final len = (b - a).distance;
    if (len == 0) return;
    final dir = (b - a) / len;
    for (var t = 0.0; t < len; t += 9) {
      canvas.drawLine(a + dir * t, a + dir * math.min(t + 5, len), paint);
    }
  }

  @override
  bool shouldRepaint(_MapPainter old) =>
      old.view != view ||
      old.palette != palette ||
      old.places != places ||
      old.shownIds != shownIds ||
      old.selectedId != selectedId ||
      old.me != me ||
      old.myStop != myStop ||
      old.regions != regions;
}
