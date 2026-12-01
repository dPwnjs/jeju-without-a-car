"""운영 확인용 주소. 배포한 뒤 문제가 생기면 /status 부터 엽니다."""

from fastapi import APIRouter

from config import settings
from schemas import Status
from services.places import all_places
from services.stops import all_stops

router = APIRouter(tags=["운영"])


@router.get("/health")
def health():
    return {"status": "ok"}


@router.get("/status", response_model=Status)
def status():
    return {"places": len(all_places()), "stops": len(all_stops()), "bus_api": settings.bus_api_base}
