"""드라마(촬영지 묶음). 배포 서버는 Supabase 표 `dramas`(관리자가 추가 · 수정), 로컬 · 테스트는 data/dramas.json.

화면은 사용자가 고른 드라마의 촬영지만 보여 줍니다. 그래서 여기서는 "보이는 드라마 목록"과 이름(언어별)만 만듭니다.
이름은 영어(title_en) · 한국어(title_ko) 두 칸이 기준이고, 처음부터 있던 드라마는 titles 에 다른 언어 이름이 있습니다.
"""

import json
from functools import lru_cache
from pathlib import Path

from services import i18n

DATA = Path(__file__).parent.parent / "data" / "dramas.json"


@lru_cache
def all_dramas() -> list[dict]:
    """dramas.json 그대로(처음 채우는 자료)."""
    return json.loads(DATA.read_text(encoding="utf-8"))


def title(d: dict, lang: str | None) -> str:
    lang = i18n.normalize(lang)
    if lang == "ko":
        return d["title_ko"]
    return (d.get("titles") or {}).get(lang) or d["title_en"]


def visible_ids(drama_rows: list[dict]) -> set[str]:
    return {d["id"] for d in drama_rows if not d.get("hidden")}


def list_dramas(drama_rows: list[dict], public_places: list[dict], lang: str | None) -> list[dict]:
    """보이는 드라마 중 보이는 촬영지가 있는 것만, 촬영지가 많은 순(같으면 id 순)."""
    counts: dict[str, int] = {}
    for p in public_places:
        for d in p["dramas"]:
            counts[d] = counts.get(d, 0) + 1
    items = [
        {"id": d["id"], "title": title(d, lang), "title_ko": d["title_ko"], "places": counts[d["id"]]}
        for d in drama_rows
        if not d.get("hidden") and counts.get(d["id"])
    ]
    return sorted(items, key=lambda d: (-d["places"], d["id"]))
