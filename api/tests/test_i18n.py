"""여러 언어(?lang=). 가짜 번역 파일로 덮어쓰기 규칙을 보고, 실제 번역 파일(data/i18n/)이 맞는지도 봅니다."""

import json
import re
from pathlib import Path

import pytest

from services import i18n
from services.places import DATA as places_data
from services.places import all_places
from services.stops import all_stops

ROOT = Path(__file__).parent.parent.parent
FAKE_JA = {
    "places": {
        "jeongbang-falls": {"name": "正房瀑布", "say": "チョンバンポッポ", "district": "西帰浦市", "story": "海に直接落ちる滝。"},
        "udo-island": {"name": "牛島", "note": "城山港からフェリーで牛島へ。"},
        "dongmun-market": {"name": "", "story": "東門市場の話。", "note": "英語に案内がない所の案内"},
    },
    "stops": {
        "서복전시관": {"name": "徐福展示館", "say": "ソボクチョンシグァン"},
        "제주은행": {"name": "済州銀行"},
    },
}
# 목록에 없는 언어(fr) · 기준 언어(en) 파일이 있어도 읽으면 안 됩니다. 파일을 실제로 두어야
# "파일이 없어서 영어"가 아니라 "목록에서 걸러서 영어"인지 확인됩니다.
DECOY = {"places": {"jeongbang-falls": {"name": "DECOY"}}, "stops": {"제주은행": {"name": "DECOY"}}}


@pytest.fixture
def fake_i18n(tmp_path, monkeypatch):
    """data/i18n 대신 가짜 번역 폴더(ja 만 있음)를 씁니다."""
    (tmp_path / "ja.json").write_text(json.dumps(FAKE_JA, ensure_ascii=False), encoding="utf-8")
    for decoy in ("fr", "en", "zh"):
        (tmp_path / f"{decoy}.json").write_text(json.dumps(DECOY, ensure_ascii=False), encoding="utf-8")
    monkeypatch.setattr(i18n, "DIR", tmp_path)
    i18n.table.cache_clear()
    yield
    i18n.table.cache_clear()


def by_id(items):
    return {p["id"]: p for p in items}


def test_translated_fields_and_korean_kept(client, fake_i18n):
    p = client.get("/places/jeongbang-falls", params={"lang": "ja"}).json()
    assert (p["name_en"], p["say"], p["district"]) == ("正房瀑布", "チョンバンポッポ", "西帰浦市")
    assert p["story"] == "海に直接落ちる滝。"
    assert p["name_ko"] == "정방폭포"  # 한국어 이름은 언제나 한국어
    assert (p["stop"]["name_en"], p["stop"]["say"], p["stop"]["name_ko"]) == ("徐福展示館", "ソボクチョンシグァン", "서복전시관")
    assert p["stop"]["ids"] and p["lat"] and p["area"] == "seogwipo"  # 번역과 상관없는 칸은 그대로


def test_missing_fields_fall_back_to_english(client, fake_i18n):
    english = by_id(client.get("/places").json()["items"])
    ja = by_id(client.get("/places", params={"lang": "ja"}).json()["items"])
    assert len(ja) == 30
    # 이름만 번역한 우도: 나머지 칸은 영어, 안내(note)는 번역
    assert ja["udo-island"]["name_en"] == "牛島"
    assert ja["udo-island"]["story"] == english["udo-island"]["story"]
    assert ja["udo-island"]["stop"]["note"] == "城山港からフェリーで牛島へ。"
    # 빈 글은 번역 안 한 것 · 영어에 안내가 없던 곳은 안내가 생기지 않음
    assert ja["dongmun-market"]["name_en"] == "Dongmun Market"
    assert ja["dongmun-market"]["story"] == "東門市場の話。"
    assert ja["dongmun-market"]["stop"]["note"] is None
    # 번역이 아예 없는 곳은 통째로 영어
    assert ja["seongsan-ilchulbong"] == english["seongsan-ilchulbong"]


@pytest.mark.parametrize("lang", ["en", "ko", "fr", "", "JA", "zh"])
def test_unknown_or_untranslated_language_is_english(client, fake_i18n, lang):
    # ko 는 아는 언어지만 (가짜 폴더에) 파일이 없음. fr · en · zh 는 파일이 있어도 읽지 않음.
    # 대소문자가 다른 JA 도 모르는 값으로 봅니다.
    english = client.get("/places").json()
    assert client.get("/places", params={"lang": lang}).json() == english


def test_translating_does_not_change_the_cached_english(client, fake_i18n):
    # 앞 테스트가 이미 캐시를 바꿔 놓았을 수 있어, 요청 전 값이 아니라 디스크의 places.json 과 비교합니다.
    client.get("/places", params={"lang": "ja"})
    client.get("/places/jeongbang-falls", params={"lang": "ja"})
    client.get("/places/udo-island", params={"lang": "ja"})
    assert all_places() == json.loads(places_data.read_text(encoding="utf-8"))
    p = client.get("/places/jeongbang-falls").json()
    assert (p["name_en"], p["stop"]["name_en"], p["stop"]["say"]) == ("Jeongbang Falls", "Seobok Exhibition", "suh-bok-jun-si-gwan")
    assert client.get("/places/udo-island").json()["stop"]["note"].startswith("Then take the ferry")


def test_filters_still_work_with_lang(client, fake_i18n):
    items = client.get("/places", params={"area": "seogwipo", "lang": "ja"}).json()["items"]
    assert items and all(p["area"] == "seogwipo" for p in items)
    assert "正房瀑布" in {p["name_en"] for p in items}


def test_nearest_stop_name_in_language(client, fake_i18n):
    near = {"lat": 33.2475, "lng": 126.5640}  # 서귀포 제주은행 앞
    assert client.get("/stops/nearest", params={**near, "lang": "ja"}).json()["name_en"] == "済州銀行"
    assert client.get("/stops/nearest", params={**near, "lang": "ru"}).json()["name_en"] == "Jeju Bank"
    assert client.get("/stops/nearest", params=near).json()["name_ko"] == "제주은행"


def test_unknown_place_is_still_404_with_lang(client, fake_i18n):
    assert client.get("/places/nowhere", params={"lang": "ja"}).status_code == 404


# ── 실제 번역 파일 검사: 번역을 채우는 단계에서 오타 · 빠진 여행지를 잡습니다 ──

PLACE_KEYS = set(i18n.PLACE_FIELDS) | {"note"}
STOP_KEYS = set(i18n.STOP_FIELDS)


def real_files():
    return sorted(i18n.DIR.glob("*.json"))


def test_language_list_matches_web():
    """서버 · 웹 · 앱의 언어 목록이 같아야 합니다(AGENTS.md). 웹 폴더가 없는 곳(서버만 배포)에서는 건너뜀."""
    web = ROOT / "web" / "src" / "lib" / "i18n.ts"
    if not web.exists():
        pytest.skip("web 폴더 없음")
    assert tuple(re.findall(r'code: "([^"]+)"', web.read_text(encoding="utf-8"))) == i18n.LANGS


@pytest.mark.parametrize("path", real_files(), ids=lambda p: p.name)
def test_real_translation_file_is_valid(path):
    lang = path.stem
    assert lang in i18n.LANGS and lang != i18n.DEFAULT, f"{path.name}: 모르는 언어 (영어는 places.json 이 기준)"
    data = json.loads(path.read_text(encoding="utf-8"))
    assert set(data) <= {"places", "stops"}, path.name

    places = by_id(all_places())
    for place_id, fields in data.get("places", {}).items():
        assert place_id in places, f"{path.name}: 없는 여행지 {place_id}"
        assert set(fields) <= PLACE_KEYS, f"{path.name} {place_id}: 모르는 칸 {set(fields) - PLACE_KEYS}"
        assert all(isinstance(v, str) for v in fields.values() if v is not None), f"{path.name} {place_id}"
        if fields.get("note"):
            assert places[place_id]["stop"]["note"], f"{path.name} {place_id}: 영어에 없는 안내(note)"

    stop_names = {s["ko"] for s in all_stops()} | {p["stop"]["name_ko"] for p in places.values()}
    for name_ko, fields in data.get("stops", {}).items():
        assert name_ko in stop_names, f"{path.name}: 없는 정류장 이름 {name_ko}"
        assert set(fields) <= STOP_KEYS, f"{path.name} {name_ko}: 모르는 칸 {set(fields) - STOP_KEYS}"
        assert all(isinstance(v, str) for v in fields.values()), f"{path.name} {name_ko}"
