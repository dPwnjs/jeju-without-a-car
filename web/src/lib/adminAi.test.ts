import { describe, expect, it } from "vitest";
import { aiErrorKey, aiFieldErrorKey, canApply, coordsOf, fieldRows, initialPicks, needsTranslate, stepFor } from "./adminAi";
import { ApiError } from "./api";
import { translator } from "./i18n";
import type { AiChange } from "./types";

const ADD: AiChange = {
  action: "add", id: "test-beach", reason: "새 해변", errors: {}, before: {},
  fields: { name_en: "Test Beach", name_ko: "시험 해변", say: "", area: "jeju", district: "Hallim", lat: 33.39, lng: 126.23, dramas: [], story: "Quiet." },
};
const UPDATE: AiChange = { action: "update", id: "jeongbang-falls", reason: "", errors: {}, fields: { story: "Short." }, before: { story: "Long." } };
const BAD: AiChange = { ...ADD, id: "far", errors: { lat: "outside_jeju" } };

describe("관리자 AI 제안", () => {
  it("새 여행지와 번역되는 글을 바꾼 수정만 반영 뒤 번역", () => {
    expect(needsTranslate(ADD)).toBe(true);
    expect(needsTranslate(UPDATE)).toBe(true);
    expect(needsTranslate({ ...UPDATE, fields: { lat: 33.3 } })).toBe(false);
    expect(needsTranslate({ ...UPDATE, action: "hide", fields: {} })).toBe(false);
  });

  it("오류 없는 제안만 반영 가능, 처음에는 그것만 골라 둠", () => {
    expect(canApply(ADD)).toBe(true);
    expect(canApply(BAD)).toBe(false);
    expect(initialPicks([ADD, BAD, UPDATE])).toEqual([true, false, true]);
  });

  it("제안 → 부를 주소", () => {
    expect(stepFor(ADD)).toEqual({ kind: "create", input: { ...ADD.fields, id: "test-beach" } });
    expect(stepFor(UPDATE)).toEqual({ kind: "update", id: "jeongbang-falls", input: { story: "Short." } });
    expect(stepFor({ ...UPDATE, action: "hide", fields: {} })).toEqual({ kind: "hidden", id: "jeongbang-falls", hidden: true });
    expect(stepFor({ ...UPDATE, action: "show", fields: {} })).toEqual({ kind: "hidden", id: "jeongbang-falls", hidden: false });
  });

  it("보여 줄 칸: 수정은 이전 → 이후, 추가는 이후만", () => {
    expect(fieldRows(UPDATE)).toEqual([{ field: "story", before: "Long.", after: "Short." }]);
    const rows = fieldRows(ADD);
    expect(rows[0]).toEqual({ field: "name_en", after: "Test Beach" });
    expect(rows.find((r) => r.field === "dramas")?.after).toBe("");
  });

  it("지도로 확인할 좌표: 추가 · 좌표 수정만", () => {
    expect(coordsOf(ADD)).toEqual({ lat: 33.39, lng: 126.23 });
    expect(coordsOf(UPDATE)).toBeNull();
    expect(coordsOf({ ...UPDATE, fields: { lat: 33.25 }, before: { lat: 33.24, lng: 126.57 } })).toEqual({ lat: 33.25, lng: 126.57 });
  });

  it("오류 문구(영어 · 한국어에 모두 있음)", () => {
    const keys = [
      aiErrorKey(new ApiError(503, "", "ai_unavailable")),
      aiErrorKey(new ApiError(429, "", "ai_busy")),
      aiErrorKey(new ApiError(502, "", "ai_failed")),
      aiErrorKey(new ApiError(0, "")),
      aiFieldErrorKey("id", "id_taken"),
      aiFieldErrorKey("id", "not_found"),
      aiFieldErrorKey("lat", "outside_jeju"),
    ];
    expect(keys).toEqual([
      "admin.ai.error.unavailable", "admin.ai.error.busy", "admin.ai.error.failed", "admin.error.offline",
      "admin.spots.idTaken", "admin.error.notFound", "admin.field.outsideJeju",
    ]);
    for (const lang of ["en", "ko"] as const) {
      const { t } = translator(lang);
      for (const k of keys) expect(t(k)).not.toBe(k);
    }
  });
});
