"""챗봇 API 테스트."""

import pytest
from fastapi.testclient import TestClient

from deps import get_chat_service
import main


def fake_chat(message: str, history: list[dict], lang: str) -> str:
    """가짜 챗봇: 요청을 받으면 정해진 응답을 돌려줍니다."""
    if "hello" in message.lower():
        return "Hello! How can I help you with your Jeju trip?"
    if "버스" in message:
        return "제주 버스는 네이버 지도에서 확인하세요."
    return "I can only answer questions about Jeju travel and public transport."


def test_chat_endpoint_with_fake():
    """가짜 챗봇으로 /chat 엔드포인트가 작동하는지 확인."""
    main.app.dependency_overrides[get_chat_service] = lambda: fake_chat
    client = TestClient(main.app)

    resp = client.post("/chat", json={"message": "hello", "history": [], "lang": "en"})
    assert resp.status_code == 200
    data = resp.json()
    assert "response" in data
    assert "Hello" in data["response"]


def test_chat_endpoint_rejects_unrelated(monkeypatch):
    """관계없는 질문은 정중히 거절하는지 확인."""
    main.app.dependency_overrides[get_chat_service] = lambda: fake_chat
    client = TestClient(main.app)

    resp = client.post("/chat", json={"message": "What is the capital of France?", "history": [], "lang": "en"})
    assert resp.status_code == 200
    data = resp.json()
    assert "Jeju" in data["response"] or "travel" in data["response"].lower()


def test_chat_endpoint_korean():
    """한국어 요청 처리 확인."""
    main.app.dependency_overrides[get_chat_service] = lambda: fake_chat
    client = TestClient(main.app)

    resp = client.post("/chat", json={"message": "버스 어떻게 타요?", "history": [], "lang": "ko"})
    assert resp.status_code == 200
    data = resp.json()
    assert "네이버" in data["response"] or "버스" in data["response"]


def test_chat_endpoint_history_passed():
    """히스토리가 서비스에 전달되는지 확인."""
    received = {}

    def capturing_chat(message: str, history: list[dict], lang: str) -> str:
        received["message"] = message
        received["history"] = history
        received["lang"] = lang
        return "OK"

    main.app.dependency_overrides[get_chat_service] = lambda: capturing_chat
    client = TestClient(main.app)

    resp = client.post("/chat", json={
        "message": "Hello",
        "history": [{"role": "user", "content": "Hi"}, {"role": "model", "content": "Hello!"}],
        "lang": "ja"
    })
    assert resp.status_code == 200
    assert received["message"] == "Hello"
    assert len(received["history"]) == 2
    assert received["lang"] == "ja"


def test_chat_endpoint_default_lang():
    """lang 이 없으면 기본값(en)인지 확인."""
    received = {}

    def capturing_chat(message: str, history: list[dict], lang: str) -> str:
        received["lang"] = lang
        return "OK"

    main.app.dependency_overrides[get_chat_service] = lambda: capturing_chat
    client = TestClient(main.app)

    resp = client.post("/chat", json={"message": "Hello", "history": []})
    assert resp.status_code == 200
    assert received["lang"] == "en"
