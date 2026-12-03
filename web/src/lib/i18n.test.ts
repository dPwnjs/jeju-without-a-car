import { describe, expect, it } from "vitest";
import { LANGUAGES, isRtl, langName, matchLang, pickLang } from "./i18n";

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
