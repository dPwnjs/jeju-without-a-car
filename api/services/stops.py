"""버스 정류장 4,079곳: 가까운 정류장 찾기, 한국어 이름 → 영어 이름.

자료는 tools/build_stops.py 가 공공데이터포털 파일 두 개로 만든 data/stops.json 입니다.
"""

import json
from functools import lru_cache
from pathlib import Path

from services import i18n
from services.geo import distance_m

DATA = Path(__file__).parent.parent / "data" / "stops.json"
PAIR_M = 250  # 같은 이름의 정류장이 이 안에 있으면 길 건너편 정류장으로 봅니다

# 정류장 이름이 아닌 버스 종점 이름 중 자주 나오는 것
EXTRA_EN = {
    "제주국제공항": "Jeju International Airport",
    "제주공항": "Jeju Airport",
    "제주버스터미널": "Jeju Bus Terminal",
    "서귀포버스터미널": "Seogwipo Bus Terminal",
    "중문": "Jungmun",
    "제주항": "Jeju Port",
}


@lru_cache
def all_stops() -> list[dict]:
    return json.loads(DATA.read_text(encoding="utf-8"))


@lru_cache
def _english_names() -> dict[str, str]:
    names = {s["ko"]: s["en"] for s in all_stops() if s["en"]}
    for ko, en in EXTRA_EN.items():
        names.setdefault(ko, en)
    return names


def english_name(ko: str | None) -> str | None:
    """정류장·종점의 한국어 이름 → 공식 영어 이름. 모르면 None."""
    if not ko:
        return None
    return _english_names().get(" ".join(ko.split()))


def pair_ids(stop: dict) -> list[str]:
    """같은 이름의 길 건너편 정류장까지 묶은 번호들 (양방향 버스를 다 보려고)."""
    return [
        s["id"] for s in all_stops()
        if s["ko"] == stop["ko"] and distance_m(stop["lat"], stop["lng"], s["lat"], s["lng"]) < PAIR_M
    ]


def nearest(lat: float, lng: float, lang: str | None = None) -> dict | None:
    """가장 가까운 정류장과 거리(m). 이름은 번역해 둔 정류장이면 lang 언어로."""
    best, best_d = None, float("inf")
    for s in all_stops():
        d = distance_m(lat, lng, s["lat"], s["lng"])
        if d < best_d:
            best, best_d = s, d
    if best is None:
        return None
    return {
        "ids": pair_ids(best),
        "name_ko": best["ko"],
        "name_en": i18n.stop_name(best["ko"], best["en"], lang),
        "lat": best["lat"],
        "lng": best["lng"],
        "distance_m": round(best_d),
    }
