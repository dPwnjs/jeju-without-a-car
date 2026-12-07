"""주소(라우터)들이 함께 쓰는 "주입할 것". 테스트에서는 가짜로 바꿔 끼웁니다.

  실시간 버스 → get_station_fetcher
  챗봇(Gemini) → get_gemini_call, get_key_check
  로그인 · 무료 횟수(Supabase) → get_supabase
  여행지 · 드라마 저장소(Supabase 표 또는 메모리) → get_place_store, get_drama_store
  여행지 번역 저장소 → get_i18n_store
"""

from services import arrivals, chat
from config import settings
from services.place_i18n import MemoryI18nStore, SupabaseI18nStore
from services.place_store import DRAMA_SEARCH, MemoryStore, SupabaseStore, seed_dramas
from services.supabase import SupabaseClient


def get_station_fetcher():
    """정류장 한 곳의 원본 도착 정보를 가져오는 함수. (테스트에서는 가짜 응답으로 바꿉니다)"""
    return arrivals.fetch_station


def get_gemini_call():
    """Gemini 를 부르는 함수. (테스트에서는 가짜 응답으로 바꿉니다)"""
    return chat.call_gemini


def get_key_check():
    """본인 Gemini 키가 되는지 확인하는 함수. (테스트에서는 가짜로)"""
    return chat.check_key


def get_supabase():
    """Supabase(로그인 확인 · 무료 횟수). (테스트에서는 같은 메서드를 가진 가짜로)"""
    return SupabaseClient()


_memory: MemoryStore | None = None


def get_place_store():
    """Supabase 설정이 있으면 표 `places`, 없으면(로컬 · 테스트) places.json 을 채운 메모리 저장소."""
    global _memory
    if settings.supabase_ready:
        return SupabaseStore()
    if _memory is None:
        _memory = MemoryStore()
    return _memory


_memory_dramas: MemoryStore | None = None


def get_drama_store():
    """드라마. 여행지와 같은 규칙(Supabase 표 `dramas`, 없으면 dramas.json 을 채운 메모리)."""
    global _memory_dramas
    if settings.supabase_ready:
        return SupabaseStore("dramas", DRAMA_SEARCH)
    if _memory_dramas is None:
        _memory_dramas = MemoryStore(seed_dramas(), DRAMA_SEARCH)
    return _memory_dramas


_memory_i18n: MemoryI18nStore | None = None


def get_i18n_store():
    """여행지 번역(관리자 AI 가 만듦). Supabase 표 `place_i18n`, 없으면 메모리."""
    global _memory_i18n
    if settings.supabase_ready:
        return SupabaseI18nStore()
    if _memory_i18n is None:
        _memory_i18n = MemoryI18nStore()
    return _memory_i18n
