"use client";
// 본인 Gemini 키. 이 기기(브라우저 저장소)에만 두고 질문할 때마다 함께 보냅니다. 서버는 저장하지 않습니다.
import { useCallback, useSyncExternalStore } from "react";

const KEY = "chat.ownKey";
const listeners = new Set<() => void>();
let memory: string | null = null; // 저장소를 못 쓰는 브라우저에서도 이번 방문 동안은 유지

function read(): string | null {
  try {
    return localStorage.getItem(KEY) ?? memory;
  } catch {
    return memory;
  }
}

function write(v: string | null) {
  memory = v;
  try {
    if (v === null) localStorage.removeItem(KEY);
    else localStorage.setItem(KEY, v);
  } catch {
    // memory 로 유지
  }
  listeners.forEach((fn) => fn());
}

function subscribe(onChange: () => void) {
  listeners.add(onChange);
  window.addEventListener("storage", onChange);
  return () => {
    listeners.delete(onChange);
    window.removeEventListener("storage", onChange);
  };
}

export function useOwnKey() {
  const ownKey = useSyncExternalStore(subscribe, read, () => null);
  const save = useCallback((k: string) => write(k.trim()), []);
  const clear = useCallback(() => write(null), []);
  return { ownKey, save, clear };
}
