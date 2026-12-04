"""주소(라우터)들이 함께 쓰는 "주입할 것". 테스트에서는 가짜로 바꿔 끼웁니다.

  실시간 버스 → get_station_fetcher
  챗봇(Gemini) → get_gemini_call, get_key_check
  로그인 · 무료 횟수(Supabase) → get_supabase
"""

from services import arrivals, chat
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
