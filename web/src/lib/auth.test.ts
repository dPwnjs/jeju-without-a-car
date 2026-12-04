import { describe, expect, it } from "vitest";
import { REFRESH_EARLY_MS, deleteErrorKey, isSession, looksLikeEmail, looksLikeKey, needsRefresh, parseAuthHash } from "./auth";

// 앱의 test/auth_test.dart 와 같은 경우입니다.
describe("auth", () => {
  const NOW = 1_000_000;
  it("로그인 링크로 돌아온 주소에서 토큰을 꺼냄", () => {
    expect(parseAuthHash("#access_token=a&refresh_token=r&expires_in=3600&token_type=bearer&type=magiclink", NOW)).toEqual({
      access_token: "a",
      refresh_token: "r",
      expires_at: NOW + 3_600_000,
    });
  });
  it("expires_in 이 없거나 이상하면 1시간으로", () => {
    expect(parseAuthHash("access_token=a&refresh_token=r&expires_in=abc", NOW)).toMatchObject({ expires_at: NOW + 3_600_000 });
  });
  it("로그인 결과가 아닌 # 은 무시, 만료된 링크는 error", () => {
    expect(parseAuthHash("#places", NOW)).toBeNull();
    expect(parseAuthHash("", NOW)).toBeNull();
    expect(parseAuthHash("#access_token=a", NOW)).toBeNull();
    expect(parseAuthHash("#error=access_denied&error_code=otp_expired&error_description=Email+link+is+invalid", NOW)).toEqual({ error: "otp_expired" });
  });
  it("만료 1분 전부터 연장", () => {
    const s = { access_token: "a", refresh_token: "r", expires_at: NOW + REFRESH_EARLY_MS + 1 };
    expect(needsRefresh(s, NOW)).toBe(false);
    expect(needsRefresh(s, NOW + 2)).toBe(true);
  });
  it("저장된 값 모양 검사", () => {
    expect(isSession({ access_token: "a", refresh_token: "r", expires_at: 1 })).toBe(true);
    expect(isSession({ access_token: "a" })).toBe(false);
    expect(isSession(null)).toBe(false);
    expect(isSession("x")).toBe(false);
  });
  it("이메일 · 키 모양(서버와 같은 규칙)", () => {
    expect(looksLikeEmail(" a@b.co ")).toBe(true);
    for (const bad of ["", "a@b", "no-at", "a b@c.d"]) expect(looksLikeEmail(bad)).toBe(false);
    expect(looksLikeKey("AQ.Ab8" + "x".repeat(40))).toBe(true);
    expect(looksLikeKey("AIza" + "x".repeat(35))).toBe(true);
    for (const bad of ["short", "AIza with spaces inside the key!!", "키".repeat(30)]) expect(looksLikeKey(bad)).toBe(false);
  });
  it("계정 삭제 실패 문구: 못 닿음 · 로그인 만료 · 그 밖", () => {
    expect(deleteErrorKey(0)).toBe("chat.error.offline");
    expect(deleteErrorKey(401)).toBe("chat.error.login");
    expect(deleteErrorKey(502)).toBe("chat.account.failed");
    expect(deleteErrorKey(503)).toBe("chat.account.failed");
  });
});
