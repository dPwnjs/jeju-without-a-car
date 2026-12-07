// 이 파일이 하는 일: 서버(FastAPI)와 통하는 유일한 문입니다.
// 화면은 fetch 를 직접 부르지 않고 여기 함수만 씁니다. 주소·응답 모양은 docs/api.md 를 따릅니다.
import { resolveApiUrl } from "./apiUrl";
import type { Lang } from "./i18n";
import type { AdminDrama, AdminSpot, AdminUser, AiPlan, AiTranslated, Arrivals, CursorPage, Drama, DramaInput, ListFilter, NearStop, Place, SpotInput } from "./types";

export const API_URL = resolveApiUrl(process.env.NEXT_PUBLIC_API_URL);

/** 서버가 오류를 돌려줬을 때(또는 서버에 닿지 못했을 때) 던지는 오류. 화면 문구는 status 로 고릅니다(message 는 개발용 영어). */
export class ApiError extends Error {
  status: number; // 서버에 닿지 못했으면 0
  detail: string | null; // 서버가 정한 오류 이름(docs/api.md 챗봇 표). 없으면 null
  errors: Record<string, string> | null; // 관리자 추가 · 수정 422: 칸 이름 → 코드
  constructor(status: number, message: string, detail: string | null = null, errors: Record<string, string> | null = null) {
    super(message);
    this.name = "ApiError";
    this.status = status;
    this.detail = detail;
    this.errors = errors;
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
    let errors: Record<string, string> | null = null;
    try {
      const body = (await response.json()) as { detail?: unknown };
      if (typeof body.detail === "string") detail = body.detail;
      const e = (body.detail as { errors?: unknown } | null)?.errors;
      if (e && typeof e === "object") errors = e as Record<string, string>;
    } catch {
      detail = null;
    }
    throw new ApiError(response.status, `The server answered ${response.status}.`, detail, errors);
  }
  if (response.status === 204) return undefined as T;
  return (await response.json()) as T;
}

export const api = {
  places: (lang: Lang) => request<{ items: Place[] }>(`/places?lang=${encodeURIComponent(lang)}`).then((r) => r.items),
  dramas: (lang: Lang) => request<{ items: Drama[] }>(`/dramas?lang=${encodeURIComponent(lang)}`).then((r) => r.items),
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
  admin: {
    me: (token: string) => request<{ email: string }>("/admin/me", { headers: authHeaders(token) }),
    spots: (token: string, q: string, cursor: string | null, filter?: ListFilter) =>
      request<CursorPage<AdminSpot>>(`/admin/spots?${listQuery(q, cursor, filter)}`, { headers: authHeaders(token) }),
    createSpot: (token: string, spot: SpotInput) => send<AdminSpot>("POST", "/admin/spots", token, spot),
    /** 바뀐 칸만 보냅니다(서버도 보낸 칸만 고침). */
    updateSpot: (token: string, id: string, changes: SpotInput) =>
      send<AdminSpot>("PATCH", `/admin/spots/${encodeURIComponent(id)}`, token, changes),
    setHidden: (token: string, id: string, hidden: boolean) =>
      send<AdminSpot>("POST", `/admin/spots/${encodeURIComponent(id)}/${hidden ? "hide" : "show"}`, token),
    dramas: (token: string, q: string, cursor: string | null, filter?: ListFilter) =>
      request<CursorPage<AdminDrama>>(`/admin/dramas?${listQuery(q, cursor, filter)}`, { headers: authHeaders(token) }),
    createDrama: (token: string, d: DramaInput) => send<AdminDrama>("POST", "/admin/dramas", token, d),
    updateDrama: (token: string, id: string, changes: DramaInput) =>
      send<AdminDrama>("PATCH", `/admin/dramas/${encodeURIComponent(id)}`, token, changes),
    setDramaHidden: (token: string, id: string, hidden: boolean) =>
      send<AdminDrama>("POST", `/admin/dramas/${encodeURIComponent(id)}/${hidden ? "hide" : "show"}`, token),
    /** AI 가 바꿀 것 목록만 만듭니다(저장 안 함). 고른 것은 위의 createSpot · updateSpot · setHidden 으로 반영. */
    aiPlan: (token: string, message: string, lang: string) =>
      send<AiPlan>("POST", "/admin/ai/plan", token, { message: message.trim(), lang }),
    /** 영어 여행지를 9개 언어로 번역해 저장. 영어를 고쳐도 자동으로 안 바뀌어서 관리자가 눌러 갱신합니다. */
    aiTranslate: (token: string, id: string) =>
      send<AiTranslated>("POST", `/admin/ai/translate/${encodeURIComponent(id)}`, token),
    users: (token: string, q: string, cursor: string | null) =>
      request<CursorPage<AdminUser>>(`/admin/users?${listQuery(q, cursor)}`, { headers: authHeaders(token) }),
    setSuspended: (token: string, id: string, suspended: boolean) =>
      send<AdminUser>("POST", `/admin/users/${encodeURIComponent(id)}/${suspended ? "suspend" : "unsuspend"}`, token),
  },
};

/** 목록 거르기 → 주소 값. 서버는 "true" · "false" 와 지역 이름만 받습니다. */
export function filterParams(f: ListFilter): Record<string, string> {
  const out: Record<string, string> = {};
  if (f.hidden !== undefined) out.hidden = String(f.hidden);
  if (f.area) out.area = f.area;
  return out;
}

function listQuery(q: string, cursor: string | null, filter: ListFilter = {}): string {
  const p = new URLSearchParams({ limit: "20", ...filterParams(filter) });
  if (q.trim()) p.set("q", q.trim());
  if (cursor) p.set("cursor", cursor);
  return p.toString();
}

function send<T>(method: string, path: string, token: string, body?: unknown): Promise<T> {
  return request<T>(path, {
    method,
    headers: { "Content-Type": "application/json", ...authHeaders(token) },
    body: body === undefined ? undefined : JSON.stringify(body),
  });
}

function authHeaders(token: string, ownKey?: string | null): Record<string, string> {
  const h: Record<string, string> = { Authorization: `Bearer ${token}` };
  if (ownKey) h["X-Gemini-Key"] = ownKey;
  return h;
}
