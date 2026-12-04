"use client";
// 챗봇 대화 훅. 대화 목록 하나만 들고, 실패해도 앞 대화는 지우지 않습니다(다시 시도로 같은 질문을 또 보냄).
import { useCallback, useRef, useState } from "react";
import { ApiError, api } from "@/lib/api";
import { canSend, chatErrorAction, chatErrorKey, historyForRequest, type ChatMessage } from "@/lib/chat";
import type { Lang, MessageKey } from "@/lib/i18n";

export type { ChatMessage } from "@/lib/chat";

export type ChatState = {
  messages: ChatMessage[];
  busy: boolean;
  /** 마지막 질문이 실패했을 때 오류 문구 키. 그 질문은 messages 끝에 남아 있습니다. */
  errorKey: MessageKey | null;
  /** 오류 뒤에 할 일: 다시 로그인 · 본인 키 넣기 · 다시 시도. */
  errorAction: "login" | "key" | "retry" | null;
  /** 남은 무료 질문. 본인 키로 물었으면 null, 아직 모르면 undefined. */
  freeLeft: number | null | undefined;
};

type ChatAuth = {
  getToken: () => Promise<string | null>;
  ownKey: string | null;
  /** 로그인이 만료됐다고 서버가 답했을 때(로그인 화면으로). */
  onLoginExpired: () => void;
  /** 본인 키가 거절됐을 때(틀린 키를 기기에 계속 두지 않게 지움). */
  onBadKey: () => void;
};

export function useChat(lang: Lang, auth: ChatAuth) {
  const [state, setState] = useState<ChatState>({ messages: [], busy: false, errorKey: null, errorAction: null, freeLeft: undefined });
  const { getToken, ownKey, onLoginExpired, onBadKey } = auth;
  // 보내는 중 두 번 눌러도 한 번만 가게(상태 갱신은 다음 그리기 때라 ref 로 막음)
  const sending = useRef(false);

  const ask = useCallback(
    async (question: string, before: ChatMessage[], key: string | null) => {
      sending.current = true;
      setState((s) => ({ ...s, messages: [...before, { role: "user", content: question }], busy: true, errorKey: null, errorAction: null }));
      try {
        const token = await getToken();
        if (!token) throw new ApiError(401, "Sign in first.", "login_required");
        const r = await api.chat(question, historyForRequest(before), lang, token, key);
        setState((s) => ({ ...s, messages: [...s.messages, { role: "model", content: r.response }], busy: false, freeLeft: r.free_left }));
      } catch (e: unknown) {
        const status = e instanceof ApiError ? e.status : 0;
        const detail = e instanceof ApiError ? e.detail : null;
        const action = chatErrorAction(detail);
        if (detail === "login_required") onLoginExpired();
        if (detail === "own_key_invalid") onBadKey();
        setState((s) => ({
          ...s,
          busy: false,
          errorKey: chatErrorKey(status, detail),
          errorAction: action,
          freeLeft: detail === "free_used_up" ? 0 : s.freeLeft,
        }));
      } finally {
        sending.current = false;
      }
    },
    [lang, getToken, onLoginExpired, onBadKey]
  );

  /** 남은 무료 횟수를 서버에 물어봄(창을 열 때 · 로그인 직후). 실패해도 질문은 할 수 있으니 조용히 넘어갑니다. */
  const loadQuota = useCallback(async () => {
    const token = await getToken();
    if (!token) return;
    try {
      const q = await api.quota(token);
      setState((s) => ({ ...s, freeLeft: q.free_left }));
    } catch (e: unknown) {
      if (e instanceof ApiError && e.detail === "login_required") onLoginExpired();
    }
  }, [getToken, onLoginExpired]);

  const send = useCallback(
    (text: string) => {
      if (sending.current || !canSend(text, state.busy)) return false;
      void ask(text.trim(), state.messages, ownKey);
      return true;
    },
    [ask, state.busy, state.messages, ownKey]
  );

  /** 실패한 마지막 질문을 다시 보냄. 본인 키를 막 저장했으면 그 키를 넘김(저장한 값은 다음 그리기 때에야 ownKey 에 보임). */
  const retry = useCallback((keyNow?: string) => {
    const last = state.messages[state.messages.length - 1];
    if (!state.errorKey || !last || last.role !== "user" || sending.current) return;
    void ask(last.content, state.messages.slice(0, -1), keyNow ?? ownKey);
  }, [ask, state.errorKey, state.messages, ownKey]);

  /** 키 칸에서 취소: 키 오류를 지워 질문 칸으로 돌아감(무료가 남았으면 그대로 물을 수 있게). */
  const dismissError = useCallback(() => setState((s) => ({ ...s, errorKey: null, errorAction: null })), []);

  return { state, send, retry, loadQuota, dismissError };
}
