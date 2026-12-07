"use client";
// 챗봇 로그인: 이메일을 넣으면 로그인 링크를 보냅니다(비밀번호 없음). 계정마다 무료 질문 3번을 세기 위해 필요합니다.
import { useState } from "react";
import { useT } from "@/hooks/useLanguage";
import { ApiError } from "@/lib/api";
import { looksLikeEmail } from "@/lib/auth";
import type { MessageKey } from "@/lib/i18n";
import { PRIVACY_PATH, PRIVACY_VERSION } from "@/lib/privacy";

type Props = {
  /** consent: 동의한 처리방침 버전. 처음 로그인이 곧 가입이라 체크해야만 보냅니다. */
  sendEmail: (email: string, consent: string) => Promise<void>;
  /** 위에 먼저 보여 줄 안내(링크 만료 · 로그인 만료). */
  notice: MessageKey | null;
  /** 제목 · 설명을 바꿀 때(관리자 화면). 없으면 챗봇 문구. */
  title?: MessageKey;
  why?: MessageKey;
};

export function ChatLogin({ sendEmail, notice, title = "chat.login.title", why = "chat.login.why" }: Props) {
  const { t } = useT();
  const [email, setEmail] = useState("");
  const [phase, setPhase] = useState<"idle" | "sending" | "sent">("idle");
  const [errorKey, setErrorKey] = useState<MessageKey | null>(null);
  const [agreed, setAgreed] = useState(false);

  const submit = async () => {
    if (phase === "sending") return;
    if (!looksLikeEmail(email)) {
      setErrorKey("chat.login.invalid");
      return;
    }
    if (!agreed) {
      setErrorKey("chat.login.consentRequired");
      return;
    }
    setPhase("sending");
    setErrorKey(null);
    try {
      await sendEmail(email.trim(), PRIVACY_VERSION);
      setPhase("sent");
    } catch (e: unknown) {
      const status = e instanceof ApiError ? e.status : 0;
      setPhase("idle");
      // 처리방침 버전이 바뀐 뒤 옛 화면으로 보낸 경우: 다시 체크하게 합니다.
      if (e instanceof ApiError && e.detail === "consent_required") {
        setAgreed(false);
        setErrorKey("chat.login.consentRequired");
        return;
      }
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
      <h3 className="text-base font-semibold text-basalt">{t(title)}</h3>
      <p className="text-sm text-stone">{t(why)}</p>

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
          {/* 개인정보 수집 · 이용 동의(필수). 체크해야 보내기가 켜집니다. 글 전체는 /privacy. */}
          <div className="flex items-start gap-2 pt-1">
            <input
              id="chat-login-consent"
              type="checkbox"
              checked={agreed}
              onChange={(e) => {
                setAgreed(e.target.checked);
                setErrorKey(null);
              }}
              className="mt-1 h-4 w-4 shrink-0 accent-tangerine"
            />
            <label htmlFor="chat-login-consent" className="text-sm text-basalt">
              {t("chat.login.consent")}{" "}
              <a href={PRIVACY_PATH} target="_blank" rel="noopener" className="font-semibold underline hover:no-underline">
                {t("chat.login.privacy")}
              </a>
            </label>
          </div>
          {errorKey && (
            <p className="text-sm font-semibold text-tangerine" role="alert">
              {t(errorKey)}
            </p>
          )}
          <button
            type="submit"
            disabled={phase === "sending" || !email.trim() || !agreed}
            className="w-full rounded-lg bg-tangerine px-4 py-2 text-sm font-semibold text-white transition-opacity hover:opacity-90 disabled:cursor-not-allowed disabled:opacity-50"
          >
            {phase === "sending" ? t("chat.login.sending") : t("chat.login.send")}
          </button>
        </form>
      )}
    </div>
  );
}
