// 화면에 보여 줄 글자를 만드는 순수 함수들. (web/src/lib/format.ts 를 옮긴 것 — 같은 테스트를 통과해야 합니다)

/// 1.2 km away · 300 m away
String fmtKm(double d) {
  if (d < 1) return '${(d * 1000).round()} m away';
  return '${d < 10 ? d.toStringAsFixed(1) : d.round()} km away';
}

/// 140 m · 1.6 km (10 m 단위로 반올림)
String fmtM(num m) => m < 1000 ? '${(m / 10).round() * 10} m' : '${(m / 1000).toStringAsFixed(1)} km';

/// 걷는 시간(분). 직선 거리에 길이 돌아가는 몫 1.3배, 분당 75m.
int walkMinutes(num m) {
  final v = (m * 1.3 / 75).round();
  return v < 1 ? 1 : v;
}

/// 버스 도착 시간 문구
String arrivalText(int? minutes) {
  if (minutes == null) return 'On its way';
  if (minutes <= 1) return 'Arriving now';
  return '$minutes min';
}

String stopsAwayText(int? n) {
  if (n == null) return '';
  return n == 1 ? '1 stop away' : '$n stops away';
}

/// 영어 이름 (한국어 이름) — 영어가 없으면 한국어만
String bilingual(String? en, String? ko) {
  final hasEn = en != null && en.isNotEmpty;
  final hasKo = ko != null && ko.isNotEmpty;
  if (hasEn && hasKo) return '$en ($ko)';
  return hasEn ? en : (ko ?? '');
}

/// 축척 막대: [maxPx] 안에 들어가는 가장 긴 "깔끔한" 거리와 그 막대 길이(px).
const _scaleSteps = [0.05, 0.1, 0.2, 0.5, 1.0, 2.0, 5.0, 10.0, 20.0, 50.0];
({String label, double px}) scaleBar(double kmPerPx, {double maxPx = 90}) {
  var d = _scaleSteps.first;
  for (final s in _scaleSteps) {
    if (s / kmPerPx <= maxPx) d = s;
  }
  final label = d < 1 ? '${(d * 1000).round()} m' : '${d % 1 == 0 ? d.toInt() : d} km';
  return (label: label, px: d / kmPerPx);
}

/// 시:분 (24시간). 실시간 버스의 "Updated 14:05" 에 씁니다.
String hhmm(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
