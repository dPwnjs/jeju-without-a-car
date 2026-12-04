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
    free_left: int | None = Field(None, description="남은 무료 질문 수. 본인 키로 물었으면 null")


class Quota(BaseModel):
    free_left: int
    free_total: int


class LoginEmail(BaseModel):
    # 이메일 모양은 Supabase 가 다시 확인합니다. 여기서는 길이만(긴 값으로 메일 서버를 괴롭히지 않게).
    email: str = Field(..., min_length=3, max_length=254, pattern=r"^[^@\s]+@[^@\s]+\.[^@\s]+$")
    # 앱은 빼고 보냄(링크 대신 코드로 로그인). 없으면 Supabase 의 Site URL 로 감.
    redirect_to: str | None = Field(None, max_length=500)
    # 동의한 개인정보 처리방침 버전. 처음 로그인이 곧 회원 가입이라 없으면 메일을 보내지 않습니다(router 가 확인).
    consent: str | None = Field(None, max_length=20)


class VerifyCode(BaseModel):
    email: str = Field(..., min_length=3, max_length=254, pattern=r"^[^@\s]+@[^@\s]+\.[^@\s]+$")
    # Supabase 코드 길이 설정(지금 6)을 바꿔도 깨지지 않게 6~10자리 숫자를 받음
    code: str = Field(..., pattern=r"^\d{6,10}$")


class RefreshRequest(BaseModel):
    refresh_token: str = Field(..., min_length=1, max_length=500)


class Session(BaseModel):
    access_token: str
    refresh_token: str
    expires_in: int
