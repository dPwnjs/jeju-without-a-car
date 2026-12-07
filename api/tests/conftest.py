import sys
from pathlib import Path

import pytest
from fastapi.testclient import TestClient

# api 폴더를 import 경로에 넣어 `import main` 이 되게 합니다.
sys.path.insert(0, str(Path(__file__).parent.parent))

import main  # noqa: E402
from deps import get_drama_store, get_i18n_store, get_place_store, get_station_fetcher  # noqa: E402
from services.place_i18n import MemoryI18nStore  # noqa: E402
from services.place_store import DRAMA_SEARCH, MemoryStore, seed_dramas  # noqa: E402


def fake_bis(rows_by_station: dict):
    """정류장 번호별로 정해 둔 행을 돌려주는 가짜 버스정보 서버. 실제 응답처럼 한 겹 감쌉니다."""

    def fetch(station_id: str) -> dict:
        return {"resultCode": "0000", "resultList": rows_by_station.get(station_id, [])}

    return fetch


@pytest.fixture
def client():
    yield TestClient(main.app)
    main.app.dependency_overrides.clear()


@pytest.fixture
def use_bis():
    """use_bis({...}) 처럼 부르면 그 가짜 응답을 쓰는 서버가 됩니다."""

    def _use(rows_by_station: dict | None = None, fetch=None):
        main.app.dependency_overrides[get_station_fetcher] = lambda: fetch or fake_bis(rows_by_station or {})

    return _use


@pytest.fixture(autouse=True)
def place_store():
    """테스트마다 places.json 으로 새로 채운 메모리 저장소(Supabase 를 부르지 않고, 앞 테스트의 수정이 남지 않게)."""
    store = MemoryStore()
    main.app.dependency_overrides[get_place_store] = lambda: store
    yield store
    main.app.dependency_overrides.pop(get_place_store, None)


@pytest.fixture(autouse=True)
def drama_store():
    """테스트마다 dramas.json 으로 새로 채운 메모리 드라마 저장소."""
    store = MemoryStore(seed_dramas(), DRAMA_SEARCH)
    main.app.dependency_overrides[get_drama_store] = lambda: store
    yield store
    main.app.dependency_overrides.pop(get_drama_store, None)


@pytest.fixture(autouse=True)
def i18n_store():
    """테스트마다 빈 메모리 번역 저장소."""
    store = MemoryI18nStore()
    main.app.dependency_overrides[get_i18n_store] = lambda: store
    yield store
    main.app.dependency_overrides.pop(get_i18n_store, None)
