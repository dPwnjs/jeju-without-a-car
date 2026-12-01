"""환경변수(.env)를 한 곳에서 읽습니다.

이 서버는 비밀 키가 필요 없습니다(제주 버스정보 API 는 키 없이 열려 있습니다).
배포한 웹 주소만 ALLOWED_ORIGINS 에 넣으면 됩니다. 처음에는 .env.example 을 .env 로 복사하세요.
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


settings = Settings()
