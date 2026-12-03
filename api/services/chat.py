"""제주 여행 챗봇 서비스 (Gemini API 연동).

- 26곳 여행지 자료와 버스·네이버 지도 사용법을 바탕으로 답변합니다.
- 관계없는 질문은 정중히 거절합니다.
- 사용자가 선택한 언어(lang)로 답변합니다.
- 대화 내역과 메시지 길이를 제한합니다.
"""

import os
from google import genai
from google.genai import types
from .places import all_places

SYSTEM_PROMPT = """You are a helpful travel assistant for Jeju Without a Car, designed for international travelers visiting Jeju Island without a car.
Your knowledge is strictly limited to:
1. The 26 provided Jeju tourist spots (their locations, stories, nearby bus stops, drama filming locations, etc.).
2. How to use Jeju public buses and Naver Map (since Google Maps doesn't provide walking directions in Korea).

Rules:
- Answer ONLY in the requested language (e.g. English, Korean, Japanese, Chinese, Russian, Arabic, Indonesian, Hindi, Mongolian).
- Keep answers concise, friendly, and practical.
- If a question is unrelated to Jeju travel, public transport in Jeju, or this service, politely decline and steer the user back to Jeju travel.
- Never make up fake bus routes or schedules; advise them to check Naver Map or the live bus feature.
- Remind users not to enter personal or sensitive information.
"""


def get_client() -> genai.Client | None:
    api_key = os.getenv("GEMINI_API_KEY")
    if not api_key:
        return None
    return genai.Client(api_key=api_key)


def chat_with_gemini(message: str, history: list[dict], lang: str) -> str:
    client = get_client()
    if not client:
        return "Chatbot is currently unavailable (API key not configured)."

    model_name = os.getenv("GEMINI_MODEL", "gemini-2.5-flash")

    # 여행지 요약 정보를 시스템 프롬프트에 추가하여 정확한 안내 유도
    places_list = all_places()
    places_summary = "\n".join([
        f"- {p['name_en']} ({p['name_ko']}): {p['story']} Area: {p['area']}, District: {p['district']}"
        for p in places_list
    ])

    full_system_instruction = f"{SYSTEM_PROMPT}\n\nTarget Response Language: {lang}\n\nAvailable 26 Places in Jeju:\n{places_summary}"

    # 히스토리 구성 (최근 대화 5개로 제한)
    contents = []
    for h in history[-10:]:
        role = h.get("role", "user")
        text = h.get("content", "")
        contents.append(types.Content(
            role=role,
            parts=[types.Part.from_text(text=text)]
        ))

    contents.append(types.Content(
        role="user",
        parts=[types.Part.from_text(text=message)]
    ))

    try:
        response = client.models.generate_content(
            model=model_name,
            contents=contents,
            config=types.GenerateContentConfig(
                system_instruction=full_system_instruction,
                max_output_tokens=500,
                temperature=0.7,
            )
        )
        return response.text or "I'm sorry, I couldn't generate a response."
    except Exception as e:
        return f"Sorry, an error occurred while connecting to the chatbot service. ({str(e)})"
