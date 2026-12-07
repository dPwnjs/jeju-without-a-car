"""운영 확인용 주소. 배포한 뒤 문제가 생기면 /status 부터 엽니다."""

from fastapi import APIRouter, Depends

from config import settings
from schemas import Status
from deps import get_place_store
from services.place_store import rows_or_seed
from services.places import visible
from services.stops import all_stops

router = APIRouter(tags=["운영"])


@router.get("/health")
def health():
    return {"status": "ok"}


@router.get("/status", response_model=Status)
def status(store=Depends(get_place_store)):
    return {"places": len(visible(rows_or_seed(store))), "stops": len(all_stops()), "bus_api": settings.bus_api_base}
