// 관리자 AI 제안의 계산(web lib/adminAi.ts 와 같은 규칙). 화면 없이 테스트하려고 순수 함수로 둡니다.
// AI 는 제안만 하고, 반영은 관리자가 고른 것만 기존 여행지 주소로 합니다(AI 가 좌표 · 설명을 틀리게 지어낼 수 있어서).
import 'admin.dart';
import 'models/place.dart';

const aiMaxLen = 1000;

/// 서버가 미리 검사해 오류가 없는 제안만 반영할 수 있습니다.
bool canApply(AiChange c) => c.errors.isEmpty;

/// 처음에는 반영할 수 있는 제안을 모두 골라 둡니다(관리자가 빼고 싶은 것만 끄게).
List<bool> initialPicks(List<AiChange> changes) => [for (final c in changes) canApply(c)];

/// 제안 하나를 어느 주소로 보낼지. 컨트롤러는 이것만 보고 api 를 부릅니다.
sealed class AiStep {
  const AiStep();
}

class AiCreate extends AiStep {
  const AiCreate(this.input);
  final Map<String, Object?> input;
}

class AiUpdate extends AiStep {
  const AiUpdate(this.id, this.input);
  final String id;
  final Map<String, Object?> input;
}

class AiHidden extends AiStep {
  const AiHidden(this.id, this.hidden);
  final String id;
  final bool hidden;
}

AiStep stepFor(AiChange c) => switch (c.action) {
      'add' => AiCreate({...c.fields, 'id': c.id}),
      'update' => AiUpdate(c.id, c.fields),
      'hide' => AiHidden(c.id, true),
      _ => AiHidden(c.id, false), // show
    };

/// 반영한 뒤 번역을 새로 만들지. 새 여행지와, 번역되는 글(이름 · 지역 · 소개)을 바꾼 수정만.
const _translated = ['name_en', 'name_ko', 'district', 'story'];
bool needsTranslate(AiChange c) =>
    c.action == 'add' || (c.action == 'update' && _translated.any(c.fields.containsKey));

/// 보여 줄 칸 순서.
const _order = ['name_en', 'name_ko', 'say', 'area', 'district', 'lat', 'lng', 'dramas', 'story'];

typedef FieldRow = ({String field, String? before, String after});

String _text(Object? v) => v is List ? v.join(', ') : v == null ? '' : '$v';

/// 수정은 이전 → 이후, 추가는 이후만(before null).
List<FieldRow> fieldRows(AiChange c) => [
      for (final k in _order)
        if (c.fields.containsKey(k)) (field: k, before: c.action == 'update' ? _text(c.before[k]) : null, after: _text(c.fields[k])),
    ];

/// 지도에서 확인할 좌표(추가, 또는 좌표를 바꾸는 수정).
({double lat, double lng})? coordsOf(AiChange c) {
  if (!c.fields.containsKey('lat') && !c.fields.containsKey('lng')) return null;
  final lat = c.fields['lat'] ?? c.before['lat'];
  final lng = c.fields['lng'] ?? c.before['lng'];
  return lat is num && lng is num ? (lat: lat.toDouble(), lng: lng.toDouble()) : null;
}

/// 제안 칸 오류 코드 → 문구 이름. id 오류는 AI 제안에서만 나옵니다.
String aiFieldErrorKey(String field, String code) {
  if (field == 'id' && code == 'id_taken') return 'admin.spots.idTaken';
  if (field == 'id' && code == 'not_found') return 'admin.error.notFound';
  return fieldErrorKey(code);
}
