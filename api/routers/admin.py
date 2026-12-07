"""관리자 주소(docs/api.md "관리자 주소"). 화면에서 메뉴를 숨기는 것만으로는 막을 수 없어서, 주소마다 서버가 관리자인지 확인합니다.

지우지 않습니다: 여행지는 숨김, 사용자는 이용 정지(되돌릴 수 있고, 가리키는 자료가 깨지지 않음).
"""

from fastapi import APIRouter, Depends, Header, HTTPException, Query

from config import settings
from deps import get_place_store, get_supabase
from schemas_admin import AdminMe, AdminSpot, AdminSpotPage, AdminUser, AdminUserPage, SpotInput
from services import admin
from services.place_store import IdTaken, StoreError
from services.supabase import SupabaseError

router = APIRouter(prefix="/admin", tags=["관리자"])

LIMIT = Query(20, ge=1, le=50)


def _fail(status: int, code):
    raise HTTPException(status_code=status, detail=code)


def require_admin(authorization: str | None = Header(None), sb=Depends(get_supabase)) -> dict:
    """로그인한 사람의 이메일이 ADMIN_EMAILS 에 있으면 {"id", "email"}. 아니면 401 · 403."""
    if not settings.supabase_ready:
        _fail(503, "admin_unavailable")
    if not authorization or not authorization.startswith("Bearer ") or len(authorization) > 4000:
        _fail(401, "login_required")
    try:
        me = sb.user_info(authorization.removeprefix("Bearer ").strip())
    except SupabaseError as e:
        _fail(e.status, e.code)
    if me["email"].lower() not in settings.admin_emails:
        _fail(403, "admin_only")
    return me


def _cursor(cursor: str | None):
    try:
        return admin.decode_cursor(cursor)
    except admin.BadCursor:
        _fail(400, "bad_cursor")


def _store_call(fn, *args):
    try:
        return fn(*args)
    except StoreError:
        _fail(502, "admin_failed")


@router.get("/me", response_model=AdminMe)
def me(who=Depends(require_admin)):
    return {"email": who["email"]}


# ── 여행지 ──
@router.get("/spots", response_model=AdminSpotPage)
def list_spots(q: str | None = Query(None, max_length=100), cursor: str | None = None, limit: int = LIMIT,
               _=Depends(require_admin), store=Depends(get_place_store)):
    after = _cursor(cursor)
    if after is not None and not isinstance(after, str):
        _fail(400, "bad_cursor")
    items, nxt = _store_call(store.page, q, after, limit)
    return {"items": items, "next_cursor": nxt}


def _found(store, spot_id: str) -> dict:
    row = _store_call(store.get, spot_id)
    if row is None:
        _fail(404, "not_found")
    return row


def _checked(spot: dict):
    errors = admin.check_spot(spot)
    if errors:
        _fail(422, {"errors": errors})


@router.post("/spots", response_model=AdminSpot, status_code=201)
def create_spot(body: SpotInput, _=Depends(require_admin), store=Depends(get_place_store)):
    spot = admin.clean(body.model_dump())
    spot["id"] = spot["id"] or admin.slug(spot["name_en"] or "")
    spot["say"] = spot["say"] or ""
    spot["drama"] = bool(spot["drama"])
    errors = admin.check_spot(spot)
    if not admin.ID_RE.match(spot["id"]):
        errors["id"] = "invalid"
    if errors:
        _fail(422, {"errors": errors})
    row = {**spot, "stop": admin.stop_for(spot["lat"], spot["lng"]), "hidden": False}
    try:
        return _store_call(store.insert, row)
    except IdTaken:
        _fail(409, "id_taken")


@router.patch("/spots/{spot_id}", response_model=AdminSpot)
def update_spot(spot_id: str, body: SpotInput, _=Depends(require_admin), store=Depends(get_place_store)):
    row = _found(store, spot_id)
    sent = admin.clean(body.model_dump(exclude_unset=True))
    sent.pop("id", None)  # id 는 바꾸지 않음(찜 · 일정이 id 로 가리킴)
    sent = {k: v for k, v in sent.items() if k in admin.FIELDS}
    if "say" in sent and sent["say"] is None:
        sent["say"] = ""
    if "drama" in sent and sent["drama"] is None:
        sent["drama"] = False
    new = {**row, **sent}
    _checked(new)
    if new["lat"] != row["lat"] or new["lng"] != row["lng"]:
        new["stop"] = admin.stop_for(new["lat"], new["lng"])
    return _store_call(store.update, new)


def _set_hidden(store, spot_id: str, hidden: bool):
    row = _found(store, spot_id)
    return _store_call(store.update, {**row, "hidden": hidden})


@router.post("/spots/{spot_id}/hide", response_model=AdminSpot)
def hide_spot(spot_id: str, _=Depends(require_admin), store=Depends(get_place_store)):
    return _set_hidden(store, spot_id, True)


@router.post("/spots/{spot_id}/show", response_model=AdminSpot)
def show_spot(spot_id: str, _=Depends(require_admin), store=Depends(get_place_store)):
    return _set_hidden(store, spot_id, False)


# ── 사용자 ──
@router.get("/users", response_model=AdminUserPage)
def list_users(q: str | None = Query(None, max_length=100), cursor: str | None = None, limit: int = LIMIT,
               _=Depends(require_admin), sb=Depends(get_supabase)):
    after = _cursor(cursor)
    if after is not None and not (isinstance(after, list) and len(after) == 2 and all(isinstance(x, str) for x in after)):
        _fail(400, "bad_cursor")
    try:
        items, nxt = sb.list_users(q, after, limit)
    except SupabaseError as e:
        _fail(e.status, e.code)
    return {"items": items, "next_cursor": admin.encode_cursor(nxt) if nxt else None}


def _suspend(sb, user_id: str, suspended: bool):
    try:
        return sb.set_suspended(user_id, suspended)
    except SupabaseError as e:
        _fail(e.status, e.code)


@router.post("/users/{user_id}/suspend", response_model=AdminUser)
def suspend_user(user_id: str, who=Depends(require_admin), sb=Depends(get_supabase)):
    if user_id == who["id"]:
        _fail(400, "cannot_suspend_self")  # 관리자가 스스로 잠겨 아무도 관리할 수 없게 되는 것을 막음
    return _suspend(sb, user_id, True)


@router.post("/users/{user_id}/unsuspend", response_model=AdminUser)
def unsuspend_user(user_id: str, who=Depends(require_admin), sb=Depends(get_supabase)):
    return _suspend(sb, user_id, False)
