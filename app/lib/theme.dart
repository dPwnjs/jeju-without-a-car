import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// 디자인 토큰 — 색은 이곳에서만 정합니다. web/src/app/globals.css 의 토큰과 같은 이름 · 같은 값입니다.
/// 제주 현무암(basalt), 감귤(tangerine), 바다(sea) 세 가지가 중심입니다.
/// 어두운 화면은 같은 이름의 값만 바꿉니다(web 의 prefers-color-scheme: dark 와 같음).
@immutable
class Palette extends ThemeExtension<Palette> {
  const Palette({
    required this.mist,
    required this.paper,
    required this.basalt,
    required this.stone,
    required this.tangerine,
    required this.sea,
    required this.line,
    required this.sign,
    required this.signInk,
    required this.water,
    required this.landJeju,
    required this.landSeogwipo,
    required this.coast,
    required this.me,
    required this.rose,
    required this.ink,
    required this.white,
  });

  final Color mist; // 페이지 바탕
  final Color paper; // 카드 바탕
  final Color basalt; // 본문 글자
  final Color stone; // 보조 글자
  final Color tangerine; // 주요 버튼, 핀
  final Color sea; // 버스·드라마 표시, 링크
  final Color line; // 테두리
  final Color sign; // 장소 카드 머리(정류장 표지판) 바탕
  final Color signInk;
  final Color water; // 지도 바다
  final Color landJeju;
  final Color landSeogwipo;
  final Color coast;
  final Color me; // 내 위치
  final Color rose; // 오류·경고용
  final Color ink; // 텍스트 기본 색
  final Color white; // 흰색

  static const light = Palette(
    mist: Color(0xFFE9EFEE),
    paper: Color(0xFFF8FAF9),
    basalt: Color(0xFF24282A),
    stone: Color(0xFF5E6563),
    tangerine: Color(0xFFE06A0B),
    sea: Color(0xFF1C6A73),
    line: Color(0xFFC9D3D1),
    sign: Color(0xFF24282A),
    signInk: Color(0xFFF8FAF9),
    water: Color(0xFFCFE3E4),
    landJeju: Color(0xFFF3F1E6),
    landSeogwipo: Color(0xFFE7EBDA),
    coast: Color(0xFF8FA7A6),
    me: Color(0xFF1F6FEB),
    rose: Color(0xFFEC4899),
    ink: Color(0xFF18181B),
    white: Colors.white,
  );

  static const dark = Palette(
    mist: Color(0xFF1A1D1E),
    paper: Color(0xFF232729),
    basalt: Color(0xFFECEFEE),
    stone: Color(0xFFA3ABA9),
    tangerine: Color(0xFFFF9A45),
    sea: Color(0xFF5FC0C9),
    line: Color(0xFF3A4042),
    sign: Color(0xFFF2F4F3),
    signInk: Color(0xFF1A1D1E),
    water: Color(0xFF14292C),
    landJeju: Color(0xFF2E3331),
    landSeogwipo: Color(0xFF2A302A),
    coast: Color(0xFF4F6766),
    me: Color(0xFF5B9BFF),
    rose: Color(0xFFEC4899),
    ink: Color(0xFFECEFEE),
    white: Color(0xFF18181B),
  );

  @override
  Palette copyWith() => this;

  // 밝음 ↔ 어두움이 바뀔 때 색을 부드럽게 섞지 않고 바로 바꿉니다(값이 14개라 단순하게).
  @override
  Palette lerp(ThemeExtension<Palette>? other, double t) => (other is Palette && t >= 0.5) ? other : this;
}

class AppRadius {
  static const double card = 16;
  static const double button = 10;
}

/// 어디서든 `context.palette.tangerine` 처럼 꺼내 씁니다.
extension PaletteX on BuildContext {
  Palette get palette => Theme.of(this).extension<Palette>()!;
}

ThemeData buildTheme(Brightness brightness) {
  final c = brightness == Brightness.dark ? Palette.dark : Palette.light;
  final scheme = ColorScheme.fromSeed(seedColor: c.tangerine, brightness: brightness).copyWith(
    primary: c.tangerine,
    onPrimary: brightness == Brightness.dark ? c.mist : Colors.white,
    secondary: c.sea,
    surface: c.paper,
    onSurface: c.basalt,
    outline: c.line,
  );
  final rounded = RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button));
  const minSize = WidgetStatePropertyAll(Size(44, 44)); // 손가락으로 누르기 쉬운 크기 (web 의 min-h-11)
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    extensions: [c],
    scaffoldBackgroundColor: c.mist,
    // 글꼴은 앱에 함께 넣은 Pretendard(영문 · 한글 모두 있음). textTheme 을 따로 주면 Roboto 가 덮어써 한글 너비가 틀어집니다.
    fontFamily: 'Pretendard',
    appBarTheme: AppBarTheme(backgroundColor: c.mist, foregroundColor: c.basalt, elevation: 0, scrolledUnderElevation: 0),
    dividerColor: c.line,
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        shape: WidgetStatePropertyAll(rounded),
        minimumSize: minSize,
        textStyle: const WidgetStatePropertyAll(TextStyle(fontFamily: 'Pretendard', fontWeight: FontWeight.w700, fontSize: 15)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: ButtonStyle(
        shape: WidgetStatePropertyAll(rounded),
        minimumSize: minSize,
        side: WidgetStatePropertyAll(BorderSide(color: c.line, width: 1.5)),
        foregroundColor: WidgetStatePropertyAll(c.basalt),
        textStyle: const WidgetStatePropertyAll(TextStyle(fontFamily: 'Pretendard', fontWeight: FontWeight.w700, fontSize: 15)),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: StadiumBorder(side: BorderSide(color: c.basalt, width: 2)),
      backgroundColor: c.mist,
      selectedColor: c.basalt,
      // 칩 글자에는 글꼴과 크기를 꼭 함께 적습니다(웹 실행에서 너비가 잘못 계산되는 것을 막음).
      labelStyle: TextStyle(fontFamily: 'Pretendard', fontSize: 15, fontWeight: FontWeight.w700, color: c.basalt),
      secondaryLabelStyle: TextStyle(fontFamily: 'Pretendard', fontSize: 15, fontWeight: FontWeight.w700, color: c.mist),
      showCheckmark: false,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: c.basalt,
      contentTextStyle: TextStyle(fontFamily: 'Pretendard', fontSize: 15, color: c.mist),
      behavior: SnackBarBehavior.floating,
    ),
    navigationBarTheme: NavigationBarThemeData(backgroundColor: c.paper, indicatorColor: c.tangerine.withValues(alpha: 0.2)),
  );
}

/// 바탕색에 맞춰 상태 표시줄(시계 · 배터리) 글자색을 고릅니다. 어두운 바탕이면 밝은 글자.
/// 앱 바(AppBar)가 없는 화면은 Flutter 가 대신 정해 주지 않아, 어두운 화면에서 시계가 안 보였습니다(에뮬레이터 확인).
SystemUiOverlayStyle statusBarFor(Color background) {
  final darkBackground = ThemeData.estimateBrightnessForColor(background) == Brightness.dark;
  return SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: darkBackground ? Brightness.light : Brightness.dark, // 안드로이드: 아이콘 색
    statusBarBrightness: darkBackground ? Brightness.dark : Brightness.light, // iOS: 바탕 밝기(뜻이 반대)
  );
}
