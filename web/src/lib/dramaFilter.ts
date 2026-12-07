// 여행지 필터(전체 · 제주시 · 서귀포 · 드라마). 드라마는 사용자가 고른 하나의 촬영지만 보여 줍니다:
// 모든 여행지에 "어느 드라마 촬영지"를 다 붙이면 관심 없는 정보가 쌓이므로, 고르기 전에는 드라마 표시를 하지 않습니다.
// 앱 lib/drama_filter.dart 와 같은 규칙입니다.
import type { Drama, Place } from "./types";

export type Filter = "all" | "jeju" | "seogwipo" | "drama";

/** 드라마 여러 개 이전 서버는 dramas 가 없습니다(그때는 드라마 하나라 고를 수 없음). */
export function dramasOf(p: Place): string[] {
  return p.dramas ?? [];
}

/** 필터에 맞는지. 드라마 필터인데 아직 고르지 않았으면 아무 곳도 맞지 않음(먼저 고르게). */
export function matchesFilter(p: Place, filter: Filter, dramaId: string | null): boolean {
  if (filter === "all") return true;
  if (filter === "drama") return dramaId !== null && dramasOf(p).includes(dramaId);
  return p.area === filter;
}

/** 이 여행지에 붙일 드라마 이름. 고른 드라마의 촬영지일 때만(아니면 null). */
export function dramaBadge(p: Place, filter: Filter, drama: Drama | null): string | null {
  return filter === "drama" && drama && dramasOf(p).includes(drama.id) ? drama.title : null;
}

/** 목록이 바뀌어(언어 바꿈 · 드라마 숨김) 고른 드라마가 없어졌으면 고르지 않은 상태로. */
export function pickedDrama(dramas: Drama[], dramaId: string | null): Drama | null {
  return dramas.find((d) => d.id === dramaId) ?? null;
}
