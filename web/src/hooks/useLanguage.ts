"use client";
// 고른 언어를 브라우저 저장소에 기억합니다. 처음 온 사람은 브라우저 언어를 따릅니다.
// useSyncExternalStore: 서버에서 그린 첫 화면(영어)과 브라우저 값이 달라도 깜빡임 경고 없이 맞춰 줍니다.
import { useCallback, useMemo, useSyncExternalStore } from "react";
import { DEFAULT_LANG, LANG_STORAGE_KEY, pickLang, translator, type Lang } from "@/lib/i18n";

const listeners = new Set<() => void>();
// 저장소를 못 쓰는 브라우저(사생활 보호 모드 등)에서도 이번 방문 동안은 고른 언어가 유지되게 둡니다.
let chosenThisVisit: Lang | null = null;

function read(): Lang {
  let saved: string | null = null;
  try {
    saved = localStorage.getItem(LANG_STORAGE_KEY);
  } catch {
    saved = null;
  }
  return pickLang(saved ?? chosenThisVisit, navigator.languages?.length ? navigator.languages : [navigator.language]);
}

function subscribe(onChange: () => void) {
  listeners.add(onChange);
  window.addEventListener("storage", onChange); // 다른 탭에서 바꾼 것도 따라감
  return () => {
    listeners.delete(onChange);
    window.removeEventListener("storage", onChange);
  };
}

export function useLanguage() {
  const lang = useSyncExternalStore(subscribe, read, () => DEFAULT_LANG);
  const choose = useCallback((next: Lang) => {
    chosenThisVisit = next;
    try {
      localStorage.setItem(LANG_STORAGE_KEY, next);
    } catch {
      // 저장 못 해도 이번 방문 동안은 chosenThisVisit 로 유지
    }
    listeners.forEach((fn) => fn());
  }, []);
  return { lang, choose };
}

/** 고른 언어의 문구. 언어 값이 한 곳(저장소)에 있어서 어느 컴포넌트에서 불러도 같은 언어입니다. */
export function useT() {
  const { lang } = useLanguage();
  return useMemo(() => translator(lang), [lang]);
}
