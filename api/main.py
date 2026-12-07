"""서버의 시작점. 앱을 만들고 주소 묶음(라우터)을 끼웁니다.

실행:  uvicorn main:app --reload        (api 폴더에서)
확인:  http://localhost:8000/docs

구조 (자세한 설명은 docs/architecture.md)
  routers/   주소 — 요청을 받아 넘기고 결과를 돌려주기만 합니다
  services/  일 — 여행지, 정류장 찾기, 실시간 버스, 여러 언어(i18n)
  data/      미리 고쳐 둔 자료 (여행지 26곳, 정류장 4,079곳, 언어별 번역 i18n/)
"""

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from config import settings
from routers import admin, auth, chat, places, stops, system

app = FastAPI(title="Jeju Without a Car API", version="1.0.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.allowed_origins,
    allow_origin_regex=r"http://(localhost|127\.0\.0\.1)(:\d+)?",  # 개발 중에는 localhost 의 어떤 포트든
    allow_methods=["GET", "POST", "PATCH", "DELETE"],  # PATCH: 관리자 수정, DELETE: 계정 삭제(/auth/me)
    allow_headers=["*"],
)

app.include_router(system.router)  # /health, /status
app.include_router(places.router)  # /places
app.include_router(stops.router)   # /stops/nearest, /arrivals
app.include_router(chat.router)    # /chat, /chat/quota, /chat/key-check
app.include_router(auth.router)    # /auth/email, /auth/verify, /auth/refresh
app.include_router(admin.router)   # /admin/* (관리자만)
