"""챗봇 주소. 받아서 services/chat 에 넘기고, 실패는 정해진 상태 번호로만 돌려줍니다."""

from fastapi import APIRouter, Depends, HTTPException

from deps import get_gemini_call
from schemas_chat import ChatRequest, ChatResponse
from services import chat

router = APIRouter(tags=["챗봇"])


@router.post("/chat", response_model=ChatResponse)
def chat_endpoint(req: ChatRequest, call=Depends(get_gemini_call)):
    history = [m.model_dump() for m in req.history]
    try:
        text = chat.answer(req.message.strip(), history, req.lang, call)
    except chat.ChatError as e:
        raise HTTPException(status_code=e.status, detail=e.code) from None
    return {"response": text}
