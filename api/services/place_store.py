"""여행지 저장소. 한 줄 = Place(영어) + "hidden".

- SupabaseStore: 배포 서버. 관리자가 고친 내용이 남도록 Supabase 표 `places` 에 둡니다(Vercel 은 파일을 못 고침).
- MemoryStore: Supabase 설정이 없는 로컬 · 테스트. places.json 으로 채우고 메모리에서만 고칩니다(서버를 끄면 사라짐).
deps.get_place_store 가 둘 중 하나를 고릅니다. 둘 다 같은 메서드를 가집니다.
"""

import copy
import re
import time
from datetime import datetime, timezone

import httpx

from config import settings
from services import admin

TIMEOUT = 10
CACHE_SECONDS = 30  # 일반 목록은 자주 불려서 잠깐 기억합니다. 관리자가 고치면 이 서버 안에서는 바로 지움.


class StoreError(Exception):
    """저장소가 안 됨(네트워크 · Supabase 오류). 원문은 화면에 보내지 않습니다."""


class IdTaken(Exception):
    pass


def _seed() -> list[dict]:
    from services.places import all_places  # 순환 import 를 피해서 여기서

    return [{**p, "hidden": False} for p in copy.deepcopy(all_places())]


class MemoryStore:
    def __init__(self, rows: list[dict] | None = None):
        self._rows = {r["id"]: r for r in (rows if rows is not None else _seed())}

    def rows(self) -> list[dict]:
        return [copy.deepcopy(r) for r in self._rows.values()]

    def get(self, place_id: str) -> dict | None:
        r = self._rows.get(place_id)
        return copy.deepcopy(r) if r else None

    def page(self, q, after, limit):
        return admin.page_by_id(self.rows(), q, after, limit)

    def insert(self, row: dict) -> dict:
        if row["id"] in self._rows:
            raise IdTaken()
        self._rows[row["id"]] = copy.deepcopy(row)
        return self.get(row["id"])

    def update(self, row: dict) -> dict:
        self._rows[row["id"]] = copy.deepcopy(row)
        return self.get(row["id"])


# 검색어에서 PostgREST 필터 문법에 쓰이는 글자를 뺍니다(검색어로 필터를 바꾸지 못하게).
_UNSAFE = re.compile(r"[,()*:\"\\.%]")

_cache: tuple[float, list[dict]] | None = None


def _to_row(rec: dict) -> dict:
    return {**rec["data"], "id": rec["id"], "hidden": rec["hidden"]}


def _to_rec(row: dict) -> dict:
    data = {k: v for k, v in row.items() if k not in ("id", "hidden")}
    return {"id": row["id"], "data": data, "hidden": row["hidden"]}


class SupabaseStore:
    def _req(self, method: str, params: dict | None = None, body=None, prefer: str | None = None) -> httpx.Response:
        headers = {"apikey": settings.supabase_secret_key, "Content-Type": "application/json"}
        if prefer:
            headers["Prefer"] = prefer
        try:
            r = httpx.request(
                method, f"{settings.supabase_url}/rest/v1/places", headers=headers, params=params, json=body, timeout=TIMEOUT
            )
        except httpx.HTTPError:
            raise StoreError() from None
        if r.status_code == 409:
            raise IdTaken()
        if r.status_code >= 300:
            raise StoreError()
        return r

    def rows(self) -> list[dict]:
        global _cache
        if _cache and time.monotonic() - _cache[0] < CACHE_SECONDS:
            return copy.deepcopy(_cache[1])
        recs = self._req("GET", {"select": "id,data,hidden", "order": "id"}).json()
        rows = [_to_row(r) for r in recs]
        _cache = (time.monotonic(), rows)
        return copy.deepcopy(rows)

    def get(self, place_id: str) -> dict | None:
        recs = self._req("GET", {"select": "id,data,hidden", "id": f"eq.{place_id}"}).json()
        return _to_row(recs[0]) if recs else None

    def page(self, q, after, limit):
        """id 순 커서. limit+1 개를 받아 하나 더 있으면 다음이 있는 것."""
        params = {"select": "id,data,hidden", "order": "id", "limit": str(limit + 1)}
        if after:
            params["id"] = f"gt.{after}"
        q = _UNSAFE.sub("", (q or "").strip())
        if q:
            params["or"] = f"(id.ilike.*{q}*,data->>name_en.ilike.*{q}*,data->>name_ko.ilike.*{q}*)"
        recs = self._req("GET", params).json()
        items = [_to_row(r) for r in recs[:limit]]
        return items, (admin.encode_cursor(items[-1]["id"]) if len(recs) > limit else None)

    def _write(self, method: str, row: dict, params: dict | None = None) -> dict:
        global _cache
        rec = _to_rec(row)
        if method == "PATCH":
            rec = {"data": rec["data"], "hidden": rec["hidden"], "updated_at": datetime.now(timezone.utc).isoformat()}
        recs = self._req(method, params, rec, prefer="return=representation").json()
        _cache = None
        return _to_row(recs[0])

    def insert(self, row: dict) -> dict:
        return self._write("POST", row)

    def update(self, row: dict) -> dict:
        return self._write("PATCH", row, {"id": f"eq.{row['id']}"})

    def seed(self, rows: list[dict]) -> int:
        """처음 채우기. 이미 있는 id 는 건너뜀(관리자가 고친 것을 덮지 않게)."""
        r = self._req("POST", {"on_conflict": "id"}, [_to_rec(x) for x in rows], prefer="resolution=ignore-duplicates,return=representation")
        return len(r.json())



def rows_or_seed(store) -> list[dict]:
    """일반 화면용. Supabase 가 잠깐 안 되면 places.json 으로 대신 보여 줍니다(여행지 화면이 비지 않게).
    그동안은 관리자가 고친 내용 · 숨김이 반영되지 않습니다."""
    try:
        return store.rows()
    except StoreError:
        return _seed()
