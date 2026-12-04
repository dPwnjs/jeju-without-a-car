// 개인정보 처리방침 · 수집 · 이용 동의서. 로그인 창의 링크, 앱, 스토어 등록(처리방침 URL)이 모두 이 주소를 씁니다.
// 법적 문서라 한국어가 기준이고 영어를 함께 둡니다. 글은 lib/privacy.ts 한 곳에만 있습니다.
import type { Metadata } from "next";
import Link from "next/link";
import { BRAND } from "@/lib/brand";
import { PRIVACY, type PrivacySection } from "@/lib/privacy";

export const metadata: Metadata = { title: `Privacy Policy · ${BRAND.name}` };

function Section({ s, id }: { s: PrivacySection; id?: string }) {
  return (
    // ko 의 #delete 는 처음 것, en 은 #en-delete(같은 id 가 두 번 나오지 않게)
    <section id={id} className="mt-6 scroll-mt-4">
      <h3 className="text-lg font-bold text-basalt">{s.title}</h3>
      {s.body && (
        <ul className="mt-2 list-disc space-y-1 ps-5 text-[15px] leading-relaxed text-basalt">
          {s.body.map((b) => (
            <li key={b}>{b}</li>
          ))}
        </ul>
      )}
      {s.table && (
        // 폰 폭에서는 표만 옆으로 밀어 봅니다(페이지 전체가 옆으로 밀리지 않게).
        <div className="mt-3 overflow-x-auto">
          <table className="w-full min-w-[520px] border-collapse text-sm">
            <thead>
              <tr>
                {s.table.head.map((h) => (
                  <th key={h} className="border border-line bg-paper px-2 py-1.5 text-start font-semibold">{h}</th>
                ))}
              </tr>
            </thead>
            <tbody>
              {s.table.rows.map((r) => (
                <tr key={r.join("|")}>
                  {r.map((c, i) => (
                    <td key={i} className="border border-line px-2 py-1.5 align-top">{c}</td>
                  ))}
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}
    </section>
  );
}

export default function PrivacyPage() {
  return (
    <main className="mx-auto max-w-[760px] px-5 py-8">
      <p className="text-sm">
        <Link href="/" className="font-semibold underline hover:no-underline">← {BRAND.name}</Link>
      </p>
      <nav className="mt-4 flex gap-3 text-sm font-semibold" aria-label="Language">
        {PRIVACY.map((d) => (
          <a key={d.lang} href={`#${d.lang}`} className="rounded-lg border border-line px-3 py-1.5">
            {d.lang === "ko" ? "한국어" : "English"}
          </a>
        ))}
      </nav>
      {PRIVACY.map((d) => (
        <article key={d.lang} id={d.lang} lang={d.lang} className="mt-10 scroll-mt-4">
          <h1 className="text-[30px] font-extrabold leading-tight">{d.title}</h1>
          <p className="mt-1 text-sm text-stone">{d.effective}</p>
          <p className="mt-4 text-[15px] leading-relaxed">{d.intro}</p>
          {d.sections.map((s) => (
            <Section key={s.title} s={s} id={s.id && (d.lang === "ko" ? s.id : `${d.lang}-${s.id}`)} />
          ))}
          <h2 id={`${d.lang}-consent`} className="mt-10 text-2xl font-extrabold">{d.consentTitle}</h2>
          {d.consent.map((s) => (
            <Section key={s.title} s={s} />
          ))}
        </article>
      ))}
    </main>
  );
}
