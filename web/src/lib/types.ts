// 서버가 주는 자료의 모양. api/schemas.py 와 같게 유지합니다. (docs/api.md)

export type Area = "jeju" | "seogwipo";

export type StopInfo = {
  ids: string[];
  name_ko: string;
  name_en: string;
  say: string;
  lat: number;
  lng: number;
  walk_m: number | null;
  note: string | null;
};

/** 여행지 사진 1장(주소만, 파일은 원래 사이트). credit 출처 · license 쓸 수 있는 근거. */
export type Photo = { url: string; credit: string; license: string };

export type Place = {
  id: string;
  name_en: string;
  name_ko: string;
  say: string;
  area: Area;
  district: string;
  lat: number;
  lng: number;
  drama: boolean; // 옛 칸(이미 설치된 앱용). 새 화면은 dramas 를 씀
  dramas?: string[]; // 이 여행지가 촬영지인 드라마 id 들. 드라마 여러 개 이전 서버에는 없음
  story: string;
  photo?: Photo | null; // 없으면 사진 자리 없음. 사진 기능 이전 서버에는 칸이 없음
  stop: StopInfo;
};

/** 촬영지가 있는 드라마(GET /dramas). title 은 고른 언어. */
export type Drama = { id: string; title: string; title_ko: string; places: number };

export type NearStop = {
  ids: string[];
  name_ko: string;
  name_en: string;
  lat: number;
  lng: number;
  distance_m: number;
};

export type Bus = {
  route: string | null;
  minutes: number | null;
  stops_away: number | null;
  toward_ko: string | null;
  toward_en: string | null;
  low_floor: boolean;
};

export type Arrivals = { stations: string[]; updated: string; buses: Bus[] };

export type LatLng = { lat: number; lng: number };

// ── 관리자(docs/api.md "관리자 주소") — api/schemas_admin.py 와 같은 모양 ──
export type AdminSpot = Place & { hidden: boolean };

export type AdminUser = {
  id: string;
  email: string;
  created_at: string;
  last_sign_in_at: string | null;
  suspended: boolean;
};

/** 커서 목록 한 번 분. next_cursor 를 다음 요청에 그대로 보내고, null 이면 끝. */
export type CursorPage<T> = { items: T[]; next_cursor: string | null };

/** 추가 · 수정에 보내는 칸. 수정은 바뀐 칸만 보냅니다. */
export type SpotInput = Partial<Pick<Place, "id" | "name_en" | "name_ko" | "say" | "area" | "district" | "lat" | "lng" | "dramas" | "story" | "photo">>;

export type AdminDrama = { id: string; title_en: string; title_ko: string; hidden: boolean; places: number };
export type DramaInput = Partial<Pick<AdminDrama, "id" | "title_en" | "title_ko">>;

/** 관리자 AI 제안(docs/api.md "AI 에게 시키기"). errors 가 빈 것만 반영할 수 있습니다. */
export type AiChange = {
  action: "add" | "update" | "hide" | "show";
  id: string;
  fields: SpotInput;
  before: SpotInput;
  reason: string;
  errors: Record<string, string>;
};
export type AiPlan = { summary: string; changes: AiChange[] };
/** 관리자 목록 거르기(GET /admin/spots · /admin/dramas). 없는 칸은 거르지 않음. */
export type ListFilter = { hidden?: boolean; area?: "jeju" | "seogwipo" };
/** POST /admin/ai/translate/{id}: 번역해 저장한 언어. */
export type AiTranslated = { langs: string[] };
