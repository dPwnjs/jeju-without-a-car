// 여행지 목록 상태가 바뀌는 규칙. 화면 없이 테스트하려고 hooks/usePlaces 에서 뺐습니다(앱 PlacesController 와 같은 규칙).
import type { Place } from "./types";

/** code: 서버의 HTTP 상태, 서버에 닿지 못했으면 0. stale: 언어를 바꿨는데 못 받아서 앞 언어 목록을 보여 주는 중. */
export type PlacesState =
  | { status: "loading" }
  | { status: "error"; code: number }
  | { status: "ok"; places: Place[]; stale: boolean };

export const loaded = (places: Place[]): PlacesState => ({ status: "ok", places, stale: false });

/** 실패: 이미 목록이 있으면(언어만 바꾼 것) 그대로 두되 stale 로 표시해 "다시 시도" 안내를 띄웁니다. */
export const failed = (old: PlacesState, code: number): PlacesState =>
  old.status === "ok" ? { ...old, stale: true } : { status: "error", code };

/** 다시 시도: 목록이 있으면 받는 동안에도 그대로 보여 주고, 없으면 불러오는 중으로. */
export const retrying = (old: PlacesState): PlacesState => (old.status === "ok" ? old : { status: "loading" });
