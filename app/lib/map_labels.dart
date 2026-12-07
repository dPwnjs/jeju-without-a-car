// 바탕 지도(OpenFreeMap) 글자를 고른 언어로 바꾸는 식. (web lib/mapLabels.ts 와 같은 규칙)
// 지도 자료(OpenStreetMap)에는 곳마다 name:ko · name:ja 같은 언어별 이름이 있지만 다 채워져 있지는 않아서,
// 고른 언어 → 영어 → 로마자 표기 → 현지(한국어) 이름 순으로 처음 있는 것을 씁니다. 한국어는 현지 이름이 곧 한국어.
//
// web 은 지도를 띄운 뒤 층마다 글자 식을 바꾸지만, 앱의 지도 패키지(maplibre_gl)는 층의 일부 속성만 바꾸는 길이 없어서
// 스타일 JSON 을 통째로 고쳐(localizeStyle) 다시 넣습니다.
import 'dart:convert';

/// 우리 언어 코드 → 지도 자료의 이름 칸. 지금은 코드가 같지만, 다른 언어를 더할 때 여기서 맞춥니다.
String _nameKey(String lang) => 'name:$lang';

/// MapLibre 의 text-field 식(expression).
List<Object> labelField(String lang) {
  final keys = lang == 'ko' ? ['name:ko', 'name'] : [_nameKey(lang), 'name:en', 'name:latin', 'name'];
  return [
    'coalesce',
    for (final k in {...keys}) ['get', k],
  ];
}

/// 스타일 JSON 의 글자 층 중 이름을 쓰는 것(text-field 에 "name" 이 든 것)만 [labelField] 로 바꿉니다.
/// 도로 번호 같은 ref 표지와 우리가 얹는 층([keep])은 그대로 둡니다.
String localizeStyle(String styleJson, String lang, {Set<String> keep = const {}}) {
  final style = jsonDecode(styleJson) as Map<String, dynamic>;
  final field = labelField(lang);
  for (final layer in (style['layers'] as List? ?? const [])) {
    if (layer is! Map<String, dynamic> || layer['type'] != 'symbol' || keep.contains(layer['id'])) continue;
    final layout = layer['layout'];
    if (layout is! Map<String, dynamic>) continue;
    final cur = layout['text-field'];
    if (cur != null && jsonEncode(cur).contains('name')) layout['text-field'] = field;
  }
  return jsonEncode(style);
}
