"use client";
// 본인 Gemini 키 넣기. 저장 전에 서버(/chat/key-check)로 진짜 되는 키인지 확인하고, 되면 이 기기에만 저장합니다.
import { useState } from "react";
import { useT } from "@/hooks/useLanguage";
import { ApiError, api } from "@/lib/api";
import { looksLikeKey } from "@/lib/auth";
import type { MessageKey } from "@/lib/i18n";

const AI_STUDIO_URL = "https://aistudio.google.com/apikey";

type Props = {
  getToken: () => Promise<string | null>;
  /** 무료를 다 써서 열렸으면 true(제목이 "무료 3번을 다 썼어요", 닫기 없음). */
  usedUp: boolean;
  /** 앞서 거절된 키 때문에 열렸으면 그 안내. */
  initialError: MessageKey | null;
  onSaved: (key: string) => void;
  onCancel: (() => void) | null;
  onLoginExpired: () => void;
};

export function ChatKeyForm({ getToken, usedUp, initialError, onSaved, onCancel, onLoginExpired }: Props) {
  const { t } = useT();
  const [key, setKey] = useState("");
  const [checking, setChecking] = useState(false);
  const [errorKey, setErrorKey] = useState<MessageKey | null>(initialError);

  const submit = async () => {
    if (checking) return;
    if (!looksLikeKey(key)) {
      setErrorKey("chat.key.invalid");
      return;
    }
    setChecking(true);
    setErrorKey(null);
    try {
      const token = await getToken();
      if (!token) throw new ApiError(401, "Sign in first.", "login_required");
      await api.keyCheck(token, key.trim());
      onSaved(key.trim());
    } catch (e: unknown) {
      const status = e instanceof ApiError ? e.status : 0;
      const detail = e instanceof ApiError ? e.detail : null;
      if (detail === "login_required") onLoginExpired();
      setErrorKey(detail === "own_key_invalid" ? "chat.key.invalid" : status === 0 ? "chat.error.offline" : status === 429 ? "chat.error.busy" : "chat.error.failed");
    } finally {
      setChecking(false);
    }
  };

  return (
    <form
      onSubmit={(e) => {
        e.preventDefault();
        void submit();
      }}
      className="space-y-2 border-t border-line p-3"
      noValidate
    >
      <h3 className="text-sm font-semibold text-basalt">{usedUp ? t("chat.key.title") : t("chat.key.use")}</h3>
      <p className="text-xs text-stone">{t("chat.key.why")}</p>
      <a href={AI_STUDIO_URL} target="_blank" rel="noopener noreferrer" className="inline-block text-sm font-semibold text-sea underline hover:no-underline">
        {t("chat.key.get")} ↗
      </a>
      <label className="block text-sm font-semibold text-basalt" htmlFor="chat-own-key">
        {t("chat.key.label")}
      </label>
      {/* 비밀번호 칸: 화면 · 화면 공유에 키가 그대로 보이지 않게 */}
      <input
        id="chat-own-key"
        type="password"
        autoComplete="off"
        spellCheck={false}
        dir="ltr"
        value={key}
        onChange={(e) => {
          setKey(e.target.value);
          setErrorKey(null);
        }}
        maxLength={200}
        className="w-full rounded-lg border border-line bg-mist px-3 py-2 font-mono text-sm text-basalt focus:outline-none focus:ring-2 focus:ring-tangerine"
        aria-invalid={errorKey === "chat.key.invalid"}
      />
      {errorKey && (
        <p className="text-sm font-semibold text-tangerine" role="alert">
          {t(errorKey)}
        </p>
      )}
      <p className="text-[11px] text-stone">{t("chat.key.stored")}</p>
      <div className="flex gap-2">
        <button
          type="submit"
          disabled={checking || !key.trim()}
          className="flex-1 rounded-lg bg-tangerine px-4 py-2 text-sm font-semibold text-white transition-opacity hover:opacity-90 disabled:cursor-not-allowed disabled:opacity-50"
        >
          {checking ? t("chat.key.checking") : t("chat.key.save")}
        </button>
        {onCancel && (
          <button type="button" onClick={onCancel} className="rounded-lg border border-line px-4 py-2 text-sm font-semibold text-basalt hover:border-tangerine">
            {t("chat.key.cancel")}
          </button>
        )}
      </div>
    </form>
  );
}
