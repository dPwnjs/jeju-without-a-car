"""여행지 번역 저장소(Supabase 표 `place_i18n`, 로컬 · 테스트는 메모리). 파일(data/i18n)보다 새것이라 파일 위에 덮습니다.

place_store 와 같은 규칙: deps.get_i18n_store 가 고르고, 테스트에서는 메모리로 바꿉니다.
"""

import copy
import time
from datetime import datetime, timezone

import httpx

from config import settings
from services.place_store import StoreError

TIMEOUT = 10
CACHE_SECONDS = 30
_cache: dict = {}  # "all" → (시각, {lang: {place_id: data}})


class MemoryI18nStore:
    def __init__(self):
        self._rows: dict[tuple[str, str], dict] = {}

    def table(self, lang: str) -> dict[str, dict]:
        return {pid: copy.deepcopy(d) for (pid, lg), d in self._rows.items() if lg == lang}

    def put_many(self, place_id: str, by_lang: dict[str, dict]) -> None:
        for lang, data in by_lang.items():
            self._rows[(place_id, lang)] = copy.deepcopy(data)


class SupabaseI18nStore:
    def _req(self, method: str, params=None, body=None, prefer: str | None = None) -> httpx.Response:
        headers = {"apikey": settings.supabase_secret_key, "Content-Type": "application/json"}
        if prefer:
            headers["Prefer"] = prefer
        try:
            r = httpx.request(method, f"{settings.supabase_url}/rest/v1/place_i18n", headers=headers, params=params, json=body, timeout=TIMEOUT)
        except httpx.HTTPError:
            raise StoreError() from None
        if r.status_code >= 300:
            raise StoreError()
        return r

    def _all(self) -> dict[str, dict[str, dict]]:
        hit = _cache.get("all")
        if hit and time.monotonic() - hit[0] < CACHE_SECONDS:
            return hit[1]
        out: dict[str, dict[str, dict]] = {}
        # 26곳 × 9언어라 한 번에 받습니다(PostgREST 기본 한도 1000줄 안). 여행지가 100곳을 넘으면 나눠 받도록 고칠 것.
        for r in self._req("GET", {"select": "place_id,lang,data", "limit": "1000"}).json():
            out.setdefault(r["lang"], {})[r["place_id"]] = r["data"]
        _cache["all"] = (time.monotonic(), out)
        return out

    def table(self, lang: str) -> dict[str, dict]:
        return copy.deepcopy(self._all().get(lang, {}))

    def put_many(self, place_id: str, by_lang: dict[str, dict]) -> None:
        now = datetime.now(timezone.utc).isoformat()
        body = [{"place_id": place_id, "lang": lg, "data": d, "updated_at": now} for lg, d in by_lang.items()]
        self._req("POST", {"on_conflict": "place_id,lang"}, body, prefer="resolution=merge-duplicates")
        _cache.pop("all", None)


def overlay_or_empty(store, lang: str) -> dict[str, dict]:
    """일반 화면용. 표가 잠깐 안 되면 파일 번역만으로 보여 줍니다(화면이 죽지 않게)."""
    try:
        return store.table(lang)
    except StoreError:
        return {}
