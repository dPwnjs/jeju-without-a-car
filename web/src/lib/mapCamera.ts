// 지도(MapLibre) 카메라 계산. 지도 라이브러리 없이 테스트하려고 순수 함수로 뺐습니다.
import type { LatLng } from "./types";

type LngLat = [number, number];
export type Bounds = [LngLat, LngLat]; // [[서, 남], [동, 북]]

/** 제주 섬 전체가 들어오는 범위 */
export const JEJU_BOUNDS: Bounds = [[126.14, 33.19], [126.98, 33.58]];
/** 끌어서 벗어날 수 있는 한계(바다를 조금 남김) */
export const MAX_BOUNDS: Bounds = [[125.7, 32.9], [127.4, 33.9]];

/** 한 곳을 보여 줄 때 최소 확대(이보다 멀리 있으면 이만큼 당김) */
export const PLACE_ZOOM = 12.5;
/** 내 위치를 보여 줄 때 확대 */
export const POINT_ZOOM = 11.5;

export type Camera =
  | { kind: "bounds"; bounds: Bounds }
  | { kind: "center"; center: LngLat; zoom: number };

/** 점들을 모두 담는 범위. 점이 하나면 그곳을 가운데로. */
export function fitLatLngs(points: LatLng[], currentZoom: number): Camera {
  if (points.length === 0) return { kind: "bounds", bounds: JEJU_BOUNDS };
  if (points.length === 1) return centerAt(points[0], Math.max(currentZoom, PLACE_ZOOM));
  const lngs = points.map((p) => p.lng);
  const lats = points.map((p) => p.lat);
  return { kind: "bounds", bounds: [[Math.min(...lngs), Math.min(...lats)], [Math.max(...lngs), Math.max(...lats)]] };
}

export function centerAt(p: LatLng, zoom: number): Camera {
  return { kind: "center", center: [p.lng, p.lat], zoom };
}

/** 화면 1px 이 몇 km 인지. MapLibre 는 512px 타일 기준(웹 메르카토르). */
export function kmPerPx(lat: number, zoom: number): number {
  return (40075.016686 * Math.cos((lat * Math.PI) / 180)) / (512 * 2 ** zoom);
}
