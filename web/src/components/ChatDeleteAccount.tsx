"use client";
// 계정 삭제 확인. 되돌릴 수 없어서 한 번 더 묻습니다(처리방침 "계정 삭제" · 스토어 조건: 앱 안에서 계정을 지울 수 있어야 함).
import { useState } from "react";
import { useT } from "@/hooks/useLanguage";
import { ApiError } from "@/lib/api";
import { deleteErrorKey } from "@/lib/auth";
import type { MessageKey } from "@/lib/i18n";

type Props = {
  deleteAccount: () => Promise<void>;
  onDeleted: () => void;
  onCancel: () => void;
};

export function ChatDeleteAccount({ deleteAccount, onDeleted, onCancel }: Props) {
  const { t } = useT();
  const [busy, setBusy] = useState(false);
  const [errorKey, setErrorKey] = useState<MessageKey | null>(null);

  const confirm = async () => {
    if (busy) return;
    setBusy(true);
    setErrorKey(null);
    try {
      await deleteAccount();
      onDeleted();
    } catch (e: unknown) {
      setErrorKey(deleteErrorKey(e instanceof ApiError ? e.status : 0));
      setBusy(false);
    }
  };

  return (
    <div className="space-y-3 rounded-xl border border-tangerine p-3" role="alertdialog" aria-labelledby="chat-delete-title">
      <h3 id="chat-delete-title" className="text-base font-semibold text-basalt">
        {t("chat.account.delete")}
      </h3>
      <p className="text-sm text-basalt">{t("chat.account.confirm")}</p>
      {errorKey && (
        <p className="text-sm font-semibold text-tangerine" role="alert">
          {t(errorKey)}
        </p>
      )}
      <div className="flex gap-2">
        <button
          type="button"
          onClick={() => void confirm()}
          disabled={busy}
          className="flex-1 rounded-lg bg-tangerine px-4 py-2 text-sm font-semibold text-white transition-opacity hover:opacity-90 disabled:cursor-not-allowed disabled:opacity-50"
        >
          {busy ? t("chat.account.deleting") : t("chat.account.confirmYes")}
        </button>
        <button
          type="button"
          onClick={onCancel}
          disabled={busy}
          className="flex-1 rounded-lg border border-line px-4 py-2 text-sm font-semibold text-basalt disabled:opacity-50"
        >
          {t("chat.account.cancel")}
        </button>
      </div>
    </div>
  );
}
