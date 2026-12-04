import { describe, expect, it } from "vitest";
import { PRIVACY, PRIVACY_VERSION } from "./privacy";

describe("개인정보 처리방침 글", () => {
  it("버전은 시행일(YYYY-MM-DD) — 서버 config.PRIVACY_VERSION 과 같아야 함(pytest 가 맞춰 봄)", () => {
    expect(PRIVACY_VERSION).toMatch(/^\d{4}-\d{2}-\d{2}$/);
  });
  it("한국어(기준)와 영어가 같은 짜임: 항목 수 · 표의 칸 수가 같음", () => {
    const [ko, en] = PRIVACY;
    expect([ko.lang, en.lang]).toEqual(["ko", "en"]);
    for (const key of ["sections", "consent"] as const) {
      expect(en[key].length).toBe(ko[key].length);
      ko[key].forEach((s, i) => {
        expect(en[key][i].body?.length).toBe(s.body?.length);
        expect(en[key][i].table?.head.length).toBe(s.table?.head.length);
        expect(en[key][i].table?.rows.length).toBe(s.table?.rows.length);
        s.table?.rows.forEach((r) => expect(r.length).toBe(s.table!.head.length));
      });
    }
  });
});
