import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_without_a_car/format.dart';
import 'package:jeju_without_a_car/i18n.dart';

final en = Translator('en');

/// web/src/lib/format.test.ts 와 같은 경우를 그대로 확인합니다(웹과 앱의 글자가 같아야 함).
void main() {
  test('거리 문구', () {
    expect(fmtKm(0.089, en), '89 m away');
    expect(fmtKm(1.234, en), '1.2 km away');
    expect(fmtKm(46.4, en), '46 km away');
    expect(fmtM(138, en), '140 m');
    expect(fmtM(1629, en), '1.6 km');
  });
  test('걷는 시간은 최소 1분', () {
    expect(walkMinutes(10), 1);
    expect(walkMinutes(138), 2);
  });
  test('도착 문구', () {
    expect(arrivalText(null, en), 'On its way');
    expect(arrivalText(1, en), 'Arriving now');
    expect(arrivalText(7, en), '7 min');
    expect(stopsAwayText(1, en), '1 stop away');
    expect(stopsAwayText(3, en), '3 stops away');
    expect(stopsAwayText(null, en), '');
  });
  test('두 언어 이름', () {
    expect(bilingual('Jeju Bank', '제주은행'), 'Jeju Bank (제주은행)');
    expect(bilingual('', '월정'), '월정');
    expect(bilingual(null, '월정'), '월정');
    // 한국어 화면: 서버가 두 칸에 같은 한국어를 줌 → 한 번만
    expect(bilingual('제주은행', '제주은행'), '제주은행');
  });
  test('축척 막대는 90px 를 넘지 않는 가장 긴 값', () {
    // 섬 전체(약 81km)를 348px 에 그리면 1px ≈ 0.232km → 20km 막대 ≈ 86px
    final bar = scaleBar(81 / 348, en);
    expect(bar.label, '20 km');
    expect(bar.px, lessThanOrEqualTo(90));
    expect(scaleBar(0.005, en).label, '200 m');
  });
  test('불러오기 실패 문구: 서버에 닿지 못함(0) · 서버 오류 번호', () {
    expect(loadErrorText(0, en), 'Can’t reach the server. Please try again in a moment.');
    expect(loadErrorText(503, en), 'The server answered 503.');
  });
  test('다른 언어 사전으로 단위 · 거리 문구가 바뀜', () {
    final ja = Translator('ja', {
      'en': appMessages['en']!,
      'ja': {'unit.km': '{n}キロ', 'dist.away': 'あと{dist}', 'live.stopsAway_other': 'あと{n}停留所'},
    });
    expect(fmtKm(1.234, ja), 'あと1.2キロ');
    expect(fmtM(138, ja), '140 m'); // 번역이 없는 m 는 영어
    expect(stopsAwayText(1, ja), 'あと1停留所'); // 일본어는 복수형이 하나(other)
  });
  test('시:분', () {
    expect(hhmm(DateTime(2026, 12, 1, 9, 5)), '09:05');
  });
}
