// 고를 수 있는 언어와, 처음 온 사람의 언어를 정하는 규칙.
// 앱의 lib/i18n.dart 와 목록 · 규칙이 같아야 합니다(테스트도 같은 경우를 둠).

/** 언어 이름은 그 언어 글자로 적습니다. 자기 언어를 못 읽는 영어 이름보다 찾기 쉬워서입니다. */
export const LANGUAGES = [
  { code: "en", name: "English" },
  { code: "ko", name: "한국어" },
  { code: "ja", name: "日本語" },
  { code: "zh-Hans", name: "简体中文" },
  { code: "zh-Hant", name: "繁體中文" },
  { code: "ru", name: "Русский" },
  { code: "ar", name: "العربية" },
  { code: "id", name: "Bahasa Indonesia" },
  { code: "hi", name: "हिन्दी" },
  { code: "mn", name: "Монгол" },
] as const;

export type Lang = (typeof LANGUAGES)[number]["code"];

export const DEFAULT_LANG: Lang = "en";

/** 브라우저 저장소에 고른 언어를 두는 이름. */
export const LANG_STORAGE_KEY = "lang";

/** 오른쪽에서 왼쪽으로 쓰는 언어. */
export const isRtl = (lang: Lang) => lang === "ar";

export const isLang = (x: unknown): x is Lang => LANGUAGES.some((l) => l.code === x);

export const langName = (lang: Lang) => LANGUAGES.find((l) => l.code === lang)?.name ?? lang;

/**
 * 브라우저 · 폰의 언어 표기(`zh-TW`, `ko_KR`, `in` …)를 우리 언어로 바꿉니다. 없으면 null.
 * - 중국어: 번체 표기나 대만 · 홍콩 · 마카오면 번체, 그 밖은 간체
 * - `in`: 안드로이드가 아직 쓰는 인도네시아어의 옛 표기
 * - `ne`(네팔어): 네팔 사람도 힌디어를 읽을 수 있어 힌디어로 보여 줍니다(사용자가 정한 것)
 */
export function matchLang(tag: string): Lang | null {
  const parts = tag.trim().toLowerCase().replace(/_/g, "-").split("-");
  const base = parts[0];
  if (base === "zh") {
    return parts.some((p) => p === "hant" || p === "tw" || p === "hk" || p === "mo") ? "zh-Hant" : "zh-Hans";
  }
  if (base === "in") return "id";
  if (base === "ne") return "hi";
  return isLang(base) ? base : null;
}

/** 저장해 둔 언어가 있으면 그것, 없으면 브라우저 · 폰이 바라는 언어 중 첫 번째로 맞는 것, 그것도 없으면 영어. */
export function pickLang(saved: string | null | undefined, preferred: readonly string[]): Lang {
  if (isLang(saved)) return saved;
  for (const tag of preferred) {
    const lang = matchLang(tag);
    if (lang) return lang;
  }
  return DEFAULT_LANG;
}
