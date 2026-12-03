import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_without_a_car/i18n.dart';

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
}
