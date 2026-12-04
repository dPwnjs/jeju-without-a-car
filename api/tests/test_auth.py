"""로그인 주소 테스트. Supabase 는 가짜로 바꿉니다(진짜 메일을 보내지 않음)."""

import httpx
import pytest
from fastapi.testclient import TestClient

import main
from config import PRIVACY_VERSION as V
from config import settings
from deps import get_supabase
from routers.auth import redirect_allowed
from services.supabase import SupabaseError


class FakeAuth:
    def __init__(self):
        self.sent = []
        self.limit = False

    def send_login_email(self, email, redirect_to, consent):
        if self.limit:
            raise SupabaseError(429, "email_rate_limit")
        self.sent.append((email, redirect_to))
        self.consent = consent

    def verify_code(self, email, code):
        if code == "999999":
            raise SupabaseError(429, "too_many_tries")
        if (email, code) != ("a@b.co", "123456"):
            raise SupabaseError(400, "code_invalid")
        return {"access_token": "a1", "refresh_token": "r1", "expires_in": 3600}

    def user_id(self, token):
        if token != "good-access":
            raise SupabaseError(401, "login_required")
        return "u1"

    def delete_user(self, uid):
        if self.limit:
            raise SupabaseError(502, "chat_failed")
        self.deleted = getattr(self, "deleted", []) + [uid]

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
    r = client.post("/auth/email", json={"email": "a@b.co", "redirect_to": WEB, "consent": V})
    assert r.status_code == 204
    assert fake.sent == [("a@b.co", WEB)]


@pytest.mark.parametrize("email", ["", "no-at-sign", "a@b", "a b@c.d", "x" * 250 + "@b.co"])
def test_bad_email_is_422(fake, email):
    assert client.post("/auth/email", json={"email": email, "redirect_to": WEB, "consent": V}).status_code == 422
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
    r = client.post("/auth/email", json={"email": "a@b.co", "redirect_to": url, "consent": V})
    assert r.status_code == (204 if ok else 400)


def test_email_rate_limit_is_429(fake):
    fake.limit = True
    r = client.post("/auth/email", json={"email": "a@b.co", "redirect_to": WEB, "consent": V})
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
    assert client.post("/auth/email", json={"email": "a@b.co", "redirect_to": WEB, "consent": V}).status_code == 503


def test_app_sends_without_redirect(fake):
    # 앱은 링크 대신 코드로 로그인하므로 redirect_to 를 빼고 보냄 → Supabase Site URL
    assert client.post("/auth/email", json={"email": "a@b.co", "consent": V}).status_code == 204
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


# --- 개인정보 동의 (docs/api.md "로그인") ---


@pytest.mark.parametrize("consent", [None, "", "2020-01-01"])
def test_login_email_needs_current_consent(fake, consent):
    """처음 로그인이 곧 가입이라 동의(지금 버전)가 없으면 메일을 보내지 않음."""
    body = {"email": "a@b.co", "redirect_to": WEB}
    if consent is not None:
        body["consent"] = consent
    r = client.post("/auth/email", json=body)
    assert (r.status_code, r.json()["detail"]) == (400, "consent_required")
    assert fake.sent == []


def test_consent_is_passed_to_supabase(fake):
    client.post("/auth/email", json={"email": "a@b.co", "redirect_to": WEB, "consent": V})
    assert fake.consent == V


def test_supabase_records_consent_in_user_metadata(monkeypatch):
    """진짜 SupabaseClient 가 /otp 에 data(동의 버전 · 시각)를 함께 보내는지. 네트워크는 가짜."""
    import httpx

    from services import supabase

    sent = {}

    def fake_post(path, headers, body, params=None):
        sent.update(path=path, body=body)
        return httpx.Response(200, json={})

    monkeypatch.setattr(supabase, "_post", fake_post)
    supabase.SupabaseClient().send_login_email("a@b.co", None, V)
    assert sent["path"] == "/auth/v1/otp"
    assert sent["body"]["create_user"] is True
    assert sent["body"]["data"]["privacy_consent"] == V
    assert sent["body"]["data"]["privacy_consented_at"].endswith("+00:00")


def test_privacy_version_matches_web_and_app():
    """처리방침 버전은 서버 · 웹 · 앱 세 곳이 같아야 함(하나만 올리면 로그인이 400 으로 막힘)."""
    import re
    from pathlib import Path

    root = Path(__file__).resolve().parents[2]
    web = (root / "web" / "src" / "lib" / "privacy.ts").read_text(encoding="utf-8")
    app = (root / "app" / "lib" / "privacy.dart").read_text(encoding="utf-8")
    assert re.search(r'PRIVACY_VERSION = "([^"]+)"', web).group(1) == V
    assert re.search(r"privacyVersion = '([^']+)'", app).group(1) == V


# ── 계정 삭제 ──
def test_delete_me_deletes_logged_in_user(fake):
    r = client.delete("/auth/me", headers={"Authorization": "Bearer good-access"})
    assert r.status_code == 204
    assert fake.deleted == ["u1"]


@pytest.mark.parametrize("auth", [None, "good-access", "Bearer wrong"])
def test_delete_me_needs_login(fake, auth):
    headers = {"Authorization": auth} if auth else {}
    r = client.delete("/auth/me", headers=headers)
    assert r.status_code == 401
    assert r.json()["detail"] == "login_required"
    assert not getattr(fake, "deleted", [])


def test_delete_me_supabase_failure_is_502(fake):
    fake.limit = True
    r = client.delete("/auth/me", headers={"Authorization": "Bearer good-access"})
    assert r.status_code == 502
    assert r.json()["detail"] == "chat_failed"


def test_delete_me_not_configured_is_503(fake, monkeypatch):
    monkeypatch.setattr(settings, "supabase_url", "")
    r = client.delete("/auth/me", headers={"Authorization": "Bearer good-access"})
    assert r.status_code == 503


@pytest.mark.parametrize("status,ok", [(200, True), (204, True), (404, True), (401, False), (500, False)])
def test_real_delete_user_uses_admin_api_with_secret_key(monkeypatch, status, ok):
    monkeypatch.setattr(settings, "supabase_url", "https://x.supabase.co")
    monkeypatch.setattr(settings, "supabase_secret_key", "sb_secret_x")
    seen = {}

    def fake_delete(url, headers, timeout):
        seen.update(url=url, headers=headers)
        return httpx.Response(status)

    monkeypatch.setattr(httpx, "delete", fake_delete)
    from services.supabase import SupabaseClient

    if ok:
        SupabaseClient().delete_user("u1")
    else:
        with pytest.raises(SupabaseError):
            SupabaseClient().delete_user("u1")
    assert seen["url"] == "https://x.supabase.co/auth/v1/admin/users/u1"
    assert seen["headers"]["apikey"] == "sb_secret_x"


def test_cors_allows_delete_from_our_web():
    # 화면은 다른 주소(웹)에서 부르므로 브라우저가 먼저 OPTIONS 로 묻습니다. DELETE 가 빠지면 화면에는 "연결 안 됨"으로만 보임.
    r = client.options(
        "/auth/me",
        headers={"Origin": "http://localhost:3000", "Access-Control-Request-Method": "DELETE", "Access-Control-Request-Headers": "authorization"},
    )
    assert r.status_code == 200
    assert "DELETE" in r.headers["access-control-allow-methods"]
