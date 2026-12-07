// 바탕 지도(OpenFreeMap) 글자를 고른 언어로 바꾸는 식. 지도 라이브러리 없이 테스트하려고 순수 함수로 뺐습니다.
// 지도 자료(OpenStreetMap)에는 곳마다 name:ko · name:ja 같은 언어별 이름이 있지만 다 채워져 있지는 않습니다.
// 2026-12 제주 기준: ko · ja · zh-Hans · zh-Hant 는 마을 이름까지 대부분 있고, ru · ar · id · hi 는 큰 지명만, mn 은 거의 없음.
// 그래서 고른 언어 → 영어 → 로마자 표기 → 현지(한국어) 이름 순으로 처음 있는 것을 씁니다.
import type { Lang } from "./i18n";

/** MapLibre 의 text-field 식(expression) */
export type TextField = unknown[];

/** 우리 언어 코드 → 지도 자료의 이름 칸. 지금은 코드가 같지만, 다른 언어를 더할 때 여기서 맞춥니다. */
const NAME_KEY: Record<Lang, string> = {
  en: "name:en",
  ko: "name:ko",
  ja: "name:ja",
  "zh-Hans": "name:zh-Hans",
  "zh-Hant": "name:zh-Hant",
  ru: "name:ru",
  ar: "name:ar",
  id: "name:id",
  hi: "name:hi",
  mn: "name:mn",
};

export function labelField(lang: Lang): TextField {
  // 한국어는 현지 이름(name)이 곧 한국어라, 영어로 넘어가기 전에 그것을 씁니다.
  const keys = lang === "ko" ? ["name:ko", "name"] : [NAME_KEY[lang], "name:en", "name:latin", "name"];
  return ["coalesce", ...[...new Set(keys)].map((k) => ["get", k])];
}
