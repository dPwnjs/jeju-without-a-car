"""여행지 26곳. data/places.json 을 한 번 읽어 둡니다(바뀌지 않는 자료라 DB 대신 파일).

여행지를 더하거나 고칠 때는 places.json(영어, 기준)을, 다른 언어는 data/i18n/<lang>.json 을 고칩니다.
정류장 고르기 규칙과 번역 파일 모양은 docs/data.md 에 있습니다.
"""

import json
from functools import lru_cache
from pathlib import Path

from services import i18n

DATA = Path(__file__).parent.parent / "data" / "places.json"


@lru_cache
def all_places() -> list[dict]:
    return json.loads(DATA.read_text(encoding="utf-8"))


def list_places(area: str | None = None, drama: bool | None = None, lang: str | None = None) -> list[dict]:
    """지역(jeju · seogwipo)과 드라마 촬영지 여부로 거릅니다. 없으면 전부. 글은 lang 언어로."""
    items = all_places()
    if area:
        items = [p for p in items if p["area"] == area]
    if drama is not None:
        items = [p for p in items if p["drama"] == drama]
    return [i18n.place(p, lang) for p in items]


def get_place(place_id: str, lang: str | None = None) -> dict | None:
    found = next((p for p in all_places() if p["id"] == place_id), None)
    return i18n.place(found, lang) if found else None
