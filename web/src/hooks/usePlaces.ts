"use client";
// 여행지 26곳을 고른 언어로 서버에서 불러옵니다. 불러오는 중 · 오류 · 다시 시도 상태를 함께 돌려줍니다.
import { useCallback, useEffect, useState } from "react";
import { ApiError, api } from "@/lib/api";
import type { Lang } from "@/lib/i18n";
import { failed, loaded, retrying, type PlacesState } from "@/lib/placesState";

export function usePlaces(lang: Lang) {
  const [state, setState] = useState<PlacesState>({ status: "loading" });
  const [attempt, setAttempt] = useState(0);

  useEffect(() => {
    let alive = true; // 언어를 빨리 여러 번 바꾸면 늦게 온 옛 답은 버립니다
    api
      .places(lang)
      .then((places) => alive && setState(loaded(places)))
      .catch((e: unknown) => {
        if (!alive) return;
        // 언어만 바꾸다 실패하면 있던 목록(앞 언어)은 두고 stale 로 표시합니다. 화면 전체를 오류로 바꾸지 않되,
        // 말없이 앞 언어로 남으면 번역이 없는 줄 알아서 "다시 시도" 안내를 띄웁니다.
        setState((old) => failed(old, e instanceof ApiError ? e.status : 0));
      });
    return () => {
      alive = false;
    };
  }, [attempt, lang]);

  const retry = useCallback(() => {
    setState(retrying);
    setAttempt((n) => n + 1);
  }, []);

  return { state, retry };
}
