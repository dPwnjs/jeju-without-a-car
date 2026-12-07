import { describe, expect, it } from "vitest";
import { LANGUAGES } from "./i18n";
import { labelField } from "./mapLabels";

// MapLibre 의 coalesce 를 흉내 내어, 식이 실제로 어떤 글자를 고르는지 봅니다.
function pick(field: unknown[], props: Record<string, string>): string | null {
  const [op, ...args] = field as [string, ...[string, string][]];
  expect(op).toBe("coalesce");
  for (const [get, key] of args) {
    expect(get).toBe("get");
    if (props[key]) return props[key];
  }
  return null;
}

const SEOGWIPO = { name: "서귀포시", "name:ko": "서귀포시", "name:en": "Seogwipo", "name:latin": "Seogwipo-si", "name:ja": "西帰浦市", "name:zh-Hant": "西歸浦市" };
const ROAD = { name: "연북로", "name:latin": "Yeonbuk-ro" }; // 영어 이름이 없는 길

describe("mapLabels", () => {
  it("고른 언어 이름이 있으면 그것", () => {
    expect(pick(labelField("ja"), SEOGWIPO)).toBe("西帰浦市");
    expect(pick(labelField("zh-Hant"), SEOGWIPO)).toBe("西歸浦市");
    expect(pick(labelField("ko"), SEOGWIPO)).toBe("서귀포시");
  });

  it("없으면 영어, 영어도 없으면 로마자, 그것도 없으면 현지 이름", () => {
    expect(pick(labelField("mn"), SEOGWIPO)).toBe("Seogwipo");
    expect(pick(labelField("ru"), ROAD)).toBe("Yeonbuk-ro");
    expect(pick(labelField("ar"), { name: "오름" })).toBe("오름");
  });

  it("한국어는 영어로 넘어가지 않고 현지 이름", () => {
    expect(pick(labelField("ko"), ROAD)).toBe("연북로");
  });

  it("모든 언어에 식이 있고, 같은 칸을 두 번 보지 않음", () => {
    for (const { code } of LANGUAGES) {
      const keys = labelField(code).slice(1).map((a) => (a as string[])[1]);
      expect(new Set(keys).size).toBe(keys.length);
      expect(keys.at(-1)).toBe("name");
    }
  });
});
