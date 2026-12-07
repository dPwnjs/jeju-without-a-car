"use client";
// 제주 지도. OpenStreetMap 자료를 OpenFreeMap 이 무료로 내주는 벡터 지도(positron, 어두운 화면은 dark)를
// MapLibre 로 그립니다. 끌기 · 확대는 MapLibre 가 하고, 카메라 계산은 lib/mapCamera.ts(테스트 있음)에 있습니다.
// 핀 · 정류장 · 걷는 길 · 내 위치는 지도 위 층(layer)으로 그려서 지도와 함께 움직입니다.
import "maplibre-gl/dist/maplibre-gl.css";
import type { GeoJSONSource, Map as MlMap } from "maplibre-gl";
import { useEffect, useMemo, useRef, useState } from "react";
import { useLanguage, useT } from "@/hooks/useLanguage";
import { scaleBar } from "@/lib/format";
import { JEJU_BOUNDS, MAX_BOUNDS, POINT_ZOOM, centerAt, fitLatLngs, kmPerPx, type Camera } from "@/lib/mapCamera";
import { labelField } from "@/lib/mapLabels";
import type { LatLng, NearStop, Place } from "@/lib/types";

/** 바깥에서 "여기를 보여 줘"라고 할 때 쓰는 요청. n 이 바뀔 때마다 한 번 움직입니다. */
export type FocusRequest =
  | { kind: "all" }
  | { kind: "places"; ids: string[] }
  | { kind: "place"; id: string }
  | { kind: "point"; at: LatLng };
export type MapFocus = FocusRequest & { n: number };

const STYLE = (dark: boolean) => `https://tiles.openfreemap.org/styles/${dark ? "dark" : "positron"}`;
const DARK = "(prefers-color-scheme: dark)";
// MapLibre 공식 예제가 쓰는 판(0.3.0). 1.x 는 아직 MapLibre 가 권하지 않음.
const RTL_PLUGIN = "https://unpkg.com/@mapbox/mapbox-gl-rtl-text@0.3.0/dist/mapbox-gl-rtl-text.js";

/** 요청 → 카메라 */
function cameraFor(req: FocusRequest, zoom: number, byId: Map<string, Place>): Camera {
  switch (req.kind) {
    case "all":
      return { kind: "bounds", bounds: JEJU_BOUNDS };
    case "places":
      return fitLatLngs(req.ids.flatMap((id) => byId.get(id) ?? []), zoom);
    case "place": {
      const p = byId.get(req.id);
      return fitLatLngs(p ? [p] : [], zoom);
    }
    case "point":
      return centerAt(req.at, POINT_ZOOM);
  }
}

function move(map: MlMap, cam: Camera, animate = true) {
  if (cam.kind === "bounds") map.fitBounds(cam.bounds, { padding: 36, maxZoom: 14, animate });
  else map.easeTo({ center: cam.center, zoom: cam.zoom, animate });
}

/** 색은 globals.css 의 토큰 한 곳에서 가져옵니다(어두운 화면이면 값이 바뀜). */
function color(name: string) {
  return getComputedStyle(document.documentElement).getPropertyValue(`--color-${name}`).trim() || "#888";
}

type Props = {
  places: Place[];
  shownIds: Set<string>; // 필터에 맞는 곳 (나머지는 흐리게)
  dramaIds: Set<string>; // 고른 드라마의 촬영지(바다색 핀). 드라마를 고르지 않으면 비어 있음
  selectedId: string | null;
  onSelect: (id: string) => void;
  me: LatLng | null;
  myStop: NearStop | null;
  focus: MapFocus;
};

const point = (p: LatLng, props: Record<string, unknown> = {}) => ({
  type: "Feature" as const,
  properties: props,
  geometry: { type: "Point" as const, coordinates: [p.lng, p.lat] },
});
const collection = (features: unknown[]) => ({ type: "FeatureCollection", features }) as GeoJSON.FeatureCollection;

export default function JejuMap({ places, shownIds, dramaIds, selectedId, onSelect, me, myStop, focus }: Props) {
  const tr = useT();
  const { t } = tr;
  const { lang } = useLanguage();
  const boxRef = useRef<HTMLDivElement>(null);
  const mapRef = useRef<MlMap | null>(null);
  const [ready, setReady] = useState(0); // 지도 스타일이 (다시) 준비될 때마다 1씩 늘어 층을 다시 채웁니다
  const [failed, setFailed] = useState(false);
  const [scale, setScale] = useState({ label: "", px: 0 });

  const byId = useMemo(() => new Map(places.map((p) => [p.id, p])), [places]);
  const onSelectRef = useRef(onSelect);
  useEffect(() => {
    onSelectRef.current = onSelect;
  }, [onSelect]);
  const trRef = useRef(tr);
  useEffect(() => {
    trRef.current = tr;
  }, [tr]);

  // ---- 지도 만들기(한 번) ----
  useEffect(() => {
    let cancelled = false;
    let map: MlMap | undefined;
    const mq = window.matchMedia(DARK);
    // maplibre-gl 은 브라우저에서만 돌아서, 서버에서 그릴 때 불러오지 않도록 여기서 불러옵니다.
    import("maplibre-gl").then(({ Map: MapCtor, AttributionControl, getRTLTextPluginStatus, setRTLTextPlugin }) => {
      // 아랍어 지명은 글자를 잇고 오른쪽→왼쪽으로 놓는 플러그인이 있어야 바르게 그려집니다.
      // 지도에 아랍어 글자가 처음 나올 때만 받습니다(lazy). 한 번만 등록할 수 있어 상태를 봅니다.
      if (getRTLTextPluginStatus() === "unavailable") {
        setRTLTextPlugin(RTL_PLUGIN, true).catch((e) => console.warn("아랍어 지도 글자 플러그인 실패", e));
      }
      if (cancelled || !boxRef.current) return;
      map = new MapCtor({
        container: boxRef.current,
        style: STYLE(mq.matches),
        bounds: JEJU_BOUNDS,
        fitBoundsOptions: { padding: 16 },
        maxBounds: MAX_BOUNDS,
        attributionControl: false,
        dragRotate: false,
        pitchWithRotate: false,
        touchPitch: false,
      });
      map.touchZoomRotate.disableRotation();
      // OpenStreetMap 이용 조건: 출처를 꼭 보여 줍니다.
      map.addControl(new AttributionControl({ compact: true }), "top-right");
      mapRef.current = map;

      const updateScale = () => {
        const m = mapRef.current!;
        setScale(scaleBar(kmPerPx(m.getCenter().lat, m.getZoom()), trRef.current));
      };
      map.on("move", updateScale);
      // 출처 상자가 펼쳐진 채로 시작하면 위쪽 핀을 가려서, 처음 다 그린 뒤 ⓘ 단추로 접어 둡니다(누르면 펼쳐짐).
      // (자료가 들어올 때마다 다시 펼쳐지므로 style.load 가 아니라 idle 에서)
      map.once("idle", () =>
        boxRef.current?.querySelector(".maplibregl-ctrl-attrib")?.classList.remove("maplibregl-compact-show"),
      );
      map.on("style.load", () => {
        addLayers(map!);
        updateScale();
        setReady((n) => n + 1);
      });
      map.on("error", (e) => {
        // 지도 서버에 닿지 못해도 핀은 보이도록 배경만 남깁니다.
        if (!map!.isStyleLoaded()) setFailed(true);
        console.warn("지도 불러오기 실패", e.error);
      });
      map.on("click", "pins", (e) => {
        const id = e.features?.[0]?.properties?.id;
        if (typeof id === "string") onSelectRef.current(id);
      });
      map.on("mouseenter", "pins", () => (map!.getCanvas().style.cursor = "pointer"));
      map.on("mouseleave", "pins", () => (map!.getCanvas().style.cursor = ""));
    });
    // 어두운 화면으로 바뀌면 지도 그림도 바꿉니다(층은 style.load 에서 다시 얹음).
    const onScheme = () => mapRef.current?.setStyle(STYLE(mq.matches));
    mq.addEventListener("change", onScheme);
    return () => {
      cancelled = true;
      mq.removeEventListener("change", onScheme);
      map?.remove();
      mapRef.current = null;
    };
  }, []);

  // ---- 층 데이터 채우기 ----
  useEffect(() => {
    const map = mapRef.current;
    if (!map || !ready) return;
    const selected = selectedId ? byId.get(selectedId) ?? null : null;
    const set = (id: string, data: GeoJSON.FeatureCollection) => (map.getSource(id) as GeoJSONSource | undefined)?.setData(data);
    set(
      "pins",
      collection(
        places.map((p) =>
          point(p, {
            id: p.id,
            name: p.name_en,
            dim: !shownIds.has(p.id),
            sel: p.id === selectedId,
            drama: dramaIds.has(p.id),
          }),
        ),
      ),
    );
    set(
      "walk",
      collection(
        selected && selected.stop.walk_m != null
          ? [{ type: "Feature", properties: {}, geometry: { type: "LineString", coordinates: [[selected.stop.lng, selected.stop.lat], [selected.lng, selected.lat]] } }]
          : [],
      ),
    );
    set("stops", collection([...(selected ? [point(selected.stop)] : []), ...(myStop ? [point(myStop)] : [])]));
    set("me", collection(me ? [point(me)] : []));
  }, [ready, places, shownIds, dramaIds, selectedId, byId, me, myStop]);

  // ---- 바탕 지도 글자를 고른 언어로(스타일을 다시 불러오면 ready 가 바뀌어 다시 적용) ----
  useEffect(() => {
    const map = mapRef.current;
    if (!map || !ready) return;
    const field = labelField(lang);
    for (const layer of map.getStyle().layers) {
      if (layer.type !== "symbol" || OUR_LAYERS.has(layer.id)) continue;
      const cur = map.getLayoutProperty(layer.id, "text-field");
      // 이름을 쓰는 글자만 바꿉니다(도로 번호 같은 ref 표지는 그대로).
      if (cur && JSON.stringify(cur).includes("name")) map.setLayoutProperty(layer.id, "text-field", field);
    }
  }, [ready, lang]);

  // 축척 글자(km · m)도 언어를 바꾸면 바로 다시 씁니다(지도를 움직일 때만 바뀌던 문제).
  useEffect(() => {
    const map = mapRef.current;
    if (map && ready) setScale(scaleBar(kmPerPx(map.getCenter().lat, map.getZoom()), tr));
  }, [ready, tr]);

  // ---- 바깥의 요청(필터, "Show on map", 내 위치)이 오면 카메라 옮기기 ----
  const seenFocus = useRef(focus.n);
  useEffect(() => {
    const map = mapRef.current;
    if (!map || !ready || focus.n === seenFocus.current) return;
    seenFocus.current = focus.n;
    move(map, cameraFor(focus, map.getZoom(), byId));
  }, [focus, ready, byId]);

  // 단추: +1 · −1 확대, 0 은 섬 전체
  const press = (d: number) => {
    const map = mapRef.current;
    if (!map) return;
    if (d === 0) move(map, { kind: "bounds", bounds: JEJU_BOUNDS });
    else map.easeTo({ zoom: map.getZoom() + d });
  };

  return (
    // 지도는 실제 땅 모양이라 아랍어(오른쪽→왼쪽) 화면에서도 뒤집지 않습니다. 단추 · 축척 자리도 그대로 둡니다.
    <div dir="ltr" className="relative overflow-hidden rounded-2xl border border-line bg-water">
      <div ref={boxRef} role="region" aria-label={t("map.aria")} className="h-[min(62vh,520px)] min-h-[300px] w-full" />
      {failed && <div className="pointer-events-none absolute inset-0 bg-water" aria-hidden />}

      <div className="absolute bottom-2.5 left-2.5 flex gap-1.5">
        {(
          [
            [t("map.zoomIn"), "+", 1],
            [t("map.zoomOut"), "−", -1],
            [t("map.whole"), "⤢", 0],
          ] as const
        ).map(([label, text, d]) => (
          <button
            key={label}
            type="button"
            aria-label={label}
            onClick={() => press(d)}
            className="h-[38px] w-[38px] rounded-lg border border-line bg-paper text-xl font-bold text-basalt"
          >
            {text}
          </button>
        ))}
      </div>

      {/* 축척: 막대 길이가 실제 거리 */}
      {scale.px > 0 && (
        <div className="pointer-events-none absolute bottom-3 right-3 flex flex-col items-end gap-0.5 text-xs font-bold text-basalt" aria-hidden>
          <span style={{ textShadow: "0 0 3px var(--color-paper), 0 0 3px var(--color-paper)" }}>{scale.label}</span>
          <i className="block h-[7px] border-2 border-t-0 border-basalt" style={{ width: scale.px }} />
        </div>
      )}
    </div>
  );
}

const OUR_LAYERS = new Set(["walk", "stops", "pins", "pin-labels", "me-halo", "me"]);

/** 지도 위 층(비어 있는 채로 만들고, 데이터는 effect 에서 채움). 그리는 순서: 걷는 길 → 정류장 → 핀 → 이름 → 내 위치 */
function addLayers(map: MlMap) {
  const empty = collection([]);
  for (const id of ["walk", "stops", "pins", "me"]) map.addSource(id, { type: "geojson", data: empty });
  const [tangerine, sea, basalt, paper, me] = ["tangerine", "sea", "basalt", "paper", "me"].map(color);

  map.addLayer({
    id: "walk",
    type: "line",
    source: "walk",
    paint: { "line-color": sea, "line-width": 2.5, "line-dasharray": [2, 1.6] },
  });
  map.addLayer({
    id: "stops",
    type: "circle",
    source: "stops",
    paint: { "circle-radius": 5, "circle-color": paper, "circle-stroke-color": sea, "circle-stroke-width": 2.5 },
  });
  map.addLayer({
    id: "pins",
    type: "circle",
    source: "pins",
    paint: {
      "circle-radius": ["case", ["get", "sel"], 9, 7],
      "circle-color": ["case", ["get", "sel"], basalt, ["get", "drama"], sea, tangerine],
      "circle-stroke-color": paper,
      "circle-stroke-width": 2,
      "circle-opacity": ["case", ["get", "dim"], 0.18, 1],
      "circle-stroke-opacity": ["case", ["get", "dim"], 0.18, 1],
    },
  });
  // 이름은 가까이 볼 때(또는 고른 곳)만. 겹치면 MapLibre 가 알아서 뺍니다(고른 곳이 먼저).
  map.addLayer({
    id: "pin-labels",
    type: "symbol",
    source: "pins",
    filter: ["all", ["!", ["get", "dim"]], ["any", ["get", "sel"], [">=", ["zoom"], 10.5]]],
    layout: {
      "text-field": ["get", "name"],
      "text-font": ["Noto Sans Bold"],
      "text-size": 13,
      "text-anchor": "left",
      "text-offset": [0.9, 0],
      "text-optional": true,
      "symbol-sort-key": ["case", ["get", "sel"], 0, 1],
    },
    paint: { "text-color": basalt, "text-halo-color": paper, "text-halo-width": 2 },
  });
  map.addLayer({
    id: "me-halo",
    type: "circle",
    source: "me",
    paint: { "circle-radius": 16, "circle-color": me, "circle-opacity": 0.18 },
  });
  map.addLayer({
    id: "me",
    type: "circle",
    source: "me",
    paint: { "circle-radius": 6, "circle-color": me, "circle-stroke-color": "#fff", "circle-stroke-width": 2.5 },
  });
}
