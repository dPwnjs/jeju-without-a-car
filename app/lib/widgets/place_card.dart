import 'package:flutter/material.dart';

import '../format.dart';
import '../i18n_scope.dart';
import '../links.dart';
import '../models/place.dart';
import '../theme.dart';
import 'live_buses.dart';
import 'place_actions.dart';
import 'say.dart';

/// 여행지 카드: 영어 이름(크게) · 한국어 이름과 읽는 법 · 이야기 · 내릴 정류장 · 실시간 버스 · 지도 앱으로 넘기기.
/// (web components/PlaceCard.tsx)
class PlaceCard extends StatefulWidget {
  const PlaceCard({
    super.key,
    required this.place,
    required this.distanceKm,
    required this.onShowOnMap,
    this.flash = false,
    this.startOpen = false,
    this.dramaTitle,
  });
  final Place place;

  /// 사용자가 고른 드라마의 촬영지일 때만 그 드라마 제목(drama_filter.dart dramaBadge).
  final String? dramaTitle;
  final double? distanceKm;
  final VoidCallback onShowOnMap;
  /// 고른 여행지(상세 화면)처럼 버튼을 처음부터 펼쳐 둘 때.
  final bool startOpen;
  final bool flash; // 지도에서 "Read about it" 으로 왔을 때 잠깐 테두리를 칠합니다

  @override
  State<PlaceCard> createState() => _PlaceCardState();
}

class _PlaceCardState extends State<PlaceCard> {
  bool _live = false;
  // 지도에서 "Read about it" 으로 고른 여행지는 바로 펼쳐 둡니다.
  late bool _actions = widget.flash || widget.startOpen;

  @override
  void didUpdateWidget(PlaceCard old) {
    super.didUpdateWidget(old);
    if (widget.flash && !old.flash) _actions = true;
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.place;
    final s = p.stop;
    final c = context.palette;
    final tr = context.tr;
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        color: c.paper,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: widget.flash ? c.tangerine : c.line,
          width: widget.flash ? 3 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 머리: 버스 정류장 표지판처럼
          Container(
            color: c.sign,
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
            child: DefaultTextStyle.merge(
              style: TextStyle(color: c.signInk),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      p.nameEn,
                      textDirection: autoDirection(p.nameEn),
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        height: 1.1,
                      ),
                    ),
                  ),
                  // 한국어 화면에서는 위 이름이 이미 한국어라 다시 쓰지 않습니다.
                  if (p.nameKo != p.nameEn) ...[
                    const SizedBox(height: 4),
                    Opacity(
                      opacity: 0.85,
                      child: KoreanName(
                        ko: p.nameKo,
                        say: p.say,
                        style: TextStyle(fontSize: 15, color: c.signInk),
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: c.signInk.withValues(alpha: 0.85),
                            width: 1.5,
                          ),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          p.district,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (widget.distanceKm != null) ...[
                        const SizedBox(width: 10),
                        Text(
                          fmtKm(widget.distanceKm!, tr),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (widget.dramaTitle case final title?)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: c.sea, width: 1.5),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.live_tv, size: 15, color: c.sea),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            title,
                            textDirection: autoDirection(title),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: c.sea,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                Text(
                  p.story,
                  textDirection: autoDirection(p.story),
                  style: const TextStyle(fontSize: 16, height: 1.5),
                ),
                const SizedBox(height: 14),
                _stopBox(context, s),
                const SizedBox(height: 14),
                // 버튼 6개를 모든 카드에 펼치면 목록이 너무 길어져서, 고른 여행지에서만 펼칩니다.
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => setState(() => _actions = !_actions),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: c.tangerine,
                      side: BorderSide(color: c.tangerine, width: 1.5),
                    ),
                    child: Text(
                      _actions
                          ? '${tr.t('card.actionsHide')} ▴'
                          : '${tr.t('card.actionsShow')} ▾',
                    ),
                  ),
                ),
                if (_actions) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton(
                        onPressed: () =>
                            PlaceActions.open(context, naverMapUrl(p.nameKo)),
                        child: Text(tr.t('card.naver')),
                      ),
                      OutlinedButton(
                        onPressed: () =>
                            PlaceActions.open(context, kakaoMapUrl(p.nameKo)),
                        child: Text(tr.t('card.kakao')),
                      ),
                      OutlinedButton(
                        onPressed: widget.onShowOnMap,
                        child: Text(tr.t('card.showOnMap')),
                      ),
                      OutlinedButton(
                        onPressed: () => PlaceActions.copy(context, p.nameKo),
                        child: Text(tr.t('card.copyName')),
                      ),
                      OutlinedButton(
                        onPressed: () => PlaceActions.copy(context, s.nameKo),
                        child: Text(tr.t('card.copyStop')),
                      ),
                      OutlinedButton(
                        onPressed: () => PlaceActions.showDriver(
                          context,
                          ko: p.nameKo,
                          en: p.nameEn,
                        ),
                        child: Text(tr.t('card.driver')),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _stopBox(BuildContext context, StopInfo s) {
    final c = context.palette;
    final tr = context.tr;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: c.sea.withValues(alpha: 0.08),
        border: BorderDirectional(start: BorderSide(color: c.sea, width: 4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr.t('card.getOffAt').toUpperCase(),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
              color: c.sea,
            ),
          ),
          if (s.nameEn.isNotEmpty && s.nameEn != s.nameKo)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                s.nameEn,
                textDirection: autoDirection(s.nameEn),
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          KoreanName(
            ko: s.nameKo,
            say: s.say,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            sayColor: c.stone,
          ),
          const SizedBox(height: 4),
          Text(
            s.walkM != null
                ? tr.t('card.walk', {
                    'dist': fmtM(s.walkM!, tr),
                    'min': walkMinutes(s.walkM!),
                  })
                : (s.note ?? ''),
            textDirection: s.walkM != null ? null : autoDirection(s.note ?? ''),
            style: TextStyle(fontSize: 15, color: c.stone),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: () => setState(() => _live = !_live),
            style: OutlinedButton.styleFrom(
              foregroundColor: c.sea,
              side: BorderSide(color: c.sea, width: 1.5),
              minimumSize: const Size(44, 40),
            ),
            child: Text(
              _live ? tr.t('card.liveHide') : tr.t('card.liveShow'),
              style: const TextStyle(fontSize: 14),
            ),
          ),
          if (_live) LiveBuses(stationIds: s.ids),
        ],
      ),
    );
  }
}
