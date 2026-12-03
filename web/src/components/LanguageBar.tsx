// 페이지 맨 위의 언어 칸. 처음 온 사람이 가장 먼저 보도록 제목보다 위에 둡니다.
// 폰에서 익숙한 기본 고르기 창(select)을 써서, 누르면 폰의 목록이 뜹니다.
import { useT } from "@/hooks/useLanguage";
import { LANGUAGES, isLang, isRtl, type Lang } from "@/lib/i18n";

export function LanguageBar({ lang, onChange }: { lang: Lang; onChange: (lang: Lang) => void }) {
  const { t } = useT();
  return (
    <div className="-mx-5 flex min-h-14 items-center border-b border-line px-5">
      <div className="relative inline-flex">
        <span aria-hidden className="pointer-events-none absolute start-3 top-1/2 -translate-y-1/2 text-lg">🌐</span>
        <select
          aria-label={t("language.label")}
          value={lang}
          onChange={(e) => isLang(e.target.value) && onChange(e.target.value)}
          className="min-h-11 cursor-pointer appearance-none rounded-[10px] border-[1.5px] border-line bg-paper ps-10 pe-9 font-semibold text-basalt"
        >
          {LANGUAGES.map((l) => (
            <option key={l.code} value={l.code} lang={l.code} dir={isRtl(l.code) ? "rtl" : "ltr"}>
              {l.name}
            </option>
          ))}
        </select>
        <span aria-hidden className="pointer-events-none absolute end-3 top-1/2 -translate-y-1/2 text-stone">▾</span>
      </div>
    </div>
  );
}
