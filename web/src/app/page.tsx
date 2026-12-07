"use client";
// 첫 화면 하나에 지도 · 여행지 · 네이버 지도 세팅을 모았습니다.
// 자료는 hooks/ 를 통해서만 받습니다(화면에서 fetch 를 직접 부르지 않음).
import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import JejuMap, { type FocusRequest, type MapFocus } from "@/components/JejuMap";
import { Chat } from "@/components/Chat";
import { DriverScreen } from "@/components/DriverScreen";
import { LanguageBar } from "@/components/LanguageBar";
import { LiveBuses } from "@/components/LiveBuses";
import { PlaceCard } from "@/components/PlaceCard";
import { SetupGuide } from "@/components/SetupGuide";
import { ErrorBox, Loading } from "@/components/States";
import { useDramas } from "@/hooks/useDramas";
import { usePlaces } from "@/hooks/usePlaces";
import { useLanguage, useT } from "@/hooks/useLanguage";
import { useMyLocation } from "@/hooks/useMyLocation";
import { BRAND } from "@/lib/brand";
import { dramaBadge, type Filter, matchesFilter, pickedDrama } from "@/lib/dramaFilter";
import { bilingual, fmtKm, fmtM } from "@/lib/format";
import { km, sortByDistance } from "@/lib/geo";
import { isRtl, type MessageKey } from "@/lib/i18n";
import { naverMapUrl } from "@/lib/links";

const FILTERS: [Filter, MessageKey][] = [
  ["all", "filter.all"],
  ["jeju", "area.jeju"],
  ["seogwipo", "area.seogwipo"],
  ["drama", "filter.drama"],
];
const h2 = "text-[30px] font-extrabold leading-tight";
const narrow = { fontStretch: "75%" } as const;

export default function Home() {
  const { lang, choose: chooseLang } = useLanguage();
  const tr = useT();
  const { t, tn, sentences } = tr;
  const { state, retry } = usePlaces(lang);
  const { state: loc, locate } = useMyLocation(lang);
  const [filter, setFilter] = useState<Filter>("all");
  // 사용자가 고른 드라마 하나. 고른 드라마의 촬영지만 보여 주고 표시합니다(lib/dramaFilter).
  const [dramaId, setDramaId] = useState<string | null>(null);
  const { dramas, retry: retryDramas } = useDramas(lang, filter === "drama");
  const drama = useMemo(() => (dramas.status === "ok" ? pickedDrama(dramas.items, dramaId) : null), [dramas, dramaId]);
  const pickedId = useMemo(() => drama?.id ?? null, [drama]);
  const [selectedId, setSelectedId] = useState<string | null>(null);
  const [focus, setFocus] = useState<MapFocus>({ kind: "all", n: 0 });
  const [flashId, setFlashId] = useState<string | null>(null);
  const [driver, setDriver] = useState<{ ko: string; en: string } | null>(null);
  const [toast, setToast] = useState("");
  const toastTimer = useRef<ReturnType<typeof setTimeout>>(undefined);

  // 글자 모양(한자는 언어마다 다름) · 읽는 기계 · 오른쪽→왼쪽 배치가 고른 언어를 따르게 <html> 에 적습니다.
  // 서버에서 그린 첫 화면은 영어라 layout.tsx 는 en 으로 두고, 브라우저에서 바꿉니다.
  useEffect(() => {
    document.documentElement.lang = lang;
    document.documentElement.dir = isRtl(lang) ? "rtl" : "ltr";
  }, [lang]);

  const places = useMemo(() => (state.status === "ok" ? state.places : []), [state]);
  const me = loc.status === "found" ? loc.me : null;
  const shown = useMemo(() => {
    const list = places.filter((p) => matchesFilter(p, filter, pickedId));
    return me ? sortByDistance(list, me) : list;
  }, [places, filter, me, pickedId]);
  const shownIds = useMemo(() => new Set(shown.map((p) => p.id)), [shown]);
  const dramaIds = useMemo(() => (filter === "drama" ? shownIds : new Set<string>()), [filter, shownIds]);
  const selected = places.find((p) => p.id === selectedId) ?? null;
  const bump = useCallback((f: FocusRequest) => setFocus((old) => ({ ...f, n: old.n + 1 })), []);

  const say = (msg: string) => {
    setToast(msg);
    clearTimeout(toastTimer.current);
    toastTimer.current = setTimeout(() => setToast(""), 2000);
  };
  const copy = async (text: string) => {
    try {
      await navigator.clipboard.writeText(text);
      say(t("copy.done", { text }));
    } catch {
      say(t("copy.failed"));
    }
  };
  const chooseFilter = (f: Filter) => {
    setFilter(f);
    // 드라마는 고른 뒤에 그 촬영지로 옮김(고르기 전에는 섬 전체)
    if (f === "all" || (f === "drama" && !pickedId)) bump({ kind: "all" });
    else bump({ kind: "places", ids: places.filter((p) => matchesFilter(p, f, pickedId)).map((p) => p.id) });
  };
  const chooseDrama = (id: string) => {
    setDramaId(id);
    bump({ kind: "places", ids: places.filter((p) => matchesFilter(p, "drama", id)).map((p) => p.id) });
  };
  const showOnMap = (id: string) => {
    setSelectedId(id);
    bump({ kind: "place", id });
    document.getElementById("map-section")?.scrollIntoView({ behavior: "smooth" });
  };
  const readAbout = () => {
    if (!selected) return;
    if (!matchesFilter(selected, filter, pickedId)) setFilter("all");
    setTimeout(() => {
      document.getElementById(`place-${selected.id}`)?.scrollIntoView({ behavior: "smooth" });
      setFlashId(selected.id);
      setTimeout(() => setFlashId(null), 1600);
    }, 0);
  };
  const onLocate = () => {
    locate();
  };
  // 위치를 새로 받으면 지도를 내 위치로 옮깁니다(제주 안일 때만). 그리는 중에 state 를 맞추는 방식.
  const [seenLoc, setSeenLoc] = useState(loc);
  if (seenLoc !== loc) {
    setSeenLoc(loc);
    if (loc.status === "found" && loc.onIsland) setFocus((old) => ({ kind: "point", at: loc.me, n: old.n + 1 }));
  }

  const nearestPlace = me && places.length ? sortByDistance(places, me)[0] : null;
  const statusText = (() => {
    switch (loc.status) {
      case "finding": return t("locate.finding");
      case "unsupported": return t("locate.unsupported");
      case "blocked": return t("locate.blocked");
      case "failed": return t("locate.failed");
      case "found":
        if (!loc.onIsland) return t("locate.offIsland", { km: Math.round(km(loc.me, { lat: 33.38, lng: 126.55 })) });
        return sentences([
          t("locate.found"),
          loc.stop ? t("locate.nearestStop", { stop: bilingual(loc.stop.name_en, loc.stop.name_ko), dist: fmtM(loc.stop.distance_m, tr) }) : "",
          nearestPlace ? t("locate.closestPlace", { place: nearestPlace.name_en, dist: fmtKm(km(loc.me, nearestPlace), tr) }) : "",
        ]);
      default: return "";
    }
  })();

  return (
    <div className="mx-auto max-w-[760px] px-5">
      <LanguageBar lang={lang} onChange={chooseLang} />
      {/* 언어를 바꿨는데 여행지를 못 받아 앞 언어로 보이는 중: 언어 칸 바로 아래에 알려 줍니다. */}
      {state.status === "ok" && state.stale && (
        <div className="-mx-5 flex flex-wrap items-center gap-3 border-b border-line bg-paper px-5 py-3" role="alert">
          <p className="m-0 min-w-[12em] flex-1 text-[15px]">{t("places.langFailed")}</p>
          <button type="button" onClick={retry} className="min-h-11 rounded-[10px] bg-tangerine px-4 font-semibold text-white">{t("state.tryAgain")}</button>
        </div>
      )}
      <header className="pt-9 pb-9">
        <p className="font-ko m-0 text-[clamp(64px,18vw,128px)] font-extrabold leading-[0.95] tracking-tighter" aria-hidden>
          {BRAND.heroKo[0]}
          <span className="block text-tangerine">{BRAND.heroKo[1]}</span>
        </p>
        <h1 className="mt-[22px] mb-3.5 text-[clamp(30px,7vw,44px)] font-extrabold leading-[1.05]" style={narrow}>{BRAND.name}</h1>
        <p className="max-w-[34em] text-stone">
          {sentences([t("brand.description"), tn("hero.setup", places.length || 26)])}
        </p>
        <div className="mt-5 flex flex-wrap gap-2">
          <a className="inline-flex min-h-11 items-center rounded-[10px] bg-basalt px-3.5 font-semibold text-mist" href="#map-section">{t("hero.seeMap")}</a>
          <a className="inline-flex min-h-11 items-center rounded-[10px] border-[1.5px] border-line px-3.5 font-semibold" href="#setup">{t("hero.setUp")}</a>
        </div>
      </header>

      {state.status === "loading" && <Loading text={t("state.loadingPlaces")} />}
      {state.status === "error" && (
        <ErrorBox message={state.code === 0 ? t("error.unreachable") : t("error.server", { status: state.code })} onRetry={retry} />
      )}

      {state.status === "ok" && (
        <main>
          <section id="map-section" aria-labelledby="map-h" className="py-7">
            <h2 id="map-h" className={h2} style={narrow}>{t("map.title")}</h2>
            <p className="mb-[18px] text-stone">{t("map.help")}</p>

            <div className="mb-3.5 flex flex-wrap gap-2" role="group" aria-label={t("filter.label")}>
              {FILTERS.map(([f, label]) => (
                <button
                  key={f}
                  type="button"
                  aria-pressed={filter === f}
                  onClick={() => chooseFilter(f)}
                  className={`min-h-10 rounded-full border-2 border-basalt px-3.5 text-[15px] font-semibold ${filter === f ? "bg-basalt text-mist" : ""}`}
                >
                  {t(label)}
                </button>
              ))}
            </div>
            {filter === "drama" && (
              <div className="mb-3.5 rounded-2xl border border-line bg-paper p-3">
                {dramas.status === "loading" && <p className="m-0 text-[15px] text-stone" role="status">{t("state.loading")}</p>}
                {dramas.status === "error" && (
                  <p className="m-0 flex flex-wrap items-center gap-3 text-[15px]" role="alert">
                    {t("drama.loadFailed")}
                    <button type="button" onClick={retryDramas} className="min-h-10 rounded-[10px] bg-tangerine px-3.5 font-semibold text-white">{t("state.tryAgain")}</button>
                  </p>
                )}
                {dramas.status === "ok" && dramas.items.length === 0 && <p className="m-0 text-[15px] text-stone">{t("drama.none")}</p>}
                {dramas.status === "ok" && dramas.items.length > 0 && (
                  <>
                    <p id="drama-pick" className="m-0 mb-2 text-[15px] text-stone">{t(drama ? "drama.picked" : "drama.choose")}</p>
                    <div className="flex flex-wrap gap-2" role="group" aria-labelledby="drama-pick">
                      {dramas.items.map((d) => (
                        <button
                          key={d.id}
                          type="button"
                          dir="auto"
                          aria-pressed={d.id === pickedId}
                          onClick={() => chooseDrama(d.id)}
                          className={`min-h-10 rounded-full border-2 border-sea px-3.5 text-[15px] font-semibold ${d.id === pickedId ? "bg-sea text-paper" : "text-sea"}`}
                        >
                          📺 {d.title} <span className="font-normal opacity-80">{d.places}</span>
                        </button>
                      ))}
                    </div>
                  </>
                )}
              </div>
            )}

            <JejuMap
              places={places}
              shownIds={shownIds}
              dramaIds={dramaIds}
              selectedId={selectedId}
              onSelect={setSelectedId}
              me={loc.status === "found" && loc.onIsland ? loc.me : null}
              myStop={loc.status === "found" ? loc.stop : null}
              focus={focus}
            />

            <div className="mt-2.5 flex flex-wrap gap-x-4 gap-y-1 text-sm text-stone">
              <span><i className="me-1.5 inline-block h-3 w-3 rounded-full bg-tangerine align-[-1px]" />{t("legend.place")}</span>
              {drama && filter === "drama" && (
                <span dir="auto"><i className="me-1.5 inline-block h-3 w-3 rounded-full bg-sea align-[-1px]" />{t("legend.drama", { drama: drama.title })}</span>
              )}
              <span><i className="me-1.5 inline-block h-3 w-3 rounded-full bg-me align-[-1px]" />{t("legend.you")}</span>
              <span><i className="me-1.5 inline-block h-3 w-3 rounded-[3px] border-2 border-sea bg-paper align-[-1px]" />{t("legend.stop")}</span>
            </div>

            <button type="button" onClick={onLocate} className="mt-3 inline-flex min-h-11 items-center rounded-[10px] bg-tangerine px-3.5 font-semibold text-white">
              {t("locate.button")}
            </button>
            <p className="mt-2 min-h-[1.4em] text-[15px] text-stone" role="status" aria-live="polite">{statusText}</p>
            {loc.status === "found" && loc.stop && (
              <LiveBuses key={loc.stop.ids.join()} stationIds={loc.stop.ids} title={t("live.title", { stop: bilingual(loc.stop.name_en, loc.stop.name_ko) })} />
            )}

            {selected && (
              <div className="mt-3.5 rounded-2xl border border-line bg-paper px-4 py-3.5" aria-live="polite">
                <div dir="auto" className="text-2xl font-extrabold leading-tight">{selected.name_en}</div>
                <div className="mt-0.5 mb-1 text-[15px] text-stone">
                  {selected.name_ko !== selected.name_en && (
                    <>
                      <span className="font-ko" lang="ko">{selected.name_ko}</span>
                      {t("list.sep")}
                    </>
                  )}
                  {selected.district}
                  {me ? t("list.sep") + fmtKm(km(me, selected), tr) : ""}
                </div>
                <div className="mb-2.5 text-[15px]">
                  {selected.stop.walk_m != null
                    ? t("selected.getOffWalk", { stop: bilingual(selected.stop.name_en, selected.stop.name_ko), dist: fmtM(selected.stop.walk_m, tr) })
                    : t("selected.getOffNote", { stop: bilingual(selected.stop.name_en, selected.stop.name_ko), note: selected.stop.note ?? "" })}
                </div>
                <div className="flex flex-wrap gap-2">
                  <a className="inline-flex min-h-11 items-center rounded-[10px] bg-tangerine px-3.5 font-semibold text-white" href={naverMapUrl(selected.name_ko)} target="_blank" rel="noopener">
                    {t("card.naver")}
                  </a>
                  <button type="button" onClick={readAbout} className="inline-flex min-h-11 items-center rounded-[10px] border-[1.5px] border-line px-3.5 font-semibold">
                    {t("selected.readAbout")}
                  </button>
                </div>
              </div>
            )}
          </section>

          <section id="places" aria-labelledby="places-h" className="py-7">
            <div className="flex flex-wrap items-baseline justify-between gap-3">
              <h2 id="places-h" className={h2} style={narrow}>{t("places.title")}</h2>
              <span className="text-[15px] text-stone">{tn(me ? "places.countNearest" : "places.count", shown.length)}</span>
            </div>
            <p className="mb-[18px] text-stone">{t("places.help")}</p>
            {shown.map((p) => (
              <PlaceCard
                key={p.id}
                place={p}
                distanceKm={me ? km(me, p) : null}
                flash={flashId === p.id}
                onShowOnMap={showOnMap}
                onCopy={copy}
                onShowDriver={(ko, en) => setDriver({ ko, en })}
                dramaTitle={dramaBadge(p, filter, drama)}
              />
            ))}
          </section>

          <SetupGuide />
        </main>
      )}

      <footer className="mt-3 border-t border-line pt-7 pb-12 text-sm text-stone">{t("brand.credit")}</footer>

      {driver && <DriverScreen ko={driver.ko} en={driver.en} onClose={() => setDriver(null)} />}
      <Chat />
      <div
        role="status"
        aria-live="polite"
        className={`fixed left-1/2 z-30 max-w-[90vw] -translate-x-1/2 rounded-[10px] bg-basalt px-4 py-2.5 text-[15px] text-mist transition-opacity ${toast ? "opacity-100" : "pointer-events-none opacity-0"}`}
        style={{ bottom: "calc(24px + env(safe-area-inset-bottom,0px))" }}
      >
        {toast}
      </div>
    </div>
  );
}
