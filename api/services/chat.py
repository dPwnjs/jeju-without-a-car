"""제주 여행 챗봇 (Gemini).

- 26곳 여행지 자료와 버스 · 네이버 지도 쓰는 법만 답하고, 관계없는 질문은 정중히 거절합니다.
- 고른 언어(lang)로 답합니다. 대화는 서버에 저장하지 않습니다.
- Gemini 는 패키지(google-genai) 대신 이미 쓰는 httpx 로 REST 를 부릅니다.
  Vercel 에 올라가는 패키지를 늘리지 않고, deps.py 로 가짜를 끼워 테스트하기 쉽게 하려는 것.
"""

import os
from typing import Callable

import httpx

from . import i18n
from .places import all_places

GEMINI_URL = "https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent"
# 2.5 flash 는 새 사용자에게 닫혔고(404), 3.5 flash 는 무료 등급 한도가 없어(429) 무료로 되는 flash-lite 를 기본으로 (2026-12-04 확인)
DEFAULT_MODEL = "gemini-3.5-flash-lite"

# 시스템 안내에 쓰는 언어 이름. 코드(zh-Hant 등)만 주면 모델이 헷갈릴 수 있어 이름으로 적습니다.
LANG_NAMES = {
    "en": "English", "ko": "Korean", "ja": "Japanese", "zh-Hans": "Simplified Chinese",
    "zh-Hant": "Traditional Chinese", "ru": "Russian", "ar": "Arabic", "id": "Indonesian",
    "hi": "Hindi", "mn": "Mongolian (Cyrillic)",
}

SYSTEM_PROMPT = """You are the travel assistant of "Jeju Without a Car", a guide for international travellers visiting Jeju Island by public bus.
You may only talk about:
1. The places listed below (where they are, their story, the nearest bus stop and the walk from it).
2. How to get around Jeju by public bus, and how to use Naver Map (Google Maps has no walking directions in Korea).

Rules:
- Always answer in {language}, even if the question is in another language.
- Be short, friendly and practical: at most about 120 words, plain text with simple "- " lists, no Markdown (no ** or #) because the chat window shows text as is.
- When you mention a place or bus stop, also give its Korean name in brackets so the traveller can show it or search it (skip this when answering in Korean).
- Never invent bus numbers, timetables or fares. Say to check Naver Map or the "Live buses" button in this app.
- If the question is not about Jeju travel, its buses or this service, politely decline in one sentence and suggest a Jeju question instead.
- Never ask for personal information.

Places:
{places}"""


class ChatError(Exception):
    """화면에 보낼 상태 번호와 정해진 코드. 오류 원문은 담지 않습니다."""

    def __init__(self, status: int, code: str):
        super().__init__(code)
        self.status = status
        self.code = code


# (api_key, model, payload) → Gemini 응답 JSON. 테스트에서는 가짜로 바꿉니다.
GeminiCall = Callable[[str, str, dict], dict]


def call_gemini(api_key: str, model: str, payload: dict) -> dict:
    """Gemini REST 를 부릅니다. 실패는 ChatError 로만 바꿔서 던집니다(키가 담긴 오류 원문을 밖으로 내지 않으려고)."""
    try:
        r = httpx.post(
            GEMINI_URL.format(model=model),
            headers={"x-goog-api-key": api_key, "Content-Type": "application/json"},
            json=payload,
            timeout=25,
        )
    except httpx.HTTPError:
        raise ChatError(502, "chat_failed") from None
    if r.status_code == 429:
        raise ChatError(429, "chat_busy")
    if r.status_code != 200:
        raise ChatError(502, "chat_failed")
    return r.json()


def places_text() -> str:
    """여행지마다 한 줄. 정류장과 걸음 거리를 넣어야 "어디서 내려요?"에 답할 수 있습니다."""
    lines = []
    for p in all_places():
        stop = p.get("stop") or {}
        lines.append(
            f"- {p['name_en']} ({p['name_ko']}), {p['district']}. Bus stop: {stop.get('name_en')} "
            f"({stop.get('name_ko')}), {stop.get('walk_m')} m walk. {p['story']}"
        )
    return "\n".join(lines)


def build_payload(message: str, history: list[dict], lang: str, model: str) -> dict:
    lang = i18n.normalize(lang)
    contents = [
        {"role": "model" if h["role"] == "model" else "user", "parts": [{"text": h["content"]}]}
        for h in history[-10:]
    ]
    contents.append({"role": "user", "parts": [{"text": message}]})
    config: dict = {"maxOutputTokens": 600, "temperature": 0.5}
    # 2.5 flash 는 "생각" 토큰도 출력 한도에서 빠져 답이 잘릴 수 있어 끕니다(짧은 안내에는 필요 없음).
    if model.startswith("gemini-2.5-flash"):
        config["thinkingConfig"] = {"thinkingBudget": 0}
    system = SYSTEM_PROMPT.format(language=LANG_NAMES[lang], places=places_text())
    return {"systemInstruction": {"parts": [{"text": system}]}, "contents": contents, "generationConfig": config}


def reply_text(data: dict) -> str:
    """응답에서 글만 꺼냅니다. 비었으면(차단 · 빈 답) 실패로 봅니다."""
    try:
        parts = data["candidates"][0]["content"]["parts"]
        text = "".join(p.get("text", "") for p in parts).strip()
    except (KeyError, IndexError, TypeError):
        text = ""
    if not text:
        raise ChatError(502, "chat_failed")
    return text


def answer(message: str, history: list[dict], lang: str, call: GeminiCall) -> str:
    api_key = os.getenv("GEMINI_API_KEY", "").strip()
    if not api_key:
        raise ChatError(503, "chat_unavailable")
    model = os.getenv("GEMINI_MODEL", "").strip() or DEFAULT_MODEL
    return reply_text(call(api_key, model, build_payload(message, history, lang, model)))
