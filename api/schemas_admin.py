"""관리자 주소의 자료 모양(docs/api.md "관리자 주소"). 웹은 web/src/lib/types.ts 에 같은 모양을 적습니다."""

from typing import Any

from pydantic import BaseModel, Field

from schemas import Place


class AdminSpot(Place):
    hidden: bool


class AdminSpotPage(BaseModel):
    items: list[AdminSpot]
    next_cursor: str | None


class SpotInput(BaseModel):
    """추가 · 수정에 보내는 칸. 모두 선택으로 두고 서버가 직접 검사합니다(빠진 칸 · 제주 밖 좌표를 칸별 코드로 알려 주려고).
    수정(PATCH)은 보낸 칸만 고칩니다."""

    id: str | None = None
    name_en: str | None = None
    name_ko: str | None = None
    say: str | None = None
    area: str | None = None
    district: str | None = None
    lat: float | None = None
    lng: float | None = None
    dramas: list[str] | None = None  # 드라마 id 들(drama true/false 는 서버가 여기서 정함)
    story: str | None = None
    # 사진은 dict 로 받아 서버가 칸별로 검사(모양이 틀려도 pydantic 의 다른 422 모양이 나가지 않게 Any). 수정 때 null 은 "사진 빼기"
    photo: Any = None


class AdminDrama(BaseModel):
    id: str
    title_en: str
    title_ko: str
    hidden: bool
    places: int  # 연결된 여행지 수(숨긴 여행지 포함)


class AdminDramaPage(BaseModel):
    items: list[AdminDrama]
    next_cursor: str | None


class DramaInput(BaseModel):
    id: str | None = None  # 추가 때만. 없으면 영어 이름으로
    title_en: str | None = None
    title_ko: str | None = None


class AdminUser(BaseModel):
    id: str
    email: str
    created_at: str
    last_sign_in_at: str | None
    suspended: bool


class AdminUserPage(BaseModel):
    items: list[AdminUser]
    next_cursor: str | None


class AdminMe(BaseModel):
    email: str


class AiPlanInput(BaseModel):
    message: str = Field(min_length=1, max_length=1000)
    lang: str = "en"


class AiChange(BaseModel):
    action: str  # add · update · hide · show
    id: str
    fields: dict
    before: dict = {}  # update 일 때 바꿀 칸의 지금 값
    reason: str
    errors: dict[str, str]  # 비어 있어야 반영할 수 있음


class AiPlan(BaseModel):
    summary: str
    changes: list[AiChange]


class AiTranslated(BaseModel):
    langs: list[str]  # 저장한 언어
