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
