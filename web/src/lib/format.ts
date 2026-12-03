// 화면에 보여 줄 글자를 만드는 순수 함수들. 문구는 고른 언어의 번역(Translator)으로 만듭니다.
import type { Translator } from "./i18n";

/** 1.2 km away · 300 m away */
export function fmtKm(d: number, { t }: Translator): string {
  const dist = d < 1 ? t("unit.m", { n: Math.round(d * 1000) }) : t("unit.km", { n: d < 10 ? d.toFixed(1) : Math.round(d) });
  return t("dist.away", { dist });
}

/** 140 m · 1.6 km (10 m 단위로 반올림) */
export function fmtM(m: number, { t }: Translator): string {
  return m < 1000 ? t("unit.m", { n: Math.round(m / 10) * 10 }) : t("unit.km", { n: (m / 1000).toFixed(1) });
}

/** 걷는 시간(분). 직선 거리에 길이 돌아가는 몫 1.3배, 분당 75m. */
export function walkMinutes(m: number): number {
  return Math.max(1, Math.round((m * 1.3) / 75));
}

/** 버스 도착 시간 문구 */
export function arrivalText(minutes: number | null, { t }: Translator): string {
  if (minutes == null) return t("live.onItsWay");
  if (minutes <= 1) return t("live.now");
  return t("live.minutes", { n: minutes });
}

export function stopsAwayText(n: number | null, { tn }: Translator): string {
  if (n == null) return "";
  return tn("live.stopsAway", n);
}

/**
 * 고른 언어 이름 (한국어 이름) — 고른 언어 이름이 없으면 한국어만.
 * 한국어 화면에서는 서버가 두 칸에 같은 한국어를 주므로 한 번만 씁니다.
 */
export function bilingual(en: string | null | undefined, ko: string | null | undefined): string {
  if (en && ko && en !== ko) return `${en} (${ko})`;
  return en || ko || "";
}

/** 축척 막대: 90px 안에 들어가는 가장 긴 "깔끔한" 거리와 그 막대 길이(px). */
const SCALE_STEPS = [0.05, 0.1, 0.2, 0.5, 1, 2, 5, 10, 20, 50];
export function scaleBar(kmPerPx: number, tr: Translator, maxPx = 90): { label: string; px: number } {
  let d = SCALE_STEPS[0];
  for (const s of SCALE_STEPS) if (s / kmPerPx <= maxPx) d = s;
  return { label: d < 1 ? tr.t("unit.m", { n: Math.round(d * 1000) }) : tr.t("unit.km", { n: d }), px: d / kmPerPx };
}
