import { describe, expect, it } from "vitest";
import { MAP_W } from "./coast";
import { FULL, centerOn, clampView, fitPoints, visibleLabels, zoomAt } from "./mapView";

describe("mapView", () => {
  it("섬 전체보다 넓게는 축소되지 않음", () => {
    expect(zoomAt(FULL, 100, 100, 2)).toEqual(FULL);
  });
  it("너무 크게 확대하지 않음", () => {
    expect(clampView({ x: 100, y: 100, w: 1, h: 1 }).w).toBeCloseTo(MAP_W / 40);
  });
  it("가운데로 옮기기", () => {
    const v = centerOn(400, 300, 100);
    expect(v.x + v.w / 2).toBeCloseTo(400);
  });
  it("점이 없으면 섬 전체", () => {
    expect(fitPoints([])).toEqual(FULL);
  });
  it("겹치는 이름표는 선택된 것만 남음", () => {
    const shown = visibleLabels(
      [
        { id: "a", x: 10, y: 10, text: "Seogwipo Olle Market", priority: false },
        { id: "b", x: 12, y: 11, text: "Lee Jung-seop Street", priority: true },
        { id: "c", x: 10, y: 400, text: "Far away", priority: false },
      ],
      1,
    );
    expect([...shown].sort()).toEqual(["b", "c"]);
  });
});
