// web lib/adminAi.test.ts 와 같은 경우 + AI 탭 컨트롤러(반영 순서 · 실패한 것만 남기 · 번역 실패).
import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_without_a_car/admin.dart';
import 'package:jeju_without_a_car/admin_ai.dart';
import 'package:jeju_without_a_car/api/api_client.dart';
import 'package:jeju_without_a_car/controllers/admin_controller.dart';
import 'package:jeju_without_a_car/i18n.dart';
import 'package:jeju_without_a_car/models/place.dart';

import 'support.dart';

const add = AiChange(
  action: 'add', id: 'test-beach', reason: '새 해변', errors: {}, before: {},
  fields: {'name_en': 'Test Beach', 'name_ko': '시험 해변', 'say': '', 'area': 'jeju', 'district': 'Hallim', 'lat': 33.39, 'lng': 126.23, 'dramas': <String>[], 'story': 'Quiet.'},
);
const update = AiChange(action: 'update', id: 'jeongbang-falls', reason: '', errors: {}, fields: {'story': 'Short.'}, before: {'story': 'Long.'});
AiChange copy(AiChange c, {String? action, String? id, Map<String, Object?>? fields, Map<String, Object?>? before, Map<String, String>? errors}) =>
    AiChange(action: action ?? c.action, id: id ?? c.id, fields: fields ?? c.fields, before: before ?? c.before, reason: c.reason, errors: errors ?? c.errors);
final bad = copy(add, id: 'far', errors: {'lat': 'outside_jeju'});

void main() {
  group('관리자 AI 제안', () {
    test('새 여행지와 번역되는 글을 바꾼 수정만 반영 뒤 번역', () {
      expect(needsTranslate(add), isTrue);
      expect(needsTranslate(update), isTrue);
      expect(needsTranslate(copy(update, fields: {'lat': 33.3})), isFalse);
      expect(needsTranslate(copy(update, action: 'hide', fields: {})), isFalse);
    });

    test('오류 없는 제안만 반영 가능, 처음에는 그것만 골라 둠', () {
      expect(canApply(add), isTrue);
      expect(canApply(bad), isFalse);
      expect(initialPicks([add, bad, update]), [true, false, true]);
    });

    test('제안 → 부를 주소', () {
      final c = stepFor(add) as AiCreate;
      expect(c.input, {...add.fields, 'id': 'test-beach'});
      final u = stepFor(update) as AiUpdate;
      expect(u.id, 'jeongbang-falls');
      expect(u.input, {'story': 'Short.'});
      final h = stepFor(copy(update, action: 'hide', fields: {})) as AiHidden;
      expect((h.id, h.hidden), ('jeongbang-falls', true));
      expect((stepFor(copy(update, action: 'show', fields: {})) as AiHidden).hidden, isFalse);
    });

    test('보여 줄 칸: 수정은 이전 → 이후, 추가는 이후만', () {
      expect(fieldRows(update), [(field: 'story', before: 'Long.', after: 'Short.')]);
      final rows = fieldRows(add);
      expect(rows.first, (field: 'name_en', before: null, after: 'Test Beach'));
      expect(rows.firstWhere((r) => r.field == 'dramas').after, '');
    });

    test('지도로 확인할 좌표: 추가 · 좌표 수정만', () {
      expect(coordsOf(add), (lat: 33.39, lng: 126.23));
      expect(coordsOf(update), isNull);
      expect(coordsOf(copy(update, fields: {'lat': 33.25}, before: {'lat': 33.24, 'lng': 126.57})), (lat: 33.25, lng: 126.57));
    });

    test('오류 문구(영어 · 한국어에 모두 있음)', () {
      final keys = [
        aiErrorKey(const ApiException('', statusCode: 503, detail: 'ai_unavailable')),
        aiErrorKey(const ApiException('', statusCode: 429, detail: 'ai_busy')),
        aiErrorKey(const ApiException('', statusCode: 502, detail: 'ai_failed')),
        aiErrorKey(const ApiException('')),
        aiFieldErrorKey('id', 'id_taken'),
        aiFieldErrorKey('id', 'not_found'),
        aiFieldErrorKey('lat', 'outside_jeju'),
      ];
      expect(keys, [
        'admin.ai.error.unavailable', 'admin.ai.error.busy', 'admin.ai.error.failed', 'admin.error.offline',
        'admin.spots.idTaken', 'admin.error.notFound', 'admin.field.outsideJeju',
      ]);
      for (final lang in ['en', 'ko']) {
        final t = Translator(lang, appMessages);
        for (final k in keys) {
          expect(t.t(k), isNot(k));
        }
      }
    });

    test('AiPlan.fromJson: 서버 모양 그대로', () {
      final p = AiPlan.fromJson(FakeServer().aiPlan);
      expect(p.summary, '4 changes suggested.');
      expect(p.changes.map((c) => c.action), ['add', 'update', 'add', 'hide']);
      expect(p.changes[2].errors, {'lat': 'outside_jeju'});
    });
  });

  group('AI 탭 컨트롤러', () {
    test('고른 것만 차례로 반영, 실패한 것은 그 줄에 남고 나머지는 계속, 번역 실패는 반영됨 + 안내', () async {
      final server = FakeServer()..admin = true;
      server.translateFails.add('jeongbang-falls');
      var applied = 0;
      final ai = AdminAiController(server.client(), () async => 'saved-access', lang: () => 'ko', onApplied: () => applied++);
      await ai.ask('  해변 하나 더해 줘  ');
      final sent = server.requests.lastWhere((r) => r.url.path == '/admin/ai/plan');
      expect(sent.body, '{"message":"해변 하나 더해 줘","lang":"ko"}');
      expect(ai.status, AiStatus.ready);
      expect(ai.picks, [true, true, false, true]);
      expect(ai.picked, 3);

      await ai.apply();
      expect([for (final a in ai.applied) a.kind], [ApplyKind.done, ApplyKind.done, ApplyKind.idle, ApplyKind.error]);
      expect(ai.applied[0].translated, isTrue);
      expect(ai.applied[1].translated, isFalse); // 번역 실패해도 반영은 됨
      expect(ai.applied[3].errorKey, 'admin.error.notFound');
      expect(applied, 1);
      expect(ai.picked, 1); // 실패한 숨기기만 남음
      expect(ai.allDone, isFalse);
      expect(server.adminSpots.first['id'], 'test-beach');
      expect([for (final r in server.requests) if (r.url.path.startsWith('/admin/ai/translate/')) r.url.pathSegments.last],
          ['test-beach', 'jeongbang-falls']);

      // 실패한 것을 빼면 다 끝남
      ai.toggle(3);
      expect(ai.allDone, isTrue);
      ai.dispose();
    });

    test('늦게 온 옛 답은 버리고, 오류는 문구로', () async {
      final server = FakeServer()..admin = true;
      final ai = AdminAiController(server.client(), () async => 'saved-access', lang: () => 'en', onApplied: () {});
      final first = ai.ask('a');
      ai.reset();
      await first;
      expect(ai.status, AiStatus.idle);
      expect(ai.plan, isNull);

      server.status = {'/admin/ai/plan': 429};
      server.detail = {'/admin/ai/plan': 'ai_busy'};
      await ai.ask('b');
      expect(ai.status, AiStatus.error);
      expect(ai.errorKey, 'admin.ai.error.busy');
      ai.dispose();
    });
  });
}
