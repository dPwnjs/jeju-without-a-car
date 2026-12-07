"""관리자 주소(docs/api.md "관리자 주소"). 화면에서 메뉴를 숨기는 것만으로는 막을 수 없어서, 주소마다 서버가 관리자인지 확인합니다.

지우지 않습니다: 여행지는 숨김, 사용자는 이용 정지(되돌릴 수 있고, 가리키는 자료가 깨지지 않음).
"""

from typing import Literal

from fastapi import APIRouter, Depends, Header, HTTPException, Query

from config import settings
from deps import get_drama_store, get_gemini_call, get_i18n_store, get_place_store, get_supabase
from schemas_admin import (
    AdminDrama, AdminDramaPage, AdminMe, AiPlan, AiPlanInput, AdminSpot, AdminSpotPage, AdminUser, AdminUserPage, AiTranslated, DramaInput, SpotInput,
)
from services import admin, admin_ai
from services.chat import ChatError
from services.places import normalize, with_drama_flag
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
               hidden: bool | None = None, area: Literal["jeju", "seogwipo"] | None = None,
               _=Depends(require_admin), store=Depends(get_place_store)):
    after = _cursor(cursor)
    if after is not None and not isinstance(after, str):
        _fail(400, "bad_cursor")
    items, nxt = _store_call(store.page, q, after, limit, {"hidden": hidden, "area": area})
    return {"items": [_spot_out(r) for r in items], "next_cursor": nxt}


def _spot_out(row: dict) -> dict:
    """옛 모양 줄도 dramas 로 바꾸고 drama(true/false)를 채워 돌려줌. 관리자는 숨긴 드라마도 봄."""
    return with_drama_flag(normalize(row))


def _drama_errors(ids, drama_store) -> dict[str, str]:
    code = admin.check_drama_ids(ids, {d["id"] for d in _store_call(drama_store.rows)})
    return {"dramas": code} if code else {}


def _found(store, spot_id: str) -> dict:
    row = _store_call(store.get, spot_id)
    if row is None:
        _fail(404, "not_found")
    return row


@router.post("/spots", response_model=AdminSpot, status_code=201)
def create_spot(body: SpotInput, _=Depends(require_admin), store=Depends(get_place_store), drama_store=Depends(get_drama_store)):
    spot = admin.clean(body.model_dump())
    spot["id"] = spot["id"] or admin.slug(spot["name_en"] or "")
    spot["say"] = spot["say"] or ""
    spot["dramas"] = spot["dramas"] or []
    errors = {**admin.check_spot(spot), **_drama_errors(spot["dramas"], drama_store)}
    if not admin.ID_RE.match(spot["id"]):
        errors["id"] = "invalid"
    if errors:
        _fail(422, {"errors": errors})
    row = {**spot, "stop": admin.stop_for(spot["lat"], spot["lng"]), "hidden": False}
    try:
        return _spot_out(_store_call(store.insert, row))
    except IdTaken:
        _fail(409, "id_taken")


@router.patch("/spots/{spot_id}", response_model=AdminSpot)
def update_spot(spot_id: str, body: SpotInput, _=Depends(require_admin), store=Depends(get_place_store),
                drama_store=Depends(get_drama_store)):
    row = normalize(_found(store, spot_id))
    sent = admin.clean(body.model_dump(exclude_unset=True))
    sent.pop("id", None)  # id 는 바꾸지 않음(찜 · 일정이 id 로 가리킴)
    sent = {k: v for k, v in sent.items() if k in admin.SPOT_FIELDS}
    if "say" in sent and sent["say"] is None:
        sent["say"] = ""
    if "dramas" in sent and sent["dramas"] is None:
        sent["dramas"] = []
    new = {**row, **sent}
    errors = {**admin.check_spot(new), **(_drama_errors(new["dramas"], drama_store) if "dramas" in sent else {})}
    if errors:
        _fail(422, {"errors": errors})
    if new["lat"] != row["lat"] or new["lng"] != row["lng"]:
        new["stop"] = admin.stop_for(new["lat"], new["lng"])
    return _spot_out(_store_call(store.update, new))


def _set_hidden(store, spot_id: str, hidden: bool):
    row = normalize(_found(store, spot_id))
    return _spot_out(_store_call(store.update, {**row, "hidden": hidden}))


@router.post("/spots/{spot_id}/hide", response_model=AdminSpot)
def hide_spot(spot_id: str, _=Depends(require_admin), store=Depends(get_place_store)):
    return _set_hidden(store, spot_id, True)


@router.post("/spots/{spot_id}/show", response_model=AdminSpot)
def show_spot(spot_id: str, _=Depends(require_admin), store=Depends(get_place_store)):
    return _set_hidden(store, spot_id, False)


# ── 드라마 ──
def _drama_out(d: dict, place_rows: list[dict]) -> dict:
    n = sum(1 for p in place_rows if d["id"] in normalize(p)["dramas"])
    return {"id": d["id"], "title_en": d["title_en"], "title_ko": d["title_ko"], "hidden": d["hidden"], "places": n}


@router.get("/dramas", response_model=AdminDramaPage)
def list_dramas(q: str | None = Query(None, max_length=100), cursor: str | None = None, limit: int = LIMIT,
                hidden: bool | None = None,
                _=Depends(require_admin), drama_store=Depends(get_drama_store), store=Depends(get_place_store)):
    after = _cursor(cursor)
    if after is not None and not isinstance(after, str):
        _fail(400, "bad_cursor")
    items, nxt = _store_call(drama_store.page, q, after, limit, {"hidden": hidden})
    place_rows = _store_call(store.rows)
    return {"items": [_drama_out(d, place_rows) for d in items], "next_cursor": nxt}


@router.post("/dramas", response_model=AdminDrama, status_code=201)
def create_drama(body: DramaInput, _=Depends(require_admin), drama_store=Depends(get_drama_store)):
    d = admin.clean(body.model_dump())
    d["id"] = d["id"] or admin.slug(d["title_en"] or "")
    errors = admin.check_drama(d)
    if not admin.ID_RE.match(d["id"]):
        errors["id"] = "invalid"
    if errors:
        _fail(422, {"errors": errors})
    try:
        row = _store_call(drama_store.insert, {**d, "hidden": False})
    except IdTaken:
        _fail(409, "id_taken")
    return _drama_out(row, [])


@router.patch("/dramas/{drama_id}", response_model=AdminDrama)
def update_drama(drama_id: str, body: DramaInput, _=Depends(require_admin), drama_store=Depends(get_drama_store),
                 store=Depends(get_place_store)):
    row = _found(drama_store, drama_id)
    sent = {k: v for k, v in admin.clean(body.model_dump(exclude_unset=True)).items() if k in admin.DRAMA_MAX_LEN}
    new = {**row, **sent}
    errors = admin.check_drama(new)
    if errors:
        _fail(422, {"errors": errors})
    return _drama_out(_store_call(drama_store.update, new), _store_call(store.rows))


def _set_drama_hidden(drama_store, store, drama_id: str, hidden: bool):
    row = _found(drama_store, drama_id)
    return _drama_out(_store_call(drama_store.update, {**row, "hidden": hidden}), _store_call(store.rows))


@router.post("/dramas/{drama_id}/hide", response_model=AdminDrama)
def hide_drama(drama_id: str, _=Depends(require_admin), drama_store=Depends(get_drama_store), store=Depends(get_place_store)):
    return _set_drama_hidden(drama_store, store, drama_id, True)


@router.post("/dramas/{drama_id}/show", response_model=AdminDrama)
def show_drama(drama_id: str, _=Depends(require_admin), drama_store=Depends(get_drama_store), store=Depends(get_place_store)):
    return _set_drama_hidden(drama_store, store, drama_id, False)


# ── AI 에게 시키기: 제안만 만들고 저장하지 않음 ──
@router.post("/ai/plan", response_model=AiPlan)
def ai_plan(body: AiPlanInput, _=Depends(require_admin), store=Depends(get_place_store),
            drama_store=Depends(get_drama_store), call=Depends(get_gemini_call)):
    spots = [normalize(r) for r in _store_call(store.rows)]
    dramas = _store_call(drama_store.rows)
    try:
        return admin_ai.plan(body.message.strip(), body.lang, call, spots, dramas)
    except ChatError as e:
        _fail(e.status, e.code)


@router.post("/ai/translate/{spot_id}", response_model=AiTranslated)
def ai_translate(spot_id: str, _=Depends(require_admin), store=Depends(get_place_store),
                 i18n_store=Depends(get_i18n_store), call=Depends(get_gemini_call)):
    """영어 여행지 하나를 9개 언어로 번역해 저장(다시 눌러도 같은 칸을 덮음). 영어를 고친 뒤 관리자가 눌러 갱신합니다."""
    spot = normalize(_found(store, spot_id))
    try:
        found = admin_ai.translate(spot, call)
    except ChatError as e:
        _fail(e.status, e.code)
    _store_call(i18n_store.put_many, spot_id, found)
    return {"langs": sorted(found)}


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
