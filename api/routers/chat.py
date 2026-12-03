"""챗봇 주소. 누구나 볼 수 있습니다."""

from fastapi import APIRouter, Depends

from schemas_chat import ChatRequest, ChatResponse
from deps import get_chat_service

router = APIRouter(tags=["챗봇"])


@router.post("/chat", response_model=ChatResponse)
def chat_endpoint(req: ChatRequest, svc=Depends(get_chat_service)):
    response = svc(req.message, req.history, req.lang)
    return {"response": response}
