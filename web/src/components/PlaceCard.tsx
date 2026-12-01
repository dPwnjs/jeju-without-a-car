"use client";
// 여행지 카드: 영어 이름(크게) · 한국어 이름과 읽는 법 · 이야기 · 내릴 정류장 · 실시간 버스 · 지도 앱으로 넘기기.
import { useState } from "react";
import { DRAMA_TITLE } from "@/lib/brand";
import { fmtKm, fmtM, walkMinutes } from "@/lib/format";
import { kakaoMapUrl, naverMapUrl } from "@/lib/links";
import type { Place } from "@/lib/types";
import { LiveBuses } from "./LiveBuses";
import { Say } from "./Say";

type Props = {
  place: Place;
  distanceKm: number | null;
  flash: boolean;
  onShowOnMap: (id: string) => void;
  onCopy: (text: string) => void;
  onShowDriver: (ko: string, en: string) => void;
};

const btn = "inline-flex min-h-11 items-center justify-center rounded-[10px] border-[1.5px] border-line px-3.5 py-2 text-[15px] font-semibold";

export function PlaceCard({ place: p, distanceKm, flash, onShowOnMap, onCopy, onShowDriver }: Props) {
  const [live, setLive] = useState(false);
  const s = p.stop;
  return (
    <article
      id={`place-${p.id}`}
      className={`mb-[18px] scroll-mt-4 overflow-hidden rounded-2xl border border-line bg-paper ${flash ? "outline-3 outline-offset-2 outline-tangerine" : ""}`}
    >
      {/* 머리: 버스 정류장 표지판처럼 */}
      <div className="flex flex-col items-start gap-2.5 bg-sign px-[18px] pt-4 pb-3.5 text-sign-ink">
        <div className="min-w-0">
          <h3 className="text-[clamp(26px,7.5vw,36px)] font-extrabold leading-[1.1]" style={{ fontStretch: "80%" }}>
            {p.name_en}
          </h3>
          <div className="mt-1 text-[15px] opacity-80">
            <span className="font-ko break-keep" lang="ko">{p.name_ko}</span>
            <Say text={p.say} className="opacity-90" />
          </div>
        </div>
        <div className="flex items-center gap-2.5">
          <span className="whitespace-nowrap rounded-md border-[1.5px] border-current px-2 py-0.5 text-[13px] font-semibold opacity-85">{p.district}</span>
          {distanceKm != null && <span className="whitespace-nowrap text-sm font-bold">{fmtKm(distanceKm)}</span>}
        </div>
      </div>

      <div className="px-[18px] pt-4 pb-[18px]">
        {p.drama && (
          <span className="mb-2.5 inline-block rounded-md border-[1.5px] border-sea px-2 py-px text-[13px] font-semibold text-sea">📺 {DRAMA_TITLE}</span>
        )}
        <p className="mb-3.5">{p.story}</p>

        <div className="mb-3.5 border-l-4 border-sea bg-sea/8 px-3 py-2.5 text-[15px] leading-snug">
          <div className="text-[13px] font-bold uppercase tracking-wider text-sea">🚌 Get off at</div>
          {s.name_en && <div className="mt-0.5 text-[17px] font-bold">{s.name_en}</div>}
          <div className="text-base font-extrabold">
            <span className="font-ko" lang="ko">{s.name_ko}</span>
            <Say text={s.say} className="text-stone" />
          </div>
          <div className="mt-1 text-stone">
            {s.walk_m != null ? `${fmtM(s.walk_m)} from the stop, about ${walkMinutes(s.walk_m)} min walk` : s.note}
          </div>
          <button
            type="button"
            aria-expanded={live}
            onClick={() => setLive((v) => !v)}
            className={`${btn} mt-2.5 min-h-10 border-sea text-sm text-sea`}
          >
            {live ? "Hide live buses" : "🟢 Live buses at this stop"}
          </button>
          {live && <LiveBuses stationIds={s.ids} />}
        </div>

        <div className="flex flex-wrap gap-2">
          <a className={`${btn} border-tangerine bg-tangerine text-white`} href={naverMapUrl(p.name_ko)} target="_blank" rel="noopener">
            Open in Naver Map
          </a>
          <a className={btn} href={kakaoMapUrl(p.name_ko)} target="_blank" rel="noopener">Open in KakaoMap</a>
          <button type="button" className={btn} onClick={() => onShowOnMap(p.id)}>Show on map</button>
          <button type="button" className={btn} onClick={() => onCopy(p.name_ko)}>Copy Korean name</button>
          <button type="button" className={btn} onClick={() => onCopy(s.name_ko)}>Copy stop name</button>
          <button type="button" className={btn} onClick={() => onShowDriver(p.name_ko, p.name_en)}>Show the driver</button>
        </div>
      </div>
    </article>
  );
}
