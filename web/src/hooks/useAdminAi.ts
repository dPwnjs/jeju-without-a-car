"use client";
// 관리자 AI 탭의 상태 · 불러오기. 화면은 fetch 를 직접 부르지 않고 이 훅만 씁니다.
// 반영은 고른 제안을 하나씩 차례로 기존 여행지 주소로 보냅니다(하나가 실패해도 나머지는 계속, 실패한 것만 다시 누를 수 있게).
import { useCallback, useRef, useState } from "react";
import { getToken } from "@/hooks/useAuth";
import { adminErrorKey } from "@/lib/admin";
import { aiErrorKey, initialPicks, needsTranslate, stepFor } from "@/lib/adminAi";
import { api } from "@/lib/api";
import type { Lang, MessageKey } from "@/lib/i18n";
import type { AiPlan } from "@/lib/types";

// translated: 반영 뒤 번역 결과(true 성공 · false 실패 · 없음 = 번역이 필요 없는 제안). 번역이 실패해도 반영은 된 것입니다.
export type ApplyState =
  | { kind: "idle" }
  | { kind: "saving" }
  | { kind: "translating" }
  | { kind: "done"; translated?: boolean }
  | { kind: "error"; key: MessageKey };

export type AdminAi = {
  status: "idle" | "loading" | "ready" | "error";
  errorKey: MessageKey | null;
  plan: AiPlan | null;
  picks: boolean[];
  applied: ApplyState[];
  applying: boolean;
  ask: (message: string) => void;
  toggle: (i: number) => void;
  apply: () => Promise<void>;
  reset: () => void;
};

export function useAdminAi(lang: Lang, onApplied: () => void): AdminAi {
  const [status, setStatus] = useState<AdminAi["status"]>("idle");
  const [errorKey, setErrorKey] = useState<MessageKey | null>(null);
  const [plan, setPlan] = useState<AiPlan | null>(null);
  const [picks, setPicks] = useState<boolean[]>([]);
  const [applied, setApplied] = useState<ApplyState[]>([]);
  const [applying, setApplying] = useState(false);
  const latest = useRef(0);

  const ask = useCallback(
    (message: string) => {
      const id = ++latest.current;
      setStatus("loading");
      setErrorKey(null);
      (async () => {
        const token = (await getToken()) ?? "";
        return api.admin.aiPlan(token, message, lang);
      })().then(
        (p) => {
          if (id !== latest.current) return;
          setPlan(p);
          setPicks(initialPicks(p.changes));
          setApplied(p.changes.map(() => ({ kind: "idle" })));
          setStatus("ready");
        },
        (e: unknown) => {
          if (id !== latest.current) return;
          setErrorKey(aiErrorKey(e));
          setStatus("error");
        },
      );
    },
    [lang],
  );

  const apply = useCallback(async () => {
    if (!plan || applying) return;
    setApplying(true);
    const token = (await getToken()) ?? "";
    const set = (i: number, s: ApplyState) => setApplied((prev) => prev.map((x, j) => (j === i ? s : x)));
    let changed = false;
    for (const [i, c] of plan.changes.entries()) {
      if (!picks[i] || applied[i]?.kind === "done") continue;
      set(i, { kind: "saving" });
      try {
        const step = stepFor(c);
        if (step.kind === "create") await api.admin.createSpot(token, step.input);
        else if (step.kind === "update") await api.admin.updateSpot(token, step.id, step.input);
        else await api.admin.setHidden(token, step.id, step.hidden);
        changed = true;
        if (needsTranslate(c)) {
          set(i, { kind: "translating" });
          const ok = await api.admin.aiTranslate(token, c.id).then(() => true, () => false);
          set(i, { kind: "done", translated: ok });
        } else set(i, { kind: "done" });
      } catch (e: unknown) {
        set(i, { kind: "error", key: adminErrorKey(e) });
      }
    }
    setApplying(false);
    if (changed) onApplied();
  }, [plan, picks, applied, applying, onApplied]);

  return {
    status,
    errorKey,
    plan,
    picks,
    applied,
    applying,
    ask,
    toggle: useCallback((i: number) => setPicks((prev) => prev.map((p, j) => (j === i ? !p : p))), []),
    apply,
    reset: useCallback(() => {
      latest.current++;
      setStatus("idle");
      setPlan(null);
      setErrorKey(null);
    }, []),
  };
}
