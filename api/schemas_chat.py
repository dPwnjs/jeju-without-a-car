"""챗봇 API 스키마."""

from pydantic import BaseModel, Field


class ChatMessage(BaseModel):
    role: str = Field(..., description="user 또는 model")
    content: str = Field(..., description="메시지 내용")


class ChatRequest(BaseModel):
    message: str = Field(..., description="사용자 질문")
    history: list[ChatMessage] = Field(default_factory=list, description="이전 대화 기록")
    lang: str = Field(default="en", description="응답 언어 (en, ko, ja 등)")


class ChatResponse(BaseModel):
    response: str = Field(..., description="챗봇 답변")
