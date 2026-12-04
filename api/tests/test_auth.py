"""로그인 주소 테스트. Supabase 는 가짜로 바꿉니다(진짜 메일을 보내지 않음)."""

import pytest
from fastapi.testclient import TestClient

import main
from config import settings
from deps import get_supabase
from routers.auth import redirect_allowed
from services.supabase import SupabaseError


class FakeAuth:
    def __init__(self):
        self.sent = []
        self.limit = False

    def send_login_email(self, email, redirect_to):
        if self.limit:
            raise SupabaseError(429, "email_rate_limit")
        self.sent.append((email, redirect_to))

    def verify_code(self, email, code):
        if code == "999999":
            raise SupabaseError(429, "too_many_tries")
        if (email, code) != ("a@b.co", "123456"):
            raise SupabaseError(400, "code_invalid")
        return {"access_token": "a1", "refresh_token": "r1", "expires_in": 3600}

    def refresh(self, token):
        if token != "good-refresh":
            raise SupabaseError(401, "login_required")
        return {"access_token": "a2", "refresh_token": "r2", "expires_in": 3600}


@pytest.fixture
def fake(monkeypatch):
    monkeypatch.setattr(settings, "supabase_url", "https://x.supabase.co")
    monkeypatch.setattr(settings, "supabase_publishable_key", "sb_publishable_x")
    monkeypatch.setattr(settings, "supabase_secret_key", "sb_secret_x")
    monkeypatch.setattr(settings, "allowed_origins", ["https://jeju-without-a-car.vercel.app", "http://localhost:3000"])
    f = FakeAuth()
    main.app.dependency_overrides[get_supabase] = lambda: f
    yield f
    main.app.dependency_overrides.pop(get_supabase, None)


client = TestClient(main.app)
WEB = "https://jeju-without-a-car.vercel.app/"


def test_login_email_sends(fake):
    r = client.post("/auth/email", json={"email": "a@b.co", "redirect_to": WEB})
    assert r.status_code == 204
    assert fake.sent == [("a@b.co", WEB)]


@pytest.mark.parametrize("email", ["", "no-at-sign", "a@b", "a b@c.d", "x" * 250 + "@b.co"])
def test_bad_email_is_422(fake, email):
    assert client.post("/auth/email", json={"email": email, "redirect_to": WEB}).status_code == 422
    assert fake.sent == []


@pytest.mark.parametrize(
    "url,ok",
    [
        ("https://jeju-without-a-car.vercel.app/", True),
        ("https://jeju-without-a-car.vercel.app", True),
        ("http://localhost:3012/", True),
        ("https://jeju-without-a-car.vercel.app.evil.com/", False),  # 앞부분만 같은 남의 주소
        ("https://evil.com/", False),
        ("http://localhost.evil.com/", False),
        ("javascript:alert(1)", False),
    ],
)
def test_redirect_only_to_our_web(fake, url, ok):
    assert redirect_allowed(url) is ok
    r = client.post("/auth/email", json={"email": "a@b.co", "redirect_to": url})
    assert r.status_code == (204 if ok else 400)


def test_email_rate_limit_is_429(fake):
    fake.limit = True
    r = client.post("/auth/email", json={"email": "a@b.co", "redirect_to": WEB})
    assert r.status_code == 429 and r.json() == {"detail": "email_rate_limit"}


def test_refresh(fake):
    assert client.post("/auth/refresh", json={"refresh_token": "good-refresh"}).json() == {
        "access_token": "a2",
        "refresh_token": "r2",
        "expires_in": 3600,
    }
    r = client.post("/auth/refresh", json={"refresh_token": "old"})
    assert r.status_code == 401 and r.json() == {"detail": "login_required"}


def test_not_configured_is_503(fake, monkeypatch):
    monkeypatch.setattr(settings, "supabase_url", "")
    assert client.post("/auth/email", json={"email": "a@b.co", "redirect_to": WEB}).status_code == 503


def test_app_sends_without_redirect(fake):
    # 앱은 링크 대신 코드로 로그인하므로 redirect_to 를 빼고 보냄 → Supabase Site URL
    assert client.post("/auth/email", json={"email": "a@b.co"}).status_code == 204
    assert fake.sent == [("a@b.co", None)]


def test_verify_code(fake):
    r = client.post("/auth/verify", json={"email": "a@b.co", "code": "123456"})
    assert r.status_code == 200 and r.json() == {"access_token": "a1", "refresh_token": "r1", "expires_in": 3600}
    r = client.post("/auth/verify", json={"email": "a@b.co", "code": "000000"})
    assert r.status_code == 400 and r.json() == {"detail": "code_invalid"}
    r = client.post("/auth/verify", json={"email": "a@b.co", "code": "999999"})
    assert r.status_code == 429 and r.json() == {"detail": "too_many_tries"}


@pytest.mark.parametrize("code", ["12345", "abcdef", "12 3456", "", "12345678901"])
def test_verify_code_shape_is_422(fake, code):
    assert client.post("/auth/verify", json={"email": "a@b.co", "code": code}).status_code == 422


def test_verify_not_configured_is_503(fake, monkeypatch):
    monkeypatch.setattr(settings, "supabase_url", "")
    assert client.post("/auth/verify", json={"email": "a@b.co", "code": "123456"}).status_code == 503
