"""여행지. 배포 서버는 Supabase 표 `places`(관리자가 고침), 로컬 · 테스트는 data/places.json(처음 채우는 자료)에서 옵니다.
어디서 올지는 deps.get_place_store 가 고르고, 여기 함수는 받은 줄(rows)만 다룹니다. 숨긴 여행지는 일반 화면에 내보내지 않습니다.

다른 언어는 data/i18n/<lang>.json 을 고칩니다.
정류장 고르기 규칙과 번역 파일 모양은 docs/data.md 에 있습니다.
"""

import json
from functools import lru_cache
from pathlib import Path

from services import i18n

DATA = Path(__file__).parent.parent / "data" / "places.json"


@lru_cache
def all_places() -> list[dict]:
    """places.json 그대로(처음 채우는 자료)."""
    return json.loads(DATA.read_text(encoding="utf-8"))


def visible(rows: list[dict]) -> list[dict]:
    """숨기지 않은 여행지만, hidden 칸은 빼고."""
    return [{k: v for k, v in r.items() if k != "hidden"} for r in rows if not r.get("hidden")]


def list_places(rows: list[dict], area: str | None = None, drama: bool | None = None, lang: str | None = None) -> list[dict]:
    """지역(jeju · seogwipo)과 드라마 촬영지 여부로 거릅니다. 없으면 전부. 글은 lang 언어로."""
    items = visible(rows)
    if area:
        items = [p for p in items if p["area"] == area]
    if drama is not None:
        items = [p for p in items if p["drama"] == drama]
    return [i18n.place(p, lang) for p in items]


def get_place(rows: list[dict], place_id: str, lang: str | None = None) -> dict | None:
    found = next((p for p in visible(rows) if p["id"] == place_id), None)
    return i18n.place(found, lang) if found else None
