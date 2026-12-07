"use client";
// 관리자 화면의 상태 · 불러오기. 화면(app/admin)은 fetch 를 직접 부르지 않고 이 훅만 씁니다.
import { useCallback, useEffect, useRef, useState } from "react";
import { getToken } from "@/hooks/useAuth";
import { adminErrorKey, appendPage, replaceItem } from "@/lib/admin";
import { ApiError, api } from "@/lib/api";
import type { MessageKey } from "@/lib/i18n";
import type { AdminDrama, CursorPage } from "@/lib/types";

export type Access =
  | { kind: "signedOut" }
  | { kind: "checking" }
  | { kind: "admin"; email: string }
  | { kind: "notAdmin" }
  | { kind: "error"; key: MessageKey };

/** 로그인한 사람이 관리자인지 서버에 묻습니다(/admin/me). 메뉴를 숨기는 것과 별개로 서버가 주소마다 다시 막습니다. */
export function useAdminAccess(signedIn: boolean): { access: Access; retry: () => void } {
  // 어느 요청(tick)의 답인지 함께 둡니다: 다시 시도한 뒤 옛 답이 잠깐 보이지 않게.
  const [result, setResult] = useState<{ tick: number; value: Access } | null>(null);
  // 로그아웃 → 다른 계정으로 로그인했을 때 앞 계정의 "관리자" 답이 잠깐이라도 보이지 않게, 로그인 상태가 바뀌면 답을 지웁니다.
  // (토큰 연장 때마다 다시 묻지는 않음: 목록이 처음부터 다시 그려지지 않게)
  const [wasSignedIn, setWasSignedIn] = useState(signedIn);
  if (wasSignedIn !== signedIn) {
    setWasSignedIn(signedIn);
    setResult(null);
  }
  const [tick, setTick] = useState(0);

  useEffect(() => {
    if (!signedIn) return;
    let alive = true;
    (async () => {
      const token = await getToken();
      const set = (value: Access) => alive && setResult({ tick, value });
      if (!token) return set({ kind: "signedOut" });
      try {
        const me = await api.admin.me(token);
        set({ kind: "admin", email: me.email });
      } catch (e: unknown) {
        if (e instanceof ApiError && e.status === 403) set({ kind: "notAdmin" });
        else if (e instanceof ApiError && e.status === 401) set({ kind: "signedOut" });
        else set({ kind: "error", key: adminErrorKey(e) });
      }
    })();
    return () => {
      alive = false;
    };
  }, [signedIn, tick]);

  const access: Access = !signedIn ? { kind: "signedOut" } : result?.tick === tick ? result.value : { kind: "checking" };
  return { access, retry: useCallback(() => setTick((n) => n + 1), []) };
}

type Fetch<T> = (token: string, q: string, cursor: string | null) => Promise<CursorPage<T>>;

export type CursorList<T> = {
  items: T[];
  query: string;
  status: "loading" | "ready" | "error";
  errorKey: MessageKey | null;
  hasMore: boolean;
  moreStatus: "idle" | "loading" | "error";
  search: (q: string) => void;
  reload: () => void;
  loadMore: () => void;
  /** 고친 것 하나를 목록에서 바꿔 끼움(다시 받지 않음). */
  replace: (item: T) => void;
  /** 새로 추가한 것을 맨 앞에. */
  prepend: (item: T) => void;
};

async function withToken<T>(fetchPage: Fetch<T>, q: string, cursor: string | null): Promise<CursorPage<T>> {
  const token = await getToken();
  if (!token) throw new ApiError(401, "login required", "login_required");
  return fetchPage(token, q, cursor);
}

/** 커서로 20개씩 받는 목록. 검색어가 바뀌면 처음부터 다시, "더 보기"는 next_cursor 다음부터. 늦게 온 옛 답은 버립니다. */
export function useCursorList<T extends { id: string }>(fetchPage: Fetch<T>): CursorList<T> {
  const [items, setItems] = useState<T[]>([]);
  const [query, setQuery] = useState("");
  const [cursor, setCursor] = useState<string | null>(null);
  const [status, setStatus] = useState<CursorList<T>["status"]>("loading");
  const [moreStatus, setMoreStatus] = useState<CursorList<T>["moreStatus"]>("idle");
  const [errorKey, setErrorKey] = useState<MessageKey | null>(null);
  const [tick, setTick] = useState(0);
  const latest = useRef(0);

  // 답을 목록에 넣습니다. 더 늦게 시작한 요청이 있으면(검색어를 빨리 바꿈) 이 답은 버립니다.
  const apply = useCallback((id: number, after: string | null, got: Promise<CursorPage<T>>) => {
    got.then(
      (page) => {
        if (id !== latest.current) return;
        setItems((prev) => (after ? appendPage(prev, page.items) : page.items));
        setCursor(page.next_cursor);
        setStatus("ready");
        setMoreStatus("idle");
      },
      (e: unknown) => {
        if (id !== latest.current) return;
        setErrorKey(adminErrorKey(e));
        if (after) setMoreStatus("error");
        else setStatus("error");
      },
    );
  }, []);

  useEffect(() => {
    // 첫 화면 · 검색 · 다시 불러오기: 처음부터("불러오는 중"은 search · reload 가 먼저 켬)
    apply(++latest.current, null, withToken(fetchPage, query, null));
  }, [query, tick, fetchPage, apply]);

  const restart = useCallback(() => {
    setStatus("loading");
    setMoreStatus("idle");
    setTick((n) => n + 1);
  }, []);

  return {
    items,
    query,
    status,
    errorKey,
    hasMore: cursor !== null,
    moreStatus,
    search: useCallback(
      (q: string) => {
        setQuery(q.trim());
        restart(); // 같은 검색어로 다시 눌러도 다시 받음
      },
      [restart],
    ),
    reload: restart,
    loadMore: useCallback(() => {
      if (!cursor || moreStatus === "loading") return;
      setMoreStatus("loading");
      apply(++latest.current, cursor, withToken(fetchPage, query, cursor));
    }, [cursor, moreStatus, query, fetchPage, apply]),
    replace: useCallback((item: T) => setItems((prev) => replaceItem(prev, item)), []),
    prepend: useCallback((item: T) => setItems((prev) => [item, ...prev.filter((i) => i.id !== item.id)]), []),
  };
}

/** 여행지 폼의 드라마 체크칸용: 숨긴 것까지 드라마 전부(커서로 끝까지, 최대 10번 = 500개). */
export function useAllDramas(): { status: "loading" | "ready" | "error"; items: AdminDrama[] } {
  const [state, setState] = useState<{ status: "loading" | "ready" | "error"; items: AdminDrama[] }>({ status: "loading", items: [] });
  useEffect(() => {
    let alive = true;
    (async () => {
      const all: AdminDrama[] = [];
      let cursor: string | null = null;
      for (let i = 0; i < 10; i++) {
        const page: CursorPage<AdminDrama> = await withToken(api.admin.dramas, "", cursor);
        all.push(...page.items);
        cursor = page.next_cursor;
        if (!cursor) break;
      }
      return all;
    })().then(
      (items) => alive && setState({ status: "ready", items }),
      () => alive && setState({ status: "error", items: [] }),
    );
    return () => {
      alive = false;
    };
  }, []);
  return state;
}
