// 관리자 화면의 상태 · 불러오기. web hooks/useAdmin.ts 와 같은 일을 합니다.
// 화면은 http 를 직접 부르지 않고 이 컨트롤러만 씁니다.
import 'package:flutter/foundation.dart';

import '../admin.dart';
import '../admin_ai.dart';
import '../api/api_client.dart';
import '../models/place.dart';
import 'auth_controller.dart';
import 'safe_notifier.dart';

enum AccessKind { signedOut, checking, admin, notAdmin, error }

/// 로그인한 사람이 관리자인지 서버에 묻습니다(/admin/me). 메뉴를 숨기는 것과 별개로 서버가 주소마다 다시 막습니다.
class AdminAccessController extends ChangeNotifier with SafeNotifier {
  AdminAccessController(this._api, this._auth) {
    _auth.addListener(_onAuth);
    _onAuth();
  }

  final ApiClient _api;
  final AuthController _auth;

  AccessKind kind = AccessKind.signedOut;
  String email = '';
  String? errorKey;
  bool get isAdmin => kind == AccessKind.admin;

  bool? _wasSignedIn;
  int _tick = 0;

  // 로그인 상태가 바뀔 때만 다시 묻습니다. 토큰 연장 때마다 알림이 오지만 그때는 묻지 않음(목록이 다시 그려지지 않게, web 과 같음).
  void _onAuth() {
    if (!_auth.loaded) return;
    final signedIn = _auth.signedIn;
    if (_wasSignedIn == signedIn) return;
    _wasSignedIn = signedIn;
    retry();
  }

  /// 처음부터 다시 물음. 앞 계정의 "관리자" 답이 잠깐이라도 보이지 않게, 묻는 동안은 checking.
  Future<void> retry() async {
    final tick = ++_tick;
    if (!_auth.signedIn) {
      _set(AccessKind.signedOut);
      return;
    }
    _set(AccessKind.checking);
    final token = await _auth.getToken();
    if (tick != _tick) return;
    if (token == null) {
      _set(AccessKind.signedOut);
      return;
    }
    try {
      final got = await _api.adminMe(token);
      if (tick != _tick) return;
      email = got;
      _set(AccessKind.admin);
    } catch (e) {
      if (tick != _tick) return;
      final status = e is ApiException ? e.status : 0;
      if (status == 403) {
        _set(AccessKind.notAdmin);
      } else if (status == 401) {
        _set(AccessKind.signedOut);
      } else {
        errorKey = adminErrorKey(e);
        _set(AccessKind.error);
      }
    }
  }

  void _set(AccessKind k) {
    kind = k;
    if (k != AccessKind.admin) email = '';
    if (k != AccessKind.error) errorKey = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuth);
    super.dispose();
  }
}

typedef PageFetch<T> = Future<CursorPage<T>> Function(String token, String q, String? cursor);

enum ListStatus { loading, ready, error }

enum MoreStatus { idle, loading, error }

/// 커서로 20개씩 받는 목록(web useCursorList). 검색어가 바뀌면 처음부터 다시, "더 보기"는 다음 커서부터.
/// 늦게 온 옛 답(검색어를 빨리 바꿈)은 버립니다.
class CursorListController<T> extends ChangeNotifier with SafeNotifier {
  CursorListController({required this.getToken, required PageFetch<T> fetch, required this.idOf}) : _fetch = fetch {
    reload();
  }

  final Future<String?> Function() getToken;
  final String Function(T) idOf;
  PageFetch<T> _fetch;

  List<T> items = [];
  String query = '';
  ListStatus status = ListStatus.loading;
  MoreStatus moreStatus = MoreStatus.idle;
  String? errorKey;
  String? _cursor;
  bool get hasMore => _cursor != null;
  int _latest = 0;

  /// 거르기가 바뀜 → 불러오는 함수를 바꾸고 처음부터(검색어는 유지).
  void setFetch(PageFetch<T> fetch) {
    _fetch = fetch;
    reload();
  }

  /// 같은 검색어로 다시 눌러도 다시 받습니다.
  void search(String q) {
    query = q.trim();
    reload();
  }

  void reload() {
    status = ListStatus.loading;
    moreStatus = MoreStatus.idle;
    notifyListeners();
    _load(null);
  }

  void loadMore() {
    if (_cursor == null || moreStatus == MoreStatus.loading) return;
    moreStatus = MoreStatus.loading;
    notifyListeners();
    _load(_cursor);
  }

  Future<void> _load(String? after) async {
    final id = ++_latest;
    try {
      final token = await getToken();
      if (token == null) throw const ApiException('login required', statusCode: 401, detail: 'login_required');
      final page = await _fetch(token, query, after);
      if (id != _latest) return;
      items = after == null ? page.items : appendPage(items, page.items, idOf);
      _cursor = page.nextCursor;
      status = ListStatus.ready;
      moreStatus = MoreStatus.idle;
    } catch (e) {
      if (id != _latest) return;
      errorKey = adminErrorKey(e);
      if (after != null) {
        moreStatus = MoreStatus.error;
      } else {
        status = ListStatus.error;
      }
    }
    notifyListeners();
  }

  /// 고친 것 하나를 목록에서 바꿔 끼움(다시 받지 않음).
  void replace(T item) {
    items = replaceItem(items, item, idOf);
    notifyListeners();
  }

  /// 새로 추가한 것을 맨 앞에.
  void prepend(T item) {
    items = [item, ...items.where((i) => idOf(i) != idOf(item))];
    notifyListeners();
  }
}

/// 여행지 탭(web AdminSpots): 거르기 · 숨김/다시 보이기 · 번역. 지우지 않습니다(찜 · 일정이 id 로 가리키고, 숨김은 되돌릴 수 있음).
class AdminSpotsController extends ChangeNotifier with SafeNotifier {
  AdminSpotsController(this._api, this._getToken) {
    list = CursorListController<AdminSpot>(getToken: _getToken, fetch: _fetchFor(), idOf: (s) => s.id);
    list.addListener(notifyListeners);
  }

  final ApiClient _api;
  final Future<String?> Function() _getToken;
  late final CursorListController<AdminSpot> list;

  HiddenChoice shown = HiddenChoice.all;
  String area = 'all'; // all · jeju · seogwipo

  /// 지금 숨김/보이기 중인 여행지 · 번역 중인 여행지(번역은 한 번에 하나).
  String? busy;
  String? translating;
  /// 줄 아래 오류(그 여행지 id, 문구 이름).
  ({String id, String key})? rowError;
  /// 영어를 고쳐도 번역은 그대로라(사용자 결정) 관리자가 다시 번역합니다. 여행지별 번역한 언어 수.
  final translated = <String, int>{};

  PageFetch<AdminSpot> _fetchFor() {
    final hidden = hiddenFrom(shown);
    final a = area == 'all' ? null : area;
    return (token, q, cursor) => _api.adminSpots(token, q, cursor, hidden: hidden, area: a);
  }

  void setShown(HiddenChoice v) {
    shown = v;
    list.setFetch(_fetchFor());
  }

  void setArea(String v) {
    area = v;
    list.setFetch(_fetchFor());
  }

  Future<void> toggleHidden(AdminSpot s) async {
    busy = s.id;
    rowError = null;
    notifyListeners();
    try {
      list.replace(await _api.setSpotHidden(await _getToken() ?? '', s.id, !s.hidden));
    } catch (e) {
      rowError = (id: s.id, key: adminErrorKey(e));
    }
    busy = null;
    notifyListeners();
  }

  Future<void> translate(AdminSpot s) async {
    if (translating != null) return;
    translating = s.id;
    rowError = null;
    notifyListeners();
    try {
      translated[s.id] = (await _api.aiTranslate(await _getToken() ?? '', s.id)).length;
    } catch (e) {
      rowError = (id: s.id, key: aiErrorKey(e));
    }
    translating = null;
    notifyListeners();
  }

  @override
  void dispose() {
    list.removeListener(notifyListeners);
    list.dispose();
    super.dispose();
  }
}

enum DramasStatus { loading, ready, error }

/// 여행지 추가 · 수정 폼(web AdminSpotForm). 화면에서 먼저 검사하고(admin.dart checkSpot), 서버가 돌려준 칸 오류(422)도 같은 자리에.
/// 수정은 바뀐 칸만 보냅니다. 정류장은 서버가 좌표로 채웁니다.
class SpotFormController extends ChangeNotifier with SafeNotifier {
  SpotFormController(this._api, this._getToken, {this.spot}) : form = spot == null ? SpotForm.empty : SpotForm.fromSpot(spot) {
    _loadDramas();
  }

  final ApiClient _api;
  final Future<String?> Function() _getToken;
  final AdminSpot? spot; // null 이면 추가

  SpotForm form;
  Map<String, String> errors = {};
  String? formErrorKey;
  bool saving = false;
  DramasStatus dramasStatus = DramasStatus.loading;
  List<AdminDrama> dramas = [];

  /// 글자 칸은 화면의 TextEditingController 가 들고 있어 다시 그리지 않음(입력 중 커서가 튀지 않게).
  void setText(String k, String v) => form = form.withText(k, v);

  void setArea(String v) {
    form = form.withText('area', v);
    notifyListeners();
  }

  void toggleDrama(String id) {
    form = form.withDramas(toggleId(form.dramas, id));
    notifyListeners();
  }

  /// 숨긴 것까지 모든 드라마(web useAllDramas 와 같이 20개씩 10번까지).
  Future<void> _loadDramas() async {
    try {
      final token = await _getToken() ?? '';
      final all = <AdminDrama>[];
      String? cursor;
      for (var i = 0; i < 10; i++) {
        final page = await _api.adminDramas(token, '', cursor);
        all.addAll(page.items);
        cursor = page.nextCursor;
        if (cursor == null) break;
      }
      dramas = all;
      dramasStatus = DramasStatus.ready;
    } catch (_) {
      dramasStatus = DramasStatus.error;
    }
    notifyListeners();
  }

  /// 저장한 여행지를 돌려줌. 수정인데 바뀐 것이 없으면 원래 여행지(닫기만), 실패하면 null(오류는 화면에).
  Future<AdminSpot?> save() async {
    if (saving) return null;
    final found = checkSpot(form);
    errors = found;
    if (found.isNotEmpty) {
      formErrorKey = 'admin.form.fixErrors';
      notifyListeners();
      return null;
    }
    final s = spot;
    final changed = s == null ? null : changedFields(s, form);
    if (s != null && changed!.isEmpty) return s;
    saving = true;
    formErrorKey = null;
    notifyListeners();
    AdminSpot? saved;
    try {
      final token = await _getToken() ?? '';
      saved = s == null ? await _api.createSpot(token, toInput(form)) : await _api.updateSpot(token, s.id, changed!);
    } catch (e) {
      if (e is ApiException && e.errors != null) {
        errors = e.errors!;
        formErrorKey = 'admin.form.fixErrors';
      } else if (e is ApiException && e.detail == 'id_taken') {
        errors = {'id': 'invalid'};
        formErrorKey = 'admin.spots.idTaken';
      } else {
        formErrorKey = adminErrorKey(e);
      }
    }
    saving = false;
    notifyListeners();
    return saved;
  }
}

/// 드라마 탭(web AdminDramas): 상태 거르기 · 숨김/다시 보이기. 지우지 않습니다(숨기면 손님 화면에서만 빠지고 여행지 연결은 남음).
class AdminDramasController extends ChangeNotifier with SafeNotifier {
  AdminDramasController(this._api, this._getToken) {
    list = CursorListController<AdminDrama>(getToken: _getToken, fetch: _fetchFor(), idOf: (d) => d.id);
    list.addListener(notifyListeners);
  }

  final ApiClient _api;
  final Future<String?> Function() _getToken;
  late final CursorListController<AdminDrama> list;

  HiddenChoice shown = HiddenChoice.all;
  String? busy;
  ({String id, String key})? rowError;

  PageFetch<AdminDrama> _fetchFor() {
    final hidden = hiddenFrom(shown);
    return (token, q, cursor) => _api.adminDramas(token, q, cursor, hidden: hidden);
  }

  void setShown(HiddenChoice v) {
    shown = v;
    list.setFetch(_fetchFor());
  }

  Future<void> toggleHidden(AdminDrama d) async {
    busy = d.id;
    rowError = null;
    notifyListeners();
    try {
      list.replace(await _api.setDramaHidden(await _getToken() ?? '', d.id, !d.hidden));
    } catch (e) {
      rowError = (id: d.id, key: adminErrorKey(e));
    }
    busy = null;
    notifyListeners();
  }

  @override
  void dispose() {
    list.removeListener(notifyListeners);
    list.dispose();
    super.dispose();
  }
}

/// 사용자 탭(web AdminUsers): 이메일 검색 · 이용 정지/해제. 지우지 않습니다(되돌릴 수 있게).
/// 자기 계정은 화면에 단추가 없고, 서버도 cannot_suspend_self 로 막습니다.
class AdminUsersController extends ChangeNotifier with SafeNotifier {
  AdminUsersController(this._api, this._getToken) {
    list = CursorListController<AdminUser>(getToken: _getToken, fetch: _api.adminUsers, idOf: (u) => u.id);
    list.addListener(notifyListeners);
  }

  final ApiClient _api;
  final Future<String?> Function() _getToken;
  late final CursorListController<AdminUser> list;

  String? busy;
  ({String id, String key})? rowError;

  /// 정지 확인은 화면이 먼저 받습니다(여기는 서버에 보내기만).
  Future<void> toggleSuspended(AdminUser u) async {
    busy = u.id;
    rowError = null;
    notifyListeners();
    try {
      list.replace(await _api.setUserSuspended(await _getToken() ?? '', u.id, !u.suspended));
    } catch (e) {
      rowError = (id: u.id, key: adminErrorKey(e));
    }
    busy = null;
    notifyListeners();
  }

  @override
  void dispose() {
    list.removeListener(notifyListeners);
    list.dispose();
    super.dispose();
  }
}

/// 드라마 추가 · 수정 폼(web DramaEditor). 규칙은 SpotFormController 와 같음.
class DramaFormController extends ChangeNotifier with SafeNotifier {
  DramaFormController(this._api, this._getToken, {this.drama}) : form = drama == null ? {} : dramaFormFrom(drama);

  final ApiClient _api;
  final Future<String?> Function() _getToken;
  final AdminDrama? drama; // null 이면 추가

  final Map<String, String> form;
  Map<String, String> errors = {};
  String? formErrorKey;
  bool saving = false;

  void setText(String k, String v) => form[k] = v;

  /// 저장한 드라마. 수정인데 바뀐 것이 없으면 원래 드라마(닫기만), 실패하면 null.
  Future<AdminDrama?> save() async {
    if (saving) return null;
    errors = checkDrama(form);
    if (errors.isNotEmpty) {
      formErrorKey = 'admin.form.fixErrors';
      notifyListeners();
      return null;
    }
    final d = drama;
    final input = dramaInput(form, d);
    if (d != null && input.isEmpty) return d;
    saving = true;
    formErrorKey = null;
    notifyListeners();
    AdminDrama? saved;
    try {
      final token = await _getToken() ?? '';
      saved = d == null ? await _api.createDrama(token, input) : await _api.updateDrama(token, d.id, input);
    } catch (e) {
      if (e is ApiException && e.errors != null) {
        errors = e.errors!;
        formErrorKey = 'admin.form.fixErrors';
      } else if (e is ApiException && e.detail == 'id_taken') {
        errors = {'id': 'invalid'};
        formErrorKey = 'admin.spots.idTaken';
      } else {
        formErrorKey = adminErrorKey(e);
      }
    }
    saving = false;
    notifyListeners();
    return saved;
  }
}

/// AI 제안 한 줄의 반영 상태(web ApplyState). translated: 번역 결과(null = 번역이 필요 없는 제안).
/// 번역이 실패해도 반영은 된 것입니다.
enum ApplyKind { idle, saving, translating, done, error }

class ApplyState {
  const ApplyState(this.kind, {this.translated, this.errorKey});
  final ApplyKind kind;
  final bool? translated;
  final String? errorKey;
  static const idle = ApplyState(ApplyKind.idle);
}

enum AiStatus { idle, loading, ready, error }

/// AI 탭(web useAdminAi): 묻기 → 제안 → 고른 것만 차례로 반영(하나가 실패해도 나머지는 계속) → 필요한 것만 번역.
class AdminAiController extends ChangeNotifier with SafeNotifier {
  AdminAiController(this._api, this._getToken, {required this.lang, required this.onApplied});

  final ApiClient _api;
  final Future<String?> Function() _getToken;
  final String Function() lang;
  final VoidCallback onApplied; // 하나라도 반영되면 여행지 목록을 다시 받게

  AiStatus status = AiStatus.idle;
  String? errorKey;
  AiPlan? plan;
  List<bool> picks = [];
  List<ApplyState> applied = [];
  bool applying = false;
  int _latest = 0;

  /// 아직 반영 안 한 고른 제안 수.
  int get picked => [for (final (i, p) in picks.indexed) if (p && applied[i].kind != ApplyKind.done) i].length;
  bool get allDone => plan != null && applied.any((a) => a.kind == ApplyKind.done) && picked == 0;

  Future<void> ask(String message) async {
    final id = ++_latest;
    status = AiStatus.loading;
    errorKey = null;
    notifyListeners();
    try {
      final p = await _api.aiPlan(await _getToken() ?? '', message, lang());
      if (id != _latest) return;
      plan = p;
      picks = initialPicks(p.changes);
      applied = [for (final _ in p.changes) ApplyState.idle];
      status = AiStatus.ready;
    } catch (e) {
      if (id != _latest) return;
      errorKey = aiErrorKey(e);
      status = AiStatus.error;
    }
    notifyListeners();
  }

  void toggle(int i) {
    picks = [for (final (j, p) in picks.indexed) j == i ? !p : p];
    notifyListeners();
  }

  void _set(int i, ApplyState s) {
    applied = [for (final (j, a) in applied.indexed) j == i ? s : a];
    notifyListeners();
  }

  Future<void> apply() async {
    final p = plan;
    if (p == null || applying) return;
    applying = true;
    notifyListeners();
    final token = await _getToken() ?? '';
    var changed = false;
    for (final (i, c) in p.changes.indexed) {
      if (!picks[i] || applied[i].kind == ApplyKind.done) continue;
      _set(i, const ApplyState(ApplyKind.saving));
      try {
        switch (stepFor(c)) {
          case AiCreate(:final input):
            await _api.createSpot(token, input);
          case AiUpdate(:final id, :final input):
            await _api.updateSpot(token, id, input);
          case AiHidden(:final id, :final hidden):
            await _api.setSpotHidden(token, id, hidden);
        }
        changed = true;
        if (needsTranslate(c)) {
          _set(i, const ApplyState(ApplyKind.translating));
          final ok = await _api.aiTranslate(token, c.id).then((_) => true, onError: (_) => false);
          _set(i, ApplyState(ApplyKind.done, translated: ok));
        } else {
          _set(i, const ApplyState(ApplyKind.done));
        }
      } catch (e) {
        _set(i, ApplyState(ApplyKind.error, errorKey: adminErrorKey(e)));
      }
    }
    applying = false;
    notifyListeners();
    if (changed) onApplied();
  }

  void reset() {
    _latest++;
    status = AiStatus.idle;
    plan = null;
    errorKey = null;
    notifyListeners();
  }
}
