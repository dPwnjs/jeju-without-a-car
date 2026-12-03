import { describe, expect, it } from "vitest";
import { MAP_W } from "./coast";
import { FULL, centerOn, clampView, fitPoints, labelWidth, visibleLabels, zoomAt } from "./mapView";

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
  it("이름표 폭: 한·중·일 글자는 넓게 셈(고른 언어의 이름이 오므로)", () => {
    expect(labelWidth("Jeju")).toBeCloseTo(29.6);
    expect(labelWidth("城山日出峰")).toBe(65);
    expect(labelWidth("정방폭포")).toBe(52);
    expect(labelWidth("ソボク 1")).toBeCloseTo(13 * 3 + 7.4 * 2);
    // 라틴 글자 폭으로 셌다면 겹치지 않았을 두 한자 이름표가 겹치는 것으로 잡힘
    const shown = visibleLabels(
      [
        { id: "a", x: 0, y: 0, text: "城山日出峰", priority: false },
        { id: "b", x: 60, y: 0, text: "牛島", priority: false },
      ],
      1,
    );
    expect([...shown]).toEqual(["a"]);
  });
});
