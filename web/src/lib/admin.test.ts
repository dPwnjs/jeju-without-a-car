import { describe, expect, it } from "vitest";
import { adminErrorKey, appendPage, changedFields, checkSpot, EMPTY_FORM, fieldErrorKey, formFromSpot, toInput } from "./admin";
import { ApiError } from "./api";
import { translator } from "./i18n";
import type { AdminSpot } from "./types";

const SPOT: AdminSpot = {
  id: "jeongbang-falls", name_en: "Jeongbang Falls", name_ko: "정방폭포", say: "jung-bang pok-po", area: "seogwipo",
  district: "Seogwipo City", lat: 33.2448, lng: 126.5719, drama: false, story: "Falls into the sea.", hidden: false,
  stop: { ids: ["1"], name_ko: "서복전시관", name_en: "Seobok Exhibition", say: "", lat: 33.245, lng: 126.57, walk_m: 138, note: null },
};
const GOOD = { ...EMPTY_FORM, name_en: "Test Beach", name_ko: "시험 해변", area: "jeju" as const, district: "Jeju City", lat: "33.5", lng: "126.5", story: "Quiet." };

describe("checkSpot (서버 check_spot 과 같은 규칙)", () => {
  it("맞는 값은 통과", () => {
    expect(checkSpot(GOOD)).toEqual({});
  });
  it("빈 제목 · 공백만 있는 칸은 required", () => {
    const e = checkSpot({ ...GOOD, name_en: "   ", story: "" });
    expect(e).toEqual({ name_en: "required", story: "required" });
  });
  it("빈 폼은 필수 칸을 모두 알려 줌", () => {
    expect(Object.keys(checkSpot(EMPTY_FORM)).sort()).toEqual(["area", "district", "lat", "lng", "name_en", "name_ko", "story"]);
  });
  it("제주 밖 좌표 · 숫자 아님", () => {
    expect(checkSpot({ ...GOOD, lat: "37.56", lng: "126.97" })).toEqual({ lat: "outside_jeju" });
    expect(checkSpot({ ...GOOD, lng: "130" })).toEqual({ lng: "outside_jeju" });
    expect(checkSpot({ ...GOOD, lat: "33.5abc" })).toEqual({ lat: "invalid" });
  });
  it("너무 긴 글 · 잘못된 id", () => {
    expect(checkSpot({ ...GOOD, story: "a".repeat(601), id: "Bad ID" })).toEqual({ story: "too_long", id: "invalid" });
  });
});

describe("보낼 값", () => {
  it("추가: 숫자로 바꾸고 빈 id 는 빼서 서버가 만들게", () => {
    const input = toInput({ ...GOOD, name_en: "  Test Beach " });
    expect(input).toMatchObject({ name_en: "Test Beach", lat: 33.5, lng: 126.5, area: "jeju", drama: false });
    expect("id" in input).toBe(false);
  });
  it("수정: 바뀐 칸만, id 는 보내지 않음", () => {
    const form = { ...formFromSpot(SPOT), story: "New story.", id: "other" };
    expect(changedFields(SPOT, form)).toEqual({ story: "New story." });
    expect(changedFields(SPOT, formFromSpot(SPOT))).toEqual({});
    expect(changedFields(SPOT, { ...formFromSpot(SPOT), lat: "33.25" })).toEqual({ lat: 33.25 });
  });
});

describe("더 보기", () => {
  it("뒤에 붙이고, 이미 있는 것은 새 값으로 바꾸되 두 번 붙이지 않음", () => {
    const a = [{ id: "a", v: 1 }, { id: "b", v: 1 }];
    expect(appendPage(a, [{ id: "b", v: 2 }, { id: "c", v: 1 }])).toEqual([{ id: "a", v: 1 }, { id: "b", v: 2 }, { id: "c", v: 1 }]);
  });
});

describe("오류 문구", () => {
  it("서버 detail 마다 다른 문구, 모두 영어 · 한국어 사전에 있음", () => {
    const details = ["login_required", "admin_only", "admin_unavailable", "cannot_suspend_self", "id_taken", "not_found", null];
    const keys = [adminErrorKey(new Error("x")), adminErrorKey(new ApiError(0, "x")), ...details.map((d) => adminErrorKey(new ApiError(400, "x", d)))];
    expect(new Set(keys).size).toBe(keys.length - 1); // Error · 0 은 같은 "연결 안 됨"
    const fields = ["required", "too_long", "outside_jeju", "invalid"].map(fieldErrorKey);
    for (const lang of ["en", "ko"] as const) {
      const { t } = translator(lang);
      for (const k of [...keys, ...fields]) expect(t(k)).not.toBe(k);
    }
    expect(translator("ko").t("admin.users.cannotSelf")).toContain("정지");
  });
});
