import { describe, expect, it } from "vitest";
import { MAP_H, MAP_W } from "./coast";
import { km, onJeju, project, sortByDistance } from "./geo";

describe("geo", () => {
  it("제주시청 ↔ 서귀포시청 약 27km (서버와 같은 값)", () => {
    const d = km({ lat: 33.4996, lng: 126.5312 }, { lat: 33.2541, lng: 126.56 });
    expect(d).toBeGreaterThan(26);
    expect(d).toBeLessThan(29);
  });
  it("섬 안의 점은 지도 안에 그려짐", () => {
    const [x, y] = project({ lat: 33.38, lng: 126.55 });
    expect(x).toBeGreaterThan(0);
    expect(x).toBeLessThan(MAP_W);
    expect(y).toBeGreaterThan(0);
    expect(y).toBeLessThan(MAP_H);
  });
  it("제주 안팎 구분", () => {
    expect(onJeju({ lat: 33.25, lng: 126.56 })).toBe(true);
    expect(onJeju({ lat: 37.56, lng: 126.97 })).toBe(false);
  });
  it("가까운 순 정렬", () => {
    const here = { lat: 33.25, lng: 126.56 };
    const far = { lat: 33.5, lng: 126.5, id: "far" };
    const near = { lat: 33.251, lng: 126.561, id: "near" };
    expect(sortByDistance([far, near], here).map((p) => p.id)).toEqual(["near", "far"]);
  });
});
