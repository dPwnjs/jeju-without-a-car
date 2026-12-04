"use client";
// 챗봇: 오른쪽 아래(아랍어는 왼쪽 아래) 떠 있는 단추 → 폰에서는 아래에서 올라오는 창, 넓은 화면에서는 작은 창.
// 왼쪽 · 오른쪽 대신 시작 · 끝(end-, rounded-ee-) 속성을 써서 아랍어에서 저절로 뒤집힙니다.
// 로그인 안 됨 → 로그인 칸, 무료 3번을 다 씀 · 키가 거절됨 → 본인 키 칸, 그 밖에는 질문 칸을 보여 줍니다.
import { useCallback, useEffect, useRef, useState } from "react";
import { ChatDeleteAccount } from "@/components/ChatDeleteAccount";
import { ChatKeyForm } from "@/components/ChatKeyForm";
import { ChatLogin } from "@/components/ChatLogin";
import { useAuth } from "@/hooks/useAuth";
import { useChat } from "@/hooks/useChat";
import { useT } from "@/hooks/useLanguage";
import { useOwnKey } from "@/hooks/useOwnKey";
import { EXAMPLE_KEYS, MAX_MESSAGE, SHOW_COUNT_FROM, canSend } from "@/lib/chat";

export function Chat() {
  const { t, lang } = useT();
  const { session, arrival, sendEmail, signOut, getToken, deleteAccount } = useAuth();
  const { ownKey, save: saveKey, clear: clearKey } = useOwnKey();
  // 로그인이 만료돼 로그인 칸으로 돌아갔는지(그 칸에 이유를 보여 줌)
  const [loginExpired, setLoginExpired] = useState(false);
  const onLoginExpired = useCallback(() => {
    setLoginExpired(true);
    signOut();
  }, [signOut]);
  const { state, send, retry, loadQuota, dismissError } = useChat(lang, { getToken, ownKey, onLoginExpired, onBadKey: clearKey });
  // 사람이 열고 닫은 것이 우선. 아직 손대지 않았으면, 로그인 링크를 누르고 막 돌아온 경우에만 열어 둡니다.
  const [openChoice, setOpenChoice] = useState<boolean | null>(null);
  const open = openChoice ?? arrival !== null;
  const setOpen = setOpenChoice;
  const [keyFormOpen, setKeyFormOpen] = useState(false);
  // 계정 삭제: 확인 칸이 열렸는지 · 방금 지웠는지(로그인 칸에 알림)
  const [confirmDelete, setConfirmDelete] = useState(false);
  const [accountDeleted, setAccountDeleted] = useState(false);
  const [input, setInput] = useState("");
  const signedIn = session !== null;
  const endRef = useRef<HTMLDivElement>(null);
  const inputRef = useRef<HTMLTextAreaElement>(null);

  useEffect(() => {
    endRef.current?.scrollIntoView({ behavior: "smooth", block: "end" });
  }, [state.messages.length, state.busy, state.errorKey]);

  useEffect(() => {
    if (open) inputRef.current?.focus();
  }, [open]);

  // 창을 열 때 · 로그인한 직후 남은 무료 횟수를 서버에서 받아 옵니다.
  useEffect(() => {
    if (open && signedIn) void loadQuota();
  }, [open, signedIn, loadQuota]);

  // 무료를 다 썼거나 키가 거절됐으면(본인 키 없음) 질문 칸 대신 키 칸.
  const usedUp = !ownKey && state.freeLeft === 0;
  const showKeyForm = signedIn && (keyFormOpen || usedUp || (!ownKey && state.errorAction === "key"));
  const loginNotice = accountDeleted ? "chat.account.deleted" : arrival === "expired" ? "chat.login.expired" : loginExpired ? "chat.error.login" : null;

  const submit = (text: string) => {
    if (send(text)) setInput("");
  };

  const left = MAX_MESSAGE - input.trim().length;

  return (
    <>
      {!open && (
        <button
          type="button"
          onClick={() => setOpen(true)}
          className="fixed bottom-5 end-5 z-50 flex items-center gap-2 rounded-full bg-tangerine px-4 py-3 font-semibold text-white shadow-lg transition-transform hover:scale-105 active:scale-95"
          aria-label={t("chat.title")}
          aria-expanded={false}
        >
          <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
            <path d="M21 15a2 2 0 0 1-2 2H7l-4 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z" />
          </svg>
          <span>{t("chat.open")}</span>
        </button>
      )}

      {open && (
        <div
          className="fixed inset-x-0 bottom-0 z-50 flex max-h-[85dvh] flex-col overflow-hidden rounded-t-2xl border border-line bg-paper shadow-xl sm:inset-x-auto sm:bottom-5 sm:end-5 sm:w-[380px] sm:rounded-2xl"
          role="dialog"
          aria-label={t("chat.title")}
        >
          <div className="flex items-center justify-between border-b border-line bg-sign px-4 py-3 text-sign-ink">
            <h2 className="text-base font-semibold">{t("chat.title")}</h2>
            <button
              type="button"
              onClick={() => setOpen(false)}
              className="rounded-lg p-1 transition-colors hover:bg-white/10"
              aria-label={t("chat.close")}
            >
              <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" aria-hidden="true">
                <line x1="18" y1="6" x2="6" y2="18" />
                <line x1="6" y1="6" x2="18" y2="18" />
              </svg>
            </button>
          </div>

          {signedIn && (
            <div className="flex flex-wrap items-center justify-between gap-x-3 gap-y-1 border-b border-line px-4 py-2 text-xs text-stone">
              <span>
                {ownKey ? t("chat.ownKeyOn") : typeof state.freeLeft === "number" ? t("chat.freeLeft", { n: state.freeLeft }) : "\u00a0"}
              </span>
              <span className="flex gap-3">
                {ownKey ? (
                  <button type="button" onClick={clearKey} className="underline hover:no-underline">
                    {t("chat.key.remove")}
                  </button>
                ) : (
                  !showKeyForm && (
                    <button type="button" onClick={() => setKeyFormOpen(true)} className="underline hover:no-underline">
                      {t("chat.key.use")}
                    </button>
                  )
                )}
                <button
                  type="button"
                  onClick={() => {
                    setLoginExpired(false);
                    setKeyFormOpen(false);
                    setConfirmDelete(false);
                    setAccountDeleted(false);
                    signOut();
                  }}
                  className="underline hover:no-underline"
                >
                  {t("chat.signOut")}
                </button>
                {!confirmDelete && (
                  <button type="button" onClick={() => setConfirmDelete(true)} className="underline hover:no-underline">
                    {t("chat.account.delete")}
                  </button>
                )}
              </span>
            </div>
          )}

          <div className="min-h-[220px] flex-1 space-y-3 overflow-y-auto p-4" aria-live="polite">
            {!signedIn && (
              <ChatLogin
                sendEmail={(email, consent) => {
                  // 다시 가입하려는 것이니 "삭제했어요" 알림은 지난 일
                  setAccountDeleted(false);
                  return sendEmail(email, consent);
                }}
                notice={loginNotice}
              />
            )}

            {signedIn && confirmDelete && (
              <ChatDeleteAccount
                deleteAccount={deleteAccount}
                onCancel={() => setConfirmDelete(false)}
                onDeleted={() => {
                  // 서버의 계정이 사라졌으니 이 기기에 둔 본인 키도 함께 지웁니다.
                  clearKey();
                  setKeyFormOpen(false);
                  setLoginExpired(false);
                  setConfirmDelete(false);
                  setAccountDeleted(true);
                }}
              />
            )}

            {signedIn && !showKeyForm && state.messages.length === 0 && (
              <div className="space-y-3">
                <p className="text-sm text-stone">{t("chat.empty")}</p>
                <ul className="space-y-2">
                  {EXAMPLE_KEYS.map((k) => (
                    <li key={k}>
                      <button
                        type="button"
                        onClick={() => submit(t(k))}
                        disabled={state.busy}
                        className="w-full rounded-xl border border-line px-3 py-2 text-start text-sm transition-colors hover:border-tangerine disabled:opacity-50"
                      >
                        {t(k)}
                      </button>
                    </li>
                  ))}
                </ul>
              </div>
            )}

            {state.messages.map((m, i) => (
              <div key={i} className={`flex ${m.role === "user" ? "justify-end" : "justify-start"}`}>
                <div
                  dir="auto"
                  className={`max-w-[85%] whitespace-pre-wrap rounded-2xl px-4 py-2 text-sm ${
                    m.role === "user" ? "rounded-ee-md bg-tangerine text-white" : "rounded-es-md bg-sea/10 text-basalt"
                  }`}
                >
                  {m.content}
                </div>
              </div>
            ))}

            {state.busy && (
              <div className="flex justify-start">
                <div className="flex items-center gap-2 rounded-2xl rounded-es-md bg-sea/10 px-4 py-2 text-sm text-basalt">
                  <span className="animate-pulse">{t("chat.thinking")}</span>
                </div>
              </div>
            )}

            {/* 로그인 · 키 오류는 아래 로그인 칸 · 키 칸이 안내하므로 여기서는 "다시 시도"할 오류만 */}
            {signedIn && state.errorKey && state.errorAction === "retry" && (
              <div className="flex items-center justify-between gap-3 rounded-xl border border-tangerine bg-paper px-3 py-2 text-sm text-basalt" role="alert">
                <span>{t(state.errorKey)}</span>
                <button type="button" onClick={() => retry()} className="shrink-0 font-semibold underline hover:no-underline">
                  {t("state.tryAgain")}
                </button>
              </div>
            )}
            <div ref={endRef} />
          </div>

          {showKeyForm && (
            <ChatKeyForm
              getToken={getToken}
              usedUp={usedUp}
              initialError={state.errorKey === "chat.key.invalid" ? "chat.key.invalid" : null}
              onLoginExpired={onLoginExpired}
              onCancel={
                usedUp
                  ? null
                  : () => {
                      setKeyFormOpen(false);
                      // 거절된 키 때문에 열린 칸이면 그 오류도 지워야 닫힘
                      dismissError();
                    }
              }
              onSaved={(k) => {
                saveKey(k);
                setKeyFormOpen(false);
                // 키 때문에 막혔던 질문은 새 키로 바로 다시 보냄
                if (state.errorAction === "key") retry(k);
              }}
            />
          )}

          {signedIn && !showKeyForm && <p className="border-t border-line px-4 py-2 text-center text-[11px] text-stone">{t("chat.privacy")}</p>}

          {signedIn && !showKeyForm && (
            <form
              onSubmit={(e) => {
                e.preventDefault();
                submit(input);
              }}
              className="border-t border-line p-3"
            >
              <div className="flex items-end gap-2">
                <textarea
                  ref={inputRef}
                  value={input}
                  onChange={(e) => setInput(e.target.value)}
                  onKeyDown={(e) => {
                    // Enter 는 보내기, Shift+Enter 는 줄 바꿈(일본어 · 중국어 입력기에서 글자를 고르는 Enter 는 빼고)
                    if (e.key === "Enter" && !e.shiftKey && !e.nativeEvent.isComposing) {
                      e.preventDefault();
                      submit(input);
                    }
                  }}
                  placeholder={t("chat.placeholder")}
                  aria-label={t("chat.placeholder")}
                  maxLength={MAX_MESSAGE + 50}
                  rows={1}
                  dir="auto"
                  className="max-h-28 min-h-[40px] flex-1 resize-none rounded-lg border border-line bg-mist px-3 py-2 text-sm text-basalt focus:outline-none focus:ring-2 focus:ring-tangerine"
                  autoComplete="off"
                />
                <button
                  type="submit"
                  disabled={!canSend(input, state.busy)}
                  className="rounded-lg bg-tangerine px-4 py-2 text-sm font-semibold text-white transition-opacity hover:opacity-90 disabled:cursor-not-allowed disabled:opacity-50"
                >
                  {t("chat.send")}
                </button>
              </div>
              {input.trim().length >= SHOW_COUNT_FROM && (
                <p className={`mt-1 text-end text-xs ${left < 0 ? "text-tangerine font-semibold" : "text-stone"}`}>{t("chat.charsLeft", { n: left })}</p>
              )}
            </form>
          )}
        </div>
      )}
    </>
  );
}
