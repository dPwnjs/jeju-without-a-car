// 관리자 화면의 계산(docs/api.md "관리자 주소"). web lib/admin.ts · adminAi.ts 와 같은 규칙입니다.
// 화면 없이 테스트하려고 순수 함수로 둡니다.
import 'api/api_client.dart';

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
