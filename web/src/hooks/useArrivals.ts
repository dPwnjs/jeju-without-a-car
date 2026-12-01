"use client";
// 정류장(길 양쪽 번호들)의 실시간 버스. load() 를 부를 때마다 새로 받습니다.
import { useCallback, useState } from "react";
import { api } from "@/lib/api";
import type { Arrivals } from "@/lib/types";

type State = { status: "idle" } | { status: "loading" } | { status: "error" } | { status: "ok"; data: Arrivals; at: Date };

export function useArrivals(stationIds: string[]) {
  const [state, setState] = useState<State>({ status: "idle" });
  const key = stationIds.join(",");

  const load = useCallback(() => {
    setState({ status: "loading" });
    api
      .arrivals(key.split(","))
      .then((data) => setState({ status: "ok", data, at: new Date() }))
      .catch(() => setState({ status: "error" }));
  }, [key]);

  return { state, load };
}
