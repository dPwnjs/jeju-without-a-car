"use client";
// 택시 기사님께 보여 주는 큰 글씨 화면.
import { useEffect, useRef } from "react";
import { useT } from "@/hooks/useLanguage";

export function DriverScreen({ ko, en, onClose }: { ko: string; en: string; onClose: () => void }) {
  const closeRef = useRef<HTMLButtonElement>(null);
  const { t } = useT();
  useEffect(() => {
    closeRef.current?.focus();
    const esc = (e: KeyboardEvent) => e.key === "Escape" && onClose();
    document.addEventListener("keydown", esc);
    return () => document.removeEventListener("keydown", esc);
  }, [onClose]);
  return (
    <div
      role="dialog"
      aria-modal="true"
      aria-labelledby="driver-big"
      className="fixed inset-0 z-20 flex flex-col items-center justify-center bg-sign px-6 text-center text-sign-ink"
      style={{ paddingTop: "calc(24px + env(safe-area-inset-top,0px))", paddingBottom: "calc(24px + env(safe-area-inset-bottom,0px))" }}
    >
      <p className="font-ko mb-3 text-[clamp(22px,6vw,32px)] font-medium" lang="ko">이곳으로 가 주세요</p>
      <p id="driver-big" className="font-ko break-keep text-[clamp(48px,14vw,110px)] font-extrabold leading-[1.05]" lang="ko">{ko}</p>
      <p dir="auto" className="mt-4 mb-8 opacity-75">{en}</p>
      <button ref={closeRef} type="button" onClick={onClose} className="min-h-11 rounded-[10px] border-[1.5px] border-current px-5 font-semibold">
        {t("driver.close")}
      </button>
    </div>
  );
}
