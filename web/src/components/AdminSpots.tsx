"use client";
// 여행지 탭: 검색 · 추가 · 수정 · 숨김/다시 보이기. 지우지 않습니다: 찜 · 일정 같은 자료가 id 로 가리키므로 지우면 깨지고, 숨김은 되돌릴 수 있습니다.
import { useState } from "react";
import { AdminList } from "@/components/AdminList";
import { AdminSpotForm } from "@/components/AdminSpotForm";
import { useCursorList } from "@/hooks/useAdmin";
import { getToken } from "@/hooks/useAuth";
import { useT } from "@/hooks/useLanguage";
import { adminErrorKey } from "@/lib/admin";
import { api } from "@/lib/api";
import type { MessageKey } from "@/lib/i18n";
import type { AdminSpot } from "@/lib/types";

export function AdminSpots() {
  const { t } = useT();
  const list = useCursorList<AdminSpot>(api.admin.spots);
  // 폼: 닫힘 · 추가(null) · 수정(그 여행지)
  const [editing, setEditing] = useState<AdminSpot | null | undefined>(undefined);
  const [busy, setBusy] = useState<string | null>(null);
  const [rowError, setRowError] = useState<{ id: string; key: MessageKey } | null>(null);
  const [saved, setSaved] = useState(false);

  const toggleHidden = async (s: AdminSpot) => {
    setBusy(s.id);
    setRowError(null);
    try {
      list.replace(await api.admin.setHidden((await getToken()) ?? "", s.id, !s.hidden));
    } catch (e: unknown) {
      setRowError({ id: s.id, key: adminErrorKey(e) });
    } finally {
      setBusy(null);
    }
  };

  return (
    <div>
      {editing === undefined ? (
        <div className="mb-4 flex flex-wrap items-center gap-3">
          <button type="button" onClick={() => { setSaved(false); setEditing(null); }} className="min-h-11 rounded-[10px] bg-tangerine px-5 font-semibold text-white">
            + {t("admin.spots.add")}
          </button>
          {saved && <p className="m-0 text-sm text-sea" role="status">{t("admin.spots.saved")}</p>}
        </div>
      ) : (
        <div className="mb-6">
          <AdminSpotForm
            key={editing?.id ?? "new"}
            spot={editing}
            onCancel={() => setEditing(undefined)}
            onSaved={(s) => {
              if (editing) list.replace(s);
              else list.prepend(s);
              setEditing(undefined);
              setSaved(true);
            }}
          />
        </div>
      )}
      <AdminList list={list} placeholder="admin.search.spots">
        {(s) => (
          <div className={`flex flex-wrap items-center gap-x-4 gap-y-2 ${s.hidden ? "opacity-70" : ""}`}>
            <div className="min-w-[14em] flex-1">
              <p className="m-0 font-semibold text-basalt">
                {s.name_en} <span className="font-ko font-normal text-stone" lang="ko">{s.name_ko}</span>
              </p>
              <p className="m-0 break-all text-sm text-stone">{s.id} · {t(s.area === "jeju" ? "area.jeju" : "area.seogwipo")}</p>
              {rowError?.id === s.id && <p className="m-0 mt-1 text-sm text-tangerine" role="alert">{t(rowError.key)}</p>}
            </div>
            <span className={`rounded-full px-2.5 py-1 text-sm font-semibold ${s.hidden ? "bg-basalt text-mist" : "bg-mist text-sea"}`}>
              {t(s.hidden ? "admin.spots.hidden" : "admin.spots.visible")}
            </span>
            <div className="flex gap-2">
              <button type="button" onClick={() => { setSaved(false); setEditing(s); window.scrollTo({ top: 0, behavior: "smooth" }); }}
                className="min-h-11 rounded-[10px] border-[1.5px] border-line px-4 font-semibold text-basalt">
                {t("admin.spots.edit")}
              </button>
              <button type="button" onClick={() => void toggleHidden(s)} disabled={busy === s.id}
                className="min-h-11 rounded-[10px] border-[1.5px] border-line px-4 font-semibold text-basalt disabled:opacity-60">
                {t(s.hidden ? "admin.spots.show" : "admin.spots.hide")}
              </button>
            </div>
          </div>
        )}
      </AdminList>
    </div>
  );
}
