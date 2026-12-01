import { describe, expect, it } from "vitest";
import { arrivalText, bilingual, fmtKm, fmtM, scaleBar, stopsAwayText, walkMinutes } from "./format";

describe("format", () => {
  it("거리 문구", () => {
    expect(fmtKm(0.089)).toBe("89 m away");
    expect(fmtKm(1.234)).toBe("1.2 km away");
    expect(fmtKm(46.4)).toBe("46 km away");
    expect(fmtM(138)).toBe("140 m");
    expect(fmtM(1629)).toBe("1.6 km");
  });
  it("걷는 시간은 최소 1분", () => {
    expect(walkMinutes(10)).toBe(1);
    expect(walkMinutes(138)).toBe(2);
  });
  it("도착 문구", () => {
    expect(arrivalText(null)).toBe("On its way");
    expect(arrivalText(1)).toBe("Arriving now");
    expect(arrivalText(7)).toBe("7 min");
    expect(stopsAwayText(1)).toBe("1 stop away");
    expect(stopsAwayText(null)).toBe("");
  });
  it("두 언어 이름", () => {
    expect(bilingual("Jeju Bank", "제주은행")).toBe("Jeju Bank (제주은행)");
    expect(bilingual("", "월정")).toBe("월정");
  });
  it("축척 막대는 90px 를 넘지 않는 가장 긴 값", () => {
    // 섬 전체(약 81km)를 348px 에 그리면 1px ≈ 0.232km → 20km 막대 ≈ 86px
    const bar = scaleBar(81 / 348);
    expect(bar.label).toBe("20 km");
    expect(bar.px).toBeLessThanOrEqual(90);
    expect(scaleBar(0.005).label).toBe("200 m");
  });
});
