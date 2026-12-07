"use client";
// AI 에게 시키기 탭: 말로 시키면 AI 가 여행지 바꿀 것을 제안 → 관리자가 고른 것만 반영.
// AI 는 좌표 · 설명을 틀리게 지어낼 수 있어서 바로 저장하지 않고, 지도 링크로 확인하게 합니다.
import { useState } from "react";
import { useAdminAi } from "@/hooks/useAdminAi";
import { useT } from "@/hooks/useLanguage";
import { AI_MAX_LEN, aiFieldErrorKey, canApply, coordsOf, fieldRows } from "@/lib/adminAi";
import type { Lang, MessageKey } from "@/lib/i18n";
import { coordMapUrl, naverMapUrl } from "@/lib/links";
import type { AiChange } from "@/lib/types";
import { ErrorBox, Loading } from "./States";

const BTN = "min-h-11 rounded-[10px] border-[1.5px] border-line px-4 font-semibold text-basalt disabled:opacity-60";
const EXAMPLES = ["admin.ai.example1", "admin.ai.example2", "admin.ai.example3"] as const;
const ACTION_LABEL: Record<AiChange["action"], MessageKey> = {
  add: "admin.ai.action.add", update: "admin.ai.action.update", hide: "admin.ai.action.hide", show: "admin.ai.action.show",
};

export function AdminAi({ lang, onApplied }: { lang: Lang; onApplied: () => void }) {
  const { t, tn } = useT();
  const ai = useAdminAi(lang, onApplied);
  const [input, setInput] = useState("");
  const tooLong = input.trim().length > AI_MAX_LEN;
  const canAsk = input.trim().length > 0 && !tooLong && ai.status !== "loading";
  const picked = ai.plan ? ai.plan.changes.filter((_, i) => ai.picks[i] && ai.applied[i]?.kind !== "done").length : 0;
  const allDone = ai.plan !== null && ai.applied.some((a) => a.kind === "done") && picked === 0;

  return (
    <div>
      <p className="mt-0 mb-4 text-stone">{t("admin.ai.intro")}</p>
      <form
        className="mb-5"
        onSubmit={(e) => {
          e.preventDefault();
          if (canAsk) ai.ask(input);
        }}
      >
        <label htmlFor="admin-ai-input" className="mb-1.5 block font-semibold text-basalt">{t("admin.ai.label")}</label>
        <textarea
          id="admin-ai-input"
          value={input}
          onChange={(e) => setInput(e.target.value)}
          rows={3}
          placeholder={t("admin.ai.placeholder")}
          className={`w-full rounded-[10px] border-[1.5px] bg-mist p-3 text-basalt ${tooLong ? "border-tangerine" : "border-line"}`}
        />
        <div className="mt-1 mb-3 flex flex-wrap items-center gap-2">
          {EXAMPLES.map((k) => (
            <button key={k} type="button" onClick={() => setInput(t(k))} className="rounded-full border border-line px-3 py-1.5 text-sm text-sea">
              {t(k)}
            </button>
          ))}
          <span className={`ms-auto text-sm ${tooLong ? "text-tangerine" : "text-stone"}`}>
            {t("admin.ai.count", { n: input.trim().length, max: AI_MAX_LEN })}
          </span>
        </div>
        <button type="submit" disabled={!canAsk} className="min-h-11 rounded-[10px] bg-tangerine px-5 font-semibold text-white disabled:opacity-60">
          {t("admin.ai.ask")}
        </button>
      </form>

      {ai.status === "loading" && <Loading text={t("admin.ai.thinking")} />}
      {ai.status === "error" && ai.errorKey && <ErrorBox message={t(ai.errorKey)} onRetry={() => canAsk && ai.ask(input)} />}

      {ai.status === "ready" && ai.plan && (
        <section aria-live="polite">
          {ai.plan.summary && <p className="mb-3 rounded-2xl bg-mist p-4 text-basalt" dir="auto">{ai.plan.summary}</p>}
          {ai.plan.changes.length === 0 ? (
            <p className="text-stone">{t("admin.ai.none")}</p>
          ) : (
            <>
              <p className="mb-3 rounded-[10px] border-s-4 border-tangerine bg-paper p-3 text-sm text-basalt" role="note">{t("admin.ai.warning")}</p>
              <ul className="m-0 mb-4 flex list-none flex-col gap-3 p-0">
                {ai.plan.changes.map((c, i) => (
                  <ChangeCard key={`${c.action}-${c.id}-${i}`} change={c} picked={ai.picks[i]} state={ai.applied[i]}
                    disabled={ai.applying} onToggle={() => ai.toggle(i)} />
                ))}
              </ul>
              <div className="flex flex-wrap items-center gap-3">
                <button type="button" onClick={() => void ai.apply()} disabled={picked === 0 || ai.applying}
                  className="min-h-11 rounded-[10px] bg-tangerine px-5 font-semibold text-white disabled:opacity-60">
                  {ai.applying ? t("admin.ai.applying") : tn("admin.ai.apply", picked)}
                </button>
                {allDone && <p className="m-0 text-sm text-sea" role="status">{t("admin.ai.done")}</p>}
              </div>
            </>
          )}
          <button type="button" onClick={() => { ai.reset(); setInput(""); }} className={`${BTN} mt-4`}>{t("admin.ai.again")}</button>
        </section>
      )}
    </div>
  );
}

function ChangeCard({ change: c, picked, state, disabled, onToggle }: {
  change: AiChange;
  picked: boolean;
  state: ReturnType<typeof useAdminAi>["applied"][number] | undefined;
  disabled: boolean;
  onToggle: () => void;
}) {
  const { t } = useT();
  const ok = canApply(c);
  const done = state?.kind === "done";
  const coords = coordsOf(c);
  const nameKo = c.fields.name_ko ?? c.before.name_ko;
  // 지역은 코드(jeju · seogwipo) 대신 화면 이름으로
  const show = (field: string, v: string) => (field === "area" && (v === "jeju" || v === "seogwipo") ? t(v === "jeju" ? "area.jeju" : "area.seogwipo") : v);
  return (
    <li className={`rounded-2xl border border-line bg-paper p-4 ${!ok ? "opacity-80" : ""}`}>
      <div className="mb-2 flex flex-wrap items-center gap-2">
        <span className="rounded-full bg-basalt px-2.5 py-0.5 text-sm font-semibold text-mist">{t(ACTION_LABEL[c.action])}</span>
        <span className="min-w-0 flex-1 break-all font-semibold text-basalt">{c.fields.name_en ?? c.id}</span>
        {done ? (
          <span className="text-sm font-semibold text-sea" role="status">
            ✓ {t("admin.ai.applied")}{state.translated && ` · ${t("admin.ai.translated")}`}
          </span>
        ) : state?.kind === "translating" ? (
          <span className="text-sm font-semibold text-stone" role="status">{t("admin.ai.translating")}</span>
        ) : ok ? (
          <label className="flex min-h-11 items-center gap-2 text-sm font-semibold text-basalt">
            <input type="checkbox" checked={picked} onChange={onToggle} disabled={disabled} className="size-5" />
            {t("admin.ai.pick")}
          </label>
        ) : null}
      </div>
      {c.reason && <p className="mt-0 mb-2 text-sm text-stone" dir="auto">{c.reason}</p>}
      {fieldRows(c).length > 0 && (
        <dl className="m-0 grid grid-cols-[max-content_1fr] gap-x-3 gap-y-1 text-sm">
          {fieldRows(c).map((r) => (
            <div key={r.field} className="contents">
              <dt className="text-stone">{t(`admin.form.${r.field}` as MessageKey)}</dt>
              <dd className="m-0 min-w-0 break-words text-basalt" dir="auto">
                {r.before !== undefined && <del className="me-2 text-stone">{show(r.field, r.before) || "—"}</del>}
                <span lang={r.field === "name_ko" ? "ko" : undefined}>{show(r.field, r.after) || "—"}</span>
                {c.errors[r.field] && <span className="ms-2 text-tangerine" role="alert">{t(aiFieldErrorKey(r.field, c.errors[r.field]))}</span>}
              </dd>
            </div>
          ))}
        </dl>
      )}
      {c.errors.id && <p className="mt-2 mb-0 text-sm text-tangerine" role="alert">{t(aiFieldErrorKey("id", c.errors.id))}</p>}
      {!ok && <p className="mt-2 mb-0 text-sm font-semibold text-tangerine">{t("admin.ai.cantApply")}</p>}
      {(coords || (c.action === "add" && nameKo)) && (
        <div className="mt-3 flex flex-wrap gap-2">
          {coords && <a href={coordMapUrl(coords.lat, coords.lng)} target="_blank" rel="noreferrer" className={`${BTN} inline-flex items-center text-sm`}>📍 {t("admin.ai.checkMap")}</a>}
          {nameKo && <a href={naverMapUrl(nameKo)} target="_blank" rel="noreferrer" className={`${BTN} inline-flex items-center text-sm`}>{t("admin.ai.searchNaver")}</a>}
        </div>
      )}
      {state?.kind === "done" && state.translated === false && (
        <p className="mt-2 mb-0 text-sm text-tangerine" role="alert">{t("admin.ai.translateFailed")}</p>
      )}
      {state?.kind === "error" && <p className="mt-2 mb-0 text-sm text-tangerine" role="alert">{t(state.key)}</p>}
    </li>
  );
}
