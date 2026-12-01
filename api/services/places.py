"""여행지 26곳. data/places.json 을 한 번 읽어 둡니다(바뀌지 않는 자료라 DB 대신 파일).

여행지를 더하거나 고칠 때는 places.json 만 고칩니다. 정류장 고르기 규칙은 docs/data.md 에 있습니다.
"""

import json
from functools import lru_cache
from pathlib import Path

DATA = Path(__file__).parent.parent / "data" / "places.json"


@lru_cache
def all_places() -> list[dict]:
    return json.loads(DATA.read_text(encoding="utf-8"))


def list_places(area: str | None = None, drama: bool | None = None) -> list[dict]:
    """지역(jeju · seogwipo)과 드라마 촬영지 여부로 거릅니다. 없으면 전부."""
    items = all_places()
    if area:
        items = [p for p in items if p["area"] == area]
    if drama is not None:
        items = [p for p in items if p["drama"] == drama]
    return items


def get_place(place_id: str) -> dict | None:
    return next((p for p in all_places() if p["id"] == place_id), None)
