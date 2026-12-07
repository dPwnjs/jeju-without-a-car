"use client";
// 사용자 탭: 이메일 검색, 이용 정지 / 해제. 지우지 않습니다(되돌릴 수 있게). 자기 자신은 정지 단추가 없고 서버도 막습니다.
import { useState } from "react";
import { AdminList } from "@/components/AdminList";
import { useCursorList } from "@/hooks/useAdmin";
import { getToken } from "@/hooks/useAuth";
import { useT } from "@/hooks/useLanguage";
import { adminErrorKey } from "@/lib/admin";
import { api } from "@/lib/api";
import type { MessageKey } from "@/lib/i18n";
import type { AdminUser } from "@/lib/types";

export function AdminUsers({ myEmail }: { myEmail: string }) {
  const { t, lang } = useT();
  const list = useCursorList<AdminUser>(api.admin.users);
  const [busy, setBusy] = useState<string | null>(null);
  const [rowError, setRowError] = useState<{ id: string; key: MessageKey } | null>(null);
  const date = (iso: string) => new Intl.DateTimeFormat(lang, { dateStyle: "medium" }).format(new Date(iso));

  const toggle = async (u: AdminUser) => {
    if (!u.suspended && !window.confirm(t("admin.users.confirmSuspend", { email: u.email }))) return;
    setBusy(u.id);
    setRowError(null);
    try {
      const token = await getToken();
      list.replace(await api.admin.setSuspended(token ?? "", u.id, !u.suspended));
    } catch (e: unknown) {
      setRowError({ id: u.id, key: adminErrorKey(e) });
    } finally {
      setBusy(null);
    }
  };

  return (
    <AdminList list={list} placeholder="admin.search.users">
      {(u) => {
        const me = u.email.toLowerCase() === myEmail.toLowerCase();
        return (
          <div className="flex flex-wrap items-center gap-x-4 gap-y-2">
            <div className="min-w-[14em] flex-1">
              <p className="m-0 break-all font-semibold text-basalt">
                {u.email}
                {me && <span className="ms-2 rounded-md bg-mist px-1.5 py-0.5 text-xs text-stone">{t("admin.users.you")}</span>}
              </p>
              <p className="m-0 text-sm text-stone">
                {t("admin.users.joined", { date: date(u.created_at) })} ·{" "}
                {u.last_sign_in_at ? t("admin.users.lastSignIn", { date: date(u.last_sign_in_at) }) : t("admin.users.never")}
              </p>
              {rowError?.id === u.id && <p className="m-0 mt-1 text-sm text-tangerine" role="alert">{t(rowError.key)}</p>}
            </div>
            <span className={`rounded-full px-2.5 py-1 text-sm font-semibold ${u.suspended ? "bg-tangerine text-white" : "bg-mist text-sea"}`}>
              {t(u.suspended ? "admin.users.suspended" : "admin.users.active")}
            </span>
            {!me && (
              <button
                type="button"
                onClick={() => void toggle(u)}
                disabled={busy === u.id}
                className="min-h-11 rounded-[10px] border-[1.5px] border-line px-4 font-semibold text-basalt disabled:opacity-60"
              >
                {t(u.suspended ? "admin.users.unsuspend" : "admin.users.suspend")}
              </button>
            )}
          </div>
        );
      }}
    </AdminList>
  );
}
