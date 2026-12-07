// 관리자 화면의 계산(docs/api.md "관리자 주소"). web lib/admin.ts · adminAi.ts 와 같은 규칙입니다.
// 화면 없이 테스트하려고 순수 함수로 둡니다.
import 'api/api_client.dart';
import 'models/place.dart';

/// 목록 거르기 고르기 칸(전체 · 보이는 것 · 숨긴 것).
enum HiddenChoice { all, visible, hidden }

/// 서버에 보낼 hidden 값. 전체는 보내지 않음(null).
bool? hiddenFrom(HiddenChoice c) => c == HiddenChoice.all ? null : c == HiddenChoice.hidden;

/// 목록 거르기 → 주소 값. 서버는 "true" · "false" 와 지역 이름만 받습니다.
Map<String, String> filterParams({bool? hidden, String? area}) => {
      if (hidden != null) 'hidden': '$hidden',
      if (area != null && area.isNotEmpty) 'area': area,
    };

/// 커서 목록 주소 값(web listQuery 와 같음): 한 번에 20개, 빈 검색어 · 커서는 빼기.
Map<String, String> listQuery(String q, String? cursor, {bool? hidden, String? area}) => {
      'limit': '20',
      ...filterParams(hidden: hidden, area: area),
      if (q.trim().isNotEmpty) 'q': q.trim(),
      if (cursor != null) 'cursor': cursor,
    };

/// "더 보기"로 받은 것을 뒤에 붙입니다. 이미 있는 id 는 새 값으로 바꾸고 다시 붙이지 않습니다.
List<T> appendPage<T>(List<T> items, List<T> more, String Function(T) idOf) {
  final fresh = {for (final m in more) idOf(m): m};
  final seen = {for (final i in items) idOf(i)};
  return [
    for (final i in items) fresh[idOf(i)] ?? i,
    for (final m in more)
      if (!seen.contains(idOf(m))) m,
  ];
}

List<T> replaceItem<T>(List<T> items, T item, String Function(T) idOf) =>
    [for (final i in items) idOf(i) == idOf(item) ? item : i];

/// 서버 오류 → 화면 문구 이름.
String adminErrorKey(Object e) {
  if (e is! ApiException || e.status == 0) return 'admin.error.offline';
  return switch (e.detail) {
    'login_required' => 'admin.error.login',
    'admin_only' => 'admin.notAdmin',
    'admin_unavailable' => 'admin.error.unavailable',
    'cannot_suspend_self' => 'admin.users.cannotSelf',
    'id_taken' => 'admin.spots.idTaken',
    'not_found' => 'admin.error.notFound',
    _ => 'admin.error.failed',
  };
}

/// AI(제안 · 번역) 오류 → 화면 문구 이름(web aiErrorKey).
String aiErrorKey(Object e) {
  if (e is! ApiException || e.status == 0) return 'admin.error.offline';
  return switch (e.detail) {
    'ai_unavailable' => 'admin.ai.error.unavailable',
    'ai_busy' => 'admin.ai.error.busy',
    'login_required' => 'admin.error.login',
    'admin_only' => 'admin.notAdmin',
    _ => 'admin.ai.error.failed',
  };
}

// ── 여행지 폼(web lib/admin.ts SpotForm · checkSpot, 서버 api/services/admin.py check_spot 과 같은 규칙) ──
// 화면에서 먼저 알려 주고, 서버가 다시 막습니다. 칸 이름은 서버 칸 이름 그대로(서버 422 오류를 같은 자리에 보여 주려고).

/// 칸 이름 → 최대 글자 수.
const spotMaxLen = {'name_en': 80, 'name_ko': 40, 'say': 80, 'district': 40, 'story': 600};
const _required = ['name_en', 'name_ko', 'area', 'district', 'lat', 'lng', 'story'];
const _range = {'lat': (33.1, 33.6), 'lng': (126.1, 127.0)};
final _idRe = RegExp(r'^[a-z0-9-]{2,60}$');

/// 폼 칸은 글자로 둡니다(좌표를 고치는 중에 "33." 처럼 숫자가 아닌 순간이 있어서).
/// [text] 의 열쇠는 서버 칸 이름(id · name_en · name_ko · say · area · district · lat · lng · story).
class SpotForm {
  const SpotForm(this.text, this.dramas);
  final Map<String, String> text;
  final List<String> dramas; // 촬영지인 드라마 id 들(여러 개)

  static const empty = SpotForm({}, []);

  factory SpotForm.fromSpot(AdminSpot s) {
    final p = s.place;
    return SpotForm({
      'id': p.id, 'name_en': p.nameEn, 'name_ko': p.nameKo, 'say': p.say, 'area': p.area,
      'district': p.district, 'lat': '${p.lat}', 'lng': '${p.lng}', 'story': p.story,
    }, p.dramas);
  }

  String operator [](String k) => text[k] ?? '';
  SpotForm withText(String k, String v) => SpotForm({...text, k: v}, dramas);
  SpotForm withDramas(List<String> ids) => SpotForm(text, ids);
}

/// 숫자 칸: 비었으면 null, 숫자가 아니면 NaN(web num 과 같음).
double? _num(String v) {
  final t = v.trim();
  if (t.isEmpty) return null;
  final n = double.tryParse(t);
  return (n != null && n.isFinite) ? n : double.nan;
}

/// 잘못된 칸 → 코드(required · too_long · outside_jeju · invalid). 비었으면 통과.
Map<String, String> checkSpot(SpotForm f) {
  final errors = <String, String>{};
  for (final k in _required) {
    if (f[k].trim().isEmpty) errors[k] = 'required';
  }
  spotMaxLen.forEach((k, n) {
    if (!errors.containsKey(k) && f[k].trim().length > n) errors[k] = 'too_long';
  });
  _range.forEach((k, r) {
    if (errors.containsKey(k)) return;
    final n = _num(f[k]);
    if (n == null || n.isNaN) {
      errors[k] = 'invalid';
    } else if (!(n > r.$1 && n < r.$2)) {
      errors[k] = 'outside_jeju';
    }
  });
  final id = f['id'].trim();
  if (id.isNotEmpty && !_idRe.hasMatch(id)) errors['id'] = 'invalid';
  return errors;
}

/// 추가용: 모든 칸. id 를 비워 두면 서버가 영어 이름으로 만듭니다.
Map<String, Object?> toInput(SpotForm f) => {
      'name_en': f['name_en'].trim(),
      'name_ko': f['name_ko'].trim(),
      'say': f['say'].trim(),
      'district': f['district'].trim(),
      'story': f['story'].trim(),
      'dramas': f.dramas,
      'lat': double.tryParse(f['lat'].trim()),
      'lng': double.tryParse(f['lng'].trim()),
      if (f['area'].isNotEmpty) 'area': f['area'],
      if (f['id'].trim().isNotEmpty) 'id': f['id'].trim(),
    };

/// 수정용: 원래 값과 다른 칸만(서버도 보낸 칸만 고침). id 는 바꾸지 않습니다.
Map<String, Object?> changedFields(AdminSpot original, SpotForm f) {
  final p = original.place;
  final before = <String, Object?>{
    'name_en': p.nameEn, 'name_ko': p.nameKo, 'say': p.say, 'district': p.district, 'story': p.story,
    'dramas': p.dramas, 'lat': p.lat, 'lng': p.lng, 'area': p.area,
  };
  final all = toInput(f)..remove('id');
  return {
    for (final e in all.entries)
      // 드라마 목록은 고른 순서와 상관없이 같은 것들이면 바뀌지 않은 것
      if (e.value is List ? !_sameSet(before[e.key] as List<String>, e.value as List<String>) : before[e.key] != e.value)
        e.key: e.value,
  };
}

bool _sameSet(List<String> a, List<String> b) => a.length == b.length && a.every(b.contains);

/// 드라마 하나를 넣거나 뺀 새 목록.
List<String> toggleId(List<String> ids, String id) => ids.contains(id) ? [for (final x in ids) if (x != id) x] : [...ids, id];

/// 칸 오류 코드 → 화면 문구 이름.
String fieldErrorKey(String code) => switch (code) {
      'required' => 'admin.field.required',
      'too_long' => 'admin.field.tooLong',
      'outside_jeju' => 'admin.field.outsideJeju',
      _ => 'admin.field.invalid',
    };

// ── 드라마 폼(web lib/admin.ts DramaForm, 서버 check_drama 와 같은 규칙) ──
const _dramaMax = {'title_en': 80, 'title_ko': 40};

/// 열쇠: id · title_en · title_ko.
Map<String, String> dramaFormFrom(AdminDrama d) => {'id': d.id, 'title_en': d.titleEn, 'title_ko': d.titleKo};

Map<String, String> checkDrama(Map<String, String> f) {
  final errors = <String, String>{};
  _dramaMax.forEach((k, n) {
    final v = (f[k] ?? '').trim();
    if (v.isEmpty) {
      errors[k] = 'required';
    } else if (v.length > n) {
      errors[k] = 'too_long';
    }
  });
  final id = (f['id'] ?? '').trim();
  if (id.isNotEmpty && !_idRe.hasMatch(id)) errors['id'] = 'invalid';
  return errors;
}

/// 추가는 모든 칸(빈 id 는 빼서 서버가 영어 제목으로 만듦), 수정([original] 있음)은 바뀐 제목만.
Map<String, Object?> dramaInput(Map<String, String> f, [AdminDrama? original]) {
  final en = (f['title_en'] ?? '').trim(), ko = (f['title_ko'] ?? '').trim(), id = (f['id'] ?? '').trim();
  if (original == null) return {'title_en': en, 'title_ko': ko, if (id.isNotEmpty) 'id': id};
  return {if (en != original.titleEn) 'title_en': en, if (ko != original.titleKo) 'title_ko': ko};
}
