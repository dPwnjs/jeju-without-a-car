// 관리자 AI 제안의 계산(docs/api.md "AI 에게 시키기"). 화면 없이 테스트하려고 순수 함수로 둡니다.
// AI 는 제안만 하고, 반영은 관리자가 고른 것만 기존 여행지 주소로 합니다(AI 가 좌표 · 설명을 틀리게 지어낼 수 있어서).
import { ApiError } from "./api";
import type { MessageKey } from "./i18n";
import type { AiChange, SpotInput } from "./types";

export const AI_MAX_LEN = 1000;

/** 서버가 미리 검사해 오류가 없는 제안만 반영할 수 있습니다. */
export const canApply = (c: AiChange) => Object.keys(c.errors).length === 0;

/** 처음에는 반영할 수 있는 제안을 모두 골라 둡니다(관리자가 빼고 싶은 것만 끄게). */
export function initialPicks(changes: AiChange[]): boolean[] {
  return changes.map(canApply);
}

/** 제안 하나를 어느 주소로 보낼지. 화면은 이것만 보고 api 를 부릅니다. */
export type AiStep =
  | { kind: "create"; input: SpotInput }
  | { kind: "update"; id: string; input: SpotInput }
  | { kind: "hidden"; id: string; hidden: boolean };

export function stepFor(c: AiChange): AiStep {
  switch (c.action) {
    case "add":
      return { kind: "create", input: { ...c.fields, id: c.id } };
    case "update":
      return { kind: "update", id: c.id, input: c.fields };
    case "hide":
      return { kind: "hidden", id: c.id, hidden: true };
    case "show":
      return { kind: "hidden", id: c.id, hidden: false };
  }
}

/** 반영한 뒤 번역을 새로 만들지. 새 여행지와, 번역되는 글(이름 · 지역 · 소개)을 바꾼 수정만. */
const TRANSLATED: (keyof SpotInput)[] = ["name_en", "name_ko", "district", "story"];
export function needsTranslate(c: AiChange): boolean {
  if (c.action === "add") return true;
  return c.action === "update" && TRANSLATED.some((k) => k in c.fields);
}

/** 보여 줄 칸 순서. 좌표는 지도 링크로 따로 보여 주므로 한 줄로 묶습니다. */
const ORDER: (keyof SpotInput)[] = ["name_en", "name_ko", "say", "area", "district", "lat", "lng", "dramas", "story"];

export function fieldRows(c: AiChange): { field: keyof SpotInput; before?: string; after: string }[] {
  const text = (v: unknown) => (Array.isArray(v) ? v.join(", ") : v === undefined || v === null ? "" : String(v));
  return ORDER.filter((k) => k in c.fields).map((k) => ({
    field: k,
    after: text(c.fields[k]),
    ...(c.action === "update" ? { before: text(c.before[k]) } : {}),
  }));
}

/** 지도에서 확인할 좌표(추가, 또는 좌표를 바꾸는 수정). */
export function coordsOf(c: AiChange): { lat: number; lng: number } | null {
  const lat = c.fields.lat ?? c.before.lat;
  const lng = c.fields.lng ?? c.before.lng;
  if (!("lat" in c.fields) && !("lng" in c.fields)) return null;
  return typeof lat === "number" && typeof lng === "number" ? { lat, lng } : null;
}

/** 서버 오류 → 화면 문구. 관리자 공통 오류는 adminErrorKey 와 같은 문구를 씁니다. */
export function aiErrorKey(e: unknown): MessageKey {
  if (!(e instanceof ApiError) || e.status === 0) return "admin.error.offline";
  switch (e.detail) {
    case "ai_unavailable":
      return "admin.ai.error.unavailable";
    case "ai_busy":
      return "admin.ai.error.busy";
    case "login_required":
      return "admin.error.login";
    case "admin_only":
      return "admin.notAdmin";
    default:
      return "admin.ai.error.failed";
  }
}

/** 제안 칸 오류 코드 → 문구. id 오류는 AI 제안에서만 나옵니다. */
export function aiFieldErrorKey(field: string, code: string): MessageKey {
  if (field === "id" && code === "id_taken") return "admin.spots.idTaken";
  if (field === "id" && code === "not_found") return "admin.error.notFound";
  switch (code) {
    case "required":
      return "admin.field.required";
    case "too_long":
      return "admin.field.tooLong";
    case "outside_jeju":
      return "admin.field.outsideJeju";
    default:
      return "admin.field.invalid";
  }
}
