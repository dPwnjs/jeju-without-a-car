// 고른 언어를 화면 전체에 알리는 곳: 문구(context.tr) · 글자 언어(한자 모양) · 쓰는 방향(아랍어는 오른쪽→왼쪽).
// web 은 <html lang dir> 과 useT() 로 하는 일입니다.
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'i18n.dart';

/// 우리 언어 코드 → Flutter Locale. `zh-Hans` 처럼 글자 체계가 붙은 것은 나눠 넣습니다.
Locale localeOf(String lang) {
  final parts = lang.split('-');
  return parts.length > 1 ? Locale.fromSubtags(languageCode: parts[0], scriptCode: parts[1]) : Locale(lang);
}

/// Flutter Locale → 우리 언어 코드.
String langOfLocale(Locale locale) =>
    locale.scriptCode == null ? locale.languageCode : '${locale.languageCode}-${locale.scriptCode}';

final List<Locale> appLocales = [for (final l in languages) localeOf(l.code)];

/// MaterialApp 의 localizationsDelegates.
/// flutter_localizations 패키지를 더하지 않고, 머티리얼 · 쿠퍼티노 위젯의 기본 글(뒤로 가기 설명 등)은 영어로 둔 채
/// 어떤 언어에서도 쓸 수 있게 합니다. 쓰는 방향만 언어에 맞춥니다(Directionality 는 여기서 정해짐).
const List<LocalizationsDelegate<dynamic>> appLocalizationsDelegates = [
  _AnyLocale<MaterialLocalizations>(DefaultMaterialLocalizations.load),
  _AnyLocale<CupertinoLocalizations>(DefaultCupertinoLocalizations.load),
  _DirectionDelegate(),
];

class _AnyLocale<T> extends LocalizationsDelegate<T> {
  const _AnyLocale(this._load);
  final Future<T> Function(Locale) _load;

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<T> load(Locale locale) => _load(locale);

  @override
  bool shouldReload(covariant LocalizationsDelegate<T> old) => false;
}

class _DirectionDelegate extends LocalizationsDelegate<WidgetsLocalizations> {
  const _DirectionDelegate();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<WidgetsLocalizations> load(Locale locale) => SynchronousFuture(
      isRtl(langOfLocale(locale)) ? const _RightToLeft() : const DefaultWidgetsLocalizations());

  @override
  bool shouldReload(covariant LocalizationsDelegate<WidgetsLocalizations> old) => false;
}

class _RightToLeft extends DefaultWidgetsLocalizations {
  const _RightToLeft();

  @override
  TextDirection get textDirection => TextDirection.rtl;
}

/// 고른 언어의 Translator 를 아래 위젯들에 건넵니다. 언어가 바뀌면 이것을 쓰는 위젯이 다시 그려집니다.
class I18nScope extends InheritedWidget {
  const I18nScope({super.key, required this.tr, required super.child});
  final Translator tr;

  /// 위에 I18nScope 가 없으면(위젯 하나만 시험할 때) 영어.
  static Translator of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<I18nScope>()?.tr ?? Translator(defaultLang);

  @override
  bool updateShouldNotify(I18nScope oldWidget) => !identical(oldWidget.tr, tr);
}

/// 서버 글(이름 · 이야기 · 안내)의 쓰는 방향. 번역이 없으면 영어로 오므로, 첫 글자를 보고 정합니다(web 의 dir="auto").
/// 아랍어 화면에 영어 문장을 오른쪽→왼쪽으로 놓으면 끝의 마침표 · 괄호가 앞으로 튀어서입니다. 글자가 없으면 null(둘레를 따름).
TextDirection? autoDirection(String text) {
  final first = _letter.firstMatch(text);
  if (first == null) return null;
  return _rtlLetter.hasMatch(first[0]!) ? TextDirection.rtl : TextDirection.ltr;
}

final _letter = RegExp(r'\p{L}', unicode: true);
final _rtlLetter = RegExp(r'[\u0590-\u08FF\uFB1D-\uFDFF\uFE70-\uFEFF]');

extension I18nContext on BuildContext {
  /// 고른 언어의 문구. `context.tr.t('map.title')`.
  Translator get tr => I18nScope.of(this);
}
