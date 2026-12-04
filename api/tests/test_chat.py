"""챗봇 테스트. Gemini 는 deps.get_gemini_call 을 가짜로 바꿔 진짜로 부르지 않습니다."""

import pytest
from fastapi.testclient import TestClient

import main
from deps import get_gemini_call
from services import chat


def gemini_reply(text: str) -> dict:
    return {"candidates": [{"content": {"role": "model", "parts": [{"text": text}]}}]}


@pytest.fixture
def calls(monkeypatch):
    """가짜 Gemini: 받은 (키, 모델, 보낸 내용)을 모아 두고 정해진 답을 돌려줍니다."""
    monkeypatch.setenv("GEMINI_API_KEY", "test-key")
    monkeypatch.delenv("GEMINI_MODEL", raising=False)
    got = []

    def fake(api_key, model, payload):
        got.append({"key": api_key, "model": model, "payload": payload})
        return gemini_reply("Take bus 201 (check Naver Map).")

    main.app.dependency_overrides[get_gemini_call] = lambda: fake
    yield got
    main.app.dependency_overrides.pop(get_gemini_call, None)


client = TestClient(main.app)


def test_answer_comes_back(calls):
    r = client.post("/chat", json={"message": "How do I get to Jeongbang Falls?", "lang": "en"})
    assert r.status_code == 200
    assert r.json() == {"response": "Take bus 201 (check Naver Map)."}
    assert calls[0]["key"] == "test-key"
    assert calls[0]["model"] == chat.DEFAULT_MODEL


def test_payload_has_places_language_and_history(calls):
    history = [{"role": "user", "content": "Hi"}, {"role": "model", "content": "Hello!"}]
    client.post("/chat", json={"message": "버스 어떻게 타요?", "history": history, "lang": "ko"})
    p = calls[0]["payload"]
    system = p["systemInstruction"]["parts"][0]["text"]
    assert "Always answer in Korean" in system
    assert "Jeongbang Falls (정방폭포)" in system  # 26곳 자료가 들어감
    assert system.count(" Bus stop: ") == 26
    assert [c["role"] for c in p["contents"]] == ["user", "model", "user"]
    assert p["contents"][-1]["parts"][0]["text"] == "버스 어떻게 타요?"


def test_unknown_lang_answers_in_english(calls):
    client.post("/chat", json={"message": "hello", "lang": "xx"})
    assert "Always answer in English" in calls[0]["payload"]["systemInstruction"]["parts"][0]["text"]


def test_lang_defaults_to_english(calls):
    client.post("/chat", json={"message": "hello"})
    assert "Always answer in English" in calls[0]["payload"]["systemInstruction"]["parts"][0]["text"]


def test_model_from_env(calls, monkeypatch):
    client.post("/chat", json={"message": "hello"})
    assert "thinkingConfig" not in calls[0]["payload"]["generationConfig"]
    monkeypatch.setenv("GEMINI_MODEL", "gemini-2.5-flash")
    client.post("/chat", json={"message": "hello"})
    assert calls[1]["model"] == "gemini-2.5-flash"
    # 2.5 flash 는 생각 토큰을 꺼서 답이 잘리지 않게
    assert calls[1]["payload"]["generationConfig"]["thinkingConfig"] == {"thinkingBudget": 0}


@pytest.mark.parametrize(
    "body",
    [
        {"message": ""},  # 빈 질문
        {"message": "a" * 501},  # 500자 넘음
        {"message": "hi", "history": [{"role": "user", "content": "x"}] * 11},  # 앞 대화 10개 넘음
        {"message": "hi", "history": [{"role": "system", "content": "x"}]},  # 모르는 역할
    ],
)
def test_limits_are_rejected_before_gemini(calls, body):
    r = client.post("/chat", json=body)
    assert r.status_code == 422
    assert calls == []  # Gemini 를 부르지 않음(비용 없음)


def test_no_key_is_503(calls, monkeypatch):
    monkeypatch.delenv("GEMINI_API_KEY")
    r = client.post("/chat", json={"message": "hi"})
    assert r.status_code == 503
    assert r.json() == {"detail": "chat_unavailable"}
    assert calls == []


@pytest.mark.parametrize("err,status", [(chat.ChatError(429, "chat_busy"), 429), (chat.ChatError(502, "chat_failed"), 502)])
def test_gemini_errors_become_fixed_codes(monkeypatch, err, status):
    monkeypatch.setenv("GEMINI_API_KEY", "test-key")

    def failing(api_key, model, payload):
        raise err

    main.app.dependency_overrides[get_gemini_call] = lambda: failing
    try:
        r = client.post("/chat", json={"message": "hi"})
    finally:
        main.app.dependency_overrides.pop(get_gemini_call, None)
    assert r.status_code == status
    assert r.json() == {"detail": err.code}


def test_empty_or_blocked_reply_is_502(monkeypatch):
    monkeypatch.setenv("GEMINI_API_KEY", "test-key")
    main.app.dependency_overrides[get_gemini_call] = lambda: (lambda k, m, p: {"candidates": [{"finishReason": "SAFETY"}]})
    try:
        r = client.post("/chat", json={"message": "hi"})
    finally:
        main.app.dependency_overrides.pop(get_gemini_call, None)
    assert r.status_code == 502


def test_call_gemini_hides_raw_error(monkeypatch):
    """Gemini 오류 원문(키가 섞일 수 있음)은 밖으로 나가지 않고 코드만 남습니다."""

    class FakeResponse:
        def __init__(self, status):
            self.status_code = status

        def json(self):
            return {"error": {"message": "API key test-key is invalid"}}

    for status, code in [(429, "chat_busy"), (400, "chat_failed"), (500, "chat_failed")]:
        monkeypatch.setattr(chat.httpx, "post", lambda *a, s=status, **k: FakeResponse(s))
        with pytest.raises(chat.ChatError) as e:
            chat.call_gemini("test-key", "m", {})
        assert e.value.code == code
        assert "test-key" not in str(e.value)
