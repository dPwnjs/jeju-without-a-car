// 고를 수 있는 언어와, 처음 온 사람의 언어를 정하는 규칙, 그리고 화면 문구 번역.
// web 의 src/lib/i18n.ts 와 목록 · 규칙이 같아야 합니다(테스트도 같은 경우를 둠).
// 서버 api/services/i18n.py 의 LANGS 와도 같아야 합니다(AGENTS.md).

import 'messages.g.dart';

/// 언어 이름은 그 언어 글자로 적습니다. 자기 언어를 못 읽는 영어 이름보다 찾기 쉬워서입니다.
const List<({String code, String name})> languages = [
  (code: 'en', name: 'English'),
  (code: 'ko', name: '한국어'),
  (code: 'ja', name: '日本語'),
  (code: 'zh-Hans', name: '简体中文'),
  (code: 'zh-Hant', name: '繁體中文'),
  (code: 'ru', name: 'Русский'),
  (code: 'ar', name: 'العربية'),
  (code: 'id', name: 'Bahasa Indonesia'),
  (code: 'hi', name: 'हिन्दी'),
  (code: 'mn', name: 'Монгол'),
];

const String defaultLang = 'en';

/// 폰에 고른 언어를 두는 이름(web 의 localStorage 이름과 같게).
const String langStorageKey = 'lang';

/// 오른쪽에서 왼쪽으로 쓰는 언어.
bool isRtl(String lang) => lang == 'ar';

bool isLang(String? x) => languages.any((l) => l.code == x);

String langName(String lang) => languages.firstWhere((l) => l.code == lang, orElse: () => (code: lang, name: lang)).name;

/// 폰 · 브라우저의 언어 표기(`zh-TW`, `ko_KR`, `in` …)를 우리 언어로 바꿉니다. 없으면 null.
/// - 중국어: 번체 표기나 대만 · 홍콩 · 마카오면 번체, 그 밖은 간체
/// - `in`: 안드로이드가 아직 쓰는 인도네시아어의 옛 표기
/// - `ne`(네팔어): 네팔 사람도 힌디어를 읽을 수 있어 힌디어로 보여 줍니다(사용자가 정한 것)
String? matchLang(String tag) {
  final parts = tag.trim().toLowerCase().replaceAll('_', '-').split('-');
  final base = parts.first;
  if (base == 'zh') {
    return parts.any((p) => p == 'hant' || p == 'tw' || p == 'hk' || p == 'mo') ? 'zh-Hant' : 'zh-Hans';
  }
  if (base == 'in') return 'id';
  if (base == 'ne') return 'hi';
  return isLang(base) ? base : null;
}

/// 저장해 둔 언어가 있으면 그것, 없으면 폰이 바라는 언어 중 첫 번째로 맞는 것, 그것도 없으면 영어.
String pickLang(String? saved, List<String> preferred) {
  if (isLang(saved)) return saved!;
  for (final tag in preferred) {
    final lang = matchLang(tag);
    if (lang != null) return lang;
  }
  return defaultLang;
}

// ── 화면 문구 ──
// 문구는 web/src/lib/messages/<lang>.json 이 원본이고, 앱은 그것을 옮긴 messages.g.dart 를 씁니다(tool/gen_messages.dart).
// 영어가 기준이고, 다른 언어에 없는 문구는 영어로 보여 줍니다. 그래서 번역을 조금씩 채워도 화면이 비지 않습니다.

typedef Messages = Map<String, String>;

/// 언어별 사전(웹 JSON 과 같음).
const Map<String, Messages> appMessages = generatedMessages;

/// 0 이상의 정수 n 이 그 언어에서 어떤 복수형인지(유니코드 CLDR 규칙). web 의 pluralCategory 와 같습니다.
String pluralCategory(String lang, int n) {
  final n10 = n % 10;
  final n100 = n % 100;
  switch (lang) {
    case 'en':
    case 'mn':
      return n == 1 ? 'one' : 'other';
    case 'hi':
      return n == 0 || n == 1 ? 'one' : 'other';
    case 'ru':
      if (n10 == 1 && n100 != 11) return 'one';
      if (n10 >= 2 && n10 <= 4 && (n100 < 12 || n100 > 14)) return 'few';
      return 'many';
    case 'ar':
      if (n == 0) return 'zero';
      if (n == 1) return 'one';
      if (n == 2) return 'two';
      if (n100 >= 3 && n100 <= 10) return 'few';
      if (n100 >= 11) return 'many';
      return 'other';
    default: // ko · ja · 중국어 · 인도네시아어는 복수형이 없습니다
      return 'other';
  }
}

// 아랍어 문장 안에 영어 · 한국어 이름이나 숫자를 끼우면 괄호 · 쉼표 위치가 뒤섞입니다.
// 끼우는 값을 유니코드 고립 문자(FSI … PDI)로 감싸 따로 배치되게 합니다.
// 번역이 없어 영어로 대신 보여 줄 때는 문장 전체를 왼쪽→오른쪽(LRI … PDI)으로 묶습니다("26 places" 가 "places 26" 으로 뒤집히지 않게).
const _fsi = '\u2068';
const _lri = '\u2066';
const _pdi = '\u2069';

final _hole = RegExp(r'\{(\w+)\}');

/// `{이름}` 자리를 값으로 채웁니다. 값이 없는 자리는 그대로 둡니다(빠진 것이 눈에 보이게).
String fill(String template, [Map<String, Object> vars = const {}, bool isolate = false]) =>
    template.replaceAllMapped(_hole, (m) {
      final name = m[1]!;
      if (!vars.containsKey(name)) return m[0]!;
      final value = '${vars[name]}';
      return isolate ? '$_fsi$value$_pdi' : value;
    });

/// 문장들을 잇습니다. 일본어 · 중국어 문장 끝(。！？) 뒤에는 띄어 쓰지 않고, 그 밖에는 한 칸 띄웁니다.
/// 언어가 아니라 앞 문장 끝 글자로 정하는 것은, 번역이 덜 된 문구가 영어로 섞여 나와도 맞게 하려고입니다.
String joinSentences(List<String> parts) {
  var all = '';
  for (final part in parts) {
    if (part.isEmpty) continue;
    all = all.isEmpty ? part : '$all${RegExp(r'[。！？]$').hasMatch(all) ? '' : ' '}$part';
  }
  return all;
}

/// 고른 언어의 문구를 꺼내는 것. 화면은 `context.tr`(i18n_scope.dart)로 받습니다.
class Translator {
  Translator(this.lang, [Map<String, Messages> messages = appMessages])
      : _own = messages[lang] ?? const {},
        _english = messages['en'] ?? const {},
        _isolate = isRtl(lang);

  final String lang;
  final Messages _own;
  final Messages _english;
  final bool _isolate;

  String _fallback(String text) => _isolate ? '$_lri$text$_pdi' : text;

  /// 빈 글은 번역 안 한 것으로 보고 영어로 보여 줍니다.
  String t(String key, [Map<String, Object> vars = const {}]) {
    final own = _own[key];
    if (own != null && own.isNotEmpty) return fill(own, vars, _isolate);
    return _fallback(fill(_english[key] ?? key, vars, _isolate));
  }

  /// 수에 따라 복수형을 고릅니다(`places.count` → `places.count_one` · `_other` …). `{n}` 은 저절로 채워집니다.
  /// 그 언어의 알맞은 꼴 → 그 언어의 기본(other) 꼴 → 영어 순서로 찾습니다.
  String tn(String key, int n, [Map<String, Object> vars = const {}]) {
    final all = {'n': n, ...vars};
    String? pick(Messages m, String cat) {
      final text = m['${key}_$cat'];
      return text != null && text.isNotEmpty ? text : null;
    }

    final own = pick(_own, pluralCategory(lang, n)) ?? pick(_own, 'other');
    if (own != null) return fill(own, all, _isolate);
    return _fallback(fill(pick(_english, pluralCategory('en', n)) ?? pick(_english, 'other') ?? key, all, _isolate));
  }

  /// 문장들을 잇습니다. 빈 문장은 뺍니다.
  /// 오른쪽→왼쪽 문단에서 영어로 대신 나온 문장(LRI…PDI)이 둘 이상 이어지면 서로 자리가 바뀌어, 이어진 것끼리 하나로 다시 묶습니다.
  String sentences(List<String> parts) {
    if (!_isolate) return joinSentences(parts);
    final groups = <String>[];
    var run = <String>[];
    void flush() {
      if (run.isNotEmpty) groups.add('$_lri${joinSentences(run)}$_pdi');
      run = [];
    }

    for (final part in parts.where((p) => p.isNotEmpty)) {
      if (part.startsWith(_lri) && part.endsWith(_pdi)) {
        run.add(part.substring(1, part.length - 1));
      } else {
        flush();
        groups.add(part);
      }
    }
    flush();
    return joinSentences(groups);
  }
}
