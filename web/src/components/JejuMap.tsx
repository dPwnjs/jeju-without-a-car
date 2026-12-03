"use client";
// 제주 지도(SVG). 끌어서 옮기고, 두 손가락이나 +·− 로 확대합니다.
// 지도 그림은 lib/coast.ts, 보기 범위 계산은 lib/mapView.ts(테스트 있음)에 있습니다.
import { useEffect, useMemo, useRef, useState, type PointerEvent as RPointerEvent, type WheelEvent } from "react";
import { useT } from "@/hooks/useLanguage";
import { JEJU_CITY_PATH, MAP_H, MAP_W, SEOGWIPO_PATH } from "@/lib/coast";
import { scaleBar } from "@/lib/format";
import { KM_PER_UNIT, project } from "@/lib/geo";
import { FULL, centerOn, clampView, fitPoints, visibleLabels, zoomAt, type View } from "@/lib/mapView";
import type { LatLng, NearStop, Place } from "@/lib/types";

/** 바깥에서 "여기를 보여 줘"라고 할 때 쓰는 요청. n 이 바뀔 때마다 한 번 움직입니다. */
export type FocusRequest =
  | { kind: "all" }
  | { kind: "places"; ids: string[] }
  | { kind: "place"; id: string }
  | { kind: "point"; at: LatLng };
export type MapFocus = FocusRequest & { n: number };

/** 요청 → 새 보기 범위 */
function viewFor(req: FocusRequest, current: View, byId: Map<string, Place>): View {
  switch (req.kind) {
    case "all":
      return FULL;
    case "places":
      return fitPoints(req.ids.flatMap((id) => { const p = byId.get(id); return p ? [project(p)] : []; }));
    case "place": {
      const p = byId.get(req.id);
      return p ? centerOn(...project(p), Math.min(current.w, MAP_W / 9)) : current;
    }
    case "point":
      return centerOn(...project(req.at), MAP_W / 2.2);
  }
}

type Props = {
  places: Place[];
  shownIds: Set<string>; // 필터에 맞는 곳 (나머지는 흐리게)
  selectedId: string | null;
  onSelect: (id: string) => void;
  me: LatLng | null;
  myStop: NearStop | null;
  focus: MapFocus;
};

export default function JejuMap({ places, shownIds, selectedId, onSelect, me, myStop, focus }: Props) {
  const tr = useT();
  const { t } = tr;
  const svgRef = useRef<SVGSVGElement>(null);
  const [view, setView] = useState<View>(FULL);
  const [widthPx, setWidthPx] = useState(360);

  // 화면 폭이 바뀌면 핀 크기 계산에 쓰는 값도 바꿉니다.
  useEffect(() => {
    const el = svgRef.current;
    if (!el) return;
    const ro = new ResizeObserver(() => setWidthPx(el.clientWidth || 360));
    ro.observe(el);
    return () => ro.disconnect();
  }, []);

  const byId = useMemo(() => new Map(places.map((p) => [p.id, p])), [places]);

  // 바깥의 요청(필터, "Show on map", 내 위치)이 새로 오면 그리는 중에 바로 보기 범위를 바꿉니다.
  // (effect 에서 바꾸면 한 번 더 그려야 해서, React 가 권하는 "props 가 바뀌면 state 맞추기" 방식)
  const [seenFocus, setSeenFocus] = useState(focus.n);
  if (focus.n !== seenFocus) {
    setSeenFocus(focus.n);
    setView(viewFor(focus, view, byId));
  }

  const u = view.w / widthPx; // 화면 1px 이 지도에서 몇 칸인지
  const zoomedIn = view.w < MAP_W * 0.5;
  const selected = selectedId ? byId.get(selectedId) ?? null : null;

  const pins = places.map((p) => {
    const [x, y] = project(p);
    return { p, x, y, dim: !shownIds.has(p.id), sel: p.id === selectedId };
  });
  const labelIds = visibleLabels(
    pins.filter((q) => (zoomedIn || q.sel) && !q.dim).map((q) => ({ id: q.p.id, x: q.x, y: q.y, text: q.p.name_en, priority: q.sel })),
    u,
  );
  const scale = scaleBar(u * KM_PER_UNIT, tr);

  // ---- 끌기 · 두 손가락 확대 ----
  const pointers = useRef(new Map<number, { x: number; y: number }>());
  const pinch = useRef<{ d: number; w: number } | null>(null);
  const moved = useRef(false);

  const toMap = (cx: number, cy: number): [number, number] => {
    const r = svgRef.current!.getBoundingClientRect();
    return [view.x + ((cx - r.left) / r.width) * view.w, view.y + ((cy - r.top) / r.height) * view.h];
  };
  const onDown = (e: RPointerEvent<SVGSVGElement>) => {
    pointers.current.set(e.pointerId, { x: e.clientX, y: e.clientY });
    if (pointers.current.size === 1) moved.current = false;
    if (pointers.current.size === 2) {
      const [a, b] = [...pointers.current.values()];
      pinch.current = { d: Math.hypot(a.x - b.x, a.y - b.y), w: view.w };
      moved.current = true;
    }
  };
  const onMove = (e: RPointerEvent<SVGSVGElement>) => {
    const prev = pointers.current.get(e.pointerId);
    if (!prev) return;
    const cur = { x: e.clientX, y: e.clientY };
    if (!moved.current && Math.abs(cur.x - prev.x) + Math.abs(cur.y - prev.y) > 3) {
      moved.current = true;
      svgRef.current?.setPointerCapture(e.pointerId);
    }
    pointers.current.set(e.pointerId, cur);
    if (pointers.current.size === 1 && moved.current) {
      const r = svgRef.current!.getBoundingClientRect();
      setView((v) => clampView({ ...v, x: v.x - ((cur.x - prev.x) / r.width) * v.w, y: v.y - ((cur.y - prev.y) / r.height) * v.h }));
    } else if (pointers.current.size === 2 && pinch.current) {
      const [a, b] = [...pointers.current.values()];
      const d = Math.max(1, Math.hypot(a.x - b.x, a.y - b.y));
      const [cx, cy] = toMap((a.x + b.x) / 2, (a.y + b.y) / 2);
      setView((v) => zoomAt(v, cx, cy, (pinch.current!.w * pinch.current!.d) / d / v.w));
    }
  };
  const onUp = (e: RPointerEvent<SVGSVGElement>) => {
    pointers.current.delete(e.pointerId);
    if (pointers.current.size < 2) pinch.current = null;
  };
  const onWheel = (e: WheelEvent<SVGSVGElement>) => {
    const [cx, cy] = toMap(e.clientX, e.clientY);
    setView((v) => zoomAt(v, cx, cy, e.deltaY > 0 ? 1.2 : 1 / 1.2));
  };
  // 페이지가 같이 스크롤되지 않게 휠을 막습니다(React 의 onWheel 은 passive 라 여기서 막음).
  useEffect(() => {
    const el = svgRef.current;
    if (!el) return;
    const stop = (e: globalThis.WheelEvent) => e.preventDefault();
    el.addEventListener("wheel", stop, { passive: false });
    return () => el.removeEventListener("wheel", stop);
  }, []);

  const zoomCenter = (s: number) => setView((v) => zoomAt(v, v.x + v.w / 2, v.y + v.h / 2, s));
  const stopMark = (at: LatLng, key: string) => {
    const [x, y] = project(at);
    const sz = 11 * u;
    return <rect key={key} className="map-stop" x={x - sz / 2} y={y - sz / 2} width={sz} height={sz} rx={2.5 * u} />;
  };

  return (
    // 지도는 실제 땅 모양이라 아랍어(오른쪽→왼쪽) 화면에서도 뒤집지 않습니다. 단추 · 축척 자리도 그대로 둡니다.
    <div dir="ltr" className="relative overflow-hidden rounded-2xl border border-line bg-water" style={{ touchAction: "none" }}>
      <svg
        ref={svgRef}
        viewBox={`${view.x} ${view.y} ${view.w} ${view.h}`}
        className="block h-auto min-h-[260px] w-full cursor-grab select-none"
        style={{ aspectRatio: `${MAP_W} / ${MAP_H}` }}
        role="img"
        aria-label={t("map.aria")}
        onPointerDown={onDown}
        onPointerMove={onMove}
        onPointerUp={onUp}
        onPointerCancel={onUp}
        onWheel={onWheel}
      >
        <path className="map-land-jeju" d={JEJU_CITY_PATH} />
        <path className="map-land-seogwipo" d={SEOGWIPO_PATH} />
        {!zoomedIn && (
          <>
            <text className="map-region" x={310} y={190} fontSize={30}>{t("map.regionJeju")}</text>
            <text className="map-region" x={300} y={330} fontSize={30}>{t("map.regionSeogwipo")}</text>
          </>
        )}

        {/* 선택한 곳의 내릴 정류장과 걷는 길 */}
        {selected && selected.stop.walk_m != null && (
          <line className="map-walk" x1={project(selected.stop)[0]} y1={project(selected.stop)[1]} x2={project(selected)[0]} y2={project(selected)[1]} />
        )}
        {selected && stopMark(selected.stop, "sel-stop")}
        {myStop && stopMark(myStop, "my-stop")}

        {pins.map(({ p, x, y, dim, sel }) => (
          <g
            key={p.id}
            role="button"
            tabIndex={0}
            aria-label={p.name_en}
            style={{ cursor: "pointer", opacity: dim ? 0.18 : 1 }}
            onClick={() => !moved.current && onSelect(p.id)}
            onKeyDown={(e) => (e.key === "Enter" || e.key === " ") && (e.preventDefault(), onSelect(p.id))}
          >
            <circle cx={x} cy={y} r={16 * u} fill="transparent" />
            <circle className={`map-pin${p.drama ? " drama" : ""}${sel ? " selected" : ""}`} cx={x} cy={y} r={(sel ? 9 : 7) * u} />
            {labelIds.has(p.id) && (
              <text className="map-label" x={x + 11 * u} y={y + 4.5 * u} fontSize={13 * u} strokeWidth={3.5 * u}>
                {p.name_en}
              </text>
            )}
          </g>
        ))}

        {me && (
          <g>
            <circle className="map-me-halo" cx={project(me)[0]} cy={project(me)[1]} r={16 * u} />
            <circle className="map-me" cx={project(me)[0]} cy={project(me)[1]} r={6 * u} />
          </g>
        )}
      </svg>

      <div className="absolute bottom-2.5 left-2.5 flex gap-1.5">
        {[
          [t("map.zoomIn"), "+", () => zoomCenter(1 / 1.5)],
          [t("map.zoomOut"), "−", () => zoomCenter(1.5)],
          [t("map.whole"), "⤢", () => setView(FULL)],
        ].map(([label, text, fn]) => (
          <button
            key={label as string}
            type="button"
            aria-label={label as string}
            onClick={fn as () => void}
            className="h-[38px] w-[38px] rounded-lg border border-line bg-paper text-xl font-bold text-basalt"
          >
            {text as string}
          </button>
        ))}
      </div>

      {/* 축척: 막대 길이가 실제 거리 */}
      <div className="pointer-events-none absolute bottom-3 right-3 flex flex-col items-end gap-0.5 text-xs font-bold text-basalt" aria-hidden>
        <span style={{ textShadow: "0 0 3px var(--color-paper), 0 0 3px var(--color-paper)" }}>{scale.label}</span>
        <i className="block h-[7px] border-2 border-t-0 border-basalt" style={{ width: scale.px }} />
      </div>
    </div>
  );
}

