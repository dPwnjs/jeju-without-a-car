// 지도 보기 범위(viewBox) 계산 — 화면 없이 테스트할 수 있게 순수 함수로 뺐습니다.
import { MAP_H, MAP_W } from "./coast";

export type View = { x: number; y: number; w: number; h: number };
export const FULL: View = { x: 0, y: 0, w: MAP_W, h: MAP_H };
const MIN_W = MAP_W / 40; // 가장 크게 확대했을 때 폭 (약 2km)

/** 너무 확대·축소하거나 섬 밖으로 멀리 나가지 않게 맞춥니다. */
export function clampView(v: View): View {
  let { x, y, w, h } = v;
  if (w > MAP_W) return FULL;
  if (w < MIN_W) {
    const cx = x + w / 2, cy = y + h / 2;
    w = MIN_W; h = (MIN_W * MAP_H) / MAP_W; x = cx - w / 2; y = cy - h / 2;
  }
  x = Math.min(Math.max(x, -w / 2), MAP_W - w / 2);
  y = Math.min(Math.max(y, -h / 2), MAP_H - h / 2);
  return { x, y, w, h };
}

/** (cx, cy) 를 중심으로 s 배 (s<1 이면 확대). */
export function zoomAt(v: View, cx: number, cy: number, s: number): View {
  return clampView({ x: cx - (cx - v.x) * s, y: cy - (cy - v.y) * s, w: v.w * s, h: v.h * s });
}

export function centerOn(x: number, y: number, w: number): View {
  const h = (w * MAP_H) / MAP_W;
  return clampView({ x: x - w / 2, y: y - h / 2, w, h });
}

/** 점들이 모두 보이는 범위. 점이 없으면 섬 전체. */
export function fitPoints(points: [number, number][], pad = 40): View {
  if (!points.length) return FULL;
  const xs = points.map((p) => p[0]), ys = points.map((p) => p[1]);
  const x0 = Math.min(...xs), x1 = Math.max(...xs), y0 = Math.min(...ys), y1 = Math.max(...ys);
  let w = Math.max(x1 - x0 + pad * 2, MAP_W / 8);
  let h = Math.max(y1 - y0 + pad * 2, MAP_H / 8);
  if (w / h > MAP_W / MAP_H) h = (w * MAP_H) / MAP_W;
  else w = (h * MAP_W) / MAP_H;
  return clampView({ x: (x0 + x1) / 2 - w / 2, y: (y0 + y1) / 2 - h / 2, w, h });
}

type Label = { id: string; x: number; y: number; text: string; priority: boolean };

// 한글 · 한자 · 가나 · 전각 글자. 13px 글자에서 한 자가 약 13px(라틴 글자는 약 7.4px)이라 따로 셉니다.
const WIDE = /[\u1100-\u11ff\u2e80-\u9fff\uac00-\ud7af\uf900-\ufaff\uff00-\uff60\uffe0-\uffe6]/;

/** 13px 이름표 글자의 폭 어림(화면 px). 고른 언어의 이름이 오므로 글자 종류에 따라 다르게 셉니다. */
export function labelWidth(text: string): number {
  let w = 0;
  for (const ch of text) w += WIDE.test(ch) ? 13 : 7.4;
  return w;
}

/** 겹치지 않는 이름표만 고릅니다. 우선(선택된 곳)부터 자리를 잡습니다. u = 화면 1px 당 지도 단위. */
export function visibleLabels(labels: Label[], u: number): Set<string> {
  const taken: number[][] = [];
  const shown = new Set<string>();
  const ordered = [...labels].sort((a, b) => Number(b.priority) - Number(a.priority));
  for (const l of ordered) {
    const box = [l.x + 9 * u, l.y - 9 * u, l.x + (13 + labelWidth(l.text)) * u, l.y + 9 * u];
    if (taken.some((b) => box[0] < b[2] && box[2] > b[0] && box[1] < b[3] && box[3] > b[1])) continue;
    taken.push(box);
    shown.add(l.id);
  }
  return shown;
}
