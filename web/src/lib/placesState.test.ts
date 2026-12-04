import { describe, expect, it } from "vitest";
import { failed, loaded, retrying } from "./placesState";
import type { Place } from "./types";

const list = [{ id: "a" }] as unknown as Place[];

describe("여행지 목록 상태", () => {
  it("처음 불러오다 실패하면 오류(코드)", () => {
    expect(failed({ status: "loading" }, 503)).toEqual({ status: "error", code: 503 });
  });
  it("언어를 바꾸다 실패하면 앞 언어 목록은 두고 stale 표시", () => {
    expect(failed(loaded(list), 0)).toEqual({ status: "ok", places: list, stale: true });
  });
  it("다시 받으면 stale 이 풀림", () => {
    expect(loaded(list)).toEqual({ status: "ok", places: list, stale: false });
  });
  it("다시 시도: 목록이 있으면 그대로, 없으면 불러오는 중", () => {
    const stale = failed(loaded(list), 0);
    expect(retrying(stale)).toBe(stale);
    expect(retrying({ status: "error", code: 0 })).toEqual({ status: "loading" });
  });
});
