"use client";
// 폰의 위치를 한 번 받습니다. 제주 안이면 서버에 가장 가까운 정류장도 묻습니다.
import { useCallback, useState } from "react";
import { api } from "@/lib/api";
import { onJeju } from "@/lib/geo";
import type { LatLng, NearStop } from "@/lib/types";

export type LocationState =
  | { status: "idle" }
  | { status: "finding" }
  | { status: "unsupported" }
  | { status: "blocked" }
  | { status: "failed" }
  | { status: "found"; me: LatLng; onIsland: boolean; stop: NearStop | null };

export function useMyLocation() {
  const [state, setState] = useState<LocationState>({ status: "idle" });

  const locate = useCallback(() => {
    if (!("geolocation" in navigator)) {
      setState({ status: "unsupported" });
      return;
    }
    setState({ status: "finding" });
    navigator.geolocation.getCurrentPosition(
      async (pos) => {
        const me = { lat: pos.coords.latitude, lng: pos.coords.longitude };
        const onIsland = onJeju(me);
        let stop: NearStop | null = null;
        if (onIsland) {
          try {
            stop = await api.nearestStop(me.lat, me.lng);
          } catch {
            stop = null; // 정류장을 못 받아도 위치는 보여 줍니다
          }
        }
        setState({ status: "found", me, onIsland, stop });
      },
      (err) => setState({ status: err.code === 1 ? "blocked" : "failed" }),
      { enableHighAccuracy: true, timeout: 12000, maximumAge: 60000 },
    );
  }, []);

  return { state, locate };
}
