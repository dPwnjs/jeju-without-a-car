// 챗봇 계산(화면 없이 테스트). 앱 lib/chat.dart 와 같은 규칙입니다.
// 길이 제한은 서버(docs/api.md 챗봇)와 같아야 합니다. 화면에서 먼저 막아 422 를 보지 않게 하려는 것.

import type { MessageKey } from "./i18n";

export type ChatRole = "user" | "model";
export type ChatMessage = { role: ChatRole; content: string };

export const MAX_MESSAGE = 500;
export const MAX_HISTORY = 10;
/** 남은 글자 수를 보여 주기 시작하는 길이. 처음부터 보이면 시끄러워서. */
export const SHOW_COUNT_FROM = 400;

/** 처음 대화창에 보여 줄 예시 질문(문구 키). */
export const EXAMPLE_KEYS = ["chat.example1", "chat.example2", "chat.example3"] as const;

/** 보낼 수 있는 질문인지. 비었거나 길거나 답을 기다리는 중이면 안 됨. */
export function canSend(text: string, busy: boolean): boolean {
  const t = text.trim();
  return !busy && t.length > 0 && t.length <= MAX_MESSAGE;
}

/** 서버로 보낼 앞 대화: 최근 것만(서버 한도 10개). */
export function historyForRequest(messages: ChatMessage[]): ChatMessage[] {
  return messages.slice(-MAX_HISTORY);
}

/** 서버 상태 번호 → 오류 문구 키. 0 은 서버에 닿지 못함. */
export function chatErrorKey(status: number): MessageKey {
  if (status === 0) return "chat.error.offline";
  if (status === 503) return "chat.error.unavailable";
  if (status === 429) return "chat.error.busy";
  return "chat.error.failed";
}
