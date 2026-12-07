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

export type Place = {
  id: string;
  name_en: string;
  name_ko: string;
  say: string;
  area: Area;
  district: string;
  lat: number;
  lng: number;
  drama: boolean;
  story: string;
  stop: StopInfo;
};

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
export type SpotInput = Partial<Pick<Place, "id" | "name_en" | "name_ko" | "say" | "area" | "district" | "lat" | "lng" | "drama" | "story">>;
