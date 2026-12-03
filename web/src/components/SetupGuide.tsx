"use client";
// 네이버 지도 5분 세팅 안내. 글은 고른 언어의 문구(setup.*)에서 가져옵니다.
import { useT } from "@/hooks/useLanguage";

const STEPS = [
  ["setup.1.title", "setup.1.body"],
  ["setup.2.title", "setup.2.body"],
  ["setup.3.title", "setup.3.body"],
  ["setup.4.title", "setup.4.body"],
] as const;

export function SetupGuide() {
  const { t } = useT();
  return (
    <section id="setup" aria-labelledby="setup-h" className="py-7">
      <h2 id="setup-h" className="text-[30px] font-extrabold leading-tight" style={{ fontStretch: "75%" }}>{t("setup.title")}</h2>
      <p className="mb-[18px] text-stone">{t("setup.lead")}</p>
      <ol>
        {STEPS.map(([title, body], i) => (
          <li key={title} className="grid grid-cols-[44px_1fr] gap-3 border-t border-line py-3.5">
            <span className="text-[30px] font-black leading-none text-tangerine" style={{ fontStretch: "75%" }}>{i + 1}</span>
            <div>
              <h3 className="mb-1 text-lg font-bold">{t(title)}</h3>
              <p className="text-stone">{t(body)}</p>
            </div>
          </li>
        ))}
      </ol>
    </section>
  );
}
