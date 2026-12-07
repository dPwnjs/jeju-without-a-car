// 관리자 화면의 계산(docs/api.md "관리자 주소"). 화면 없이 테스트하려고 순수 함수로 둡니다.
// 값 검사는 서버(api/services/admin.py check_spot)와 같은 규칙입니다. 화면에서 먼저 알려 주고, 서버가 다시 막습니다.
import { ApiError } from "./api";
import type { MessageKey } from "./i18n";
import type { AdminDrama, AdminSpot, DramaInput, SpotInput } from "./types";

/** 폼 칸은 글자로 둡니다(좌표를 고치는 중에 "33." 처럼 숫자가 아닌 순간이 있어서). */
export type SpotForm = {
  id: string;
  name_en: string;
  name_ko: string;
  say: string;
  area: "jeju" | "seogwipo" | "";
  district: string;
  lat: string;
  lng: string;
  dramas: string[]; // 촬영지인 드라마 id 들(여러 개)
  story: string;
};
export type SpotField = keyof SpotForm;
export type FieldErrors = Partial<Record<SpotField, string>>;

export const MAX_LEN: Partial<Record<SpotField, number>> = { name_en: 80, name_ko: 40, say: 80, district: 40, story: 600 };
const REQUIRED: SpotField[] = ["name_en", "name_ko", "area", "district", "lat", "lng", "story"];
const LAT = [33.1, 33.6] as const;
const LNG = [126.1, 127.0] as const;

export const EMPTY_FORM: SpotForm = {
  id: "", name_en: "", name_ko: "", say: "", area: "", district: "", lat: "", lng: "", dramas: [], story: "",
};

export function formFromSpot(s: AdminSpot): SpotForm {
  return {
    id: s.id, name_en: s.name_en, name_ko: s.name_ko, say: s.say, area: s.area, district: s.district,
    lat: String(s.lat), lng: String(s.lng), dramas: s.dramas ?? [], story: s.story,
  };
}

function num(v: string): number | null {
  const t = v.trim();
  if (!t) return null;
  const n = Number(t);
  return Number.isFinite(n) ? n : NaN;
}

/** 잘못된 칸 → 코드(required · too_long · outside_jeju · invalid). 비었으면 통과. */
export function checkSpot(f: SpotForm): FieldErrors {
  const errors: FieldErrors = {};
  for (const k of REQUIRED) if (String(f[k]).trim() === "") errors[k] = "required";
  for (const [k, n] of Object.entries(MAX_LEN) as [SpotField, number][]) {
    if (!errors[k] && String(f[k]).trim().length > n) errors[k] = "too_long";
  }
  const range = { lat: LAT, lng: LNG } as const;
  for (const k of ["lat", "lng"] as const) {
    if (errors[k]) continue;
    const n = num(f[k]);
    if (n === null || Number.isNaN(n)) errors[k] = "invalid";
    else if (!(n > range[k][0] && n < range[k][1])) errors[k] = "outside_jeju";
  }
  if (f.id.trim() && !/^[a-z0-9-]{2,60}$/.test(f.id.trim())) errors.id = "invalid";
  return errors;
}

/** 추가용: 모든 칸. id 를 비워 두면 서버가 영어 이름으로 만듭니다. */
export function toInput(f: SpotForm): SpotInput {
  const input: SpotInput = {
    name_en: f.name_en.trim(), name_ko: f.name_ko.trim(), say: f.say.trim(), district: f.district.trim(),
    story: f.story.trim(), dramas: f.dramas, lat: Number(f.lat), lng: Number(f.lng),
  };
  if (f.area) input.area = f.area;
  if (f.id.trim()) input.id = f.id.trim();
  return input;
}

/** 수정용: 원래 값과 다른 칸만(서버도 보낸 칸만 고침). id 는 바꾸지 않습니다. */
export function changedFields(original: AdminSpot, f: SpotForm): SpotInput {
  const all = toInput(f);
  delete all.id;
  const out: SpotInput = {};
  for (const [k, v] of Object.entries(all) as [keyof SpotInput, unknown][]) {
    const before = k === "dramas" ? (original.dramas ?? []) : original[k];
    // 드라마 목록은 고른 순서와 상관없이 같은 것들이면 바뀌지 않은 것
    const same = Array.isArray(v) ? sameSet(before as string[], v as string[]) : before === v;
    if (!same) (out as Record<string, unknown>)[k] = v;
  }
  return out;
}

function sameSet(a: string[], b: string[]): boolean {
  return a.length === b.length && a.every((x) => b.includes(x));
}

/** 드라마 하나를 넣거나 뺀 새 목록. */
export function toggleId(ids: string[], id: string): string[] {
  return ids.includes(id) ? ids.filter((x) => x !== id) : [...ids, id];
}

// ── 드라마 폼(서버 check_drama 와 같은 규칙) ──
export type DramaForm = { id: string; title_en: string; title_ko: string };
export const EMPTY_DRAMA: DramaForm = { id: "", title_en: "", title_ko: "" };
const DRAMA_MAX: Record<"title_en" | "title_ko", number> = { title_en: 80, title_ko: 40 };

export function dramaFormFrom(d: AdminDrama): DramaForm {
  return { id: d.id, title_en: d.title_en, title_ko: d.title_ko };
}

export function checkDrama(f: DramaForm): Partial<Record<keyof DramaForm, string>> {
  const errors: Partial<Record<keyof DramaForm, string>> = {};
  for (const [k, n] of Object.entries(DRAMA_MAX) as ["title_en" | "title_ko", number][]) {
    const v = f[k].trim();
    if (!v) errors[k] = "required";
    else if (v.length > n) errors[k] = "too_long";
  }
  if (f.id.trim() && !/^[a-z0-9-]{2,60}$/.test(f.id.trim())) errors.id = "invalid";
  return errors;
}

/** 추가는 모든 칸(빈 id 는 빼서 서버가 영어 제목으로 만듦), 수정(original 있음)은 바뀐 제목만. */
export function dramaInput(f: DramaForm, original?: AdminDrama): DramaInput {
  const input: DramaInput = { title_en: f.title_en.trim(), title_ko: f.title_ko.trim() };
  if (!original) return f.id.trim() ? { ...input, id: f.id.trim() } : input;
  const out: DramaInput = {};
  if (input.title_en !== original.title_en) out.title_en = input.title_en;
  if (input.title_ko !== original.title_ko) out.title_ko = input.title_ko;
  return out;
}

/** "더 보기"로 받은 것을 뒤에 붙입니다. 이미 있는 id 는 새 값으로 바꾸고 다시 붙이지 않습니다. */
export function appendPage<T extends { id: string }>(items: T[], more: T[]): T[] {
  const fresh = new Map(more.map((m) => [m.id, m]));
  const kept = items.map((i) => fresh.get(i.id) ?? i);
  const seen = new Set(items.map((i) => i.id));
  return [...kept, ...more.filter((m) => !seen.has(m.id))];
}

export function replaceItem<T extends { id: string }>(items: T[], item: T): T[] {
  return items.map((i) => (i.id === item.id ? item : i));
}

export function fieldErrorKey(code: string): MessageKey {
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

/** 서버 오류 → 화면 문구. */
export function adminErrorKey(e: unknown): MessageKey {
  if (!(e instanceof ApiError) || e.status === 0) return "admin.error.offline";
  switch (e.detail) {
    case "login_required":
      return "admin.error.login";
    case "admin_only":
      return "admin.notAdmin";
    case "admin_unavailable":
      return "admin.error.unavailable";
    case "cannot_suspend_self":
      return "admin.users.cannotSelf";
    case "id_taken":
      return "admin.spots.idTaken";
    case "not_found":
      return "admin.error.notFound";
    default:
      return "admin.error.failed";
  }
}

/** 목록 거르기 고르기 칸(전체 · 보이는 것 · 숨긴 것) → 서버에 보낼 hidden 값. */
export type HiddenChoice = "all" | "visible" | "hidden";

export function hiddenFrom(choice: HiddenChoice): boolean | undefined {
  return choice === "all" ? undefined : choice === "hidden";
}
