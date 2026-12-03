import fs from "node:fs";
import { fileURLToPath } from "node:url";
import { describe, expect, it } from "vitest";
import en from "./messages/en.json";
import {
  LANGUAGES,
  MESSAGES,
  fill,
  isLang,
  isRtl,
  langName,
  matchLang,
  pickLang,
  joinSentences,
  pluralCategory,
  translator,
  type Lang,
  type Messages,
} from "./i18n";

// 앱의 test/i18n_test.dart 와 같은 경우입니다.
describe("i18n", () => {
  it("언어 10개, 영어가 처음", () => {
    expect(LANGUAGES.map((l) => l.code)).toEqual(["en", "ko", "ja", "zh-Hans", "zh-Hant", "ru", "ar", "id", "hi", "mn"]);
    expect(langName("ja")).toBe("日本語");
  });
  it("브라우저 · 폰 언어 표기를 우리 언어로", () => {
    expect(matchLang("ko-KR")).toBe("ko");
    expect(matchLang("ko_KR")).toBe("ko");
    expect(matchLang("EN-us")).toBe("en");
    expect(matchLang("ja")).toBe("ja");
    expect(matchLang("ru-RU")).toBe("ru");
    expect(matchLang("ar-SA")).toBe("ar");
    expect(matchLang("mn-MN")).toBe("mn");
    expect(matchLang("hi-IN")).toBe("hi");
  });
  it("중국어는 번체 표기 · 대만 · 홍콩 · 마카오면 번체, 그 밖은 간체", () => {
    expect(matchLang("zh")).toBe("zh-Hans");
    expect(matchLang("zh-CN")).toBe("zh-Hans");
    expect(matchLang("zh-SG")).toBe("zh-Hans");
    expect(matchLang("zh-Hans-CN")).toBe("zh-Hans");
    expect(matchLang("zh-TW")).toBe("zh-Hant");
    expect(matchLang("zh-HK")).toBe("zh-Hant");
    expect(matchLang("zh_MO")).toBe("zh-Hant");
    expect(matchLang("zh-Hant")).toBe("zh-Hant");
  });
  it("옛 인도네시아어 표기 in, 네팔어는 힌디어, 모르는 언어는 없음", () => {
    expect(matchLang("in-ID")).toBe("id");
    expect(matchLang("id-ID")).toBe("id");
    expect(matchLang("ne-NP")).toBe("hi");
    expect(matchLang("ms-MY")).toBeNull();
    expect(matchLang("fr")).toBeNull();
    expect(matchLang("")).toBeNull();
  });
  it("고르는 순서: 저장한 것 → 바라는 언어 중 첫 번째로 맞는 것 → 영어", () => {
    expect(pickLang("ar", ["ko-KR"])).toBe("ar");
    expect(pickLang(null, ["ms-MY", "zh-TW", "en"])).toBe("zh-Hant");
    expect(pickLang("xx", ["fr-FR"])).toBe("en");
    expect(pickLang(undefined, [])).toBe("en");
  });
  it("아랍어만 오른쪽에서 왼쪽", () => {
    expect(LANGUAGES.filter((l) => isRtl(l.code)).map((l) => l.code)).toEqual(["ar"]);
  });
});

// ── 화면 문구 번역 ──
// 앱의 test/i18n_test.dart 에도 같은 경우를 둡니다(다음 단계).

const FAKE: Partial<Record<Lang, Messages>> = {
  en,
  ja: { "map.title": "地図", "places.count_other": "{n}か所", "live.title": "{stop}のバス", "card.kakao": "" },
  ru: { "places.count_one": "{n} место", "places.count_few": "{n} места", "places.count_many": "{n} мест" },
  mn: { "places.count_other": "{n} газар" }, // one 꼴을 빠뜨린 사전
  ar: { "live.title": "الحافلات في {stop}" },
};

describe("문구 번역", () => {
  it("그 언어 문구, 없거나 빈 문구는 영어", () => {
    const ja = translator("ja", FAKE);
    expect(ja.t("map.title")).toBe("地図");
    expect(ja.t("live.title", { stop: "済州銀行" })).toBe("済州銀行のバス");
    expect(ja.t("map.help")).toBe(en["map.help"]);
    expect(ja.t("card.kakao")).toBe("Open in KakaoMap"); // 빈 글은 번역 안 한 것
    expect(translator("hi", FAKE).t("map.title")).toBe("Map"); // 사전이 아예 없는 언어
  });
  it("자리 채우기: 값 없는 자리는 그대로 남겨 빠진 것이 보이게", () => {
    expect(fill("{a} and {b}", { a: 1 })).toBe("1 and {b}");
    expect(fill("{n} min", { n: 0 })).toBe("0 min");
  });
  it("복수형: 그 언어 규칙대로 → 그 언어 other → 영어", () => {
    const ru = translator("ru", FAKE);
    expect([1, 3, 5, 11, 21, 22, 25].map((n) => ru.tn("places.count", n))).toEqual([
      "1 место", "3 места", "5 мест", "11 мест", "21 место", "22 места", "25 мест",
    ]);
    expect(translator("ja", FAKE).tn("places.count", 1)).toBe("1か所");
    expect(translator("mn", FAKE).tn("places.count", 1)).toBe("1 газар"); // one 이 없으면 그 언어 other
    expect(translator("ko", FAKE).tn("places.count", 1)).toBe("1 place"); // 사전이 없으면 영어 규칙으로
    expect(translator("ko", FAKE).tn("places.count", 26)).toBe("26 places");
    expect(translator("en", FAKE).tn("places.countNearest", 2, {})).toBe("2 places, nearest first");
  });
  it("아랍어만 끼운 값을 고립 문자로 감쌈(괄호 · 쉼표가 뒤섞이지 않게)", () => {
    expect(translator("ar", FAKE).t("live.title", { stop: "Jeju Bank (제주은행)" })).toBe("الحافلات في \u2068Jeju Bank (제주은행)\u2069");
    // 영어로 대신 보여 줄 때는 문장 전체를 왼쪽→오른쪽으로 묶음
    expect(translator("ar", FAKE).t("map.title")).toBe("\u2066Map\u2069");
    // 영어로 대신 나온 문장이 이어지면 하나로 묶음(자리가 바뀌지 않게), 아랍어 문장과는 따로
    const ar = translator("ar", FAKE);
    expect(ar.sentences([ar.t("locate.found"), ar.t("map.help")])).toBe("\u2066Found you. Tap a pin to see the place. Drag to move, pinch or use + and − to zoom.\u2069");
    expect(ar.sentences(["عربي.", ar.t("locate.found")])).toBe("عربي. \u2066Found you.\u2069");
    expect(translator("ar", FAKE).tn("places.count", 26)).toBe("\u2066\u206826\u2069 places\u2069");
    expect(translator("en", FAKE).t("live.title", { stop: "Jeju Bank (제주은행)" })).toBe("Live buses at Jeju Bank (제주은행)");
  });
  it("문장 잇기: 。！？ 뒤는 붙이고 그 밖에는 한 칸, 빈 문장은 뺌 (영어가 섞여도 맞게)", () => {
    expect(joinSentences(["Found you.", "", "Closest place: X."])).toBe("Found you. Closest place: X.");
    expect(joinSentences(["見つかりました。", "最寄り：X。"])).toBe("見つかりました。最寄り：X。");
    expect(joinSentences(["見つかりました！", "Closest place: X."])).toBe("見つかりました！Closest place: X.");
    expect(joinSentences(["Naver Map gives you both.", "地図で開く。"])).toBe("Naver Map gives you both. 地図で開く。");
    expect(joinSentences(["", ""])).toBe("");
  });
  it("복수형 규칙이 브라우저(Intl.PluralRules)와 같음 — 0~300, 10개 언어", () => {
    for (const { code } of LANGUAGES) {
      const intl = new Intl.PluralRules(code);
      for (let n = 0; n <= 300; n++) expect(pluralCategory(code, n), `${code} ${n}`).toBe(intl.select(n));
    }
  });
});

// ── 문구 파일 검사: 번역을 채우는 단계에서 오타 · 빠진 자리 · 빠진 복수형을 잡습니다 ──

const DIR = fileURLToPath(new URL("./messages", import.meta.url));
const FILES = fs.readdirSync(DIR).filter((f) => f.endsWith(".json")).sort();
const english: Messages = en;
const PLURAL = /^(.+)_(zero|one|two|few|many|other)$/;
const holes = (text: string) => new Set([...text.matchAll(/\{(\w+)\}/g)].map((m) => m[1]));
const categories = (lang: Lang) => new Set(Array.from({ length: 301 }, (_, n) => pluralCategory(lang, n)));
/** 영어에서 복수형인 문구의 이름(`places.count`)과 그 꼴들이 쓰는 자리 이름 전부. */
const englishPlurals = new Map<string, Set<string>>();
for (const [key, text] of Object.entries(english)) {
  const m = key.match(PLURAL);
  if (m && english[`${m[1]}_other`] !== undefined) {
    englishPlurals.set(m[1], new Set([...(englishPlurals.get(m[1]) ?? []), ...holes(text ?? "")]));
  }
}

/** 그 언어에서 이 복수형 꼴이 쓰이는 수의 개수(0~300). 둘 이상이면 문구에 수({n})가 꼭 있어야 합니다. */
const numbersFor = (lang: Lang, cat: string) => Array.from({ length: 301 }, (_, n) => pluralCategory(lang, n)).filter((c) => c === cat).length;

/** 문구 파일 하나의 문제 목록(없으면 빈 목록). 실제 파일과 일부러 틀린 가짜에 같이 씁니다. */
function problems(lang: Lang, data: Record<string, unknown>): string[] {
  const out: string[] = [];
  const cats = categories(lang);
  const seen = new Map<string, Set<string>>();
  for (const [key, value] of Object.entries(data)) {
    if (typeof value !== "string" || value.trim() === "") {
      out.push(`${key}: 빈 글`);
      continue;
    }
    const m = key.match(PLURAL);
    if (m && englishPlurals.has(m[1])) {
      const [, base, cat] = m;
      if (!cats.has(cat as PluralCategoryName)) out.push(`${key}: 이 언어에 없는 복수형`);
      const extra = [...holes(value)].filter((h) => !englishPlurals.get(base)!.has(h));
      if (extra.length) out.push(`${key}: 영어에 없는 자리 ${extra.join()}`);
      // 여러 수에 쓰이는 꼴(일본어 other, 러시아어 one = 1 · 21 · 31 …)에서 수가 빠지면 "21" 이 "한 곳"으로 나옵니다.
      if (holes(english[`${base}_other`] ?? "").has("n") && numbersFor(lang, cat) >= 2 && !holes(value).has("n")) {
        out.push(`${key}: {n} 빠짐`);
      }
      seen.set(base, new Set([...(seen.get(base) ?? []), cat]));
    } else if (english[key] === undefined) {
      out.push(`영어에 없는 문구 ${key}`);
    } else if ([...holes(value)].sort().join() !== [...holes(english[key]!)].sort().join()) {
      out.push(`${key}: 자리 이름이 영어와 다름`);
    }
  }
  for (const [base, got] of seen) {
    const missing = [...cats].filter((c) => !got.has(c)).sort();
    if (missing.length) out.push(`${base}: 복수형 꼴 빠짐 ${missing.join()}`);
  }
  return out;
}
type PluralCategoryName = ReturnType<typeof pluralCategory>;

describe("문구 파일 (messages/*.json)", () => {
  it("파일 이름은 우리 언어이고, 모두 MESSAGES 에 넣었음", () => {
    const langs = FILES.map((f) => f.replace(/\.json$/, ""));
    expect(langs.every(isLang), langs.join()).toBe(true);
    expect(Object.keys(MESSAGES).sort()).toEqual(langs);
  });

  it.each(FILES)("%s: 영어에 있는 문구만 · 자리 이름이 영어와 같음 · 복수형은 그 언어의 모든 꼴과 수", (file) => {
    const lang = file.replace(/\.json$/, "") as Lang;
    expect(problems(lang, JSON.parse(fs.readFileSync(`${DIR}/${file}`, "utf-8")))).toEqual([]);
  });

  it("검사가 흔한 실수를 실제로 잡음(일부러 틀린 사전)", () => {
    expect(problems("ja", { "places.count_other": "か所", "live.stopsAway_other": "あと{n}停留所" })).toEqual(["places.count_other: {n} 빠짐"]);
    expect(problems("ru", { "places.count_one": "одно место", "places.count_few": "{n} места", "places.count_many": "{n} мест" })).toEqual([
      "places.count_one: {n} 빠짐", // one 은 1 · 21 · 31 … 에 쓰임
    ]);
    expect(problems("ru", { "places.count_one": "{n} место", "places.count_other": "{n} мест" })).toEqual([
      "places.count_other: 이 언어에 없는 복수형",
      "places.count: 복수형 꼴 빠짐 few,many",
    ]);
    // 아랍어 zero · one · two 는 한 수에만 쓰여 수를 안 써도 됨(예: "لا أماكن")
    const ar = { zero: "لا أماكن", one: "مكان واحد", two: "مكانان", few: "{n} أماكن", many: "{n} مكانًا", other: "{n} مكان" };
    expect(problems("ar", Object.fromEntries(Object.entries(ar).map(([c, v]) => [`places.count_${c}`, v])))).toEqual([]);
    expect(problems("ja", { "map.titel": "地図", "live.title": "{place}のバス", "map.help": " ", "card.kakao": 3 })).toEqual([
      "영어에 없는 문구 map.titel",
      "live.title: 자리 이름이 영어와 다름",
      "map.help: 빈 글",
      "card.kakao: 빈 글",
    ]);
  });
});
