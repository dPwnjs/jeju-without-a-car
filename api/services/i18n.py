"""여러 언어. 영어 자료(places.json · stops.json)에 언어별 번역(data/i18n/<lang>.json)을 덮어씌웁니다.

응답 모양은 그대로 두고 칸 안의 글만 바꿉니다(docs/api.md "언어"). 번역이 없는 칸은 영어 그대로라
번역을 조금씩 채워도 화면이 비지 않습니다. 파일 모양은 docs/data.md "번역".
"""

import copy
import json
from functools import lru_cache
from pathlib import Path

DIR = Path(__file__).parent.parent / "data" / "i18n"

# 웹 lib/i18n.ts · 앱 lib/i18n.dart 의 목록과 같아야 합니다(tests/test_i18n.py 가 웹 목록과 맞춰 봄).
LANGS = ("en", "ko", "ja", "zh-Hans", "zh-Hant", "ru", "ar", "id", "hi", "mn")
DEFAULT = "en"

# 번역 파일의 칸 → 응답의 칸. 응답 칸 이름(name_en 등)은 화면을 안 바꾸려고 그대로 씁니다.
PLACE_FIELDS = {"name": "name_en", "say": "say", "district": "district", "story": "story"}
STOP_FIELDS = {"name": "name_en", "say": "say"}


def normalize(lang: str | None) -> str:
    """모르는 언어는 영어로. (오류로 막으면 목록이 다른 옛 앱의 화면이 죽어서)"""
    return lang if lang in LANGS else DEFAULT


@lru_cache
def table(lang: str) -> dict:
    """그 언어의 번역 {"places": {id: …}, "stops": {한국어 이름: …}}. 영어이거나 파일이 없으면 빈 사전."""
    path = DIR / f"{lang}.json"
    if lang == DEFAULT or not path.exists():
        return {"places": {}, "stops": {}}
    data = json.loads(path.read_text(encoding="utf-8"))
    return {"places": data.get("places", {}), "stops": data.get("stops", {})}


def _overlay(target: dict, source: dict, fields: dict) -> None:
    for key, field in fields.items():
        if source.get(key):  # 빈 글은 번역 안 한 것으로 보고 영어를 둡니다
            target[field] = source[key]


def place(item: dict, lang: str | None, extra: dict | None = None) -> dict:
    """여행지 하나를 그 언어로. 한 번 읽어 둔(캐시) 원본은 건드리지 않게 복사해서 바꿉니다.
    extra = 표 place_i18n 의 {id: 글}(관리자 AI 번역). 파일 번역 위에 칸별로 덮습니다."""
    t = table(normalize(lang))
    out = copy.deepcopy(item)
    tp = {**t["places"].get(item["id"], {}), **{k: v for k, v in (extra or {}).get(item["id"], {}).items() if v}}
    _overlay(out, tp, PLACE_FIELDS)
    _overlay(out["stop"], t["stops"].get(item["stop"]["name_ko"], {}), STOP_FIELDS)
    if out["stop"].get("note") and tp.get("note"):  # 영어 안내가 있는 곳만 (없던 칸이 생기지 않게)
        out["stop"]["note"] = tp["note"]
    return out


def stop_name(name_ko: str, name_en: str | None, lang: str | None) -> str | None:
    """정류장 이름을 그 언어로. 번역해 둔 정류장이 아니면 공식 영어 이름."""
    return table(normalize(lang))["stops"].get(name_ko, {}).get("name") or name_en
