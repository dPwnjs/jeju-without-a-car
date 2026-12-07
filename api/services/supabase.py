"""Supabase 를 서버가 대신 부르는 곳: 로그인(이메일 링크 · 연장 · 토큰 확인)과 챗봇 무료 횟수.

- 화면은 외부 API 를 직접 부르지 않는다는 규칙(AGENTS.md) 때문에 로그인도 여기를 거칩니다.
- 무료 횟수 표는 비밀 키(service_role)로만 고칠 수 있습니다(supabase/migrations/…_chat_usage.sql).
- 실패는 SupabaseError(상태 번호, 정해진 코드)로만 바꿔 던집니다. Supabase 의 오류 원문은 화면에 보내지 않습니다.
"""

from datetime import datetime, timezone

import httpx

from config import settings

TIMEOUT = 10


class SupabaseError(Exception):
    def __init__(self, status: int, code: str):
        super().__init__(code)
        self.status = status
        self.code = code


def _public_headers() -> dict:
    return {"apikey": settings.supabase_publishable_key, "Content-Type": "application/json"}


def _secret_headers() -> dict:
    return {"apikey": settings.supabase_secret_key, "Content-Type": "application/json"}


def _post(path: str, headers: dict, body: dict, params: dict | None = None) -> httpx.Response:
    try:
        return httpx.post(f"{settings.supabase_url}{path}", headers=headers, json=body, params=params, timeout=TIMEOUT)
    except httpx.HTTPError:
        raise SupabaseError(502, "chat_failed") from None


class SupabaseClient:
    """deps.get_supabase 로 주입합니다. 테스트에서는 같은 메서드를 가진 가짜로 바꿉니다."""

    # ── 로그인 ──
    def user_id(self, access_token: str) -> str:
        """토큰이 살아 있으면 사용자 id. 아니면 401 login_required."""
        try:
            r = httpx.get(
                f"{settings.supabase_url}/auth/v1/user",
                headers={**_public_headers(), "Authorization": f"Bearer {access_token}"},
                timeout=TIMEOUT,
            )
        except httpx.HTTPError:
            raise SupabaseError(502, "chat_failed") from None
        if r.status_code != 200:
            raise SupabaseError(401, "login_required")
        uid = r.json().get("id")
        if not uid:
            raise SupabaseError(401, "login_required")
        return uid

    def user_info(self, access_token: str) -> dict:
        """{"id", "email"}. 관리자 확인용(이메일이 ADMIN_EMAILS 에 있는지)."""
        try:
            r = httpx.get(
                f"{settings.supabase_url}/auth/v1/user",
                headers={**_public_headers(), "Authorization": f"Bearer {access_token}"},
                timeout=TIMEOUT,
            )
        except httpx.HTTPError:
            raise SupabaseError(502, "admin_failed") from None
        d = r.json() if r.status_code == 200 else {}
        if not d.get("id"):
            raise SupabaseError(401, "login_required")
        return {"id": d["id"], "email": d.get("email") or ""}

    def send_login_email(self, email: str, redirect_to: str | None, consent: str) -> None:
        params = {"redirect_to": redirect_to} if redirect_to else None
        # data 는 Supabase 가 새로 가입할 때 user_metadata 로 저장합니다: 어느 처리방침에 언제 동의했는지 기록.
        data = {"privacy_consent": consent, "privacy_consented_at": datetime.now(timezone.utc).isoformat(timespec="seconds")}
        r = _post("/auth/v1/otp", _public_headers(), {"email": email, "create_user": True, "data": data}, params)
        if r.status_code == 429:
            raise SupabaseError(429, "email_rate_limit")
        if r.status_code >= 500:
            raise SupabaseError(502, "chat_failed")
        if r.status_code != 200:
            raise SupabaseError(400, "email_invalid")

    def verify_code(self, email: str, code: str) -> dict:
        """메일 속 코드 확인. 처음 가입한 사람(확인 메일)과 이미 있는 사람(로그인 메일) 모두 type=email 로 됩니다."""
        r = _post("/auth/v1/verify", _public_headers(), {"type": "email", "email": email, "token": code})
        if r.status_code == 429:
            raise SupabaseError(429, "too_many_tries")
        if r.status_code >= 500:
            raise SupabaseError(502, "chat_failed")
        if r.status_code != 200:
            raise SupabaseError(400, "code_invalid")
        d = r.json()
        return {"access_token": d["access_token"], "refresh_token": d["refresh_token"], "expires_in": d.get("expires_in", 3600)}

    def refresh(self, refresh_token: str) -> dict:
        r = _post("/auth/v1/token", _public_headers(), {"refresh_token": refresh_token}, {"grant_type": "refresh_token"})
        if r.status_code != 200:
            raise SupabaseError(401, "login_required")
        d = r.json()
        return {"access_token": d["access_token"], "refresh_token": d["refresh_token"], "expires_in": d.get("expires_in", 3600)}

    def delete_user(self, user_id: str) -> None:
        """회원 삭제(관리자 API, 비밀 키). chat_usage 는 auth.users 를 참조해 on delete cascade 로 같이 지워집니다."""
        try:
            r = httpx.delete(f"{settings.supabase_url}/auth/v1/admin/users/{user_id}", headers=_secret_headers(), timeout=TIMEOUT)
        except httpx.HTTPError:
            raise SupabaseError(502, "chat_failed") from None
        # 404: 이미 지워짐 — 바라는 결과와 같으니 성공으로 봅니다(두 번 눌러도 오류가 나지 않게).
        if r.status_code not in (200, 204, 404):
            raise SupabaseError(502, "chat_failed")

    # ── 무료 횟수 ──
    def _rpc(self, name: str, body: dict):
        r = _post(f"/rest/v1/rpc/{name}", _secret_headers(), body)
        if r.status_code not in (200, 204):
            raise SupabaseError(502, "chat_failed")
        return r.json() if r.content else None

    def begin_chat(self, user_id: str, own_key: bool) -> dict:
        """{"status": "ok"|"too_fast"|"used_up"|"daily_limit", "free_left": n}. ok 이면 무료 횟수가 이미 하나 올라가 있음."""
        return self._rpc(
            "begin_chat",
            {
                "p_user": user_id,
                "p_own_key": own_key,
                "p_free": settings.chat_free,
                "p_daily": settings.chat_daily_limit,
                "p_gap_seconds": settings.chat_gap_seconds,
            },
        )

    def refund_chat(self, user_id: str) -> None:
        self._rpc("refund_chat", {"p_user": user_id})

    def free_used(self, user_id: str) -> int:
        return int(self._rpc("free_used", {"p_user": user_id}) or 0)

    # ── 관리자: 사용자 ──
    def list_users(self, q: str | None, after: list | None, limit: int) -> tuple[list[dict], list | None]:
        """가입이 최근인 순 커서. after = [created_at, id]. limit+1 개를 받아 다음이 있는지 봅니다."""
        rows = self._admin_rpc(
            "admin_list_users",
            {
                "p_q": (q or "").strip() or None,
                "p_after_created": after[0] if after else None,
                "p_after_id": after[1] if after else None,
                "p_limit": limit + 1,
            },
        )
        now = datetime.now(timezone.utc)
        items = [
            {
                "id": r["id"],
                "email": r["email"] or "",
                "created_at": r["created_at"],
                "last_sign_in_at": r["last_sign_in_at"],
                "suspended": bool(r["banned_until"]) and datetime.fromisoformat(r["banned_until"]) > now,
            }
            for r in rows[:limit]
        ]
        return items, ([items[-1]["created_at"], items[-1]["id"]] if len(rows) > limit else None)

    def set_suspended(self, user_id: str, suspended: bool) -> dict:
        """이용 정지 = Supabase ban(약 100년), 해제 = none. 정지된 계정은 로그인 · 연장이 안 됩니다."""
        try:
            r = httpx.put(
                f"{settings.supabase_url}/auth/v1/admin/users/{user_id}",
                headers=_secret_headers(),
                json={"ban_duration": "876000h" if suspended else "none"},
                timeout=TIMEOUT,
            )
        except httpx.HTTPError:
            raise SupabaseError(502, "admin_failed") from None
        if r.status_code == 404:
            raise SupabaseError(404, "not_found")
        if r.status_code != 200:
            raise SupabaseError(502, "admin_failed")
        d = r.json()
        return {
            "id": d["id"],
            "email": d.get("email") or "",
            "created_at": d["created_at"],
            "last_sign_in_at": d.get("last_sign_in_at"),
            "suspended": suspended,
        }

    def _admin_rpc(self, name: str, body: dict):
        r = _post(f"/rest/v1/rpc/{name}", _secret_headers(), body)
        if r.status_code != 200:
            raise SupabaseError(502, "admin_failed")
        return r.json()
