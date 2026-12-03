import { describe, expect, it } from "vitest";
import { arrivalText, bilingual, fmtKm, fmtM, scaleBar, stopsAwayText, walkMinutes } from "./format";
import { translator } from "./i18n";

const en = translator("en");

describe("format", () => {
  it("거리 문구", () => {
    expect(fmtKm(0.089, en)).toBe("89 m away");
    expect(fmtKm(1.234, en)).toBe("1.2 km away");
    expect(fmtKm(46.4, en)).toBe("46 km away");
    expect(fmtM(138, en)).toBe("140 m");
    expect(fmtM(1629, en)).toBe("1.6 km");
  });
  it("걷는 시간은 최소 1분", () => {
    expect(walkMinutes(10)).toBe(1);
    expect(walkMinutes(138)).toBe(2);
  });
  it("도착 문구", () => {
    expect(arrivalText(null, en)).toBe("On its way");
    expect(arrivalText(1, en)).toBe("Arriving now");
    expect(arrivalText(7, en)).toBe("7 min");
    expect(stopsAwayText(1, en)).toBe("1 stop away");
    expect(stopsAwayText(3, en)).toBe("3 stops away");
    expect(stopsAwayText(null, en)).toBe("");
  });
  it("두 언어 이름", () => {
    expect(bilingual("Jeju Bank", "제주은행")).toBe("Jeju Bank (제주은행)");
    expect(bilingual("", "월정")).toBe("월정");
    // 한국어 화면: 서버가 두 칸에 같은 한국어를 줌 → 한 번만
    expect(bilingual("제주은행", "제주은행")).toBe("제주은행");
  });
  it("축척 막대는 90px 를 넘지 않는 가장 긴 값", () => {
    // 섬 전체(약 81km)를 348px 에 그리면 1px ≈ 0.232km → 20km 막대 ≈ 86px
    const bar = scaleBar(81 / 348, en);
    expect(bar.label).toBe("20 km");
    expect(bar.px).toBeLessThanOrEqual(90);
    expect(scaleBar(0.005, en).label).toBe("200 m");
  });
});
