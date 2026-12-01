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


class Place(BaseModel):
    id: str
    name_en: str
    name_ko: str
    say: str
    area: Literal["jeju", "seogwipo"]
    district: str
    lat: float
    lng: float
    drama: bool
    story: str
    stop: StopInfo


class PlaceList(BaseModel):
    items: list[Place]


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
