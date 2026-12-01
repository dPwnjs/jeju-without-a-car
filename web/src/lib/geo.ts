// 거리 계산과 지도 투영. 서버의 services/geo.py 와 같은 공식입니다.
import { COS_LAT, K, LAT1, LON0 } from "./coast";
import type { LatLng } from "./types";

const EARTH_KM = 6371;
const rad = (d: number) => (d * Math.PI) / 180;

/** 두 점 사이 직선 거리(km). 하버사인 공식. */
export function km(a: LatLng, b: LatLng): number {
  const h =
    Math.sin(rad(b.lat - a.lat) / 2) ** 2 +
    Math.cos(rad(a.lat)) * Math.cos(rad(b.lat)) * Math.sin(rad(b.lng - a.lng) / 2) ** 2;
  return 2 * EARTH_KM * Math.asin(Math.sqrt(h));
}

/** 위도·경도 → 지도(SVG) 좌표. */
export function project(p: LatLng): [number, number] {
  return [(p.lng - LON0) * K * COS_LAT, (LAT1 - p.lat) * K];
}

/** 지도 1칸이 몇 km 인지. (1칸 = 위도 1/K 도) */
export const KM_PER_UNIT = 111.32 / K;

export function onJeju(p: LatLng): boolean {
  return p.lat > 33.1 && p.lat < 33.6 && p.lng > 126.1 && p.lng < 127.0;
}

/** 가까운 순으로 정렬한 새 배열. */
export function sortByDistance<T extends LatLng>(items: T[], from: LatLng): T[] {
  return [...items].sort((a, b) => km(from, a) - km(from, b));
}
