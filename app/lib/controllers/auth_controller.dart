// 챗봇 로그인 · 본인 Gemini 키 상태. web hooks/useAuth.ts · useOwnKey.ts 와 같은 일을 합니다.
// 다른 점: 앱은 메일 링크로 돌아올 수 없어서, 메일 속 6자리 코드를 넣어 로그인합니다(POST /auth/verify).
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../auth.dart';
import 'safe_notifier.dart';

/// 로그인 토큰 · 본인 키를 읽고 쓰는 곳. 실제 폰은 secret_store.dart(보안 저장소),
/// 테스트는 가짜를 넣습니다(언어의 LanguageStore 와 같은 방식). value 가 null 이면 지움.
class SecretStore {
  const SecretStore({required this.read, required this.write});
  final Future<String?> Function(String key) read;
  final Future<void> Function(String key, String? value) write;

  /// 앱을 끄면 잊는 저장소. 테스트와, 폰 저장소를 넘기지 않았을 때 씁니다.
  factory SecretStore.memory([Map<String, String>? initial]) {
    final m = {...?initial};
    return SecretStore(
      read: (k) async => m[k],
      write: (k, v) async => v == null ? m.remove(k) : m[k] = v,
    );
  }
}

/// 보안 저장소의 저장 이름. 점(.)을 넣지 않음: 점이 든 글자는 화면 문구 이름으로 검사됨(messages_sync_test).
const sessionStoreKey = 'chat_session';
const ownKeyStoreKey = 'chat_own_key';

class AuthController extends ChangeNotifier with SafeNotifier {
  AuthController(this._api, this._store, {int Function()? now}) : _now = now ?? _clock;

  final ApiClient _api;
  final SecretStore _store;
  final int Function() _now;
  static int _clock() => DateTime.now().millisecondsSinceEpoch;

  AuthSession? _session;
  AuthSession? get session => _session;
  bool get signedIn => _session != null;

  String? _ownKey;
  String? get ownKey => _ownKey;

  /// 저장소를 다 읽었는지. 읽기 전에는 로그인 칸을 잠깐 보여 주지 않으려고 씁니다.
  bool loaded = false;

  // 갱신 토큰은 한 번 쓰면 바뀌므로, 동시에 여러 번 갱신하지 않게 하나로 묶습니다.
  Future<String?>? _refreshing;

  Future<void> load() async {
    try {
      final raw = await _store.read(sessionStoreKey);
      // 읽는 사이 이미 로그인했으면(코드를 아주 빨리 넣음) 그것을 지킵니다.
      _session ??= raw == null ? null : AuthSession.tryParse(jsonDecode(raw));
      _ownKey ??= await _store.read(ownKeyStoreKey);
    } catch (_) {
      // 보안 저장소를 못 읽어도(손상 · 기기 문제) 앱은 로그인 안 된 상태로 계속 씁니다.
    }
    loaded = true;
    notifyListeners();
  }

  /// 로그인 메일(6자리 코드) 보내기. 실패는 ApiException 으로 그대로 던집니다(화면이 문구를 고름).
  /// 처음 로그인이 곧 가입이라, 화면에서 동의 칸을 체크한 경우에만 부릅니다([consent] = 처리방침 버전).
  Future<void> sendCode(String email, String consent) => _api.loginEmail(email.trim(), consent);

  /// 메일 속 코드로 로그인. 실패는 ApiException(400 code_invalid · 429 too_many_tries).
  Future<void> verifyCode(String email, String code) async {
    final j = await _api.verifyCode(email.trim(), normalizeCode(code));
    await _setSession(AuthSession.fromServer(j, _now()));
  }

  Future<void> signOut() async {
    await _setSession(null);
  }

  /// 계정 삭제 → 성공하면 이 폰의 로그인과 본인 키도 지웁니다(서버 계정이 없어졌으니).
  /// 실패는 ApiException 그대로 던집니다(화면이 [deleteErrorKey] 로 문구를 고름). 로그인이 없으면 401 과 같게.
  Future<void> deleteAccount() async {
    final token = await getToken();
    if (token == null) throw const ApiException('login required', statusCode: 401, detail: 'login_required');
    await _api.deleteAccount(token);
    await _setSession(null);
    await clearKey();
  }

  /// 질문 직전에 부름: 곧 만료면 먼저 연장합니다. 로그인이 없거나 연장이 거절되면 null(다시 로그인).
  Future<String?> getToken() {
    final s = _session;
    if (s == null) return Future.value(null);
    if (!needsRefresh(s, _now())) return Future.value(s.accessToken);
    return _refreshing ??= _refresh(s).whenComplete(() => _refreshing = null);
  }

  Future<String?> _refresh(AuthSession s) async {
    try {
      final j = await _api.refresh(s.refreshToken);
      // 기다리는 사이 로그아웃(또는 다른 계정으로 로그인)했으면 옛 로그인을 되살리지 않음
      if (!identical(_session, s)) return _session?.accessToken;
      final next = AuthSession.fromServer(j, _now());
      await _setSession(next);
      return next.accessToken;
    } on ApiException catch (e) {
      if (!identical(_session, s)) return _session?.accessToken;
      if (e.statusCode == 401) {
        await _setSession(null);
        return null;
      }
      // 서버에 잠깐 못 닿은 것뿐이면 지금 토큰으로 보내 보고, 서버가 판단하게 둡니다.
      return s.accessToken;
    }
  }

  Future<void> saveKey(String key) async {
    _ownKey = key.trim();
    notifyListeners();
    await _write(ownKeyStoreKey, _ownKey);
  }

  Future<void> clearKey() async {
    _ownKey = null;
    notifyListeners();
    await _write(ownKeyStoreKey, null);
  }

  Future<void> _setSession(AuthSession? s) async {
    _session = s;
    notifyListeners();
    await _write(sessionStoreKey, s == null ? null : jsonEncode(s.toJson()));
  }

  /// 저장 못 해도 이번 실행 동안은 메모리 값으로 계속 씁니다(web 의 memory 와 같음).
  Future<void> _write(String key, String? value) async {
    try {
      await _store.write(key, value);
    } catch (e) {
      debugPrint('보안 저장소에 쓰지 못함: $key');
    }
  }
}
