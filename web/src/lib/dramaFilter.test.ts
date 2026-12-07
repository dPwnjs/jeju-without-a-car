import { describe, expect, it } from "vitest";
import { dramaBadge, matchesFilter, pickedDrama } from "./dramaFilter";
import type { Drama, Place } from "./types";

const place = (id: string, area: "jeju" | "seogwipo", dramas?: string[]) => ({ id, area, dramas }) as unknown as Place;
const A = place("a", "jeju", ["tangerines", "blues"]);
const B = place("b", "seogwipo", ["blues"]);
const C = place("c", "seogwipo", []);
const OLD = place("old", "jeju"); // 옛 서버: dramas 없음
const BLUES: Drama = { id: "blues", title: "Our Blues", title_ko: "우리들의 블루스", places: 2 };

describe("드라마 필터", () => {
  it("전체 · 지역은 그대로", () => {
    expect([A, B, C, OLD].filter((p) => matchesFilter(p, "all", null))).toHaveLength(4);
    expect([A, B, C, OLD].filter((p) => matchesFilter(p, "seogwipo", null)).map((p) => p.id)).toEqual(["b", "c"]);
  });
  it("드라마를 고르기 전에는 아무 곳도 보이지 않고, 고르면 그 드라마 촬영지만(여러 드라마인 곳 포함)", () => {
    expect([A, B, C, OLD].filter((p) => matchesFilter(p, "drama", null))).toEqual([]);
    expect([A, B, C, OLD].filter((p) => matchesFilter(p, "drama", "blues")).map((p) => p.id)).toEqual(["a", "b"]);
    expect([A, B, C, OLD].filter((p) => matchesFilter(p, "drama", "tangerines")).map((p) => p.id)).toEqual(["a"]);
  });
  it("드라마 이름표는 고른 드라마의 촬영지에만, 드라마 필터일 때만", () => {
    expect(dramaBadge(A, "drama", BLUES)).toBe("Our Blues");
    expect(dramaBadge(C, "drama", BLUES)).toBeNull();
    expect(dramaBadge(A, "all", BLUES)).toBeNull();
    expect(dramaBadge(A, "drama", null)).toBeNull();
  });
  it("고른 드라마가 목록에서 사라지면 고르지 않은 상태", () => {
    expect(pickedDrama([BLUES], "blues")).toBe(BLUES);
    expect(pickedDrama([], "blues")).toBeNull();
  });
});
