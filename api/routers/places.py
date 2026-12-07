"""여행지 주소. 누구나 볼 수 있습니다. 숨긴 여행지는 나오지 않습니다(상세는 404)."""

from typing import Literal

from fastapi import APIRouter, Depends, HTTPException, Query

from deps import get_place_store
from schemas import Place, PlaceList
from services import places
from services.place_store import rows_or_seed

router = APIRouter(tags=["여행지"])
LANG = Query("en", description="en · ko · ja · zh-Hans · zh-Hant · ru · ar · id · hi · mn. 모르는 값 · 번역 없는 칸은 영어")


@router.get("/places", response_model=PlaceList)
def list_places(
    area: Literal["jeju", "seogwipo"] | None = None, drama: bool | None = None, lang: str = LANG, store=Depends(get_place_store)
):
    return {"items": places.list_places(rows_or_seed(store), area=area, drama=drama, lang=lang)}


@router.get("/places/{place_id}", response_model=Place)
def get_place(place_id: str, lang: str = LANG, store=Depends(get_place_store)):
    place = places.get_place(rows_or_seed(store), place_id, lang=lang)
    if place is None:
        raise HTTPException(status_code=404, detail="그런 여행지가 없습니다.")
    return place
