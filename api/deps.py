"""주소(라우터)들이 함께 쓰는 "주입할 것". 테스트에서는 가짜로 바꿔 끼웁니다.

  실시간 버스 → get_station_fetcher
  챗봇 → get_chat_service
"""

from services import arrivals, chat


def get_station_fetcher():
    """정류장 한 곳의 원본 도착 정보를 가져오는 함수. (테스트에서는 가짜 응답으로 바꿉니다)"""
    return arrivals.fetch_station


def get_chat_service():
    """챗봇 서비스 함수. (테스트에서는 가짜로 바꿉니다)"""
    return chat.chat_with_gemini
