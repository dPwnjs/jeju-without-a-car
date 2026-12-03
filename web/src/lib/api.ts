// 이 파일이 하는 일: 서버(FastAPI)와 통하는 유일한 문입니다.
// 화면은 fetch 를 직접 부르지 않고 여기 함수만 씁니다. 주소·응답 모양은 docs/api.md 를 따릅니다.
import { resolveApiUrl } from "./apiUrl";
import type { Lang } from "./i18n";
import type { Arrivals, NearStop, Place } from "./types";

export const API_URL = resolveApiUrl(process.env.NEXT_PUBLIC_API_URL);

/** 서버가 오류를 돌려줬을 때(또는 서버에 닿지 못했을 때) 던지는 오류. 화면 문구는 status 로 고릅니다(message 는 개발용 영어). */
export class ApiError extends Error {
  status: number; // 서버에 닿지 못했으면 0
  constructor(status: number, message: string) {
    super(message);
    this.name = "ApiError";
    this.status = status;
  }
}

async function request<T>(path: string, init?: RequestInit): Promise<T> {
  let response: Response;
  try {
    response = await fetch(`${API_URL}${path}`, { cache: "no-store", ...init });
  } catch {
    throw new ApiError(0, "Can’t reach the server. Please try again in a moment.");
  }
  if (!response.ok) throw new ApiError(response.status, `The server answered ${response.status}.`);
  return (await response.json()) as T;
}

export const api = {
  places: (lang: Lang) => request<{ items: Place[] }>(`/places?lang=${encodeURIComponent(lang)}`).then((r) => r.items),
  nearestStop: (lat: number, lng: number, lang: Lang) =>
    request<NearStop>(`/stops/nearest?lat=${lat.toFixed(5)}&lng=${lng.toFixed(5)}&lang=${encodeURIComponent(lang)}`),
  arrivals: (stationIds: string[]) =>
    request<Arrivals>(`/arrivals?stations=${stationIds.map(encodeURIComponent).join(",")}`),
  chat: (message: string, history: { role: string; content: string }[], lang: Lang) =>
    request<{ response: string }>("/chat", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ message, history, lang }),
    }).then((r) => r.response),
};
