import { describe, expect, it } from "vitest";
import en from "./messages/en.json";
import { EXAMPLE_KEYS, MAX_MESSAGE, canSend, chatErrorAction, chatErrorKey, historyForRequest, type ChatMessage } from "./chat";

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
  it("서버 상태 번호 · detail 마다 다른 오류 문구", () => {
    expect(chatErrorKey(0)).toBe("chat.error.offline");
    expect(chatErrorKey(503, "chat_unavailable")).toBe("chat.error.unavailable");
    expect(chatErrorKey(429, "chat_busy")).toBe("chat.error.busy");
    expect(chatErrorKey(429, "too_fast")).toBe("chat.error.tooFast");
    expect(chatErrorKey(429, "daily_limit")).toBe("chat.error.dailyLimit");
    expect(chatErrorKey(401, "login_required")).toBe("chat.error.login");
    expect(chatErrorKey(403, "free_used_up")).toBe("chat.key.title");
    expect(chatErrorKey(400, "own_key_invalid")).toBe("chat.key.invalid");
    expect(chatErrorKey(502, "chat_failed")).toBe("chat.error.failed");
    expect(chatErrorKey(422)).toBe("chat.error.failed");
  });
  it("오류 뒤에 할 일", () => {
    expect(chatErrorAction("login_required")).toBe("login");
    expect(chatErrorAction("free_used_up")).toBe("key");
    expect(chatErrorAction("own_key_invalid")).toBe("key");
    expect(chatErrorAction("chat_busy")).toBe("retry");
    expect(chatErrorAction(null)).toBe("retry");
  });
  it("쓰는 문구 키가 en.json 에 모두 있음", () => {
    const details = ["login_required", "free_used_up", "own_key_invalid", "too_fast", "daily_limit", "chat_busy", "chat_unavailable", null];
    const keys = [...EXAMPLE_KEYS, chatErrorKey(0), ...details.map((d) => chatErrorKey(400, d))];
    for (const k of keys) expect(en).toHaveProperty([k]);
  });
});
