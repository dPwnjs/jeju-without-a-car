"use client";
// 촬영지가 있는 드라마 목록을 고른 언어로 불러옵니다. "📺 드라마 촬영지"를 누른 뒤에만 부릅니다(enabled).
import { useCallback, useEffect, useState } from "react";
import { api } from "@/lib/api";
import type { Lang } from "@/lib/i18n";
import type { Drama } from "@/lib/types";

export type DramasState = { status: "loading" } | { status: "ok"; items: Drama[] } | { status: "error" };

export function useDramas(lang: Lang, enabled: boolean) {
  const [state, setState] = useState<{ key: string; value: DramasState } | null>(null);
  const [attempt, setAttempt] = useState(0);
  const key = `${lang}:${attempt}`;

  useEffect(() => {
    if (!enabled) return;
    let alive = true; // 언어를 빨리 바꾸면 늦게 온 옛 답은 버림
    api
      .dramas(lang)
      .then((items) => alive && setState({ key, value: { status: "ok", items } }))
      .catch(() => alive && setState({ key, value: { status: "error" } }));
    return () => {
      alive = false;
    };
  }, [enabled, lang, key]);

  const retry = useCallback(() => setAttempt((n) => n + 1), []);
  // 언어를 바꾸는 동안에는 앞 언어 목록을 그대로 보여 줌(칩이 사라졌다 생기지 않게)
  const value: DramasState = state?.key === key ? state.value : state?.value.status === "ok" ? state.value : { status: "loading" };
  return { dramas: value, retry };
}
