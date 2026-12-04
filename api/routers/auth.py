"""로그인 주소. 화면이 Supabase 를 직접 부르지 않게 서버가 대신 부릅니다(docs/api.md "로그인")."""

import re

from fastapi import APIRouter, Depends, HTTPException, Response

from config import settings
from deps import get_supabase
from schemas_chat import LoginEmail, RefreshRequest, Session, VerifyCode
from services.supabase import SupabaseError

router = APIRouter(prefix="/auth", tags=["로그인"])

# main.py 의 CORS 와 같은 규칙: 등록한 웹 주소, 개발 중의 localhost
LOCAL = re.compile(r"^http://(localhost|127\.0\.0\.1)(:\d+)?(/|$)")


def redirect_allowed(url: str) -> bool:
    """로그인 링크가 돌아갈 주소. 우리 웹 주소만(남의 사이트로 토큰이 넘어가지 않게). Supabase 도 다시 확인함."""
    if LOCAL.match(url):
        return True
    return any(url == o or url.startswith(o.rstrip("/") + "/") for o in settings.allowed_origins if o.startswith("https://"))


def _ready():
    if not settings.supabase_ready:
        raise HTTPException(status_code=503, detail="chat_unavailable")


@router.post("/email", status_code=204)
def login_email(req: LoginEmail, sb=Depends(get_supabase)):
    _ready()
    if req.redirect_to is not None and not redirect_allowed(req.redirect_to):
        raise HTTPException(status_code=400, detail="redirect_not_allowed")
    try:
        sb.send_login_email(req.email.strip(), req.redirect_to)
    except SupabaseError as e:
        raise HTTPException(status_code=e.status, detail=e.code) from None
    return Response(status_code=204)


@router.post("/verify", response_model=Session)
def verify(req: VerifyCode, sb=Depends(get_supabase)):
    """앱용: 메일 속 코드로 로그인. 앱은 링크로 돌아올 수 없어서(딥링크 없음) 코드를 씁니다."""
    _ready()
    try:
        return sb.verify_code(req.email.strip(), req.code)
    except SupabaseError as e:
        raise HTTPException(status_code=e.status, detail=e.code) from None


@router.post("/refresh", response_model=Session)
def refresh(req: RefreshRequest, sb=Depends(get_supabase)):
    _ready()
    try:
        return sb.refresh(req.refresh_token)
    except SupabaseError as e:
        raise HTTPException(status_code=e.status, detail=e.code) from None
