import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_without_a_car/i18n.dart';
import 'package:jeju_without_a_car/i18n_scope.dart';

// web 의 src/lib/i18n.test.ts 와 같은 경우입니다.
void main() {
  test('언어 10개, 영어가 처음', () {
    expect(languages.map((l) => l.code), ['en', 'ko', 'ja', 'zh-Hans', 'zh-Hant', 'ru', 'ar', 'id', 'hi', 'mn']);
    expect(langName('ja'), '日本語');
  });
  test('브라우저 · 폰 언어 표기를 우리 언어로', () {
    expect(matchLang('ko-KR'), 'ko');
    expect(matchLang('ko_KR'), 'ko');
    expect(matchLang('EN-us'), 'en');
    expect(matchLang('ja'), 'ja');
    expect(matchLang('ru-RU'), 'ru');
    expect(matchLang('ar-SA'), 'ar');
    expect(matchLang('mn-MN'), 'mn');
    expect(matchLang('hi-IN'), 'hi');
  });
  test('중국어는 번체 표기 · 대만 · 홍콩 · 마카오면 번체, 그 밖은 간체', () {
    expect(matchLang('zh'), 'zh-Hans');
    expect(matchLang('zh-CN'), 'zh-Hans');
    expect(matchLang('zh-SG'), 'zh-Hans');
    expect(matchLang('zh-Hans-CN'), 'zh-Hans');
    expect(matchLang('zh-TW'), 'zh-Hant');
    expect(matchLang('zh-HK'), 'zh-Hant');
    expect(matchLang('zh_MO'), 'zh-Hant');
    expect(matchLang('zh-Hant'), 'zh-Hant');
  });
  test('옛 인도네시아어 표기 in, 네팔어는 힌디어, 모르는 언어는 없음', () {
    expect(matchLang('in-ID'), 'id');
    expect(matchLang('id-ID'), 'id');
    expect(matchLang('ne-NP'), 'hi');
    expect(matchLang('ms-MY'), isNull);
    expect(matchLang('fr'), isNull);
    expect(matchLang(''), isNull);
  });
  test('고르는 순서: 저장한 것 → 바라는 언어 중 첫 번째로 맞는 것 → 영어', () {
    expect(pickLang('ar', ['ko-KR']), 'ar');
    expect(pickLang(null, ['ms-MY', 'zh-TW', 'en']), 'zh-Hant');
    expect(pickLang('xx', ['fr-FR']), 'en');
    expect(pickLang(null, []), 'en');
  });
  test('아랍어만 오른쪽에서 왼쪽', () {
    expect(languages.where((l) => isRtl(l.code)).map((l) => l.code), ['ar']);
  });
  translatorTests();
}

// ── 화면 문구 번역 (web i18n.test.ts 의 "문구 번역" 과 같은 경우) ──

final Map<String, Messages> fake = {
  'en': appMessages['en']!,
  'ja': {'map.title': '地図', 'places.count_other': '{n}か所', 'live.title': '{stop}のバス', 'card.kakao': ''},
  'ru': {'places.count_one': '{n} место', 'places.count_few': '{n} места', 'places.count_many': '{n} мест'},
  'mn': {'places.count_other': '{n} газар'}, // one 꼴을 빠뜨린 사전
  'ar': {'live.title': 'الحافلات في {stop}'},
};

void translatorTests() {
  final en = appMessages['en']!;
  test('그 언어 문구, 없거나 빈 문구는 영어', () {
    final ja = Translator('ja', fake);
    expect(ja.t('map.title'), '地図');
    expect(ja.t('live.title', {'stop': '済州銀行'}), '済州銀行のバス');
    expect(ja.t('map.help'), en['map.help']);
    expect(ja.t('card.kakao'), 'Open in KakaoMap'); // 빈 글은 번역 안 한 것
    expect(Translator('hi', fake).t('map.title'), 'Map'); // 사전이 아예 없는 언어
  });
  test('자리 채우기: 값 없는 자리는 그대로 남겨 빠진 것이 보이게', () {
    expect(fill('{a} and {b}', {'a': 1}), '1 and {b}');
    expect(fill('{n} min', {'n': 0}), '0 min');
  });
  test('복수형: 그 언어 규칙대로 → 그 언어 other → 영어', () {
    final ru = Translator('ru', fake);
    expect([1, 3, 5, 11, 21, 22, 25].map((n) => ru.tn('places.count', n)),
        ['1 место', '3 места', '5 мест', '11 мест', '21 место', '22 места', '25 мест']);
    expect(Translator('ja', fake).tn('places.count', 1), '1か所');
    expect(Translator('mn', fake).tn('places.count', 1), '1 газар'); // one 이 없으면 그 언어 other
    expect(Translator('ko', fake).tn('places.count', 1), '1 place'); // 사전이 없으면 영어 규칙으로
    expect(Translator('ko', fake).tn('places.count', 26), '26 places');
    expect(Translator('en', fake).tn('places.countNearest', 2), '2 places, nearest first');
  });
  test('아랍어만 끼운 값을 고립 문자로 감쌈(괄호 · 쉼표가 뒤섞이지 않게)', () {
    final ar = Translator('ar', fake);
    expect(ar.t('live.title', {'stop': 'Jeju Bank (제주은행)'}), 'الحافلات في \u2068Jeju Bank (제주은행)\u2069');
    // 영어로 대신 보여 줄 때는 문장 전체를 왼쪽→오른쪽으로 묶음
    expect(ar.t('map.title'), '\u2066Map\u2069');
    // 영어로 대신 나온 문장이 이어지면 하나로 묶음(자리가 바뀌지 않게), 아랍어 문장과는 따로
    expect(ar.sentences([ar.t('locate.found'), ar.t('map.help')]),
        '\u2066Found you. Tap a pin to see the place. Drag to move, pinch or use + and − to zoom.\u2069');
    expect(ar.sentences(['عربي.', ar.t('locate.found')]), 'عربي. \u2066Found you.\u2069');
    expect(ar.tn('places.count', 26), '\u2066\u206826\u2069 places\u2069');
    expect(Translator('en', fake).t('live.title', {'stop': 'Jeju Bank (제주은행)'}), 'Live buses at Jeju Bank (제주은행)');
  });
  test('문장 잇기: 。！？ 뒤는 붙이고 그 밖에는 한 칸, 빈 문장은 뺌 (영어가 섞여도 맞게)', () {
    expect(joinSentences(['Found you.', '', 'Closest place: X.']), 'Found you. Closest place: X.');
    expect(joinSentences(['見つかりました。', '最寄り：X。']), '見つかりました。最寄り：X。');
    expect(joinSentences(['見つかりました！', 'Closest place: X.']), '見つかりました！Closest place: X.');
    expect(joinSentences(['Naver Map gives you both.', '地図で開く。']), 'Naver Map gives you both. 地図で開く。');
    expect(joinSentences(['', '']), '');
  });
  test('복수형 규칙 (웹은 브라우저 Intl.PluralRules 와 0~300 을 맞춰 봄 — 여기서는 경계값)', () {
    String cats(String lang, List<int> ns) => ns.map((n) => pluralCategory(lang, n)).join(' ');
    expect(cats('en', [0, 1, 2]), 'other one other');
    expect(cats('mn', [0, 1, 2]), 'other one other');
    expect(cats('hi', [0, 1, 2]), 'one one other');
    expect(cats('ru', [0, 1, 2, 5, 11, 12, 14, 21, 22, 25, 101, 111, 112]), 'many one few many many many many one few many one many many');
    expect(cats('ar', [0, 1, 2, 3, 10, 11, 99, 100, 101, 102, 103, 111]), 'zero one two few few many many other other other few many');
    for (final lang in ['ko', 'ja', 'zh-Hans', 'zh-Hant', 'id']) {
      expect(cats(lang, [0, 1, 2]), 'other other other', reason: lang);
    }
  });
  test('서버 글의 쓰는 방향은 첫 글자로 (web 의 dir="auto")', () {
    expect(autoDirection('Jeongbang Falls.'), TextDirection.ltr);
    expect(autoDirection('شلال جونغبانغ'), TextDirection.rtl);
    expect(autoDirection('(1) شلال'), TextDirection.rtl); // 숫자 · 괄호는 건너뛰고 첫 글자
    expect(autoDirection('정방폭포'), TextDirection.ltr);
    expect(autoDirection('12 · 34'), isNull); // 글자가 없으면 둘레를 따름
  });
}
