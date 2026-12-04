// 이 파일이 하는 일: 서버(FastAPI)와 통하는 유일한 문입니다.
// 화면은 fetch 를 직접 부르지 않고 여기 함수만 씁니다. 주소·응답 모양은 docs/api.md 를 따릅니다.
import { resolveApiUrl } from "./apiUrl";
import type { Lang } from "./i18n";
import type { Arrivals, NearStop, Place } from "./types";

export const API_URL = resolveApiUrl(process.env.NEXT_PUBLIC_API_URL);

/** 서버가 오류를 돌려줬을 때(또는 서버에 닿지 못했을 때) 던지는 오류. 화면 문구는 status 로 고릅니다(message 는 개발용 영어). */
export class ApiError extends Error {
  status: number; // 서버에 닿지 못했으면 0
  detail: string | null; // 서버가 정한 오류 이름(docs/api.md 챗봇 표). 없으면 null
  constructor(status: number, message: string, detail: string | null = null) {
    super(message);
    this.name = "ApiError";
    this.status = status;
    this.detail = detail;
  }
}

async function request<T>(path: string, init?: RequestInit): Promise<T> {
  let response: Response;
  try {
    response = await fetch(`${API_URL}${path}`, { cache: "no-store", ...init });
  } catch {
    throw new ApiError(0, "Can’t reach the server. Please try again in a moment.");
  }
  if (!response.ok) {
    let detail: string | null = null;
    try {
      const body = (await response.json()) as { detail?: unknown };
      if (typeof body.detail === "string") detail = body.detail;
    } catch {
      detail = null;
    }
    throw new ApiError(response.status, `The server answered ${response.status}.`, detail);
  }
  if (response.status === 204) return undefined as T;
  return (await response.json()) as T;
}

export const api = {
  places: (lang: Lang) => request<{ items: Place[] }>(`/places?lang=${encodeURIComponent(lang)}`).then((r) => r.items),
  nearestStop: (lat: number, lng: number, lang: Lang) =>
    request<NearStop>(`/stops/nearest?lat=${lat.toFixed(5)}&lng=${lng.toFixed(5)}&lang=${encodeURIComponent(lang)}`),
  arrivals: (stationIds: string[]) =>
    request<Arrivals>(`/arrivals?stations=${stationIds.map(encodeURIComponent).join(",")}`),
  /** 챗봇. token 은 로그인 토큰(필수), ownKey 는 본인 Gemini 키(있을 때만 보냄 — 서버는 저장하지 않음). */
  chat: (message: string, history: { role: string; content: string }[], lang: Lang, token: string, ownKey?: string | null) =>
    request<{ response: string; free_left: number | null }>("/chat", {
      method: "POST",
      headers: { "Content-Type": "application/json", ...authHeaders(token, ownKey) },
      body: JSON.stringify({ message, history, lang }),
    }),
  quota: (token: string) => request<{ free_left: number; free_total: number }>("/chat/quota", { headers: authHeaders(token) }),
  keyCheck: (token: string, key: string) =>
    request<{ ok: true }>("/chat/key-check", { method: "POST", headers: authHeaders(token, key) }),
  /** consent: 사람이 체크해 동의한 처리방침 버전(lib/privacy.ts). 없거나 다르면 서버가 400 consent_required. */
  loginEmail: (email: string, redirectTo: string, consent: string) =>
    request<void>("/auth/email", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ email: email.trim(), redirect_to: redirectTo, consent }),
    }),
  /** 계정 삭제(되돌릴 수 없음). 서버가 Supabase 회원과 무료 횟수 기록을 지우고 204. */
  deleteAccount: (token: string) => request<void>("/auth/me", { method: "DELETE", headers: authHeaders(token) }),
  refresh: (refreshToken: string) =>
    request<{ access_token: string; refresh_token: string; expires_in: number }>("/auth/refresh", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ refresh_token: refreshToken }),
    }),
};

function authHeaders(token: string, ownKey?: string | null): Record<string, string> {
  const h: Record<string, string> = { Authorization: `Bearer ${token}` };
  if (ownKey) h["X-Gemini-Key"] = ownKey;
  return h;
}
