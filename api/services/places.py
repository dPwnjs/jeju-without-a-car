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


# 드라마가 여러 개가 되기 전(2026-12-07)에 저장된 줄은 "drama": true 만 있습니다. 그때의 드라마는 하나뿐이었습니다.
LEGACY_DRAMA = "when-life-gives-you-tangerines"


def normalize(row: dict) -> dict:
    """옛 모양(drama: true/false)을 새 모양(dramas: [id])으로. 저장된 줄을 한꺼번에 고치지 않아도 되게 읽을 때 바꿉니다."""
    out = {k: v for k, v in row.items() if k != "drama"}
    if "dramas" not in row:
        out["dramas"] = [LEGACY_DRAMA] if row.get("drama") else []
    return out


def with_drama_flag(place: dict, shown_dramas: set[str] | None = None) -> dict:
    """dramas 를 보이는 드라마로 거르고, 옛 앱이 읽는 drama(true/false)를 채웁니다. shown_dramas 가 None 이면 거르지 않음(관리자)."""
    dramas = place["dramas"] if shown_dramas is None else [d for d in place["dramas"] if d in shown_dramas]
    return {**place, "dramas": dramas, "drama": bool(dramas)}


def visible(rows: list[dict], shown_dramas: set[str] | None = None) -> list[dict]:
    """숨기지 않은 여행지만, hidden 칸은 빼고. 드라마는 보이는 것만."""
    return [
        with_drama_flag({k: v for k, v in normalize(r).items() if k != "hidden"}, shown_dramas)
        for r in rows
        if not r.get("hidden")
    ]


def list_places(
    rows: list[dict],
    shown_dramas: set[str],
    area: str | None = None,
    drama: bool | None = None,
    drama_id: str | None = None,
    lang: str | None = None,
    extra: dict | None = None,
) -> list[dict]:
    """지역 · 드라마 촬영지 여부(옛 앱) · 어느 드라마의 촬영지인지로 거릅니다. 없으면 전부. 글은 lang 언어로."""
    items = visible(rows, shown_dramas)
    if area:
        items = [p for p in items if p["area"] == area]
    if drama is not None:
        items = [p for p in items if p["drama"] == drama]
    if drama_id:
        items = [p for p in items if drama_id in p["dramas"]]
    return [i18n.place(p, lang, extra) for p in items]


def get_place(rows: list[dict], shown_dramas: set[str], place_id: str, lang: str | None = None, extra: dict | None = None) -> dict | None:
    found = next((p for p in visible(rows, shown_dramas) if p["id"] == place_id), None)
    return i18n.place(found, lang, extra) if found else None
