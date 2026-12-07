"use client";
// 여행지 카드: 고른 언어 이름(크게) · 한국어 이름과 읽는 법 · 이야기 · 내릴 정류장 · 실시간 버스 · 지도 앱으로 넘기기.
import { useState } from "react";
import { useT } from "@/hooks/useLanguage";
import { fmtKm, fmtM, walkMinutes } from "@/lib/format";
import { kakaoMapUrl, naverMapUrl } from "@/lib/links";
import type { Photo, Place } from "@/lib/types";
import { LiveBuses } from "./LiveBuses";
import { Say } from "./Say";

type Props = {
  place: Place;
  distanceKm: number | null;
  flash: boolean;
  onShowOnMap: (id: string) => void;
  onCopy: (text: string) => void;
  onShowDriver: (ko: string, en: string) => void;
  /** 사용자가 고른 드라마의 촬영지일 때만 그 드라마 이름(lib/dramaFilter dramaBadge). */
  dramaTitle: string | null;
};

const btn = "inline-flex min-h-11 items-center justify-center rounded-[10px] border-[1.5px] border-line px-3.5 py-2 text-[15px] font-semibold";

export function PlaceCard({ place: p, distanceKm, flash, onShowOnMap, onCopy, onShowDriver, dramaTitle }: Props) {
  const [live, setLive] = useState(false);
  const [actions, setActions] = useState(false);
  // 지도에서 "Read about it" 으로 고른 여행지는 바로 펼쳐 둡니다.
  // (effect 대신 렌더 중에 이전 값과 비교하는 React 권장 방식)
  const [prevFlash, setPrevFlash] = useState(flash);
  if (flash !== prevFlash) {
    setPrevFlash(flash);
    if (flash) setActions(true);
  }
  const tr = useT();
  const { t } = tr;
  const s = p.stop;
  return (
    <article
      id={`place-${p.id}`}
      className={`mb-[18px] scroll-mt-4 overflow-hidden rounded-2xl border border-line bg-paper ${flash ? "outline-3 outline-offset-2 outline-tangerine" : ""}`}
    >
      {/* 머리: 버스 정류장 표지판처럼 */}
      {/* 서버 글(이름 · 이야기 · 안내)은 번역이 없으면 영어로 오므로 dir="auto" 로 글자에 맞는 방향을 고르게 합니다(아랍어 화면). */}
      <div className="flex flex-col items-start gap-2.5 bg-sign px-[18px] pt-4 pb-3.5 text-sign-ink">
        <div className="min-w-0">
          <h3 dir="auto" className="text-[clamp(26px,7.5vw,36px)] font-extrabold leading-[1.1]" style={{ fontStretch: "80%" }}>
            {p.name_en}
          </h3>
          {p.name_ko !== p.name_en && (
            <div className="mt-1 text-[15px] opacity-80">
              <span className="font-ko break-keep" lang="ko">{p.name_ko}</span>
              <Say text={p.say} className="opacity-90" />
            </div>
          )}
        </div>
        <div className="flex items-center gap-2.5">
          <span className="whitespace-nowrap rounded-md border-[1.5px] border-current px-2 py-0.5 text-[13px] font-semibold opacity-85">{p.district}</span>
          {distanceKm != null && <span className="whitespace-nowrap text-sm font-bold">{fmtKm(distanceKm, tr)}</span>}
        </div>
      </div>

      {p.photo && <PlacePhoto key={p.photo.url} photo={p.photo} alt={p.name_en} />}

      <div className="px-[18px] pt-4 pb-[18px]">
        {dramaTitle && (
          <span dir="auto" className="mb-2.5 inline-block rounded-md border-[1.5px] border-sea px-2 py-px text-[13px] font-semibold text-sea">📺 {dramaTitle}</span>
        )}
        <p dir="auto" className="mb-3.5">{p.story}</p>

        <div className="mb-3.5 border-s-4 border-sea bg-sea/8 px-3 py-2.5 text-[15px] leading-snug">
          <div className="text-[13px] font-bold uppercase tracking-wider text-sea">{t("card.getOffAt")}</div>
          {s.name_en && s.name_en !== s.name_ko && <div dir="auto" className="mt-0.5 text-[17px] font-bold">{s.name_en}</div>}
          <div className="text-base font-extrabold">
            <span className="font-ko" lang="ko">{s.name_ko}</span>
            <Say text={s.say} className="text-stone" />
          </div>
          <div className="mt-1 text-stone">
            {s.walk_m != null ? t("card.walk", { dist: fmtM(s.walk_m, tr), min: walkMinutes(s.walk_m) }) : <span dir="auto">{s.note}</span>}
          </div>
          <button
            type="button"
            aria-expanded={live}
            onClick={() => setLive((v) => !v)}
            className={`${btn} mt-2.5 min-h-10 border-sea text-sm text-sea`}
          >
            {live ? t("card.liveHide") : t("card.liveShow")}
          </button>
          {live && <LiveBuses stationIds={s.ids} />}
        </div>

        {/* 버튼 6개를 모든 카드에 펼치면 목록이 너무 길어져서, 고른 여행지에서만 펼칩니다. */}
        <button
          type="button"
          aria-expanded={actions}
          aria-controls={`actions-${p.id}`}
          onClick={() => setActions((v) => !v)}
          className={`${btn} w-full border-tangerine text-tangerine`}
        >
          {actions ? `${t("card.actionsHide")} ▴` : `${t("card.actionsShow")} ▾`}
        </button>
        {actions && (
        <div id={`actions-${p.id}`} className="mt-2 flex flex-wrap gap-2">
          <a className={`${btn} border-tangerine bg-tangerine text-white`} href={naverMapUrl(p.name_ko)} target="_blank" rel="noopener">
            {t("card.naver")}
          </a>
          <a className={btn} href={kakaoMapUrl(p.name_ko)} target="_blank" rel="noopener">{t("card.kakao")}</a>
          <button type="button" className={btn} onClick={() => onShowOnMap(p.id)}>{t("card.showOnMap")}</button>
          <button type="button" className={btn} onClick={() => onCopy(p.name_ko)}>{t("card.copyName")}</button>
          <button type="button" className={btn} onClick={() => onCopy(s.name_ko)}>{t("card.copyStop")}</button>
          <button type="button" className={btn} onClick={() => onShowDriver(p.name_ko, p.name_en)}>{t("card.driver")}</button>
        </div>
        )}
      </div>
    </article>
  );
}

/** 여행지 사진 1장 + 사진 위 오른쪽(끝) 아래에 아주 작은 출처. 주소만 저장하는 사진이라 원래 사이트가 지우면 깨지므로,
 *  못 불러오면 사진 자리를 통째로 숨깁니다. next/image 는 호스트를 미리 적어야 해서 <img> 를 씁니다. */
function PlacePhoto({ photo, alt }: { photo: Photo; alt: string }) {
  const [broken, setBroken] = useState(false);
  if (broken) return null;
  return (
    <figure className="relative m-0">
      {/* eslint-disable-next-line @next/next/no-img-element */}
      <img src={photo.url} alt={alt} loading="lazy" onError={() => setBroken(true)} className="block aspect-[16/9] w-full object-cover" />
      {/* dir="auto" 는 안쪽 글자에만: figcaption 에 달면 끝(end) 위치가 글자 방향을 따라가 아랍어 화면에서도 오른쪽에 붙음 */}
      <figcaption className="absolute end-1.5 bottom-1.5 max-w-[calc(100%-12px)] truncate rounded bg-photo-scrim px-1.5 py-px text-[10px] leading-[1.4] text-photo-ink">
        <span dir="auto">
          {photo.credit} · {photo.license}
        </span>
      </figcaption>
    </figure>
  );
}
