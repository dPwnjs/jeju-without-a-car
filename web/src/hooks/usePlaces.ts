"use client";
// 여행지 26곳을 서버에서 한 번 불러옵니다. 불러오는 중 · 오류 · 다시 시도 상태를 함께 돌려줍니다.
import { useCallback, useEffect, useState } from "react";
import { api } from "@/lib/api";
import type { Place } from "@/lib/types";

type State = { status: "loading" } | { status: "error"; message: string } | { status: "ok"; places: Place[] };

export function usePlaces() {
  const [state, setState] = useState<State>({ status: "loading" });
  const [attempt, setAttempt] = useState(0);

  useEffect(() => {
    let alive = true;
    api
      .places()
      .then((places) => alive && setState({ status: "ok", places }))
      .catch((e: Error) => alive && setState({ status: "error", message: e.message }));
    return () => {
      alive = false;
    };
  }, [attempt]);

  const retry = useCallback(() => {
    setState({ status: "loading" });
    setAttempt((n) => n + 1);
  }, []);

  return { state, retry };
}
