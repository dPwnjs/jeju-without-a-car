import { describe, expect, it } from "vitest";
import en from "./messages/en.json";
import { EXAMPLE_KEYS, MAX_MESSAGE, canSend, chatErrorKey, historyForRequest, type ChatMessage } from "./chat";

// 앱의 test/chat_test.dart 와 같은 경우입니다.
describe("chat", () => {
  it("빈 질문 · 500자 넘는 질문 · 기다리는 중에는 못 보냄", () => {
    expect(canSend("  ", false)).toBe(false);
    expect(canSend("hi", true)).toBe(false);
    expect(canSend("a".repeat(MAX_MESSAGE), false)).toBe(true);
    expect(canSend("a".repeat(MAX_MESSAGE + 1), false)).toBe(false);
    expect(canSend("  hi  ", false)).toBe(true);
  });
  it("앞 대화는 최근 10개만 보냄", () => {
    const msgs: ChatMessage[] = Array.from({ length: 13 }, (_, i) => ({ role: i % 2 ? "model" : "user", content: String(i) }));
    const sent = historyForRequest(msgs);
    expect(sent).toHaveLength(10);
    expect(sent[0].content).toBe("3");
    expect(historyForRequest([])).toEqual([]);
  });
  it("서버 상태 번호마다 다른 오류 문구", () => {
    expect(chatErrorKey(0)).toBe("chat.error.offline");
    expect(chatErrorKey(503)).toBe("chat.error.unavailable");
    expect(chatErrorKey(429)).toBe("chat.error.busy");
    expect(chatErrorKey(502)).toBe("chat.error.failed");
    expect(chatErrorKey(422)).toBe("chat.error.failed");
  });
  it("쓰는 문구 키가 en.json 에 모두 있음", () => {
    const keys = [...EXAMPLE_KEYS, ...[0, 503, 429, 502].map(chatErrorKey)];
    for (const k of keys) expect(en).toHaveProperty([k]);
  });
});
