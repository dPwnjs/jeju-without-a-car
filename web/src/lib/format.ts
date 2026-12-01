// 화면에 보여 줄 글자를 만드는 순수 함수들.

/** 1.2 km away · 300 m away */
export function fmtKm(d: number): string {
  if (d < 1) return `${Math.round(d * 1000)} m away`;
  return `${d < 10 ? d.toFixed(1) : Math.round(d)} km away`;
}

/** 140 m · 1.6 km (10 m 단위로 반올림) */
export function fmtM(m: number): string {
  return m < 1000 ? `${Math.round(m / 10) * 10} m` : `${(m / 1000).toFixed(1)} km`;
}

/** 걷는 시간(분). 직선 거리에 길이 돌아가는 몫 1.3배, 분당 75m. */
export function walkMinutes(m: number): number {
  return Math.max(1, Math.round((m * 1.3) / 75));
}

/** 버스 도착 시간 문구 */
export function arrivalText(minutes: number | null): string {
  if (minutes == null) return "On its way";
  if (minutes <= 1) return "Arriving now";
  return `${minutes} min`;
}

export function stopsAwayText(n: number | null): string {
  if (n == null) return "";
  return n === 1 ? "1 stop away" : `${n} stops away`;
}

/** 영어 이름 (한국어 이름) — 영어가 없으면 한국어만 */
export function bilingual(en: string | null | undefined, ko: string | null | undefined): string {
  if (en && ko) return `${en} (${ko})`;
  return en || ko || "";
}

/** 축척 막대: 90px 안에 들어가는 가장 긴 "깔끔한" 거리와 그 막대 길이(px). */
const SCALE_STEPS = [0.05, 0.1, 0.2, 0.5, 1, 2, 5, 10, 20, 50];
export function scaleBar(kmPerPx: number, maxPx = 90): { label: string; px: number } {
  let d = SCALE_STEPS[0];
  for (const s of SCALE_STEPS) if (s / kmPerPx <= maxPx) d = s;
  return { label: d < 1 ? `${Math.round(d * 1000)} m` : `${d} km`, px: d / kmPerPx };
}
