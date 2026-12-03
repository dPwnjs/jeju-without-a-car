// 고를 수 있는 언어와, 처음 온 사람의 언어를 정하는 규칙, 그리고 화면 문구 번역.
// 앱의 lib/i18n.dart 와 목록 · 규칙이 같아야 합니다(테스트도 같은 경우를 둠).
// 서버 api/services/i18n.py 의 LANGS 와도 같아야 합니다(AGENTS.md).
import en from "./messages/en.json";
import zhHans from "./messages/zh-Hans.json";
import zhHant from "./messages/zh-Hant.json";
import ja from "./messages/ja.json";
import ru from "./messages/ru.json";
import ar from "./messages/ar.json";
import ko from "./messages/ko.json";
import id from "./messages/id.json";
import hi from "./messages/hi.json";
import mn from "./messages/mn.json";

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

// ── 화면 문구 ──
// 문구는 messages/<lang>.json 에 납작한 키로 둡니다(앱도 같은 파일을 쓸 수 있게 JSON).
// 영어(en.json)가 기준이고, 다른 언어에 없는 문구는 영어로 보여 줍니다. 그래서 번역을 조금씩 채워도 화면이 비지 않습니다.

export type MessageKey = keyof typeof en;
/** 복수형이 있는 문구의 이름(`places.count_one` · `places.count_other` → `places.count`). */
export type PluralKey = MessageKey extends infer K ? (K extends `${infer B}_other` ? B : never) : never;
export type Messages = Partial<Record<string, string>>;
export type Vars = Record<string, string | number>;

/** 언어별 사전. 언어 파일을 더하면 여기에 넣습니다(빠뜨리면 i18n.test.ts 가 실패). */
export const MESSAGES: Partial<Record<Lang, Messages>> = {
  en,
  "zh-Hans": zhHans,
  "zh-Hant": zhHant,
  ja,
  ru,
  ar,
  ko,
  id,
  hi,
  mn,
};

export type PluralCategory = "zero" | "one" | "two" | "few" | "many" | "other";

/**
 * 0 이상의 정수 n 이 그 언어에서 어떤 복수형인지(유니코드 CLDR 규칙).
 * 브라우저의 Intl.PluralRules 를 쓰지 않고 직접 적은 것은 앱(Dart)에서도 똑같이 옮기기 위해서입니다.
 * 맞는지는 테스트가 Intl.PluralRules 와 0~300 을 비교해 확인합니다.
 */
export function pluralCategory(lang: Lang, n: number): PluralCategory {
  const n10 = n % 10;
  const n100 = n % 100;
  switch (lang) {
    case "en":
    case "mn":
      return n === 1 ? "one" : "other";
    case "id":
    case "zh-Hans":
    case "zh-Hant":
      return "other";
    case "hi":
      return n === 0 || n === 1 ? "one" : "other";
    case "ru":
      if (n10 === 1 && n100 !== 11) return "one";
      if (n10 >= 2 && n10 <= 4 && (n100 < 12 || n100 > 14)) return "few";
      return "many";
    case "ar":
      if (n === 0) return "zero";
      if (n === 1) return "one";
      if (n === 2) return "two";
      if (n100 >= 3 && n100 <= 10) return "few";
      if (n100 >= 11) return "many";
      return "other";
    default: // ko · ja · 중국어 · 인도네시아어는 복수형이 없습니다
      return "other";
  }
}

// 아랍어 문장 안에 영어 · 한국어 이름이나 숫자를 끼우면 괄호 · 쉼표 위치가 뒤섞입니다.
// 끼우는 값을 유니코드 고립 문자(FSI … PDI)로 감싸 따로 배치되게 합니다.
// 번역이 없어 영어로 대신 보여 줄 때는 문장 전체를 왼쪽→오른쪽(LRI … PDI)으로 묶습니다("26 places" 가 "places 26" 으로 뒤집히지 않게).
const FSI = "\u2068";
const LRI = "\u2066";
const PDI = "\u2069";

/** `{이름}` 자리를 값으로 채웁니다. 값이 없는 자리는 그대로 둡니다(빠진 것이 눈에 보이게). */
export function fill(template: string, vars: Vars = {}, isolate = false): string {
  return template.replace(/\{(\w+)\}/g, (whole, name: string) => {
    if (!(name in vars)) return whole;
    const value = String(vars[name]);
    return isolate ? FSI + value + PDI : value;
  });
}

export type Translator = {
  lang: Lang;
  t: (key: MessageKey, vars?: Vars) => string;
  /** 수에 따라 복수형을 고릅니다. `{n}` 은 저절로 채워집니다. */
  tn: (key: PluralKey, n: number, vars?: Vars) => string;
  /** 문장들을 잇습니다. 빈 문장은 뺍니다. */
  sentences: (parts: string[]) => string;
};

/**
 * 문장들을 잇습니다. 일본어 · 중국어 문장 끝(。！？) 뒤에는 띄어 쓰지 않고, 그 밖에는 한 칸 띄웁니다.
 * 언어가 아니라 앞 문장 끝 글자로 정하는 것은, 번역이 덜 된 문구가 영어로 섞여 나와도 맞게 하려고입니다.
 */
export function joinSentences(parts: string[]): string {
  return parts.filter(Boolean).reduce((all, part) => (all === "" ? part : all + (/[。！？]$/.test(all) ? "" : " ") + part), "");
}

export function translator(lang: Lang, messages: Partial<Record<Lang, Messages>> = MESSAGES): Translator {
  const own = messages[lang] ?? {};
  const english: Messages = en;
  const isolate = isRtl(lang);
  const fallback = (text: string) => (isolate ? LRI + text + PDI : text);
  const t = (key: MessageKey, vars?: Vars) => {
    const text = own[key];
    return text ? fill(text, vars, isolate) : fallback(fill(english[key] || key, vars, isolate));
  };
  const tn = (key: PluralKey, n: number, vars?: Vars) => {
    const all = { n, ...vars };
    // 그 언어의 알맞은 형태 → 그 언어의 기본(other) 형태 → 영어 순서로 찾습니다.
    const text = own[`${key}_${pluralCategory(lang, n)}`] || own[`${key}_other`];
    if (text) return fill(text, all, isolate);
    return fallback(fill(english[`${key}_${pluralCategory("en", n)}`] || english[`${key}_other`] || key, all, isolate));
  };
  // 오른쪽→왼쪽 문단에서 영어로 대신 나온 문장(LRI…PDI)이 둘 이상 이어지면 서로 자리가 바뀝니다.
  // 이어진 것끼리 풀어서 하나로 다시 묶습니다.
  const sentences = (parts: string[]) => {
    if (!isolate) return joinSentences(parts);
    const groups: string[] = [];
    let run: string[] = [];
    const flush = () => {
      if (run.length) groups.push(LRI + joinSentences(run) + PDI);
      run = [];
    };
    for (const part of parts.filter(Boolean)) {
      if (part.startsWith(LRI) && part.endsWith(PDI)) run.push(part.slice(1, -1));
      else {
        flush();
        groups.push(part);
      }
    }
    flush();
    return joinSentences(groups);
  };
  return { lang, t, tn, sentences };
}
