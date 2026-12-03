"use client";
// 폰의 위치를 한 번 받습니다. 제주 안이면 서버에 가장 가까운 정류장도 묻습니다.
import { useCallback, useState } from "react";
import { api } from "@/lib/api";
import { onJeju } from "@/lib/geo";
import type { Lang } from "@/lib/i18n";
import type { LatLng, NearStop } from "@/lib/types";

export type LocationState =
  | { status: "idle" }
  | { status: "finding" }
  | { status: "unsupported" }
  | { status: "blocked" }
  | { status: "failed" }
  | { status: "found"; me: LatLng; onIsland: boolean; stop: NearStop | null };

// 정류장 이름은 위치를 받을 때의 언어로 받습니다. 나중에 언어를 바꾸면 다음 "내 위치"부터 바뀝니다.
export function useMyLocation(lang: Lang) {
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
            stop = await api.nearestStop(me.lat, me.lng, lang);
          } catch {
            stop = null; // 정류장을 못 받아도 위치는 보여 줍니다
          }
        }
        setState({ status: "found", me, onIsland, stop });
      },
      (err) => setState({ status: err.code === 1 ? "blocked" : "failed" }),
      { enableHighAccuracy: true, timeout: 12000, maximumAge: 60000 },
    );
  }, [lang]);

  return { state, locate };
}
