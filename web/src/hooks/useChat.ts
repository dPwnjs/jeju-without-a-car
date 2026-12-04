"use client";
// 챗봇 대화 훅. 대화 목록 하나만 들고, 실패해도 앞 대화는 지우지 않습니다(다시 시도로 같은 질문을 또 보냄).
import { useCallback, useRef, useState } from "react";
import { ApiError, api } from "@/lib/api";
import { canSend, chatErrorKey, historyForRequest, type ChatMessage } from "@/lib/chat";
import type { Lang, MessageKey } from "@/lib/i18n";

export type { ChatMessage } from "@/lib/chat";

export type ChatState = {
  messages: ChatMessage[];
  busy: boolean;
  /** 마지막 질문이 실패했을 때 오류 문구 키. 그 질문은 messages 끝에 남아 있습니다. */
  errorKey: MessageKey | null;
};

export function useChat(lang: Lang) {
  const [state, setState] = useState<ChatState>({ messages: [], busy: false, errorKey: null });
  // 보내는 중 두 번 눌러도 한 번만 가게(상태 갱신은 다음 그리기 때라 ref 로 막음)
  const sending = useRef(false);

  const ask = useCallback(
    async (question: string, before: ChatMessage[]) => {
      sending.current = true;
      setState({ messages: [...before, { role: "user", content: question }], busy: true, errorKey: null });
      try {
        const answer = await api.chat(question, historyForRequest(before), lang);
        setState((s) => ({ messages: [...s.messages, { role: "model", content: answer }], busy: false, errorKey: null }));
      } catch (e: unknown) {
        const status = e instanceof ApiError ? e.status : 0;
        setState((s) => ({ ...s, busy: false, errorKey: chatErrorKey(status) }));
      } finally {
        sending.current = false;
      }
    },
    [lang]
  );

  const send = useCallback(
    (text: string) => {
      if (sending.current || !canSend(text, state.busy)) return false;
      void ask(text.trim(), state.messages);
      return true;
    },
    [ask, state.busy, state.messages]
  );

  /** 실패한 마지막 질문을 다시 보냄. */
  const retry = useCallback(() => {
    const last = state.messages[state.messages.length - 1];
    if (!state.errorKey || !last || last.role !== "user" || sending.current) return;
    void ask(last.content, state.messages.slice(0, -1));
  }, [ask, state.errorKey, state.messages]);

  return { state, send, retry };
}
