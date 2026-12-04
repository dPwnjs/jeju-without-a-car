"use client";
// 이메일 로그인 상태. 로그인 토큰은 이 브라우저 저장소에만 둡니다(서버를 거쳐 Supabase 에 로그인).
// useSyncExternalStore 로 저장소를 읽어서, 서버에서 그린 첫 화면(로그인 안 됨)과 달라도 깜빡임 경고가 없게 합니다.
// 로그인 링크를 누르고 돌아오면 주소 # 뒤 토큰을 꺼내 저장하고, 주소에서 지웁니다(토큰이 방문 기록 · 공유 주소에 남지 않게).
import { useCallback, useSyncExternalStore } from "react";
import { ApiError, api } from "@/lib/api";
import { expiresAt, isSession, needsRefresh, parseAuthHash, type Session } from "@/lib/auth";

const SESSION_KEY = "chat.session";

/** 링크를 누르고 막 돌아온 경우: 로그인됨 · 링크 만료. 챗봇 창을 바로 열어 결과를 보여 주는 데 씁니다. */
export type Arrival = "signedIn" | "expired" | null;
type Snapshot = { session: Session | null; arrival: Arrival };

const NONE: Snapshot = { session: null, arrival: null };
const listeners = new Set<() => void>();
let arrival: Arrival = null;
let hashChecked = false;
// 저장소를 못 쓰는 브라우저(사생활 보호 모드 등)에서도 이번 방문 동안은 로그인이 유지되게 둡니다.
let memory: string | null = null;
let cache: { raw: string | null; arrival: Arrival; snap: Snapshot } | null = null;
// 갱신 토큰은 한 번 쓰면 바뀌므로, 동시에 여러 번 갱신하지 않게 하나로 묶습니다.
let refreshing: Promise<string | null> | null = null;

function readRaw(): string | null {
  try {
    return localStorage.getItem(SESSION_KEY) ?? memory;
  } catch {
    return memory;
  }
}

function writeRaw(raw: string | null) {
  memory = raw;
  try {
    if (raw === null) localStorage.removeItem(SESSION_KEY);
    else localStorage.setItem(SESSION_KEY, raw);
  } catch {
    // 저장 못 해도 이번 방문 동안은 memory 로 유지
  }
  listeners.forEach((fn) => fn());
}

function read(): Snapshot {
  const raw = readRaw();
  if (cache && cache.raw === raw && cache.arrival === arrival) return cache.snap;
  let session: Session | null = null;
  try {
    const v: unknown = raw ? JSON.parse(raw) : null;
    session = isSession(v) ? v : null;
  } catch {
    session = null;
  }
  cache = { raw, arrival, snap: { session, arrival } };
  return cache.snap;
}

function consumeHash() {
  if (hashChecked) return;
  hashChecked = true;
  const got = parseAuthHash(window.location.hash, Date.now());
  if (!got) return;
  // # 뒤를 지움(토큰 · 오류가 주소창에 남지 않게)
  history.replaceState(null, "", window.location.pathname + window.location.search);
  if ("error" in got) {
    arrival = "expired";
    listeners.forEach((fn) => fn());
  } else {
    arrival = "signedIn";
    writeRaw(JSON.stringify(got));
  }
}

// 이미 열린 같은 탭에서 링크를 누르면 페이지를 다시 읽지 않고 # 만 바뀌므로 그때도 다시 봅니다.
function onHashChange() {
  hashChecked = false;
  consumeHash();
}

function subscribe(onChange: () => void) {
  listeners.add(onChange);
  window.addEventListener("storage", onChange); // 다른 탭에서 로그인 · 로그아웃한 것도 따라감
  window.addEventListener("hashchange", onHashChange);
  consumeHash();
  return () => {
    listeners.delete(onChange);
    window.removeEventListener("storage", onChange);
    window.removeEventListener("hashchange", onHashChange);
  };
}

export function signOut() {
  arrival = null;
  writeRaw(null);
}

/** 질문 직전에 부름: 곧 만료면 먼저 연장합니다. 로그인이 없거나 연장이 거절되면 null(다시 로그인). */
export async function getToken(): Promise<string | null> {
  const s = read().session;
  if (!s) return null;
  if (!needsRefresh(s, Date.now())) return s.access_token;
  refreshing ??= (async () => {
    try {
      const r = await api.refresh(s.refresh_token);
      writeRaw(JSON.stringify({ access_token: r.access_token, refresh_token: r.refresh_token, expires_at: expiresAt(r.expires_in, Date.now()) }));
      return r.access_token;
    } catch (e: unknown) {
      if (e instanceof ApiError && e.status === 401) {
        signOut();
        return null;
      }
      // 서버에 잠깐 못 닿은 것뿐이면 지금 토큰으로 보내 보고, 서버가 판단하게 둡니다.
      return s.access_token;
    } finally {
      refreshing = null;
    }
  })();
  return refreshing;
}

/** 계정 삭제 → 성공하면 이 기기의 로그인도 지웁니다. 실패는 ApiError 그대로 던져 화면이 문구를 고르게 합니다. */
export async function deleteAccount(): Promise<void> {
  const token = await getToken();
  if (!token) throw new ApiError(401, "login required", "login_required");
  await api.deleteAccount(token);
  signOut();
}

export function useAuth() {
  const snap = useSyncExternalStore(subscribe, read, () => NONE);
  /** 로그인 링크 메일 보내기. 링크는 지금 보고 있는 이 주소로 돌아옵니다(서버가 우리 웹 주소인지 검사). */
  const sendEmail = useCallback(
    (email: string, consent: string) => api.loginEmail(email, window.location.origin + window.location.pathname, consent),
    [],
  );
  return { session: snap.session, arrival: snap.arrival, sendEmail, signOut, getToken, deleteAccount };
}
