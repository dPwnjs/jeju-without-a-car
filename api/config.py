"""환경변수(.env)를 한 곳에서 읽습니다.

제주 버스정보 API 는 키 없이 열려 있습니다. 챗봇만 비밀 값(Gemini 키 · Supabase 비밀 키)이 필요합니다.
처음에는 .env.example 을 .env 로 복사하세요. 배포 서버는 Vercel 서버 프로젝트의 Environment Variables 에 넣습니다.
"""

import os
from pathlib import Path

from dotenv import load_dotenv

load_dotenv(Path(__file__).parent / ".env")


def _env(name: str, default: str = "") -> str:
    return os.getenv(name, default).strip()


class Settings:
    # 제주 버스정보시스템(BIS) 주소. 바뀌면 .env 에서만 고칩니다.
    bus_api_base = _env("BUS_API_BASE", "http://bus.jeju.go.kr/api").rstrip("/")

    # 이 서버를 불러도 되는 화면 주소들(쉼표로 구분). 배포한 웹 주소를 여기에 더합니다.
    allowed_origins = [o.strip() for o in _env("ALLOWED_ORIGINS", "http://localhost:3000").split(",") if o.strip()]


    # 챗봇 로그인 · 무료 횟수(Supabase). 비밀 키는 서버만 씁니다.
    supabase_url = _env("SUPABASE_URL").rstrip("/")
    supabase_publishable_key = _env("SUPABASE_PUBLISHABLE_KEY")
    supabase_secret_key = _env("SUPABASE_SECRET_KEY")

    # 계정마다 평생 무료 질문 수(서버 Gemini 키), 한 사람 연속 질문 간격(초), 서버 키 하루 한도
    chat_free = int(_env("CHAT_FREE", "3"))
    chat_gap_seconds = int(_env("CHAT_GAP_SECONDS", "3"))
    chat_daily_limit = int(_env("CHAT_DAILY_LIMIT", "200"))

    @property
    def supabase_ready(self) -> bool:
        return bool(self.supabase_url and self.supabase_publishable_key and self.supabase_secret_key)


settings = Settings()
