"use client";
// 챗봇 로그인: 이메일을 넣으면 로그인 링크를 보냅니다(비밀번호 없음). 계정마다 무료 질문 3번을 세기 위해 필요합니다.
import { useState } from "react";
import { useT } from "@/hooks/useLanguage";
import { ApiError } from "@/lib/api";
import { looksLikeEmail } from "@/lib/auth";
import type { MessageKey } from "@/lib/i18n";

type Props = {
  sendEmail: (email: string) => Promise<void>;
  /** 위에 먼저 보여 줄 안내(링크 만료 · 로그인 만료). */
  notice: MessageKey | null;
};

export function ChatLogin({ sendEmail, notice }: Props) {
  const { t } = useT();
  const [email, setEmail] = useState("");
  const [phase, setPhase] = useState<"idle" | "sending" | "sent">("idle");
  const [errorKey, setErrorKey] = useState<MessageKey | null>(null);

  const submit = async () => {
    if (phase === "sending") return;
    if (!looksLikeEmail(email)) {
      setErrorKey("chat.login.invalid");
      return;
    }
    setPhase("sending");
    setErrorKey(null);
    try {
      await sendEmail(email.trim());
      setPhase("sent");
    } catch (e: unknown) {
      const status = e instanceof ApiError ? e.status : 0;
      setPhase("idle");
      // 429: 메일 보내기 한도(Supabase 기본 시간당 몇 통). 422 · 400: 서버가 주소 모양을 거절.
      setErrorKey(status === 429 ? "chat.login.limit" : status === 422 || status === 400 ? "chat.login.invalid" : status === 0 ? "chat.error.offline" : "chat.login.failed");
    }
  };

  return (
    <div className="space-y-3">
      {notice && (
        <p className="rounded-xl border border-tangerine px-3 py-2 text-sm text-basalt" role="alert">
          {t(notice)}
        </p>
      )}
      <h3 className="text-base font-semibold text-basalt">{t("chat.login.title")}</h3>
      <p className="text-sm text-stone">{t("chat.login.why")}</p>

      {phase === "sent" ? (
        <div className="space-y-2" role="status">
          <p className="rounded-xl bg-sea/10 px-3 py-2 text-sm text-basalt">
            {t("chat.login.sent", { email: email.trim() })}
          </p>
          <button type="button" onClick={() => setPhase("idle")} className="text-sm font-semibold underline hover:no-underline">
            {t("chat.login.again")}
          </button>
        </div>
      ) : (
        <form
          onSubmit={(e) => {
            e.preventDefault();
            void submit();
          }}
          className="space-y-2"
          noValidate
        >
          <label className="block text-sm font-semibold text-basalt" htmlFor="chat-login-email">
            {t("chat.login.email")}
          </label>
          <input
            id="chat-login-email"
            type="email"
            inputMode="email"
            autoComplete="email"
            dir="ltr"
            value={email}
            onChange={(e) => {
              setEmail(e.target.value);
              setErrorKey(null);
            }}
            maxLength={254}
            className="w-full rounded-lg border border-line bg-mist px-3 py-2 text-sm text-basalt focus:outline-none focus:ring-2 focus:ring-tangerine"
            aria-invalid={errorKey === "chat.login.invalid"}
          />
          {errorKey && (
            <p className="text-sm font-semibold text-tangerine" role="alert">
              {t(errorKey)}
            </p>
          )}
          <button
            type="submit"
            disabled={phase === "sending" || !email.trim()}
            className="w-full rounded-lg bg-tangerine px-4 py-2 text-sm font-semibold text-white transition-opacity hover:opacity-90 disabled:cursor-not-allowed disabled:opacity-50"
          >
            {phase === "sending" ? t("chat.login.sending") : t("chat.login.send")}
          </button>
        </form>
      )}
    </div>
  );
}
