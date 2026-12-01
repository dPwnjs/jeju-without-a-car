// 화면이 부를 서버 주소를 고르는 순수 함수입니다.

/** NEXT_PUBLIC_API_URL 값으로 실제 부를 서버 주소를 고릅니다. 비어 있으면 로컬 서버, 끝의 / 는 뗍니다. */
export function resolveApiUrl(defined: string | undefined): string {
  return (defined || "http://localhost:8000").replace(/\/$/, "");
}
