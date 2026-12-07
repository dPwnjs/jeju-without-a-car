"use client";
// 여행지 추가 · 수정 폼. 화면에서 먼저 검사하고(lib/admin checkSpot), 서버가 돌려준 칸 오류(422)도 같은 자리에 보여 줍니다.
// 수정은 바뀐 칸만 보냅니다. 정류장은 서버가 좌표로 채웁니다.
import { useState } from "react";
import { useAllDramas } from "@/hooks/useAdmin";
import { getToken } from "@/hooks/useAuth";
import { useT } from "@/hooks/useLanguage";
import {
  adminErrorKey, changedFields, checkSpot, EMPTY_FORM, fieldErrorKey, formFromSpot, MAX_LEN, toggleId, toInput,
  type FieldErrors, type SpotField, type SpotForm,
} from "@/lib/admin";
import { ApiError, api } from "@/lib/api";
import type { MessageKey } from "@/lib/i18n";
import type { AdminSpot } from "@/lib/types";

const INPUT = "min-h-11 w-full rounded-[10px] border-[1.5px] bg-mist px-3 text-basalt";

export function AdminSpotForm({ spot, onSaved, onCancel }: {
  spot: AdminSpot | null; // null 이면 추가
  onSaved: (s: AdminSpot) => void;
  onCancel: () => void;
}) {
  const { t } = useT();
  const [form, setForm] = useState<SpotForm>(spot ? formFromSpot(spot) : EMPTY_FORM);
  const [errors, setErrors] = useState<FieldErrors>({});
  const [formError, setFormError] = useState<MessageKey | null>(null);
  const [saving, setSaving] = useState(false);
  const allDramas = useAllDramas();

  const set = <K extends SpotField>(k: K, v: SpotForm[K]) => setForm((f) => ({ ...f, [k]: v }));

  const save = async () => {
    if (saving) return;
    const found = checkSpot(form);
    setErrors(found);
    if (Object.keys(found).length) {
      setFormError("admin.form.fixErrors");
      return;
    }
    if (spot && Object.keys(changedFields(spot, form)).length === 0) return onCancel(); // 바뀐 것이 없음
    setSaving(true);
    setFormError(null);
    try {
      const token = (await getToken()) ?? "";
      onSaved(spot ? await api.admin.updateSpot(token, spot.id, changedFields(spot, form)) : await api.admin.createSpot(token, toInput(form)));
    } catch (e: unknown) {
      if (e instanceof ApiError && e.errors) {
        setErrors(e.errors as FieldErrors);
        setFormError("admin.form.fixErrors");
      } else if (e instanceof ApiError && e.detail === "id_taken") {
        setErrors({ id: "invalid" });
        setFormError("admin.spots.idTaken");
      } else {
        setFormError(adminErrorKey(e));
      }
    } finally {
      setSaving(false);
    }
  };

  const field = (k: SpotField, label: MessageKey, opts: { multiline?: boolean; hint?: MessageKey; inputMode?: "decimal"; disabled?: boolean } = {}) => {
    const err = errors[k];
    const id = `spot-${k}`;
    const props = {
      id,
      value: String(form[k]),
      disabled: opts.disabled,
      maxLength: MAX_LEN[k] ? MAX_LEN[k]! + 50 : undefined, // 넘치게 넣으면 "너무 깁니다"를 보여 주려고 조금 더 받음
      "aria-invalid": err ? true : undefined,
      "aria-describedby": err ? `${id}-err` : opts.hint ? `${id}-hint` : undefined,
      className: `${INPUT} ${err ? "border-tangerine" : "border-line"} disabled:opacity-60`,
    };
    return (
      <div>
        <label htmlFor={id} className="mb-1 block text-sm font-semibold text-basalt">{t(label)}</label>
        {opts.multiline ? (
          <textarea {...props} rows={4} onChange={(e) => set(k, e.target.value as never)} className={`${props.className} py-2`} />
        ) : (
          <input {...props} inputMode={opts.inputMode} onChange={(e) => set(k, e.target.value as never)} />
        )}
        {err && <p id={`${id}-err`} className="m-0 mt-1 text-sm text-tangerine">{t(fieldErrorKey(err))}</p>}
        {!err && opts.hint && <p id={`${id}-hint`} className="m-0 mt-1 text-xs text-stone">{t(opts.hint)}</p>}
      </div>
    );
  };

  return (
    <form
      className="rounded-2xl border border-line bg-paper p-4"
      noValidate
      onSubmit={(e) => {
        e.preventDefault();
        void save();
      }}
    >
      <h2 className="m-0 mb-4 text-lg font-bold text-basalt">
        {spot ? t("admin.form.edit", { name: spot.name_en }) : t("admin.form.add")}
      </h2>
      {formError && <p className="m-0 mb-4 rounded-lg bg-mist p-3 text-sm text-tangerine" role="alert">{t(formError)}</p>}
      <div className="grid gap-4 sm:grid-cols-2">
        {field("name_en", "admin.form.name_en")}
        {field("name_ko", "admin.form.name_ko")}
        {field("id", "admin.form.id", { hint: "admin.form.idHint", disabled: spot !== null })}
        {field("say", "admin.form.say")}
        <div>
          <label htmlFor="spot-area" className="mb-1 block text-sm font-semibold text-basalt">{t("admin.form.area")}</label>
          <select
            id="spot-area"
            value={form.area}
            onChange={(e) => set("area", e.target.value as SpotForm["area"])}
            aria-invalid={errors.area ? true : undefined}
            aria-describedby={errors.area ? "spot-area-err" : undefined}
            className={`${INPUT} ${errors.area ? "border-tangerine" : "border-line"}`}
          >
            <option value="">{t("admin.form.areaPick")}</option>
            <option value="jeju">{t("area.jeju")}</option>
            <option value="seogwipo">{t("area.seogwipo")}</option>
          </select>
          {errors.area && <p id="spot-area-err" className="m-0 mt-1 text-sm text-tangerine">{t(fieldErrorKey(errors.area))}</p>}
        </div>
        {field("district", "admin.form.district")}
        {field("lat", "admin.form.lat", { inputMode: "decimal", hint: "admin.form.coordsHint" })}
        {field("lng", "admin.form.lng", { inputMode: "decimal" })}
      </div>
      <div className="mt-4">{field("story", "admin.form.story", { multiline: true })}</div>
      {/* 촬영지인 드라마: 여러 개 고를 수 있음. 드라마는 드라마 탭에서 먼저 추가합니다. */}
      <fieldset className="mt-4 rounded-[10px] border-[1.5px] border-line p-3" aria-describedby={errors.dramas ? "spot-dramas-err" : undefined}>
        <legend className="px-1 text-sm font-semibold text-basalt">{t("admin.form.dramas")}</legend>
        {allDramas.status === "loading" && <p className="m-0 text-sm text-stone" role="status">{t("admin.loadingMore")}</p>}
        {allDramas.status === "error" && <p className="m-0 text-sm text-tangerine" role="alert">{t("admin.form.dramasFailed")}</p>}
        {allDramas.status === "ready" && allDramas.items.length === 0 && <p className="m-0 text-sm text-stone">{t("admin.form.noDramas")}</p>}
        {allDramas.status === "ready" && (
          <div className="flex flex-wrap gap-x-5">
            {allDramas.items.map((d) => (
              <label key={d.id} className="flex min-h-11 items-center gap-2 text-sm text-basalt">
                <input
                  type="checkbox"
                  checked={form.dramas.includes(d.id)}
                  onChange={() => set("dramas", toggleId(form.dramas, d.id))}
                  className="size-5 accent-tangerine"
                />
                <span>
                  {d.title_en} <span className="font-ko text-stone" lang="ko">{d.title_ko}</span>
                  {d.hidden && <span className="ms-1.5 rounded-md bg-basalt px-1.5 py-0.5 text-xs text-mist">{t("admin.spots.hidden")}</span>}
                </span>
              </label>
            ))}
          </div>
        )}
        {errors.dramas && <p id="spot-dramas-err" className="m-0 mt-1 text-sm text-tangerine">{t(fieldErrorKey(errors.dramas))}</p>}
      </fieldset>
      <p className="m-0 mt-2 text-xs text-stone">{t("admin.form.translationNote")}</p>
      <div className="mt-4 flex flex-wrap gap-3">
        <button type="submit" disabled={saving} className="min-h-11 rounded-[10px] bg-tangerine px-6 font-semibold text-white disabled:opacity-60">
          {t(saving ? "admin.form.saving" : "admin.form.save")}
        </button>
        <button type="button" onClick={onCancel} className="min-h-11 rounded-[10px] border-[1.5px] border-line px-6 font-semibold text-basalt">
          {t("admin.form.cancel")}
        </button>
      </div>
    </form>
  );
}
