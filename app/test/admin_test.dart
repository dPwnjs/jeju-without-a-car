// web lib/admin.test.ts 와 같은 경우(폼 검사 · 보낼 값 · 드라마 폼 · 목록 거르기 · 더 보기 · 오류 문구).
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_without_a_car/admin.dart';
import 'package:jeju_without_a_car/api/api_client.dart';
import 'package:jeju_without_a_car/controllers/admin_controller.dart';
import 'package:jeju_without_a_car/i18n.dart';
import 'package:jeju_without_a_car/models/place.dart';
import 'package:jeju_without_a_car/screens/admin_screen.dart' show adminDate;

import 'support.dart';

final spot = AdminSpot.fromJson({
  'id': 'jeongbang-falls', 'name_en': 'Jeongbang Falls', 'name_ko': '정방폭포', 'say': 'jung-bang pok-po', 'area': 'seogwipo',
  'district': 'Seogwipo City', 'lat': 33.2448, 'lng': 126.5719, 'drama': true, 'dramas': ['a', 'b'], 'story': 'Falls into the sea.',
  'hidden': false,
  'stop': {'ids': ['1'], 'name_ko': '서복전시관', 'name_en': 'Seobok Exhibition', 'say': '', 'lat': 33.245, 'lng': 126.57, 'walk_m': 138, 'note': null},
});
const good = SpotForm({
  'name_en': 'Test Beach', 'name_ko': '시험 해변', 'area': 'jeju', 'district': 'Jeju City', 'lat': '33.5', 'lng': '126.5', 'story': 'Quiet.',
}, []);

void main() {
  group('checkSpot (서버 check_spot 과 같은 규칙)', () {
    test('맞는 값은 통과', () => expect(checkSpot(good), isEmpty));
    test('빈 제목 · 공백만 있는 칸은 required', () {
      expect(checkSpot(good.withText('name_en', '   ').withText('story', '')), {'name_en': 'required', 'story': 'required'});
    });
    test('빈 폼은 필수 칸을 모두 알려 줌', () {
      expect(checkSpot(SpotForm.empty).keys.toList()..sort(), ['area', 'district', 'lat', 'lng', 'name_en', 'name_ko', 'story']);
    });
    test('제주 밖 좌표 · 숫자 아님', () {
      expect(checkSpot(good.withText('lat', '37.56').withText('lng', '126.97')), {'lat': 'outside_jeju'});
      expect(checkSpot(good.withText('lng', '130')), {'lng': 'outside_jeju'});
      expect(checkSpot(good.withText('lat', '33.5abc')), {'lat': 'invalid'});
    });
    test('너무 긴 글 · 잘못된 id', () {
      expect(checkSpot(good.withText('story', 'a' * 601).withText('id', 'Bad ID')), {'story': 'too_long', 'id': 'invalid'});
    });
  });

  group('보낼 값', () {
    test('추가: 숫자로 바꾸고 빈 id 는 빼서 서버가 만들게', () {
      final input = toInput(good.withText('name_en', '  Test Beach '));
      expect(input, containsPair('name_en', 'Test Beach'));
      expect(input, containsPair('lat', 33.5));
      expect(input, containsPair('lng', 126.5));
      expect(input, containsPair('area', 'jeju'));
      expect(input, containsPair('dramas', <String>[]));
      expect(input.containsKey('id'), isFalse);
    });
    test('수정: 바뀐 칸만, id 는 보내지 않음', () {
      final form = SpotForm.fromSpot(spot).withText('story', 'New story.').withText('id', 'other');
      expect(changedFields(spot, form), {'story': 'New story.'});
      expect(changedFields(spot, SpotForm.fromSpot(spot)), isEmpty);
      expect(changedFields(spot, SpotForm.fromSpot(spot).withText('lat', '33.25')), {'lat': 33.25});
    });
    test('드라마: 순서만 바뀌면 안 보내고, 넣거나 빼면 목록 전체를 보냄', () {
      expect(changedFields(spot, SpotForm.fromSpot(spot).withDramas(['b', 'a'])), isEmpty);
      expect(changedFields(spot, SpotForm.fromSpot(spot).withDramas(toggleId(['a', 'b'], 'a'))), {'dramas': ['b']});
      expect(toggleId(['b'], 'c'), ['b', 'c']);
    });
  });

  group('드라마 폼 (서버 check_drama 와 같은 규칙)', () {
    const d = AdminDrama(id: 'our-blues', titleEn: 'Our Blues', titleKo: '우리들의 블루스', hidden: false, places: 0);
    test('빈 제목 · 너무 긴 제목 · 잘못된 id', () {
      expect(checkDrama({}), {'title_en': 'required', 'title_ko': 'required'});
      expect(checkDrama({'id': 'Bad', 'title_en': 'x', 'title_ko': '가' * 41}), {'title_ko': 'too_long', 'id': 'invalid'});
    });
    test('추가는 빈 id 를 빼고, 수정은 바뀐 제목만', () {
      expect(dramaInput({'id': '', 'title_en': ' Our Blues ', 'title_ko': '우리들의 블루스'}), {'title_en': 'Our Blues', 'title_ko': '우리들의 블루스'});
      expect(dramaInput({'id': 'our-blues', 'title_en': 'Our Blues!', 'title_ko': '우리들의 블루스'}, d), {'title_en': 'Our Blues!'});
      expect(dramaFormFrom(d), {'id': 'our-blues', 'title_en': 'Our Blues', 'title_ko': '우리들의 블루스'});
    });
  });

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
    final fields = ['required', 'too_long', 'outside_jeju', 'invalid'].map(fieldErrorKey).toList();
    expect(fields.toSet().length, 4);
    for (final lang in ['en', 'ko']) {
      final t = Translator(lang);
      for (final k in [...keys, ...ai, ...fields]) {
        expect(t.t(k), isNot(k), reason: '$lang $k');
      }
    }
    expect(Translator('ko').t('admin.users.cannotSelf'), contains('정지'));
  });

  group('커서 목록', () {
    // 부른 값(검색어 · 커서)을 적어 두고, 답은 테스트가 원하는 때에 줍니다.
    late List<(String, String?, Completer<CursorPage<String>>)> calls;
    CursorListController<String> make() {
      calls = [];
      return CursorListController<String>(
        getToken: () async => 't',
        idOf: (s) => s,
        fetch: (token, q, cursor) {
          final c = Completer<CursorPage<String>>();
          calls.add((q, cursor, c));
          return c.future;
        },
      );
    }

    test('검색 뒤 더 보기는 같은 검색어 + 받은 커서로, 새 검색은 커서 없이 처음부터', () async {
      final list = make();
      await pumpEventQueue();
      list.search('  beach ');
      await pumpEventQueue();
      calls.last.$3.complete(const CursorPage(['a', 'b'], 'c1'));
      await pumpEventQueue();
      list.loadMore();
      await pumpEventQueue();
      expect((calls.last.$1, calls.last.$2), ('beach', 'c1'));
      calls.last.$3.complete(const CursorPage(['c'], null));
      await pumpEventQueue();
      expect(list.items, ['a', 'b', 'c']);
      expect(list.hasMore, isFalse);
      list.search('falls');
      await pumpEventQueue();
      expect((calls.last.$1, calls.last.$2), ('falls', null));
    });

    test('늦게 온 옛 검색 답은 버림', () async {
      final list = make();
      await pumpEventQueue();
      list.search('old');
      await pumpEventQueue();
      list.search('new');
      await pumpEventQueue();
      final n = calls.length;
      calls[n - 1].$3.complete(const CursorPage(['new1'], null));
      await pumpEventQueue();
      calls[n - 2].$3.complete(const CursorPage(['old1'], 'x'));
      await pumpEventQueue();
      expect(list.items, ['new1']);
      expect(list.hasMore, isFalse);
    });
  });

  group('사용자 탭(web AdminUsers)', () {
    test('AdminUser: 로그인 안 한 사람은 lastSignInAt null, 날짜는 2026-12-07 꼴', () {
      final u = AdminUser.fromJson({'id': 'u', 'email': 'g@x.co', 'created_at': '2026-12-07T03:00:00Z', 'last_sign_in_at': null, 'suspended': true});
      expect(u.lastSignInAt, isNull);
      expect(u.suspended, isTrue);
      expect(adminDate(DateTime(2026, 1, 5)), '2026-01-05');
    });

    test('정지 · 해제는 그 줄만 바꿔 끼우고, 자기 계정 정지는 그 줄에 cannotSelf 오류', () async {
      final server = FakeServer()..admin = true;
      final ctl = AdminUsersController(server.client(), () async => 'saved-access');
      await pumpEventQueue();
      expect(ctl.list.items.map((u) => u.email), ['a@b.co', 'guest@x.co']);
      await ctl.toggleSuspended(ctl.list.items[1]);
      expect(ctl.list.items[1].suspended, isTrue);
      expect(ctl.rowError, isNull);
      await ctl.toggleSuspended(ctl.list.items[0]);
      expect(ctl.rowError, (id: 'u-me', key: 'admin.users.cannotSelf'));
      expect(ctl.list.items[0].suspended, isFalse);
      expect(ctl.busy, isNull);
      ctl.dispose();
    });
  });
}
