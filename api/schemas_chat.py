"""챗봇 주소의 요청 · 응답 모양. 기준은 docs/api.md 의 "챗봇"."""

from typing import Literal

from pydantic import BaseModel, Field


class ChatMessage(BaseModel):
    role: Literal["user", "model"] = Field(..., description="user 또는 model")
    content: str = Field(..., min_length=1, max_length=2000, description="메시지 내용")


class ChatRequest(BaseModel):
    # 길이 제한: 한 번에 Gemini 로 보내는 양(=비용)을 묶어 두려는 것
    message: str = Field(..., min_length=1, max_length=500, description="사용자 질문")
    history: list[ChatMessage] = Field(default_factory=list, max_length=10, description="앞 대화(최대 10개)")
    lang: str = Field(default="en", description="답할 언어 (en, ko, ja 등). 모르는 값은 영어")


class ChatResponse(BaseModel):
    response: str = Field(..., description="챗봇 답변")
