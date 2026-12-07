"""여행지 주소. 누구나 볼 수 있습니다. 숨긴 여행지는 나오지 않습니다(상세는 404)."""

from typing import Literal

from fastapi import APIRouter, Depends, HTTPException, Query

from deps import get_drama_store, get_i18n_store, get_place_store
from schemas import DramaList, Place, PlaceList
from services import dramas, places
from services.place_i18n import overlay_or_empty
from services.place_store import dramas_or_seed, rows_or_seed

router = APIRouter(tags=["여행지"])
LANG = Query("en", description="en · ko · ja · zh-Hans · zh-Hant · ru · ar · id · hi · mn. 모르는 값 · 번역 없는 칸은 영어")


@router.get("/places", response_model=PlaceList)
def list_places(
    area: Literal["jeju", "seogwipo"] | None = None,
    drama: bool | None = None,
    drama_id: str | None = Query(None, max_length=60, description="이 드라마의 촬영지만"),
    lang: str = LANG,
    store=Depends(get_place_store),
    drama_store=Depends(get_drama_store),
    i18n_store=Depends(get_i18n_store),
):
    shown = dramas.visible_ids(dramas_or_seed(drama_store))
    items = places.list_places(
        rows_or_seed(store), shown, area=area, drama=drama, drama_id=drama_id, lang=lang, extra=overlay_or_empty(i18n_store, lang)
    )
    return {"items": items}


@router.get("/places/{place_id}", response_model=Place)
def get_place(place_id: str, lang: str = LANG, store=Depends(get_place_store), drama_store=Depends(get_drama_store),
              i18n_store=Depends(get_i18n_store)):
    shown = dramas.visible_ids(dramas_or_seed(drama_store))
    place = places.get_place(rows_or_seed(store), shown, place_id, lang=lang, extra=overlay_or_empty(i18n_store, lang))
    if place is None:
        raise HTTPException(status_code=404, detail="그런 여행지가 없습니다.")
    return place


@router.get("/dramas", response_model=DramaList)
def list_dramas(lang: str = LANG, store=Depends(get_place_store), drama_store=Depends(get_drama_store)):
    """촬영지가 있는 드라마. 화면은 여기서 사용자가 하나를 고르면 그 촬영지만 보여 줍니다."""
    drama_rows = dramas_or_seed(drama_store)
    public = places.visible(rows_or_seed(store), dramas.visible_ids(drama_rows))
    return {"items": dramas.list_dramas(drama_rows, public, lang)}
