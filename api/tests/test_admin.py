"""관리자 주소(docs/api.md "관리자 주소"). Supabase 대신 가짜 사용자 목록 · 메모리 여행지 저장소로 확인합니다."""

import pytest

import main
from config import settings
from deps import get_supabase
from services import admin
from services.supabase import SupabaseError

ADMIN = {"Authorization": "Bearer admin-token"}
USER = {"Authorization": "Bearer user-token"}


class FakeAdminSupabase:
    def __init__(self):
        # 가입이 최근인 순(created_at 내림차순)으로 25명
        self.users = [
            {"id": f"u{i:02d}", "email": f"user{i:02d}@b.co", "created_at": f"2026-12-{(i % 28) + 1:02d}T00:00:00+00:00",
             "last_sign_in_at": None, "suspended": False}
            for i in range(25)
        ]
        self.users.sort(key=lambda u: (u["created_at"], u["id"]), reverse=True)

    def user_info(self, token):
        if token == "admin-token":
            return {"id": "admin-id", "email": "Boss@B.co"}
        if token == "user-token":
            return {"id": "u01", "email": "user01@b.co"}
        raise SupabaseError(401, "login_required")

    def list_users(self, q, after, limit):
        found = [u for u in self.users if admin.matches(q, u["email"])]
        if after:
            found = [u for u in found if (u["created_at"], u["id"]) < tuple(after)]
        items = found[:limit]
        return items, ([items[-1]["created_at"], items[-1]["id"]] if len(found) > limit else None)

    def set_suspended(self, user_id, suspended):
        u = next((u for u in self.users if u["id"] == user_id), None)
        if u is None:
            raise SupabaseError(404, "not_found")
        u["suspended"] = suspended
        return dict(u)


@pytest.fixture
def sb(monkeypatch):
    monkeypatch.setattr(settings, "supabase_url", "https://x.supabase.co")
    monkeypatch.setattr(settings, "supabase_publishable_key", "sb_publishable_x")
    monkeypatch.setattr(settings, "supabase_secret_key", "sb_secret_x")
    monkeypatch.setattr(settings, "admin_emails", {"boss@b.co"})
    f = FakeAdminSupabase()
    main.app.dependency_overrides[get_supabase] = lambda: f
    yield f
    main.app.dependency_overrides.pop(get_supabase, None)


NEW = {"name_en": "Test Beach", "name_ko": "시험 해변", "area": "jeju", "district": "Jeju City",
       "lat": 33.5, "lng": 126.5, "story": "A quiet beach."}


# ── 막기 ──
@pytest.mark.parametrize("method,path", [
    ("get", "/admin/me"), ("get", "/admin/spots"), ("get", "/admin/users"),
    ("post", "/admin/spots"), ("patch", "/admin/spots/jeongbang-falls"),
    ("post", "/admin/spots/jeongbang-falls/hide"), ("post", "/admin/users/u02/suspend"),
])
def test_non_admin_gets_403_and_no_login_gets_401(client, sb, method, path):
    body = {"json": NEW} if method in ("post", "patch") else {}
    assert getattr(client, method)(path, headers=USER, **body).status_code == 403
    r = getattr(client, method)(path, **body)
    assert r.status_code == 401 and r.json()["detail"] == "login_required"


def test_admin_email_matches_ignoring_case(client, sb):
    assert client.get("/admin/me", headers=ADMIN).json() == {"email": "Boss@B.co"}


def test_closed_without_supabase(client, monkeypatch):
    monkeypatch.setattr(settings, "supabase_url", "")  # 로컬 .env 에 설정이 있어도 없는 것처럼
    assert client.get("/admin/me", headers=ADMIN).json()["detail"] == "admin_unavailable"


# ── 여행지: 목록 · 커서 · 검색 ──
def test_spots_cursor_pages_have_no_overlap_and_end(client, sb):
    seen, cursor = [], None
    while True:
        r = client.get("/admin/spots", headers=ADMIN, params={"limit": 10, **({"cursor": cursor} if cursor else {})}).json()
        seen += [s["id"] for s in r["items"]]
        cursor = r["next_cursor"]
        if not cursor:
            break
    assert len(seen) == 36 and len(set(seen)) == 36 and seen == sorted(seen)


def test_cursor_does_not_skip_when_a_spot_is_added_meanwhile(client, sb):
    first = client.get("/admin/spots", headers=ADMIN, params={"limit": 5}).json()
    # 보는 사이에 앞쪽(id 순)에 하나가 더해져도 다음 쪽은 "마지막 것 다음부터"라 겹치지 않음
    client.post("/admin/spots", headers=ADMIN, json={**NEW, "id": "aa-first"})
    second = client.get("/admin/spots", headers=ADMIN, params={"limit": 5, "cursor": first["next_cursor"]}).json()
    assert not {s["id"] for s in first["items"]} & {s["id"] for s in second["items"]}
    assert second["items"][0]["id"] > first["items"][-1]["id"]


def test_spots_search(client, sb):
    items = client.get("/admin/spots", headers=ADMIN, params={"q": "정방"}).json()["items"]
    assert [s["id"] for s in items] == ["jeongbang-falls"]
    assert client.get("/admin/spots", headers=ADMIN, params={"q": "zzz"}).json() == {"items": [], "next_cursor": None}


def _all_pages(client, path, limit, **params):
    """next_cursor 를 따라 끝까지 받아 쪽마다의 id 목록을 돌려줍니다(검색어 · 거르기는 쪽마다 같이 보냄)."""
    pages, cursor = [], None
    while True:
        r = client.get(path, headers=ADMIN, params={"limit": limit, **params, **({"cursor": cursor} if cursor else {})}).json()
        pages.append([x["id"] for x in r["items"]])
        cursor = r["next_cursor"]
        if not cursor:
            return pages


def test_search_with_cursor_pages_through_only_matches(client, sb):
    # 검색 결과(beach 6개)를 2개씩: 다음 쪽도 검색어 안에서만 이어지고, 겹치거나 빠지지 않음
    whole = [s["id"] for s in client.get("/admin/spots", headers=ADMIN, params={"q": "beach", "limit": 50}).json()["items"]]
    pages = _all_pages(client, "/admin/spots", 2, q="beach")
    assert len(whole) == 6 and [len(p) for p in pages] == [2, 2, 2]
    assert sum(pages, []) == whole


def test_filter_with_cursor_pages_through_only_matches(client, sb):
    whole = [s["id"] for s in client.get("/admin/spots", headers=ADMIN, params={"area": "seogwipo", "limit": 50}).json()["items"]]
    assert sum(_all_pages(client, "/admin/spots", 4, area="seogwipo"), []) == whole and len(whole) == 17


def test_dramas_cursor_pages(client, sb, drama_store):
    pages = _all_pages(client, "/admin/dramas", 1)
    assert [len(p) for p in pages] == [1, 1, 1] and sum(pages, []) == sorted(r["id"] for r in drama_store.rows())


def test_limit_is_bounded(client, sb):
    for path in ("/admin/spots", "/admin/dramas", "/admin/users"):
        assert client.get(path, headers=ADMIN, params={"limit": 0}).status_code == 422
        assert client.get(path, headers=ADMIN, params={"limit": 51}).status_code == 422


def test_supabase_page_sends_cursor_and_search_together(monkeypatch):
    """배포 저장소: 다음 쪽 = id 가 커서보다 큰 것(검색 조건과 함께), limit+1 개를 받아 다음이 있는지 봄."""
    from services.place_store import SupabaseStore

    sent = {}
    rows = [{"id": f"p{i}", "data": {"name_en": "x"}, "hidden": False} for i in range(3)]

    class R:
        def json(self):
            return rows

    def fake_req(self, method, params=None, body=None, prefer=None):
        sent.update(params)
        return R()

    monkeypatch.setattr(SupabaseStore, "_req", fake_req)
    items, nxt = SupabaseStore().page("beach", "b-last", 2)
    assert sent["id"] == "gt.b-last" and sent["order"] == "id" and sent["limit"] == "3"
    assert sent["or"].startswith("(id.ilike.*beach*,")
    assert [r["id"] for r in items] == ["p0", "p1"] and admin.decode_cursor(nxt) == "p1"
    rows.pop()  # 딱 limit 개만 오면 마지막 쪽
    assert SupabaseStore().page("beach", "b-last", 2)[1] is None


def test_spots_filters(client, sb):
    def ids(**params):
        return {s["id"] for s in client.get("/admin/spots", headers=ADMIN, params={"limit": 50, **params}).json()["items"]}

    everything = ids()
    client.post("/admin/spots/jeongbang-falls/hide", headers=ADMIN)
    assert ids(hidden="true") == {"jeongbang-falls"}
    assert ids(hidden="false") == everything - {"jeongbang-falls"}
    jeju, seogwipo = ids(area="jeju"), ids(area="seogwipo")
    assert jeju and seogwipo and jeju | seogwipo == everything and not jeju & seogwipo
    assert ids(area="seogwipo", hidden="true") == {"jeongbang-falls"}  # 검색어 · 거르기는 함께
    assert ids(area="seogwipo", hidden="true", q="zzz") == set()
    assert client.get("/admin/spots", headers=ADMIN, params={"area": "seoul"}).status_code == 422


def test_dramas_hidden_filter(client, sb, drama_store):
    first = drama_store.rows()[0]["id"]
    client.post(f"/admin/dramas/{first}/hide", headers=ADMIN)
    got = client.get("/admin/dramas", headers=ADMIN, params={"hidden": "true"}).json()["items"]
    assert [d["id"] for d in got] == [first]
    assert first not in {d["id"] for d in client.get("/admin/dramas", headers=ADMIN, params={"hidden": "false"}).json()["items"]}


def test_supabase_page_sends_filters(monkeypatch):
    """배포 저장소가 거르기를 PostgREST 조건으로 보내는지(정해진 지역 값만)."""
    from services.place_store import SupabaseStore

    sent = {}

    class R:
        def json(self):
            return []

    def fake_req(self, method, params=None, body=None, prefer=None):
        sent.update(params)
        return R()

    monkeypatch.setattr(SupabaseStore, "_req", fake_req)
    SupabaseStore().page(None, None, 20, {"hidden": True, "area": "jeju"})
    assert sent["hidden"] == "eq.true" and sent["data->>area"] == "eq.jeju"
    sent.clear()
    SupabaseStore().page(None, None, 20, {"hidden": None, "area": "x),or(id.eq.a"})
    assert "hidden" not in sent and "data->>area" not in sent


def test_bad_cursor_is_400(client, sb):
    assert client.get("/admin/spots", headers=ADMIN, params={"cursor": "!!!"}).json()["detail"] == "bad_cursor"
    assert client.get("/admin/users", headers=ADMIN, params={"cursor": admin.encode_cursor("x")}).json()["detail"] == "bad_cursor"


# ── 여행지: 숨김 ──
def test_hidden_spot_leaves_public_lists_but_stays_in_admin(client, sb):
    r = client.post("/admin/spots/jeongbang-falls/hide", headers=ADMIN)
    assert r.status_code == 200 and r.json()["hidden"] is True
    assert "jeongbang-falls" not in [p["id"] for p in client.get("/places").json()["items"]]
    assert client.get("/places/jeongbang-falls").status_code == 404
    assert client.get("/status").json()["places"] == 35
    admin_items = client.get("/admin/spots", headers=ADMIN, params={"q": "jeongbang"}).json()["items"]
    assert admin_items[0]["hidden"] is True

    assert client.post("/admin/spots/jeongbang-falls/show", headers=ADMIN).json()["hidden"] is False
    assert client.get("/places/jeongbang-falls").status_code == 200


def test_hide_unknown_spot_is_404(client, sb):
    assert client.post("/admin/spots/nowhere/hide", headers=ADMIN).json()["detail"] == "not_found"


# ── 여행지: 추가 ──
def test_create_spot_fills_id_and_stop(client, sb):
    r = client.post("/admin/spots", headers=ADMIN, json={**NEW, "name_en": "  Test Beach!  "})
    assert r.status_code == 201
    s = r.json()
    assert s["id"] == "test-beach" and s["name_en"] == "Test Beach!" and s["hidden"] is False
    assert s["drama"] is False and s["dramas"] == []
    assert s["stop"]["ids"] and s["stop"]["walk_m"] is not None
    assert client.get("/places/test-beach").status_code == 200
    assert client.post("/admin/spots", headers=ADMIN, json=NEW).json()["detail"] == "id_taken"


def test_create_rejects_empty_title_and_outside_jeju(client, sb):
    r = client.post("/admin/spots", headers=ADMIN, json={**NEW, "name_en": "  ", "lat": 37.5, "lng": 127.0})
    assert r.status_code == 422
    errors = r.json()["detail"]["errors"]
    assert errors["name_en"] == "required"
    assert errors["lat"] == "outside_jeju" and errors["lng"] == "outside_jeju"


def test_create_reports_every_missing_field(client, sb):
    errors = client.post("/admin/spots", headers=ADMIN, json={}).json()["detail"]["errors"]
    assert set(errors) >= {"name_en", "name_ko", "area", "district", "lat", "lng", "story", "id"}


# ── 여행지: 수정 ──
def test_patch_changes_only_sent_fields(client, sb):
    before = client.get("/places/jeongbang-falls").json()
    r = client.patch("/admin/spots/jeongbang-falls", headers=ADMIN, json={"story": "New story."})
    assert r.status_code == 200
    after = client.get("/places/jeongbang-falls").json()
    assert after["story"] == "New story."
    assert {k: v for k, v in after.items() if k != "story"} == {k: v for k, v in before.items() if k != "story"}


def test_patch_moves_stop_only_when_coordinates_change(client, sb):
    stop = client.get("/places/jeongbang-falls").json()["stop"]
    client.patch("/admin/spots/jeongbang-falls", headers=ADMIN, json={"story": "Still here."})
    assert client.get("/places/jeongbang-falls").json()["stop"] == stop
    moved = client.patch("/admin/spots/jeongbang-falls", headers=ADMIN, json={"lat": 33.5115, "lng": 126.5262}).json()
    assert moved["stop"]["ids"] != stop["ids"]


def test_patch_rejects_bad_values_and_keeps_old(client, sb):
    r = client.patch("/admin/spots/jeongbang-falls", headers=ADMIN, json={"name_en": "", "lng": 130.0})
    assert r.status_code == 422 and r.json()["detail"]["errors"] == {"name_en": "required", "lng": "outside_jeju"}
    assert client.get("/places/jeongbang-falls").json()["name_en"] == "Jeongbang Falls"
    assert client.patch("/admin/spots/nowhere", headers=ADMIN, json={"story": "x"}).status_code == 404


def test_patch_cannot_change_id(client, sb):
    client.patch("/admin/spots/jeongbang-falls", headers=ADMIN, json={"id": "other"})
    assert client.get("/places/jeongbang-falls").status_code == 200


# ── 사용자 ──
def test_users_cursor_and_search(client, sb):
    first = client.get("/admin/users", headers=ADMIN, params={"limit": 20}).json()
    assert len(first["items"]) == 20 and first["next_cursor"]
    rest = client.get("/admin/users", headers=ADMIN, params={"limit": 20, "cursor": first["next_cursor"]}).json()
    assert len(rest["items"]) == 5 and rest["next_cursor"] is None
    assert not {u["id"] for u in first["items"]} & {u["id"] for u in rest["items"]}
    found = client.get("/admin/users", headers=ADMIN, params={"q": "USER07"}).json()["items"]
    assert [u["email"] for u in found] == ["user07@b.co"]


def test_suspend_and_unsuspend(client, sb):
    assert client.post("/admin/users/u02/suspend", headers=ADMIN).json()["suspended"] is True
    assert client.post("/admin/users/u02/unsuspend", headers=ADMIN).json()["suspended"] is False
    assert client.post("/admin/users/nobody/suspend", headers=ADMIN).json()["detail"] == "not_found"


def test_admin_cannot_suspend_self(client, sb):
    r = client.post("/admin/users/admin-id/suspend", headers=ADMIN)
    assert r.status_code == 400 and r.json()["detail"] == "cannot_suspend_self"


# ── 순수 함수 ──
def test_slug_and_cursor_round_trip():
    assert admin.slug("Jeongbang Falls!") == "jeongbang-falls"
    assert admin.slug("시험") == ""
    assert admin.decode_cursor(admin.encode_cursor(["2026-12-01", "u1"])) == ["2026-12-01", "u1"]


# ── 드라마 ──
TANGERINES = "when-life-gives-you-tangerines"
FAKE = {"title_en": "Test Drama", "title_ko": "시험 드라마"}  # 실제로 없는 드라마(추가 · 태그 확인용)


def test_non_admin_cannot_touch_dramas(client, sb):
    assert client.get("/admin/dramas", headers=USER).status_code == 403
    assert client.post("/admin/dramas", headers=USER, json=FAKE).status_code == 403
    assert client.post(f"/admin/dramas/{TANGERINES}/hide").status_code == 401


def test_add_drama_and_tag_places_with_several_dramas(client, sb):
    r = client.post("/admin/dramas", headers=ADMIN, json=FAKE)
    assert r.status_code == 201 and r.json() == {"id": "test-drama", **FAKE, "hidden": False, "places": 0}
    # 이미 폭싹 속았수다 촬영지인 곳에 시험 드라마를 더함(여러 개)
    tangerine_spot = next(p for p in client.get("/places").json()["items"] if p["dramas"])
    sp = client.patch(f"/admin/spots/{tangerine_spot['id']}", headers=ADMIN, json={"dramas": [TANGERINES, "test-drama"]})
    assert sp.json()["dramas"] == [TANGERINES, "test-drama"] and sp.json()["drama"] is True
    # 새 드라마는 촬영지가 생겨야 공개 목록에 나옴
    listed = {d["id"]: d for d in client.get("/dramas", params={"lang": "ko"}).json()["items"]}
    assert listed["test-drama"] == {"id": "test-drama", "title": "시험 드라마", "title_ko": "시험 드라마", "places": 1}
    only = client.get("/places", params={"drama_id": "test-drama"}).json()["items"]
    assert [p["id"] for p in only] == [tangerine_spot["id"]]
    assert client.get("/admin/dramas", headers=ADMIN, params={"q": "시험"}).json()["items"][0]["places"] == 1


def test_drama_without_places_is_not_public(client, sb):
    client.post("/admin/dramas", headers=ADMIN, json=FAKE)
    assert "test-drama" not in [d["id"] for d in client.get("/dramas").json()["items"]]


def test_unknown_drama_id_on_place_is_rejected(client, sb):
    r = client.patch("/admin/spots/jeongbang-falls", headers=ADMIN, json={"dramas": ["nope"]})
    assert r.status_code == 422 and r.json()["detail"]["errors"] == {"dramas": "invalid"}
    r = client.post("/admin/spots", headers=ADMIN, json={**NEW, "dramas": ["nope"]})
    assert r.json()["detail"]["errors"] == {"dramas": "invalid"}


def test_hidden_drama_disappears_from_public_but_links_stay(client, sb):
    assert client.post(f"/admin/dramas/{TANGERINES}/hide", headers=ADMIN).json()["hidden"] is True
    assert [d["id"] for d in client.get("/dramas").json()["items"]] == ["our-blues", "the-remarried-empress"]  # 여행지 많은 순
    assert all(TANGERINES not in p["dramas"] for p in client.get("/places").json()["items"])
    # 숨긴 드라마만 걸린 여행지는 drama=true 에서 빠지고, 다른 드라마(재혼황후 · 우리들의 블루스)가 걸린 곳만 남음
    left = client.get("/places", params={"drama": "true"}).json()["items"]
    assert left and all(p["dramas"] and TANGERINES not in p["dramas"] for p in left)
    client.post(f"/admin/dramas/{TANGERINES}/show", headers=ADMIN)
    assert len(client.get("/places", params={"drama_id": TANGERINES}).json()["items"]) == 8


def test_drama_form_errors_and_patch(client, sb):
    r = client.post("/admin/dramas", headers=ADMIN, json={"title_en": " ", "title_ko": "가" * 41})
    assert r.status_code == 422 and r.json()["detail"]["errors"] == {"title_en": "required", "title_ko": "too_long", "id": "invalid"}
    assert client.post("/admin/dramas", headers=ADMIN, json={**FAKE, "id": TANGERINES}).json()["detail"] == "id_taken"
    r = client.patch(f"/admin/dramas/{TANGERINES}", headers=ADMIN, json={"title_en": "Tangerines"})
    assert r.json()["title_en"] == "Tangerines" and r.json()["title_ko"] == "폭싹 속았수다" and r.json()["places"] == 8
    assert client.patch("/admin/dramas/nope", headers=ADMIN, json={"title_en": "x"}).status_code == 404


def test_legacy_rows_with_drama_flag_still_work(client, sb, place_store):
    """Supabase 에 이미 저장된 옛 줄("drama": true)도 폭싹 속았수다 촬영지로 읽힘."""
    row = place_store.get("jeongbang-falls")
    old = {k: v for k, v in row.items() if k != "dramas"}
    place_store.update({**old, "drama": True})
    assert client.get("/places/jeongbang-falls").json()["dramas"] == [TANGERINES]
    assert client.get("/admin/spots", headers=ADMIN, params={"q": "jeongbang"}).json()["items"][0]["drama"] is True


# ── 여행지: 사진(주소만) ──
PHOTO = {"url": "https://example.org/a.jpg", "credit": "Jeju Tourism Organization", "license": "KOGL Type 1"}


def test_places_have_no_photo_by_default(client):
    assert client.get("/places/jeongbang-falls").json()["photo"] is None


def test_create_and_patch_photo(client, sb):
    r = client.post("/admin/spots", headers=ADMIN, json={**NEW, "photo": {**PHOTO, "credit": "  Me  ", "extra": "x"}})
    assert r.status_code == 201
    assert r.json()["photo"] == {**PHOTO, "credit": "Me"}  # 공백 지움 · 모르는 칸 버림
    # 사진을 안 보내면 그대로, 번역 화면에서도 그대로
    client.patch("/admin/spots/test-beach", headers=ADMIN, json={"story": "New."})
    assert client.get("/places/test-beach?lang=ja").json()["photo"]["url"] == PHOTO["url"]
    # null 은 사진 빼기
    r = client.patch("/admin/spots/test-beach", headers=ADMIN, json={"photo": None})
    assert r.status_code == 200 and r.json()["photo"] is None
    assert client.get("/places/test-beach").json()["photo"] is None


def test_photo_on_translated_existing_place(client, sb):
    client.patch("/admin/spots/jeongbang-falls", headers=ADMIN, json={"photo": PHOTO})
    assert client.get("/places/jeongbang-falls?lang=ko").json()["photo"] == PHOTO


@pytest.mark.parametrize("photo,errors", [
    ({"url": "", "credit": "", "license": ""}, {"photo.url": "required", "photo.credit": "required", "photo.license": "required"}),
    ({**PHOTO, "url": "http://example.org/a.jpg"}, {"photo.url": "invalid"}),
    ({**PHOTO, "url": "https://"}, {"photo.url": "invalid"}),
    ({**PHOTO, "url": "https://" + "a" * 500}, {"photo.url": "too_long"}),
    ({**PHOTO, "credit": "c" * 121, "license": "l" * 61}, {"photo.credit": "too_long", "photo.license": "too_long"}),
    ("https://example.org/a.jpg", {"photo": "invalid"}),
])
def test_photo_is_checked(client, sb, photo, errors):
    r = client.patch("/admin/spots/jeongbang-falls", headers=ADMIN, json={"photo": photo})
    assert r.status_code == 422 and r.json()["detail"]["errors"] == errors
