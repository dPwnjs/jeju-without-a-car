// 고를 수 있는 언어와, 처음 온 사람의 언어를 정하는 규칙.
// web 의 src/lib/i18n.ts 와 목록 · 규칙이 같아야 합니다(테스트도 같은 경우를 둠).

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
