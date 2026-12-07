"use client";
// 관리자 화면: 넘겨받은 고객이 개발자 없이 사용자 · 여행지를 관리합니다(docs/admin-guide.md).
// 메뉴에는 없고 주소(/admin)로 들어옵니다. 들어와도 서버가 관리자인지 다시 확인하므로 화면을 숨기는 것은 보안이 아닙니다.
import Link from "next/link";
import { useCallback, useEffect, useState } from "react";
import { AdminAi } from "@/components/AdminAi";
import { AdminDramas } from "@/components/AdminDramas";
import { AdminSpots } from "@/components/AdminSpots";
import { AdminUsers } from "@/components/AdminUsers";
import { ChatLogin } from "@/components/ChatLogin";
import { LanguageBar } from "@/components/LanguageBar";
import { ErrorBox, Loading } from "@/components/States";
import { useAdminAccess } from "@/hooks/useAdmin";
import { useAuth } from "@/hooks/useAuth";
import { useLanguage, useT } from "@/hooks/useLanguage";
import { isRtl } from "@/lib/i18n";

type Tab = "users" | "spots" | "dramas" | "ai";
const TABS: [Tab, "admin.tabs.spots" | "admin.tabs.dramas" | "admin.tabs.users" | "admin.tabs.ai"][] = [
  ["spots", "admin.tabs.spots"],
  ["ai", "admin.tabs.ai"],
  ["dramas", "admin.tabs.dramas"],
  ["users", "admin.tabs.users"],
];

export default function AdminPage() {
  const { lang, choose } = useLanguage();
  const { t } = useT();
  const { session, sendEmail, signOut } = useAuth();
  const { access, retry } = useAdminAccess(session !== null);
  const [tab, setTab] = useState<Tab>("spots");
  // AI 제안을 반영하면 여행지 목록을 처음부터 다시 받게(목록 훅을 새로 그림)
  const [spotsVersion, setSpotsVersion] = useState(0);
  const refreshSpots = useCallback(() => setSpotsVersion((n) => n + 1), []);

  useEffect(() => {
    document.documentElement.lang = lang;
    document.documentElement.dir = isRtl(lang) ? "rtl" : "ltr";
  }, [lang]);

  return (
    <div className="mx-auto max-w-[960px] px-5 pb-16">
      <LanguageBar lang={lang} onChange={choose} />
      <header className="flex flex-wrap items-center gap-x-4 gap-y-2 py-6">
        <h1 className="m-0 flex-1 text-2xl font-extrabold text-basalt">{t("admin.title")}</h1>
        <Link href="/" className="text-sm font-semibold text-sea underline hover:no-underline">{t("admin.home")}</Link>
      </header>

      {access.kind === "signedOut" && (
        <div className="max-w-[480px]">
          <ChatLogin sendEmail={sendEmail} notice={null} title="admin.login.title" why="admin.login.why" />
        </div>
      )}
      {access.kind === "checking" && <Loading text={t("admin.checking")} />}
      {access.kind === "error" && <ErrorBox message={t(access.key)} onRetry={retry} />}
      {access.kind === "notAdmin" && (
        <div className="rounded-2xl border border-line bg-paper p-5" role="alert">
          <p className="m-0 mb-3">{t("admin.notAdmin")}</p>
          <button type="button" onClick={signOut} className="min-h-11 rounded-[10px] border-[1.5px] border-line px-4 font-semibold">{t("admin.signOut")}</button>
        </div>
      )}

      {access.kind === "admin" && (
        <>
          <div className="mb-5 flex flex-wrap items-center gap-3 text-sm text-stone">
            <span className="min-w-0 flex-1 break-all">{t("admin.signedInAs", { email: access.email })}</span>
            <button type="button" onClick={signOut} className="min-h-11 rounded-[10px] border-[1.5px] border-line px-4 font-semibold text-basalt">{t("admin.signOut")}</button>
          </div>
          <div role="tablist" className="mb-5 flex gap-2 overflow-x-auto border-b border-line">
            {TABS.map(([k, label]) => (
              <button
                key={k}
                type="button"
                role="tab"
                aria-selected={tab === k}
                onClick={() => setTab(k)}
                className={`-mb-px min-h-11 shrink-0 whitespace-nowrap border-b-[3px] px-3 font-semibold ${tab === k ? "border-tangerine text-basalt" : "border-transparent text-stone"}`}
              >
                {t(label)}
              </button>
            ))}
          </div>
          {/* 탭을 바꿔도 목록 · 검색이 남도록 둘 다 그려 두고 숨깁니다. */}
          <div role="tabpanel" hidden={tab !== "spots"}><AdminSpots key={spotsVersion} /></div>
          <div role="tabpanel" hidden={tab !== "ai"}><AdminAi lang={lang} onApplied={refreshSpots} /></div>
          {/* 드라마 탭에서 더한 드라마가 여행지 폼에 바로 나오도록, 여행지 폼은 열 때마다 드라마를 새로 받습니다. */}
          <div role="tabpanel" hidden={tab !== "dramas"}><AdminDramas /></div>
          <div role="tabpanel" hidden={tab !== "users"}><AdminUsers myEmail={access.email} /></div>
        </>
      )}
    </div>
  );
}
