"""챗봇 주소. 받아서 services 에 넘기고, 실패는 정해진 상태 번호 · detail 로만 돌려줍니다(docs/api.md "챗봇").

순서: 길이 검사(422, FastAPI) → 로그인 확인 → 횟수 · 간격(Supabase, 이때 무료 횟수가 올라감) → Gemini.
Gemini 가 실패한 무료 질문은 횟수를 돌려줍니다.
"""

from fastapi import APIRouter, Depends, Header, HTTPException

from config import settings
from deps import get_drama_store, get_gemini_call, get_key_check, get_place_store, get_supabase
from schemas_chat import ChatRequest, ChatResponse, Quota
from services import chat, dramas
from services.place_store import dramas_or_seed, rows_or_seed
from services.places import visible
from services.supabase import SupabaseError

router = APIRouter(tags=["챗봇"])

# begin_chat 의 status → (상태 번호, detail)
BLOCKED = {
    "too_fast": (429, "too_fast"),
    "used_up": (403, "free_used_up"),
    "daily_limit": (429, "daily_limit"),
}


def _fail(status: int, code: str):
    raise HTTPException(status_code=status, detail=code)


def _user(authorization: str | None, sb) -> str:
    """머리글의 로그인 토큰으로 사용자 id 를 얻습니다. 로그인 설정이 없으면 챗봇을 닫습니다."""
    if not settings.supabase_ready:
        _fail(503, "chat_unavailable")
    if not authorization or not authorization.startswith("Bearer ") or len(authorization) > 4000:
        _fail(401, "login_required")
    try:
        return sb.user_id(authorization.removeprefix("Bearer ").strip())
    except SupabaseError as e:
        _fail(e.status, e.code)


def _places_for_chat(store, drama_store) -> list[dict]:
    """숨긴 여행지 · 드라마는 빼고, 드라마 이름(영어)을 붙여서 "우리들의 블루스 촬영지는?"에 답할 수 있게."""
    drama_rows = dramas_or_seed(drama_store)
    names = {d["id"]: d["title_en"] for d in drama_rows}
    shown = dramas.visible_ids(drama_rows)
    return [{**p, "drama_titles": [names[d] for d in p["dramas"]]} for p in visible(rows_or_seed(store), shown)]


def _own_key(x_gemini_key: str | None) -> str | None:
    key = (x_gemini_key or "").strip()
    if not key:
        return None
    if not chat.looks_like_key(key):
        _fail(400, "own_key_invalid")
    return key


@router.post("/chat", response_model=ChatResponse)
def chat_endpoint(
    req: ChatRequest,
    authorization: str | None = Header(None),
    x_gemini_key: str | None = Header(None),
    call=Depends(get_gemini_call),
    sb=Depends(get_supabase),
    store=Depends(get_place_store),
    drama_store=Depends(get_drama_store),
):
    own = _own_key(x_gemini_key)
    user = _user(authorization, sb)
    if not own and not chat.server_key():
        _fail(503, "chat_unavailable")  # 횟수를 세기 전에 막음

    try:
        began = sb.begin_chat(user, own is not None)
    except SupabaseError as e:
        _fail(e.status, e.code)
    if began["status"] in BLOCKED:
        _fail(*BLOCKED[began["status"]])

    history = [m.model_dump() for m in req.history]
    try:
        text = chat.answer(req.message.strip(), history, req.lang, call, _places_for_chat(store, drama_store), own_key=own)
    except chat.ChatError as e:
        if not own:
            try:
                sb.refund_chat(user)
            except SupabaseError:
                pass  # 돌려주기가 실패해도 사용자에게는 원래 오류를 보여 줌
        _fail(e.status, e.code)
    return {"response": text, "free_left": None if own else began["free_left"]}


@router.get("/chat/quota", response_model=Quota)
def chat_quota(authorization: str | None = Header(None), sb=Depends(get_supabase)):
    user = _user(authorization, sb)
    try:
        used = sb.free_used(user)
    except SupabaseError as e:
        _fail(e.status, e.code)
    return {"free_left": max(settings.chat_free - used, 0), "free_total": settings.chat_free}


@router.post("/chat/key-check")
def chat_key_check(
    authorization: str | None = Header(None),
    x_gemini_key: str | None = Header(None),
    check=Depends(get_key_check),
    sb=Depends(get_supabase),
):
    # 로그인한 사람만: 아무나 남의 키를 시험해 보는 통로가 되지 않게
    own = _own_key(x_gemini_key)
    _user(authorization, sb)
    if not own:
        _fail(400, "own_key_invalid")
    try:
        check(own)
    except chat.ChatError as e:
        _fail(e.status, e.code)
    return {"ok": True}
