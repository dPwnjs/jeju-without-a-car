import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_without_a_car/controllers/language_controller.dart';

void main() {
  test('처음에는 폰 언어로 바로 정하고, 저장한 것이 있으면 그것으로', () async {
    final c = LanguageController(LanguageStore.memory('ar'), ['zh-TW']);
    expect(c.lang, 'zh-Hant'); // 저장소를 읽기 전(첫 화면)
    await c.load();
    expect(c.lang, 'ar');
  });

  test('저장한 것이 없고 폰 언어도 없는 언어면 영어', () async {
    final c = LanguageController(LanguageStore.memory(), ['ms-MY', 'fr']);
    await c.load();
    expect(c.lang, 'en');
  });

  test('고르면 저장하고, 다시 켜면 그 언어', () async {
    final store = LanguageStore.memory();
    final c = LanguageController(store, ['ko-KR']);
    await c.load();
    await c.choose('mn');
    expect(c.lang, 'mn');
    expect(await store.read(), 'mn');
    final again = LanguageController(store, ['ko-KR']);
    await again.load();
    expect(again.lang, 'mn');
  });

  test('없는 언어 코드는 무시', () async {
    final c = LanguageController(LanguageStore.memory(), ['en']);
    await c.choose('xx');
    expect(c.lang, 'en');
  });

  test('저장소가 고장 나도 죽지 않는다(읽기 실패 → 폰 언어, 쓰기 실패 → 이번 실행 동안 유지)', () async {
    final broken = LanguageStore(read: () async => throw Exception('no disk'), write: (_) async => throw Exception('no disk'));
    final c = LanguageController(broken, ['ja-JP']);
    await c.load();
    expect(c.lang, 'ja');
    await c.choose('hi');
    expect(c.lang, 'hi');
  });

  test('저장소를 읽는 사이 사람이 고르면 그 선택을 지킨다', () async {
    final c = LanguageController(LanguageStore.memory('ar'), ['en']);
    final loading = c.load();
    await c.choose('id');
    await loading;
    expect(c.lang, 'id');
  });
}
