"use client";
// 챗봇 대화 훅. 메시지 보내기 · 대기 · 오류 상태를 관리합니다.
import { useCallback, useState } from "react";
import { ApiError, api } from "@/lib/api";
import type { Lang } from "@/lib/i18n";

type Role = "user" | "model";

export type ChatMessage = {
  role: Role;
  content: string;
};

type State = { status: "idle" } | { status: "loading" } | { status: "error"; code: number } | { status: "ok"; messages: ChatMessage[] };

export function useChat(lang: Lang) {
  const [state, setState] = useState<State>({ status: "idle" });

  const send = useCallback(
    async (message: string, history: ChatMessage[]) => {
      setState({ status: "loading" });
      try {
        const response = await api.chat(message, history, lang);
        setState((old) => {
          const msgs: ChatMessage[] = old.status === "ok" ? old.messages : [];
          return { status: "ok", messages: [...msgs, { role: "user", content: message }, { role: "model", content: response }] };
        });
      } catch (e: unknown) {
        const code = e instanceof ApiError ? e.status : 0;
        setState((old) => (old.status === "ok" ? { status: "error", code } : { status: "error", code }));
      }
    },
    [lang]
  );

  return { state, send };
}