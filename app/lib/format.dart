// 화면에 보여 줄 글자를 만드는 순수 함수들. (web/src/lib/format.ts 를 옮긴 것 — 같은 테스트를 통과해야 합니다)
// 문구는 고른 언어의 번역(Translator)으로 만듭니다.
import 'i18n.dart';

/// 1.2 km away · 300 m away
String fmtKm(double d, Translator tr) {
  final dist = d < 1
      ? tr.t('unit.m', {'n': (d * 1000).round()})
      : tr.t('unit.km', {'n': d < 10 ? d.toStringAsFixed(1) : d.round()});
  return tr.t('dist.away', {'dist': dist});
}

/// 140 m · 1.6 km (10 m 단위로 반올림)
String fmtM(num m, Translator tr) =>
    m < 1000 ? tr.t('unit.m', {'n': (m / 10).round() * 10}) : tr.t('unit.km', {'n': (m / 1000).toStringAsFixed(1)});

/// 걷는 시간(분). 직선 거리에 길이 돌아가는 몫 1.3배, 분당 75m.
int walkMinutes(num m) {
  final v = (m * 1.3 / 75).round();
  return v < 1 ? 1 : v;
}

/// 불러오기 실패 문구. [code] 는 서버의 HTTP 번호, 서버에 닿지 못했으면 0.
String loadErrorText(int code, Translator tr) =>
    code == 0 ? tr.t('error.unreachable') : tr.t('error.server', {'status': code});

/// 버스 도착 시간 문구
String arrivalText(int? minutes, Translator tr) {
  if (minutes == null) return tr.t('live.onItsWay');
  if (minutes <= 1) return tr.t('live.now');
  return tr.t('live.minutes', {'n': minutes});
}

String stopsAwayText(int? n, Translator tr) => n == null ? '' : tr.tn('live.stopsAway', n);

/// 고른 언어 이름 (한국어 이름) — 고른 언어 이름이 없으면 한국어만.
/// 한국어 화면에서는 서버가 두 칸에 같은 한국어를 주므로 한 번만 씁니다.
String bilingual(String? en, String? ko) {
  final hasEn = en != null && en.isNotEmpty;
  final hasKo = ko != null && ko.isNotEmpty;
  if (hasEn && hasKo && en != ko) return '$en ($ko)';
  return hasEn ? en : (ko ?? '');
}

/// 축척 막대: [maxPx] 안에 들어가는 가장 긴 "깔끔한" 거리와 그 막대 길이(px).
const _scaleSteps = [0.05, 0.1, 0.2, 0.5, 1.0, 2.0, 5.0, 10.0, 20.0, 50.0];
({String label, double px}) scaleBar(double kmPerPx, Translator tr, {double maxPx = 90}) {
  var d = _scaleSteps.first;
  for (final s in _scaleSteps) {
    if (s / kmPerPx <= maxPx) d = s;
  }
  final label = d < 1 ? tr.t('unit.m', {'n': (d * 1000).round()}) : tr.t('unit.km', {'n': d % 1 == 0 ? d.toInt() : d});
  return (label: label, px: d / kmPerPx);
}

/// 시:분 (24시간). 실시간 버스의 "Updated 14:05" 에 씁니다.
String hhmm(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
