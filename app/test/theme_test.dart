import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_without_a_car/theme.dart';

/// 상태 표시줄 글자색: 어두운 바탕(택시 화면 · 어두운 모드)에서는 밝은 글자여야 시계가 보입니다.
void main() {
  test('어두운 바탕 → 밝은 아이콘', () {
    final s = statusBarFor(Palette.light.sign); // 현무암색 (택시 화면, 밝은 모드)
    expect(s.statusBarIconBrightness, Brightness.light);
    expect(s.statusBarBrightness, Brightness.dark);
  });
  test('밝은 바탕 → 어두운 아이콘', () {
    expect(statusBarFor(Palette.light.mist).statusBarIconBrightness, Brightness.dark);
    expect(statusBarFor(Palette.dark.sign).statusBarIconBrightness, Brightness.dark); // 어두운 모드의 택시 화면은 밝은 표지판
  });
  test('어두운 모드 페이지 바탕 → 밝은 아이콘', () {
    expect(statusBarFor(Palette.dark.mist).statusBarIconBrightness, Brightness.light);
  });
}
