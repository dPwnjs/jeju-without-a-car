// web lib/admin.test.ts 의 "목록 거르기" · "더 보기" · "오류 문구" 와 같은 경우(폼 검사는 다음 단위에서).
import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_without_a_car/admin.dart';
import 'package:jeju_without_a_car/api/api_client.dart';
import 'package:jeju_without_a_car/i18n.dart';

void main() {
  test('목록 거르기: 전체는 보내지 않고, 보이는 것 · 숨긴 것 · 지역만 주소 값으로', () {
    expect(hiddenFrom(HiddenChoice.all), isNull);
    expect(hiddenFrom(HiddenChoice.visible), isFalse);
    expect(hiddenFrom(HiddenChoice.hidden), isTrue);
    expect(filterParams(), <String, String>{});
    expect(filterParams(hidden: false, area: 'jeju'), {'hidden': 'false', 'area': 'jeju'});
    expect(filterParams(hidden: true), {'hidden': 'true'});
  });

  test('목록 주소: 20개씩, 빈 검색어 · 커서는 빼고 검색어는 앞뒤 공백을 지움', () {
    expect(listQuery('  ', null), {'limit': '20'});
    expect(listQuery(' 폭포 ', 'abc', hidden: true, area: 'seogwipo'),
        {'limit': '20', 'hidden': 'true', 'area': 'seogwipo', 'q': '폭포', 'cursor': 'abc'});
  });

  test('더 보기: 뒤에 붙이고, 이미 있는 것은 새 값으로 바꾸되 두 번 붙이지 않음', () {
    String id((String, int) x) => x.$1;
    final a = [('a', 1), ('b', 1)];
    expect(appendPage(a, [('b', 2), ('c', 1)], id), [('a', 1), ('b', 2), ('c', 1)]);
    expect(replaceItem(a, ('a', 9), id), [('a', 9), ('b', 1)]);
  });

  test('오류 문구: 서버 detail 마다 다른 문구, 모두 영어 · 한국어 사전에 있음', () {
    const details = ['login_required', 'admin_only', 'admin_unavailable', 'cannot_suspend_self', 'id_taken', 'not_found', null];
    final keys = [
      adminErrorKey(Exception('x')),
      adminErrorKey(const ApiException('x')),
      for (final d in details) adminErrorKey(ApiException('x', statusCode: 400, detail: d)),
    ];
    expect(keys.toSet().length, keys.length - 1); // Exception · 서버에 못 닿음은 같은 "연결 안 됨"
    final ai = [
      aiErrorKey(const ApiException('x')),
      for (final d in ['ai_unavailable', 'ai_busy', 'login_required', 'admin_only', null]) aiErrorKey(ApiException('x', statusCode: 503, detail: d)),
    ];
    expect(ai.toSet().length, ai.length);
    for (final lang in ['en', 'ko']) {
      final t = Translator(lang);
      for (final k in [...keys, ...ai]) {
        expect(t.t(k), isNot(k), reason: '$lang $k');
      }
    }
    expect(Translator('ko').t('admin.users.cannotSelf'), contains('정지'));
  });
}
