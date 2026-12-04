import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_without_a_car/auth.dart';

// web/src/lib/auth.test.ts 와 같은 경우입니다(링크 # 읽기 대신 앱은 코드 모양).
void main() {
  const now = 1000000;

  test('서버 응답 → 세션, expires_in 이 없거나 이상하면 1시간', () {
    final s = AuthSession.fromServer({'access_token': 'a', 'refresh_token': 'r', 'expires_in': 3600}, now);
    expect((s.accessToken, s.refreshToken, s.expiresAt), ('a', 'r', now + 3600000));
    expect(AuthSession.fromServer({'access_token': 'a', 'refresh_token': 'r', 'expires_in': 'abc'}, now).expiresAt, now + 3600000);
    expect(AuthSession.fromServer({'access_token': 'a', 'refresh_token': 'r'}, now).expiresAt, now + 3600000);
  });

  test('만료 1분 전부터 연장', () {
    const s = AuthSession(accessToken: 'a', refreshToken: 'r', expiresAt: now + refreshEarlyMs + 1);
    expect(needsRefresh(s, now), isFalse);
    expect(needsRefresh(s, now + 2), isTrue);
  });

  test('저장된 값 모양 검사(web 과 같은 저장 모양)', () {
    final s = AuthSession.tryParse({'access_token': 'a', 'refresh_token': 'r', 'expires_at': 1});
    expect(s?.toJson(), {'access_token': 'a', 'refresh_token': 'r', 'expires_at': 1});
    expect(AuthSession.tryParse({'access_token': 'a'}), isNull);
    expect(AuthSession.tryParse(null), isNull);
    expect(AuthSession.tryParse('x'), isNull);
  });

  test('이메일 · 키 모양(서버와 같은 규칙)', () {
    expect(looksLikeEmail(' a@b.co '), isTrue);
    for (final bad in ['', 'a@b', 'no-at', 'a b@c.d']) {
      expect(looksLikeEmail(bad), isFalse, reason: bad);
    }
    expect(looksLikeKey('AQ.Ab8${'x' * 40}'), isTrue);
    expect(looksLikeKey('AIza${'x' * 35}'), isTrue);
    for (final bad in ['short', 'AIza with spaces inside the key!!', '키' * 30]) {
      expect(looksLikeKey(bad), isFalse, reason: bad);
    }
  });

  test('메일 속 코드: 숫자만 남기고 6~10자리', () {
    expect(normalizeCode(' 123 456 '), '123456');
    expect(normalizeCode('123-456'), '123456');
    expect(looksLikeCode('123 456'), isTrue);
    expect(looksLikeCode('12345'), isFalse);
    expect(looksLikeCode('12345678901'), isFalse);
    expect(looksLikeCode('abcdef'), isFalse);
  });

  test('계정 삭제 실패 문구: 못 닿음 · 로그인 만료 · 그 밖', () {
    expect(deleteErrorKey(0), 'chat.error.offline');
    expect(deleteErrorKey(401), 'chat.error.login');
    expect(deleteErrorKey(502), 'chat.account.failed');
    expect(deleteErrorKey(503), 'chat.account.failed');
  });
}
