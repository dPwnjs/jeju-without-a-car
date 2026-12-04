// 로그인 계산(화면 없이 테스트). web/src/lib/auth.ts 와 같은 규칙입니다.
// 다른 점: 앱은 메일 링크로 돌아올 수 없어서 메일 속 6자리 코드로 로그인합니다(docs/api.md "로그인").

/// 로그인 토큰. expiresAt 은 밀리초(web 과 같은 단위라 저장 모양도 같음).
class AuthSession {
  const AuthSession({required this.accessToken, required this.refreshToken, required this.expiresAt});
  final String accessToken;
  final String refreshToken;
  final int expiresAt;

  /// 서버 응답(`{access_token, refresh_token, expires_in}`) → 세션.
  factory AuthSession.fromServer(Map<String, dynamic> j, int now) => AuthSession(
        accessToken: j['access_token'] as String,
        refreshToken: j['refresh_token'] as String,
        expiresAt: expiresAtFrom(j['expires_in'], now),
      );

  Map<String, dynamic> toJson() => {'access_token': accessToken, 'refresh_token': refreshToken, 'expires_at': expiresAt};

  /// 저장해 둔 값이 세션 모양인지 보고 꺼냅니다(다른 판 · 손상된 값은 null).
  static AuthSession? tryParse(Object? v) {
    if (v is! Map) return null;
    final a = v['access_token'], r = v['refresh_token'], e = v['expires_at'];
    if (a is! String || r is! String || e is! num) return null;
    return AuthSession(accessToken: a, refreshToken: r, expiresAt: e.toInt());
  }
}

/// 남은 시간이 이만큼보다 적으면 미리 연장합니다(질문 도중 만료되지 않게).
const refreshEarlyMs = 60000;

/// expires_in(초)이 이상하면 1시간으로 봅니다(Supabase 기본).
int expiresAtFrom(Object? expiresInSeconds, int now) {
  final s = expiresInSeconds is num && expiresInSeconds > 0 ? expiresInSeconds : 3600;
  return now + (s * 1000).round();
}

bool needsRefresh(AuthSession s, int now) => s.expiresAt - now < refreshEarlyMs;

final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
final _key = RegExp(r'^[\x21-\x7e]+$');

/// 서버(docs/api.md)와 같은 대충의 모양 검사. 진짜인지는 메일이 가 봐야 압니다.
bool looksLikeEmail(String email) {
  final e = email.trim();
  return e.length >= 3 && e.length <= 254 && _email.hasMatch(e);
}

/// 본인 Gemini 키 모양(서버 looks_like_key 와 같음). 진짜인지는 /chat/key-check.
bool looksLikeKey(String key) {
  final k = key.trim();
  return k.length >= 20 && k.length <= 200 && _key.hasMatch(k);
}

/// 붙여 넣은 코드에서 숫자만 남깁니다("123 456", "123-456" 처럼 와도 되게).
String normalizeCode(String code) => code.replaceAll(RegExp(r'[^0-9]'), '');

/// 서버가 받는 코드 모양(6~10자리 숫자, 지금 Supabase 설정은 6).
bool looksLikeCode(String code) {
  final c = normalizeCode(code);
  return c.length >= 6 && c.length <= 10;
}

/// 계정 삭제 실패 → 보여 줄 문구. 서버에 못 닿음 / 로그인 만료 / 그 밖. web lib/auth.ts 의 deleteErrorKey 와 같은 규칙.
String deleteErrorKey(int status) {
  if (status == 0) return 'chat.error.offline';
  if (status == 401) return 'chat.error.login';
  return 'chat.account.failed';
}
