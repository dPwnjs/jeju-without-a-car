import { describe, expect, it } from "vitest";
import { JEJU_BOUNDS, PLACE_ZOOM, centerAt, fitLatLngs, kmPerPx } from "./mapCamera";

describe("mapCamera", () => {
  it("점이 없으면 섬 전체", () => {
    expect(fitLatLngs([], 9)).toEqual({ kind: "bounds", bounds: JEJU_BOUNDS });
  });

  it("점이 하나면 그곳으로 당기되, 이미 더 가까우면 그대로", () => {
    const p = { lat: 33.5, lng: 126.5 };
    expect(fitLatLngs([p], 9)).toEqual({ kind: "center", center: [126.5, 33.5], zoom: PLACE_ZOOM });
    expect(fitLatLngs([p], 15)).toEqual(centerAt(p, 15));
  });

  it("점이 여럿이면 모두 담는 범위([서,남],[동,북])", () => {
    const c = fitLatLngs([{ lat: 33.5, lng: 126.9 }, { lat: 33.25, lng: 126.3 }], 9);
    expect(c).toEqual({ kind: "bounds", bounds: [[126.3, 33.25], [126.9, 33.5]] });
  });

  it("축척: 확대가 1 오르면 1px 거리는 절반", () => {
    const a = kmPerPx(33.4, 10);
    expect(kmPerPx(33.4, 11)).toBeCloseTo(a / 2, 10);
    // 위도 33.4°, 확대 10 에서 1px ≈ 64m
    expect(a).toBeGreaterThan(0.06);
    expect(a).toBeLessThan(0.07);
  });
});
