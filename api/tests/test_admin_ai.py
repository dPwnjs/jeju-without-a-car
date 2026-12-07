"""관리자 AI(docs/api.md "AI 에게 시키기"). 진짜 Gemini 대신 정해 둔 JSON 을 돌려주는 가짜로 확인합니다."""

import json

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
