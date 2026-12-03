"use client";
// 여행지 26곳을 고른 언어로 서버에서 불러옵니다. 불러오는 중 · 오류 · 다시 시도 상태를 함께 돌려줍니다.
import { useCallback, useEffect, useState } from "react";
import { ApiError, api } from "@/lib/api";
import type { Lang } from "@/lib/i18n";
import type { Place } from "@/lib/types";

/** code: 서버의 HTTP 상태, 서버에 닿지 못했으면 0. 문구는 화면이 고른 언어로 고릅니다. */
type State = { status: "loading" } | { status: "error"; code: number } | { status: "ok"; places: Place[] };

export function usePlaces(lang: Lang) {
  const [state, setState] = useState<State>({ status: "loading" });
  const [attempt, setAttempt] = useState(0);

  useEffect(() => {
    let alive = true; // 언어를 빨리 여러 번 바꾸면 늦게 온 옛 답은 버립니다
    api
      .places(lang)
      .then((places) => alive && setState({ status: "ok", places }))
      .catch((e: unknown) => {
        if (!alive) return;
        // 언어만 바꾸다 실패하면 있던 목록(앞 언어)을 그대로 둡니다. 화면 전체를 오류로 바꾸는 것보다 낫습니다.
        setState((old) => (old.status === "ok" ? old : { status: "error", code: e instanceof ApiError ? e.status : 0 }));
      });
    return () => {
      alive = false;
    };
  }, [attempt, lang]);

  const retry = useCallback(() => {
    setState({ status: "loading" });
    setAttempt((n) => n + 1);
  }, []);

  return { state, retry };
}
