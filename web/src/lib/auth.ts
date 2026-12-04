// 로그인 계산(화면 없이 테스트). 앱 lib/auth.dart 와 같은 규칙입니다.
// 로그인 링크를 누르면 Supabase 가 `우리주소#access_token=…&refresh_token=…&expires_in=3600` 으로 돌려보냅니다.

export type Session = { access_token: string; refresh_token: string; expires_at: number /* ms */ };

/** 남은 시간이 이만큼보다 적으면 미리 연장합니다(질문 도중 만료되지 않게). */
export const REFRESH_EARLY_MS = 60_000;

/** 주소 # 뒤에서 로그인 결과를 꺼냅니다. 로그인 결과가 아니면 null. 링크가 만료됐으면 {error}. */
export function parseAuthHash(hash: string, now: number): Session | { error: string } | null {
  const p = new URLSearchParams(hash.replace(/^#/, ""));
  const error = p.get("error_code") || p.get("error");
  if (error) return { error };
  const access = p.get("access_token");
  const refresh = p.get("refresh_token");
  if (!access || !refresh) return null;
  const seconds = Number(p.get("expires_in"));
  return { access_token: access, refresh_token: refresh, expires_at: expiresAt(Number.isFinite(seconds) && seconds > 0 ? seconds : 3600, now) };
}

export function expiresAt(expiresInSeconds: number, now: number): number {
  return now + expiresInSeconds * 1000;
}

export function needsRefresh(session: Session, now: number): boolean {
  return session.expires_at - now < REFRESH_EARLY_MS;
}

/** 저장해 둔 값이 Session 모양인지(다른 판 · 손상된 값은 버림). */
export function isSession(v: unknown): v is Session {
  if (!v || typeof v !== "object") return false;
  const s = v as Record<string, unknown>;
  return typeof s.access_token === "string" && typeof s.refresh_token === "string" && typeof s.expires_at === "number";
}

/** 서버(docs/api.md)와 같은 대충의 모양 검사. 진짜인지는 메일이 가 봐야 압니다. */
export function looksLikeEmail(email: string): boolean {
  const e = email.trim();
  return e.length >= 3 && e.length <= 254 && /^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(e);
}

/** 본인 Gemini 키 모양(서버 looks_like_key 와 같음). 진짜인지는 /chat/key-check. */
export function looksLikeKey(key: string): boolean {
  const k = key.trim();
  return k.length >= 20 && k.length <= 200 && /^[\x21-\x7e]+$/.test(k);
}

/** 계정 삭제 실패 → 보여 줄 문구. 서버에 못 닿음 / 로그인 만료(다시 로그인해야 지울 수 있음) / 그 밖. 앱 auth.dart 와 같은 규칙. */
export function deleteErrorKey(status: number): "chat.error.offline" | "chat.error.login" | "chat.account.failed" {
  if (status === 0) return "chat.error.offline";
  if (status === 401) return "chat.error.login";
  return "chat.account.failed";
}
