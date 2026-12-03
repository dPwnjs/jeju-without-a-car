"""여행지 주소. 누구나 볼 수 있습니다."""

from typing import Literal

from fastapi import APIRouter, HTTPException, Query

from schemas import Place, PlaceList
from services import places

router = APIRouter(tags=["여행지"])
LANG = Query("en", description="en · ko · ja · zh-Hans · zh-Hant · ru · ar · id · hi · mn. 모르는 값 · 번역 없는 칸은 영어")


@router.get("/places", response_model=PlaceList)
def list_places(area: Literal["jeju", "seogwipo"] | None = None, drama: bool | None = None, lang: str = LANG):
    return {"items": places.list_places(area=area, drama=drama, lang=lang)}


@router.get("/places/{place_id}", response_model=Place)
def get_place(place_id: str, lang: str = LANG):
    place = places.get_place(place_id, lang=lang)
    if place is None:
        raise HTTPException(status_code=404, detail="그런 여행지가 없습니다.")
    return place
