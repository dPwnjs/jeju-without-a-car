"""서버가 주고받는 자료의 모양. 웹은 web/src/lib/types.ts 에 같은 모양을 적어 둡니다. (docs/api.md)"""

from typing import Literal

from pydantic import BaseModel


class StopInfo(BaseModel):
    """여행지에서 내릴 정류장. ids 는 길 양쪽 정류장 번호(실시간 도착을 물을 때 씀)."""

    ids: list[str]
    name_ko: str
    name_en: str
    say: str = ""  # 영어권 사람이 읽는 법
    lat: float
    lng: float
    walk_m: int | None = None  # 정류장에서 여행지까지 직선 거리(m). 배를 타야 하는 우도처럼 걸을 수 없으면 없음
    note: str | None = None


class Photo(BaseModel):
    """여행지 사진 1장. 파일은 원래 사이트에 두고 주소만 저장합니다(credit 출처 · license 쓸 수 있는 근거, 둘 다 필수)."""

    url: str
    credit: str
    license: str


class Place(BaseModel):
    id: str
    name_en: str
    name_ko: str
    say: str
    area: Literal["jeju", "seogwipo"]
    district: str
    lat: float
    lng: float
    drama: bool  # dramas 가 하나라도 있으면 true. 이미 설치된 옛 앱이 읽는 칸이라 남겨 둠
    dramas: list[str] = []  # 이 여행지가 촬영지인 드라마 id 들(숨긴 드라마는 빠짐)
    story: str
    photo: Photo | None = None  # 처음 26곳 · 옛 줄에는 없음
    stop: StopInfo


class PlaceList(BaseModel):
    items: list[Place]


class Drama(BaseModel):
    """촬영지가 있는 드라마. 화면은 사용자가 고른 드라마의 촬영지만 보여 줍니다."""

    id: str
    title: str  # lang 언어(한국어는 title_ko, 번역이 없으면 영어)
    title_ko: str
    places: int  # 보이는 촬영지 수


class DramaList(BaseModel):
    items: list[Drama]


class NearStop(BaseModel):
    """내 위치에서 가장 가까운 정류장."""

    ids: list[str]
    name_ko: str
    name_en: str
    lat: float
    lng: float
    distance_m: int


class Bus(BaseModel):
    route: str | None
    minutes: int | None  # 모르면 없음
    stops_away: int | None
    toward_ko: str | None
    toward_en: str | None
    low_floor: bool


class Arrivals(BaseModel):
    stations: list[str]
    updated: str  # ISO 시각
    buses: list[Bus]


class Status(BaseModel):
    places: int
    stops: int
    bus_api: str
