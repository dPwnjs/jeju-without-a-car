"use client";
// 정류장의 실시간 버스 목록. 열 때 받아 오고, Refresh 로 다시 받습니다.
import { useEffect } from "react";
import { useArrivals } from "@/hooks/useArrivals";
import { arrivalText, bilingual, stopsAwayText } from "@/lib/format";

export function LiveBuses({ stationIds, title }: { stationIds: string[]; title?: string }) {
  const { state, load } = useArrivals(stationIds);
  useEffect(() => {
    load();
  }, [load]);

  const foot = (label: string, note = "") => (
    <div className="mt-1.5 flex items-center justify-between gap-2.5 text-[13px] text-stone">
      <span>{note}</span>
      <button type="button" onClick={load} className="py-1.5 font-semibold text-sea">
        {label}
      </button>
    </div>
  );

  return (
    <div className="mt-2.5 text-[15px]" aria-live="polite">
      {title && <p className="mt-1.5 text-stone">{title}</p>}
      {(state.status === "loading" || state.status === "idle") && <p className="mt-1.5 text-stone">Checking live buses…</p>}
      {state.status === "error" && (
        <>
          <p className="mt-1.5 text-stone">Live times aren’t available right now. Check this stop in Naver Map instead.</p>
          {foot("Try again")}
        </>
      )}
      {state.status === "ok" && (
        <>
          {state.data.buses.length === 0 ? (
            <p className="mt-1.5 text-stone">No buses are on their way to this stop right now. Late at night, service may have ended.</p>
          ) : (
            <ul className="mt-1.5">
              {state.data.buses.slice(0, 8).map((b, i) => (
                <li key={i} className="grid grid-cols-[auto_1fr] items-baseline gap-x-3 gap-y-0.5 border-t border-line py-[7px]">
                  <span className="min-w-[2.6em] text-[17px] font-extrabold text-sea">{b.route ?? "Bus"}</span>
                  <span className="font-bold">{arrivalText(b.minutes)}</span>
                  <span className="col-start-2 text-sm leading-snug text-stone">
                    {[stopsAwayText(b.stops_away), b.toward_ko ? `to ${bilingual(b.toward_en, b.toward_ko)}` : "", b.low_floor ? "low-floor" : ""]
                      .filter(Boolean)
                      .join(" · ")}
                  </span>
                </li>
              ))}
            </ul>
          )}
          {foot(
            "Refresh",
            `Updated ${state.at.toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" })} · Jeju Bus Information System`,
          )}
        </>
      )}
    </div>
  );
}
