"use client";
// 챗봇 플로팅 버튼 + 대화창. useChat 훅으로 상태 관리.
import { useState, useRef, useEffect } from "react";
import { useT } from "@/hooks/useLanguage";
import { useChat, type ChatMessage } from "@/hooks/useChat";

export function Chat() {
  const tr = useT();
  const { t } = tr;
  const { state, send } = useChat(tr.lang);
  const [open, setOpen] = useState(false);
  const [input, setInput] = useState("");
  const [history, setHistory] = useState<ChatMessage[]>([]);
  const messagesEndRef = useRef<HTMLDivElement>(null);
  const inputRef = useRef<HTMLInputElement>(null);

  // 스크롤을 맨 아래로
  const scrollToBottom = () => {
    messagesEndRef.current?.scrollIntoView({ behavior: "smooth" });
  };

  useEffect(() => {
    scrollToBottom();
  }, [state]);

  useEffect(() => {
    if (open) {
      inputRef.current?.focus();
    }
  }, [open]);

  const handleSend = (e: React.FormEvent) => {
    e.preventDefault();
    if (!input.trim()) return;
    const msg = input.trim();
    setInput("");
    send(msg, history);
    setHistory((h) => [...h, { role: "user", content: msg }]);
  };

  const handleRetry = () => {
    const lastUser = [...history].reverse().find((m) => m.role === "user");
    if (lastUser) {
      setHistory((h) => {
        send(lastUser.content, h.filter((m) => m !== lastUser));
        return h.slice(0, -1);
      });
    }
  };

  const messages = state.status === "ok" ? state.messages : [];

  return (
    <>
      {/* 플로팅 버튼 */}
      <button
        type="button"
        onClick={() => setOpen(!open)}
        className="fixed bottom-6 right-6 z-50 rounded-full bg-tangerine p-3 shadow-lg transition-transform hover:scale-105 active:scale-95"
        aria-label={t("chat.title")}
        aria-expanded={open}
      >
        <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" className="text-white">
          <path d="M21 15a2 2 0 0 1-2 2H7l-4 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z" />
        </svg>
      </button>

      {/* 대화창 */}
      {open && (
        <div
          className="fixed bottom-6 right-6 z-50 w-[360px] max-w-[calc(100vw-24px)] rounded-2xl border border-line bg-paper shadow-xl overflow-hidden flex flex-col"
          role="dialog"
          aria-label={t("chat.title")}
        >
          {/* 헤더 */}
          <div className="flex items-center justify-between px-4 py-3 border-b border-line bg-sign text-sign-ink">
            <h3 className="text-base font-semibold">{t("chat.title")}</h3>
            <button
              type="button"
              onClick={() => setOpen(false)}
              className="rounded-lg p-1 hover:bg-white/10 transition-colors"
              aria-label="Close"
            >
              <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
                <line x1="18" y1="6" x2="6" y2="18" />
                <line x1="6" y1="6" x2="18" y2="18" />
              </svg>
            </button>
          </div>

          {/* 메시지 영역 */}
          <div className="flex-1 overflow-y-auto p-4 space-y-3 min-h-[200px] max-h-[400px]">
            {messages.length === 0 && state.status !== "loading" && (
              <p className="text-center text-stone text-sm">{t("chat.empty")}</p>
            )}
            {messages.map((msg, idx) => (
              <div
                key={idx}
                className={`flex ${msg.role === "user" ? "justify-end" : "justify-start"}`}
              >
                <div
                  className={`max-w-[80%] rounded-2xl px-4 py-2 text-sm ${
                    msg.role === "user"
                      ? "bg-tangerine text-white rounded-br-md"
                      : "bg-sea/10 text-ink rounded-bl-md"
                  }`}
                >
                  {msg.content}
                </div>
              </div>
            ))}
            {state.status === "loading" && (
              <div className="flex justify-start">
                <div className="bg-sea/10 text-ink rounded-2xl rounded-bl-md px-4 py-2 text-sm flex items-center gap-2">
                  <span className="animate-pulse">{t("chat.thinking")}</span>
                  <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" className="animate-spin">
                    <circle cx="12" cy="12" r="10" strokeOpacity="0.25" />
                    <path d="M12 2a10 10 0 0 1 10 10" strokeOpacity="1" />
                  </svg>
                </div>
              </div>
            )}
            <div ref={messagesEndRef} />
          </div>

          {/* 개인정보 안내 */}
          <p className="px-4 py-2 text-[11px] text-stone text-center border-t border-line">{t("chat.privacy")}</p>

          {/* 입력 영역 */}
          <form onSubmit={handleSend} className="p-3 border-t border-line">
            {state.status === "error" && (
              <div className="mb-2 flex items-center justify-between text-sm text-rose">
                <span>{t("chat.error")}</span>
                <button type="button" onClick={handleRetry} className="underline hover:no-underline">
                  {t("state.tryAgain")}
                </button>
              </div>
            )}
            <div className="flex items-center gap-2">
              <input
                ref={inputRef}
                type="text"
                value={input}
                onChange={(e) => setInput(e.target.value)}
                placeholder={t("chat.placeholder")}
                className="flex-1 rounded-lg border border-line bg-white px-3 py-2 text-sm focus:outline-none focus:ring-2 focus:ring-tangerine"
                disabled={state.status === "loading"}
                autoComplete="off"
              />
              <button
                type="submit"
                disabled={!input.trim() || state.status === "loading"}
                className="rounded-lg bg-tangerine px-4 py-2 text-sm font-semibold text-white disabled:opacity-50 disabled:cursor-not-allowed hover:opacity-90 transition-opacity"
              >
                {t("chat.send")}
              </button>
            </div>
          </form>
        </div>
      )}
    </>
  );
}