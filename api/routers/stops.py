"""정류장 · 실시간 버스 주소. 누구나 볼 수 있습니다."""

import re

from fastapi import APIRouter, Depends, HTTPException, Query, Response

from deps import get_station_fetcher
from routers.places import LANG
from schemas import Arrivals, NearStop
from services import arrivals, stops
from services.geo import on_jeju

router = APIRouter(tags=["정류장"])
STATION_ID = re.compile(r"^\d{6,12}$")


@router.get("/stops/nearest", response_model=NearStop)
def nearest_stop(lat: float = Query(ge=-90, le=90), lng: float = Query(ge=-180, le=180), lang: str = LANG):
    if not on_jeju(lat, lng):
        raise HTTPException(status_code=404, detail="제주가 아닌 곳입니다.")
    return stops.nearest(lat, lng, lang=lang)


@router.get("/arrivals", response_model=Arrivals)
def get_arrivals(response: Response, stations: str = Query(description="정류장 번호, 쉼표로 최대 4개"), fetch=Depends(get_station_fetcher)):
    ids = [s.strip() for s in stations.split(",") if s.strip()]
    if not ids or len(ids) > 4 or not all(STATION_ID.match(s) for s in ids):
        raise HTTPException(status_code=400, detail="정류장 번호를 1~4개, 숫자로 보내 주세요.")
    try:
        result = arrivals.get_arrivals(ids, fetch=fetch)
    except arrivals.ArrivalsUnavailable:
        raise HTTPException(status_code=503, detail="제주 버스정보 서버에서 도착 정보를 가져올 수 없습니다.")
    # 15초 동안은 같은 답을 돌려줘 상대 서버를 배려합니다(Vercel 이 캐시).
    response.headers["Cache-Control"] = "s-maxage=15, stale-while-revalidate=15"
    return result


@router.get("/arrivals/raw", include_in_schema=False)
def raw_arrivals(station: str, fetch=Depends(get_station_fetcher)):
    """버스정보 서버의 원본 응답 그대로. 항목 이름을 확인할 때만 씁니다(docs/api.md)."""
    if not STATION_ID.match(station):
        raise HTTPException(status_code=400, detail="정류장 번호는 숫자입니다.")
    try:
        return fetch(station)
    except arrivals.ArrivalsUnavailable as error:
        raise HTTPException(status_code=503, detail=str(error))
