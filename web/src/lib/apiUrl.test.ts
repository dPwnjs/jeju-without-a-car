import { describe, expect, it } from "vitest";
import { resolveApiUrl } from "./apiUrl";

describe("resolveApiUrl", () => {
  it("비어 있으면 로컬 서버", () => expect(resolveApiUrl(undefined)).toBe("http://localhost:8000"));
  it("끝의 / 는 뗌", () => expect(resolveApiUrl("https://x.vercel.app/")).toBe("https://x.vercel.app"));
});
