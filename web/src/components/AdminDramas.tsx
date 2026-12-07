"use client";
// 드라마 탭: 촬영지 드라마를 자유롭게 추가 · 수정 · 숨김. 촬영지 연결은 여행지 탭의 폼에서 합니다(여행지마다 여러 개).
// 지우지 않습니다: 숨기면 손님 화면에서만 빠지고, 여행지에 붙은 연결은 남아 다시 보이면 돌아옵니다.
import { useCallback, useState } from "react";
import { AdminList, FilterSelect, HIDDEN_OPTIONS } from "@/components/AdminList";
import { useCursorList } from "@/hooks/useAdmin";
import { getToken } from "@/hooks/useAuth";
import { useT } from "@/hooks/useLanguage";
import { adminErrorKey, hiddenFrom, type HiddenChoice, checkDrama, dramaFormFrom, dramaInput, EMPTY_DRAMA, fieldErrorKey, type DramaForm } from "@/lib/admin";
import { ApiError, api } from "@/lib/api";
import type { MessageKey } from "@/lib/i18n";
import type { AdminDrama } from "@/lib/types";

const INPUT = "min-h-11 w-full rounded-[10px] border-[1.5px] bg-mist px-3 text-basalt disabled:opacity-60";

function DramaEditor({ drama, onSaved, onCancel }: { drama: AdminDrama | null; onSaved: (d: AdminDrama) => void; onCancel: () => void }) {
  const { t } = useT();
  const [form, setForm] = useState<DramaForm>(drama ? dramaFormFrom(drama) : EMPTY_DRAMA);
  const [errors, setErrors] = useState<Partial<Record<keyof DramaForm, string>>>({});
  const [formError, setFormError] = useState<MessageKey | null>(null);
  const [saving, setSaving] = useState(false);

  const save = async () => {
    if (saving) return;
    const found = checkDrama(form);
    setErrors(found);
    if (Object.keys(found).length) return setFormError("admin.form.fixErrors");
    const input = dramaInput(form, drama ?? undefined);
    if (drama && Object.keys(input).length === 0) return onCancel();
    setSaving(true);
    setFormError(null);
    try {
      const token = (await getToken()) ?? "";
      onSaved(drama ? await api.admin.updateDrama(token, drama.id, input) : await api.admin.createDrama(token, input));
    } catch (e: unknown) {
      if (e instanceof ApiError && e.errors) {
        setErrors(e.errors);
        setFormError("admin.form.fixErrors");
      } else if (e instanceof ApiError && e.detail === "id_taken") {
        setErrors({ id: "invalid" });
        setFormError("admin.spots.idTaken");
      } else setFormError(adminErrorKey(e));
    } finally {
      setSaving(false);
    }
  };

  const field = (k: keyof DramaForm, label: MessageKey, opts: { hint?: MessageKey; disabled?: boolean; lang?: string } = {}) => (
    <div>
      <label htmlFor={`drama-${k}`} className="mb-1 block text-sm font-semibold text-basalt">{t(label)}</label>
      <input
        id={`drama-${k}`}
        value={form[k]}
        lang={opts.lang}
        disabled={opts.disabled}
        maxLength={130}
        onChange={(e) => setForm((f) => ({ ...f, [k]: e.target.value }))}
        aria-invalid={errors[k] ? true : undefined}
        aria-describedby={errors[k] ? `drama-${k}-err` : opts.hint ? `drama-${k}-hint` : undefined}
        className={`${INPUT} ${errors[k] ? "border-tangerine" : "border-line"}`}
      />
      {errors[k] && <p id={`drama-${k}-err`} className="m-0 mt-1 text-sm text-tangerine">{t(fieldErrorKey(errors[k]!))}</p>}
      {!errors[k] && opts.hint && <p id={`drama-${k}-hint`} className="m-0 mt-1 text-xs text-stone">{t(opts.hint)}</p>}
    </div>
  );

  return (
    <form className="rounded-2xl border border-line bg-paper p-4" noValidate onSubmit={(e) => { e.preventDefault(); void save(); }}>
      <h2 className="m-0 mb-4 text-lg font-bold text-basalt">{drama ? t("admin.dramaForm.edit", { name: drama.title_en }) : t("admin.dramaForm.add")}</h2>
      {formError && <p className="m-0 mb-4 rounded-lg bg-mist p-3 text-sm text-tangerine" role="alert">{t(formError)}</p>}
      <div className="grid gap-4 sm:grid-cols-2">
        {field("title_en", "admin.dramaForm.title_en")}
        {field("title_ko", "admin.dramaForm.title_ko", { lang: "ko" })}
        {field("id", "admin.form.id", { hint: "admin.form.idHint", disabled: drama !== null })}
      </div>
      <p className="m-0 mt-3 text-xs text-stone">{t("admin.dramaForm.note")}</p>
      <div className="mt-4 flex flex-wrap gap-3">
        <button type="submit" disabled={saving} className="min-h-11 rounded-[10px] bg-tangerine px-6 font-semibold text-white disabled:opacity-60">
          {t(saving ? "admin.form.saving" : "admin.form.save")}
        </button>
        <button type="button" onClick={onCancel} className="min-h-11 rounded-[10px] border-[1.5px] border-line px-6 font-semibold text-basalt">{t("admin.form.cancel")}</button>
      </div>
    </form>
  );
}

export function AdminDramas() {
  const { t } = useT();
  const [shown, setShown] = useState<HiddenChoice>("all");
  const fetchPage = useCallback(
    (token: string, q: string, cursor: string | null) => api.admin.dramas(token, q, cursor, { hidden: hiddenFrom(shown) }),
    [shown],
  );
  const list = useCursorList<AdminDrama>(fetchPage);
  const [editing, setEditing] = useState<AdminDrama | null | undefined>(undefined);
  const [busy, setBusy] = useState<string | null>(null);
  const [rowError, setRowError] = useState<{ id: string; key: MessageKey } | null>(null);
  const [saved, setSaved] = useState(false);

  const toggleHidden = async (d: AdminDrama) => {
    setBusy(d.id);
    setRowError(null);
    try {
      list.replace(await api.admin.setDramaHidden((await getToken()) ?? "", d.id, !d.hidden));
    } catch (e: unknown) {
      setRowError({ id: d.id, key: adminErrorKey(e) });
    } finally {
      setBusy(null);
    }
  };

  return (
    <div>
      {editing === undefined ? (
        <div className="mb-4 flex flex-wrap items-center gap-3">
          <button type="button" onClick={() => { setSaved(false); setEditing(null); }} className="min-h-11 rounded-[10px] bg-tangerine px-5 font-semibold text-white">
            + {t("admin.dramas.add")}
          </button>
          {saved && <p className="m-0 text-sm text-sea" role="status">{t("admin.spots.saved")}</p>}
        </div>
      ) : (
        <div className="mb-6">
          <DramaEditor
            key={editing?.id ?? "new"}
            drama={editing}
            onCancel={() => setEditing(undefined)}
            onSaved={(d) => {
              if (editing) list.replace(d);
              else list.prepend(d);
              setEditing(undefined);
              setSaved(true);
            }}
          />
        </div>
      )}
      <AdminList list={list} placeholder="admin.search.dramas" filters={
        <FilterSelect label="admin.filter.status" value={shown} onChange={(v) => { setShown(v); list.reload(); }} options={HIDDEN_OPTIONS} />
      }>
        {(d) => (
          <div className={`flex flex-wrap items-center gap-x-4 gap-y-2 ${d.hidden ? "opacity-70" : ""}`}>
            <div className="min-w-[14em] flex-1">
              <p className="m-0 font-semibold text-basalt">
                {d.title_en} <span className="font-ko font-normal text-stone" lang="ko">{d.title_ko}</span>
              </p>
              <p className="m-0 break-all text-sm text-stone">{d.id} · {t("admin.dramas.places", { n: d.places })}</p>
              {rowError?.id === d.id && <p className="m-0 mt-1 text-sm text-tangerine" role="alert">{t(rowError.key)}</p>}
            </div>
            <span className={`rounded-full px-2.5 py-1 text-sm font-semibold ${d.hidden ? "bg-basalt text-mist" : "bg-mist text-sea"}`}>
              {t(d.hidden ? "admin.spots.hidden" : "admin.spots.visible")}
            </span>
            <div className="flex gap-2">
              <button type="button" onClick={() => { setSaved(false); setEditing(d); window.scrollTo({ top: 0, behavior: "smooth" }); }}
                className="min-h-11 rounded-[10px] border-[1.5px] border-line px-4 font-semibold text-basalt">{t("admin.spots.edit")}</button>
              <button type="button" onClick={() => void toggleHidden(d)} disabled={busy === d.id}
                className="min-h-11 rounded-[10px] border-[1.5px] border-line px-4 font-semibold text-basalt disabled:opacity-60">
                {t(d.hidden ? "admin.spots.show" : "admin.spots.hide")}
              </button>
            </div>
          </div>
        )}
      </AdminList>
    </div>
  );
}
