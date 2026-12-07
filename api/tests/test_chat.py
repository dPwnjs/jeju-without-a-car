"""챗봇 테스트. Gemini(deps.get_gemini_call · get_key_check)와 Supabase(deps.get_supabase)는 가짜로 바꿔
진짜로 부르지 않습니다. 가짜 Supabase 는 supabase/migrations/…_chat_usage.sql 의 begin_chat 규칙을 그대로 흉내 냅니다."""

import pytest
from fastapi.testclient import TestClient

import main
from config import settings
from deps import get_gemini_call, get_key_check, get_supabase
from services import chat
from services.supabase import SupabaseError

TOKEN = {"Authorization": "Bearer good-token"}
OWN_KEY = "AIza" + "x" * 35


def gemini_reply(text: str) -> dict:
    return {"candidates": [{"content": {"role": "model", "parts": [{"text": text}]}}]}


class FakeSupabase:
    """begin_chat SQL 과 같은 규칙: 간격 → (본인 키면 통과) → 무료 다 씀 → 하루 한도 → 올림."""

    def __init__(self):
        self.used = 0
        self.daily = 0
        self.too_fast = False
        self.refunds = 0
        self.calls = []

    def user_id(self, token):
        if token != "good-token":
            raise SupabaseError(401, "login_required")
        return "user-1"

    def begin_chat(self, user_id, own_key):
        self.calls.append(("begin", own_key))
        free = settings.chat_free
        if self.too_fast:
            return {"status": "too_fast", "free_left": max(free - self.used, 0)}
        if own_key:
            return {"status": "ok", "free_left": max(free - self.used, 0)}
        if self.used >= free:
            return {"status": "used_up", "free_left": 0}
        if self.daily >= settings.chat_daily_limit:
            return {"status": "daily_limit", "free_left": free - self.used}
        self.used += 1
        self.daily += 1
        return {"status": "ok", "free_left": free - self.used}

    def refund_chat(self, user_id):
        self.refunds += 1
        self.used -= 1
        self.daily -= 1

    def free_used(self, user_id):
        return self.used


@pytest.fixture
def sb(monkeypatch):
    monkeypatch.setattr(settings, "supabase_url", "https://x.supabase.co")
    monkeypatch.setattr(settings, "supabase_publishable_key", "sb_publishable_x")
    monkeypatch.setattr(settings, "supabase_secret_key", "sb_secret_x")
    monkeypatch.setattr(settings, "chat_free", 3)
    monkeypatch.setattr(settings, "chat_daily_limit", 200)
    fake = FakeSupabase()
    main.app.dependency_overrides[get_supabase] = lambda: fake
    yield fake
    main.app.dependency_overrides.pop(get_supabase, None)


@pytest.fixture
def calls(monkeypatch, sb):
    """가짜 Gemini: 받은 (키, 모델, 보낸 내용)을 모아 두고 정해진 답을 돌려줍니다."""
    monkeypatch.setenv("GEMINI_API_KEY", "server-key")
    monkeypatch.delenv("GEMINI_MODEL", raising=False)
    got = []

    def fake(api_key, model, payload):
        got.append({"key": api_key, "model": model, "payload": payload})
        return gemini_reply("Take bus 201 (check Naver Map).")

    main.app.dependency_overrides[get_gemini_call] = lambda: fake
    yield got
    main.app.dependency_overrides.pop(get_gemini_call, None)


def use_gemini(fn):
    main.app.dependency_overrides[get_gemini_call] = lambda: fn


def failing(err):
    def fake(api_key, model, payload):
        raise err

    return fake


@pytest.fixture(autouse=True)
def _clean_gemini_override():
    yield
    main.app.dependency_overrides.pop(get_gemini_call, None)
    main.app.dependency_overrides.pop(get_key_check, None)


client = TestClient(main.app)


def post(body, headers=TOKEN):
    return client.post("/chat", json=body, headers=headers)


# ── 답 · 보내는 내용 ──


def test_answer_comes_back_with_free_left(calls):
    r = post({"message": "How do I get to Jeongbang Falls?", "lang": "en"})
    assert r.status_code == 200
    assert r.json() == {"response": "Take bus 201 (check Naver Map).", "free_left": 2}
    assert calls[0]["key"] == "server-key"
    assert calls[0]["model"] == chat.DEFAULT_MODEL


def test_payload_has_places_language_and_history(calls):
    history = [{"role": "user", "content": "Hi"}, {"role": "model", "content": "Hello!"}]
    post({"message": "버스 어떻게 타요?", "history": history, "lang": "ko"})
    p = calls[0]["payload"]
    system = p["systemInstruction"]["parts"][0]["text"]
    assert "Always answer in Korean" in system
    assert "Jeongbang Falls (정방폭포)" in system  # 26곳 자료가 들어감
    assert system.count(" Bus stop: ") == 26
    assert [c["role"] for c in p["contents"]] == ["user", "model", "user"]
    assert p["contents"][-1]["parts"][0]["text"] == "버스 어떻게 타요?"


def test_unknown_or_missing_lang_answers_in_english(calls):
    post({"message": "hello", "lang": "xx"})
    post({"message": "hello"})
    assert len(calls) == 2
    for c in calls:
        assert "Always answer in English" in c["payload"]["systemInstruction"]["parts"][0]["text"]


def test_model_from_env(calls, monkeypatch):
    post({"message": "hello"})
    assert "thinkingConfig" not in calls[0]["payload"]["generationConfig"]
    monkeypatch.setenv("GEMINI_MODEL", "gemini-2.5-flash")
    post({"message": "hello"})
    assert calls[1]["model"] == "gemini-2.5-flash"
    # 2.5 flash 는 생각 토큰을 꺼서 답이 잘리지 않게
    assert calls[1]["payload"]["generationConfig"]["thinkingConfig"] == {"thinkingBudget": 0}


# ── 길이 제한 · 로그인 ──


@pytest.mark.parametrize(
    "body",
    [
        {"message": ""},  # 빈 질문
        {"message": "a" * 501},  # 500자 넘음
        {"message": "hi", "history": [{"role": "user", "content": "x"}] * 11},  # 앞 대화 10개 넘음
        {"message": "hi", "history": [{"role": "system", "content": "x"}]},  # 모르는 역할
    ],
)
def test_limits_are_rejected_before_anything(calls, sb, body):
    r = post(body, headers={})  # 로그인도 안 했지만 길이 검사가 먼저
    assert r.status_code == 422
    assert calls == [] and sb.calls == []  # Gemini 도 횟수도 건드리지 않음


@pytest.mark.parametrize("headers", [{}, {"Authorization": "good-token"}, {"Authorization": "Bearer bad"}])
def test_login_required(calls, sb, headers):
    r = post({"message": "hi"}, headers=headers)
    assert r.status_code == 401
    assert r.json() == {"detail": "login_required"}
    assert calls == [] and sb.calls == []


def test_no_supabase_settings_is_503(calls, sb, monkeypatch):
    monkeypatch.setattr(settings, "supabase_secret_key", "")
    r = post({"message": "hi"})
    assert r.status_code == 503 and r.json() == {"detail": "chat_unavailable"}
    assert calls == []


def test_no_server_key_is_503_without_counting(calls, sb, monkeypatch):
    monkeypatch.delenv("GEMINI_API_KEY")
    r = post({"message": "hi"})
    assert r.status_code == 503 and r.json() == {"detail": "chat_unavailable"}
    assert sb.used == 0 and calls == []


# ── 무료 3번 · 간격 · 하루 한도 ──


def test_three_free_then_used_up(calls, sb):
    lefts = [post({"message": f"q{i}"}).json()["free_left"] for i in range(3)]
    assert lefts == [2, 1, 0]
    r = post({"message": "q4"})
    assert r.status_code == 403 and r.json() == {"detail": "free_used_up"}
    assert len(calls) == 3  # 네 번째는 Gemini 를 부르지 않음


def test_own_key_works_after_free_is_used_up(calls, sb):
    sb.used = 3
    r = post({"message": "hi"}, headers={**TOKEN, "X-Gemini-Key": OWN_KEY})
    assert r.status_code == 200
    assert r.json()["free_left"] is None  # 본인 키는 무료 횟수를 쓰지 않음
    assert calls[0]["key"] == OWN_KEY
    assert sb.used == 3


def test_own_key_does_not_spend_free(calls, sb):
    post({"message": "hi"}, headers={**TOKEN, "X-Gemini-Key": OWN_KEY})
    assert sb.used == 0
    assert sb.calls == [("begin", True)]


def test_too_fast_is_429(calls, sb):
    sb.too_fast = True
    r = post({"message": "hi"})
    assert r.status_code == 429 and r.json() == {"detail": "too_fast"}
    assert calls == []


def test_daily_limit_is_429(calls, sb):
    sb.daily = settings.chat_daily_limit
    r = post({"message": "hi"})
    assert r.status_code == 429 and r.json() == {"detail": "daily_limit"}
    assert calls == []


def test_quota(sb):
    sb.used = 1
    r = client.get("/chat/quota", headers=TOKEN)
    assert r.json() == {"free_left": 2, "free_total": 3}
    assert client.get("/chat/quota").status_code == 401


# ── 실패 · 되돌리기 ──


@pytest.mark.parametrize(
    "err,status",
    [(chat.ChatError(429, "chat_busy", upstream=429), 429), (chat.ChatError(502, "chat_failed", upstream=500), 502)],
)
def test_gemini_failure_refunds_free_question(sb, monkeypatch, err, status):
    monkeypatch.setenv("GEMINI_API_KEY", "server-key")
    use_gemini(failing(err))
    r = post({"message": "hi"})
    assert r.status_code == status and r.json() == {"detail": err.code}
    assert sb.used == 0 and sb.refunds == 1  # 실패한 질문은 세지 않음


@pytest.mark.parametrize("upstream", [400, 401, 403])
def test_wrong_own_key_is_400(sb, upstream):
    use_gemini(failing(chat.ChatError(502, "chat_failed", upstream=upstream)))
    r = post({"message": "hi"}, headers={**TOKEN, "X-Gemini-Key": OWN_KEY})
    assert r.status_code == 400 and r.json() == {"detail": "own_key_invalid"}
    assert sb.refunds == 0  # 본인 키는 무료 횟수와 상관없음


@pytest.mark.parametrize("bad", ["short", "AIza with spaces inside the key!!"])
def test_odd_own_key_is_rejected_before_anything(calls, sb, bad):
    r = post({"message": "hi"}, headers={**TOKEN, "X-Gemini-Key": bad})
    assert r.status_code == 400 and r.json() == {"detail": "own_key_invalid"}
    assert calls == [] and sb.calls == []


def test_empty_or_blocked_reply_is_502_and_refunds(sb, monkeypatch):
    monkeypatch.setenv("GEMINI_API_KEY", "server-key")
    use_gemini(lambda k, m, p: {"candidates": [{"finishReason": "SAFETY"}]})
    r = post({"message": "hi"})
    assert r.status_code == 502
    assert sb.refunds == 1


# ── 본인 키 확인 ──


def test_key_check(sb):
    seen = []

    def fake_check(key):
        seen.append(key)
        if key != OWN_KEY:
            raise chat.ChatError(400, "own_key_invalid")

    main.app.dependency_overrides[get_key_check] = lambda: fake_check
    ok = client.post("/chat/key-check", headers={**TOKEN, "X-Gemini-Key": OWN_KEY})
    bad = client.post("/chat/key-check", headers={**TOKEN, "X-Gemini-Key": "AIza" + "y" * 35})
    missing = client.post("/chat/key-check", headers=TOKEN)
    anon = client.post("/chat/key-check", headers={"X-Gemini-Key": OWN_KEY})
    assert ok.json() == {"ok": True}
    assert bad.status_code == 400 and bad.json() == {"detail": "own_key_invalid"}
    assert missing.status_code == 400
    assert anon.status_code == 401
    assert seen == [OWN_KEY, "AIza" + "y" * 35]  # 로그인 안 한 요청은 키를 시험하지 않음


# ── Gemini 호출 ──


class FakeResponse:
    def __init__(self, status):
        self.status_code = status

    def json(self):
        return {"error": {"message": "API key test-key is invalid"}}


def test_call_gemini_hides_raw_error(monkeypatch):
    """Gemini 오류 원문(키가 섞일 수 있음)은 밖으로 나가지 않고 코드만 남습니다."""
    for status, code in [(429, "chat_busy"), (400, "chat_failed"), (500, "chat_failed")]:
        monkeypatch.setattr(chat.httpx, "post", lambda *a, s=status, **k: FakeResponse(s))
        with pytest.raises(chat.ChatError) as e:
            chat.call_gemini("test-key", "m", {})
        assert e.value.code == code
        assert e.value.upstream == status
        assert "test-key" not in str(e.value)


def test_check_key_maps_statuses(monkeypatch):
    for status, code in [(400, "own_key_invalid"), (403, "own_key_invalid"), (429, "chat_busy"), (500, "chat_failed")]:
        monkeypatch.setattr(chat.httpx, "get", lambda *a, s=status, **k: FakeResponse(s))
        with pytest.raises(chat.ChatError) as e:
            chat.check_key("k" * 30)
        assert e.value.code == code
    monkeypatch.setattr(chat.httpx, "get", lambda *a, **k: FakeResponse(200))
    chat.check_key("k" * 30)  # 오류 없음


def test_places_text_names_the_dramas():
    """챗봇이 "우리들의 블루스 촬영지는?"에 답할 수 있게 드라마 이름을 함께 넣음(없으면 안 붙임)."""
    from services.chat import places_text

    base = {"name_en": "A", "name_ko": "가", "district": "D", "story": "S.", "stop": {}}
    assert "Filming location of: Our Blues, X." in places_text([{**base, "drama_titles": ["Our Blues", "X"]}])
    assert "Filming" not in places_text([{**base, "drama_titles": []}])
