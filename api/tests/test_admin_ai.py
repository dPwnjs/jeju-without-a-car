"""관리자 AI(docs/api.md "AI 에게 시키기"). 진짜 Gemini 대신 정해 둔 JSON 을 돌려주는 가짜로 확인합니다."""

import json
import unicodedata

import pytest

import main
from deps import get_gemini_call
from services import admin_ai
from services.chat import ChatError
from tests.test_admin import ADMIN, NEW, USER, sb  # noqa: F401  (sb 는 fixture)


def gemini_json(plan: dict) -> dict:
    return {"candidates": [{"content": {"parts": [{"text": json.dumps(plan, ensure_ascii=False)}]}}]}


@pytest.fixture
def gemini(monkeypatch):
    """보낸 내용을 기억하고 정해 둔 답을 돌려주는 가짜."""
    monkeypatch.setenv("GEMINI_API_KEY", "server-key")
    state = {"reply": gemini_json({"summary": "nothing", "changes": []}), "sent": None}

    def fake(api_key, model, payload):
        state["sent"] = payload
        if isinstance(state["reply"], Exception):
            raise state["reply"]
        return state["reply"]

    main.app.dependency_overrides[get_gemini_call] = lambda: fake
    yield state
    main.app.dependency_overrides.pop(get_gemini_call, None)


def post(client, body, headers=ADMIN):
    return client.post("/admin/ai/plan", json=body, headers=headers)


def test_only_admin(client, sb, place_store, drama_store, gemini):
    assert post(client, {"message": "hi"}, headers={}).status_code == 401
    assert post(client, {"message": "hi"}, headers=USER).status_code == 403


def test_message_length(client, sb, place_store, drama_store, gemini):
    assert post(client, {"message": ""}).status_code == 422
    assert post(client, {"message": "a" * 1001}).status_code == 422


def test_plan_is_checked_and_not_saved(client, sb, place_store, drama_store, gemini):
    before = len(place_store.rows())
    gemini["reply"] = gemini_json({"summary": "요약", "changes": [
        {"action": "add", "id": "test-beach", "fields": NEW, "reason": "새 해변"},
        {"action": "add", "id": "far-away", "fields": {**NEW, "name_en": "Far", "lat": 37.5}, "reason": "서울"},
        {"action": "update", "id": "jeongbang-falls", "fields": {"story": "Short."}, "reason": "줄임"},
        {"action": "update", "id": "no-such", "fields": {"story": "x"}, "reason": "?"},
        {"action": "hide", "id": "jeongbang-falls", "fields": {"story": "무시됨"}, "reason": "중복"},
        {"action": "delete", "id": "jeongbang-falls", "reason": "지우기는 없음"},
    ]})
    r = post(client, {"message": "정리해 줘", "lang": "ko"})
    assert r.status_code == 200
    body = r.json()
    assert body["summary"] == "요약"
    acts = [(c["action"], c["id"], c["errors"]) for c in body["changes"]]
    assert acts == [
        ("add", "test-beach", {}),
        ("add", "far-away", {"lat": "outside_jeju"}),
        ("update", "jeongbang-falls", {}),
        ("update", "no-such", {"id": "not_found"}),
        ("hide", "jeongbang-falls", {}),
    ]
    assert body["changes"][4]["fields"] == {}
    assert body["changes"][2]["before"]["story"].startswith("One of")  # 이전 → 이후
    assert body["changes"][0]["before"] == {}
    assert len(place_store.rows()) == before  # 제안만, 저장 안 함
    # 요약 언어와 지금 여행지 목록이 AI 에게 갔는지
    system = gemini["sent"]["systemInstruction"]["parts"][0]["text"]
    assert "Korean" in system and "jeongbang-falls" in system
    assert gemini["sent"]["generationConfig"]["responseMimeType"] == "application/json"


def test_duplicate_id_and_unknown_drama(client, sb, place_store, drama_store, gemini):
    gemini["reply"] = gemini_json({"summary": "", "changes": [
        {"action": "add", "id": "jeongbang-falls", "fields": {**NEW}, "reason": ""},
        {"action": "add", "id": "a-b", "fields": {**NEW}, "reason": ""},
        {"action": "add", "id": "a-b", "fields": {**NEW, "dramas": ["nope"]}, "reason": ""},
    ]})
    changes = post(client, {"message": "x"}).json()["changes"]
    assert changes[0]["errors"] == {"id": "id_taken"}
    assert changes[1]["errors"] == {}
    assert changes[2]["errors"] == {"id": "id_taken", "dramas": "invalid"}


def test_errors(client, sb, place_store, drama_store, gemini, monkeypatch):
    gemini["reply"] = {"candidates": [{"content": {"parts": [{"text": "not json"}]}}]}
    assert post(client, {"message": "x"}).json()["detail"] == "ai_failed"
    gemini["reply"] = ChatError(429, "chat_busy", upstream=429)
    r = post(client, {"message": "x"})
    assert (r.status_code, r.json()["detail"]) == (429, "ai_busy")
    monkeypatch.delenv("GEMINI_API_KEY")
    r = post(client, {"message": "x"})
    assert (r.status_code, r.json()["detail"]) == (503, "ai_unavailable")


def test_review_limits_and_skips_empty_update():
    spots = [{"id": "s1", "name_en": "A", "name_ko": "가", "say": "", "area": "jeju", "district": "D",
              "lat": 33.5, "lng": 126.5, "dramas": [], "story": "s"}]
    changes = [{"action": "update", "id": "s1", "fields": {}}] + [
        {"action": "hide", "id": "s1"} for _ in range(15)
    ]
    out = admin_ai.review(changes, spots, set())
    assert len(out) == admin_ai.MAX_CHANGES and all(c["action"] == "hide" for c in out)


def test_null_fields_mean_unchanged():
    spots = [{"id": "s1", "name_en": "A", "name_ko": "가", "say": "", "area": "jeju", "district": "D",
              "lat": 33.5, "lng": 126.5, "dramas": [], "story": "s"}]
    nulls = {k: None for k in ("name_en", "name_ko", "say", "area", "district", "lat", "lng", "dramas")}
    out = admin_ai.review([{"action": "update", "id": "s1", "fields": {**nulls, "story": "new"}}], spots, set())
    assert out[0]["fields"] == {"story": "new"} and out[0]["errors"] == {}


# ── 번역 ──
def tr_json(**langs):
    items = [{"lang": lg, "name": f"{lg}-name", "district": f"{lg}-d", "say": f"{lg}-say", "story": f"{lg}-story", **v} for lg, v in langs.items()]
    return gemini_json({"translations": items})


def translate(client, spot_id="jeongbang-falls", headers=ADMIN):
    return client.post(f"/admin/ai/translate/{spot_id}", headers=headers)


def test_translate_only_admin_and_found(client, sb, gemini):
    assert translate(client, headers={}).status_code == 401
    assert translate(client, headers=USER).status_code == 403
    assert translate(client, "no-such").status_code == 404


def test_translate_saves_and_overlays(client, sb, gemini, i18n_store):
    gemini["reply"] = tr_json(ja={"name": "正房瀑布"}, ko={"name": "Jeongbang (잘못 번역)", "say": "jeong-bang"})
    r = translate(client)
    assert r.status_code == 200 and r.json() == {"langs": ["ja", "ko"]}
    assert "jeongbang-falls" in i18n_store.table("ja")
    assert i18n_store.table("ja")["jeongbang-falls"]["say"] == "ja-say"
    ko = i18n_store.table("ko")["jeongbang-falls"]
    assert ko["name"] == "정방폭포" and ko["say"] == ""  # 한국어 이름은 name_ko, 읽는 법은 일본어만
    # 영어 원문이 AI 에게 갔는지
    assert "Jeongbang" in gemini["sent"]["contents"][0]["parts"][0]["text"]
    # 일반 화면 응답이 번역을 쓰고, 번역 안 된 언어는 그대로
    ja = client.get("/places/jeongbang-falls?lang=ja").json()
    assert ja["name_en"] == "正房瀑布" and ja["story"] == "ja-story" and ja["district"] == "ja-d"
    assert client.get("/places/jeongbang-falls?lang=en").json()["name_en"] != "正房瀑布"
    assert client.get("/places?lang=ja").json()["items"][0]["name_en"] != ""


def test_translate_drops_bad_items(client, sb, gemini, i18n_store):
    gemini["reply"] = gemini_json({"translations": [
        {"lang": "ja", "name": "A", "district": "d", "say": "s", "story": "ok"},
        {"lang": "fr", "name": "A", "district": "d", "say": "s", "story": "ok"},        # 모르는 언어
        {"lang": "ru", "name": "A", "district": "d", "say": "s", "story": ""},           # 빈 소개
        {"lang": "ar", "name": "A", "district": "d", "say": "s", "story": "x" * 1201},   # 너무 김
        {"lang": "id", "name": 5, "district": "d", "say": "s", "story": "ok"},           # 글자 아님
    ]})
    assert translate(client).json() == {"langs": ["ja"]}


# 2026-12-08 배포 일본어에서 찾은 한글 섞인 번역(맞는 표기는 涯月 · 挟才)
AEWOL_JA = "涯월・ハンダム海岸散策路"
HYEOPJAE_JA = "협재(ヒョプチェ)のすぐ南にある静かな浜辺です。"


@pytest.mark.parametrize("bad", [{"name": AEWOL_JA}, {"district": "涯월邑"}, {"story": HYEOPJAE_JA}])
def test_translate_blocks_hangul(client, sb, gemini, i18n_store, bad):
    # 한 언어라도 섞이면 멀쩡한 언어까지 아무것도 저장하지 않고 실패(관리자가 다시 누름). 전에 있던 번역도 그대로
    old = {"name": "正房瀑布", "district": "西帰浦市", "say": "チョンバン ポッポ", "story": "前の訳"}
    i18n_store.put_many("jeongbang-falls", {"ja": old})
    gemini["reply"] = tr_json(ja=bad, **{"zh-Hans": {"name": "正房瀑布"}})
    r = translate(client)
    assert (r.status_code, r.json()["detail"]) == (502, "ai_failed")
    assert i18n_store.table("ja") == {"jeongbang-falls": old}
    assert i18n_store.table("zh-Hans") == {}


def test_translate_keeps_hangul_in_story_parens_and_korean(client, sb, gemini, i18n_store):
    # 가게에서 보여 주라고 일부러 넣는 괄호 안 한글(파일 번역 중국어 올레시장과 같은 꼴)과 한국어 번역은 저장
    story = "可以买到济州特产 omegi-tteok（오메기떡）。"
    gemini["reply"] = tr_json(ko={"district": "서귀포시", "story": "바다로 바로 떨어지는 폭포."}, **{"zh-Hans": {"story": story}})
    assert translate(client).json() == {"langs": ["ko", "zh-Hans"]}
    assert i18n_store.table("zh-Hans")["jeongbang-falls"]["story"] == story
    assert i18n_store.table("ko")["jeongbang-falls"]["district"] == "서귀포시"


@pytest.mark.parametrize("lang,field,value,stray", [
    ("ja", "name", "涯月・ハンダム海岸散策路", False),
    ("ja", "name", AEWOL_JA, True),
    ("ja", "say", "애월 ハンダム", True),
    ("ja", "story", HYEOPJAE_JA, True),                      # 괄호 안은 가타카나, 한글은 밖
    ("ja", "story", "협재(ヒョプチェ", True),                  # 닫히지 않은 괄호
    ("ja", "story", unicodedata.normalize("NFD", "협재") + "の浜", True),  # 풀어 쓴 한글(자모)
    ("zh-Hans", "name", "城山日出峰（성산일출봉）", True),      # 이름 · 지역은 괄호 안도 안 됨
    ("zh-Hans", "district", "西归浦市(서귀포시)", True),
    ("zh-Hans", "story", "可以买到 omegi-tteok（오메기떡）。", False),
    ("ru", "story", "Купите омеги-ттоки (오메기떡) на рынке.", False),  # 반각 괄호
    ("ja", "story", "名物（餅（오메기떡））", False),            # 겹친 괄호
    ("ko", "name", "애월한담해안산책로", False),                # 한국어는 검사 안 함
])
def test_stray_hangul(lang, field, value, stray):
    vals = {"name": "A", "district": "d", "say": "", "story": "s", field: value}
    assert admin_ai.has_stray_hangul(lang, vals) is stray


@pytest.mark.parametrize("reply,status,code", [
    (gemini_json({"translations": []}), 502, "ai_failed"),
    ({"candidates": []}, 502, "ai_failed"),
    (ChatError(429, "x"), 429, "ai_busy"),
    (ChatError(503, "x"), 503, "ai_failed"),
])
def test_translate_failures(client, sb, gemini, i18n_store, reply, status, code):
    gemini["reply"] = reply
    r = translate(client)
    assert (r.status_code, r.json()["detail"]) == (status, code)
    assert i18n_store.table("ja") == {}


def test_translate_needs_key(client, sb, gemini, monkeypatch):
    monkeypatch.delenv("GEMINI_API_KEY", raising=False)
    r = translate(client)
    assert r.status_code == 503 and r.json()["detail"] == "ai_unavailable"


def test_plan_never_carries_photo(client, sb, place_store, drama_store, gemini):
    # AI 가 지어낸 사진 주소는 버림(저작권 · 깨진 주소). 사진은 관리자가 직접
    photo = {"url": "https://example.org/a.jpg", "credit": "x", "license": "y"}
    gemini["reply"] = gemini_json({"summary": "s", "changes": [
        {"action": "add", "id": "test-beach", "fields": {**NEW, "photo": photo}, "reason": "r"},
        {"action": "update", "id": "jeongbang-falls", "fields": {"photo": photo, "story": "Short."}, "reason": "r"},
    ]})
    changes = post(client, {"message": "사진 넣어 줘"}).json()["changes"]
    assert all("photo" not in c["fields"] for c in changes)
    assert "photo" not in gemini["sent"]["generationConfig"]["responseSchema"]["properties"]["changes"]["items"]["properties"]["fields"]["properties"]
