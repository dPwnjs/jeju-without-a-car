import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_without_a_car/format.dart';

/// web/src/lib/format.test.ts 와 같은 경우를 그대로 확인합니다(웹과 앱의 글자가 같아야 함).
void main() {
  test('거리 문구', () {
    expect(fmtKm(0.089), '89 m away');
    expect(fmtKm(1.234), '1.2 km away');
    expect(fmtKm(46.4), '46 km away');
    expect(fmtM(138), '140 m');
    expect(fmtM(1629), '1.6 km');
  });
  test('걷는 시간은 최소 1분', () {
    expect(walkMinutes(10), 1);
    expect(walkMinutes(138), 2);
  });
  test('도착 문구', () {
    expect(arrivalText(null), 'On its way');
    expect(arrivalText(1), 'Arriving now');
    expect(arrivalText(7), '7 min');
    expect(stopsAwayText(1), '1 stop away');
    expect(stopsAwayText(null), '');
  });
  test('두 언어 이름', () {
    expect(bilingual('Jeju Bank', '제주은행'), 'Jeju Bank (제주은행)');
    expect(bilingual('', '월정'), '월정');
    expect(bilingual(null, '월정'), '월정');
  });
  test('축척 막대는 90px 를 넘지 않는 가장 긴 값', () {
    // 섬 전체(약 81km)를 348px 에 그리면 1px ≈ 0.232km → 20km 막대 ≈ 86px
    final bar = scaleBar(81 / 348);
    expect(bar.label, '20 km');
    expect(bar.px, lessThanOrEqualTo(90));
    expect(scaleBar(0.005).label, '200 m');
  });
  test('시:분', () {
    expect(hhmm(DateTime(2026, 12, 1, 9, 5)), '09:05');
  });
}
