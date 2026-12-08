"""관리자 AI(docs/api.md "AI 에게 시키기"). Gemini 가 여행지 "바꿀 것 목록"만 만들고, 저장은 관리자가 고른 것만 기존 주소로 합니다.

AI 는 좌표 · 설명을 그럴듯하게 지어낼 수 있어서 바로 저장하지 않고, 서버가 여행지 추가 · 수정과 같은 규칙으로
미리 검사해 칸별 오류를 붙여 돌려줍니다(화면이 오류 있는 제안은 반영 못 하게).
"""

import json
import os
import re

from . import admin, i18n
from .chat import DEFAULT_MODEL, LANG_NAMES, ChatError, GeminiCall, server_key

MAX_CHANGES = 10
ACTIONS = ("add", "update", "hide", "show")

SYSTEM_PROMPT = """You edit the place list of "Jeju Without a Car", a guide for international travellers visiting Jeju Island by public bus.
The admin tells you what to add, tidy up or hide. You only PROPOSE changes as JSON; a human reviews them before saving.

Rules:
- Only places on Jeju Island that are reachable by public bus and worth visiting for travellers.
- Use real coordinates (WGS84, 6 decimals) of the place's entrance. If you are not sure a place exists or where it is, do not add it and say so in the summary.
- Never add a place that is already in the list (compare names, not only ids). Never delete; use "hide" for duplicates or places that should not be shown.
- "add" MUST fill ALL fields: name_en, name_ko, say, area, district, lat, lng, story, dramas. A proposal with a missing field is rejected.
- "update": fields that do not change are null. Keep ids as they are. "hide"/"show": all fields null.
- Field rules: name_en (English, max 80), name_ko (Korean, max 40), say (how an English speaker reads name_ko, syllables joined by "-", like "yong-doo-am", max 80), area ("jeju" for the north half / Jeju City, "seogwipo" for the south half / Seogwipo City), district (English, like "Seongsan-eup" or "Jeju City", max 40), story (English, 2-4 friendly sentences for travellers, max 600), dramas (ids from the drama list only).
- New ids: lowercase English words joined by "-", like "seongsan-ilchulbong".
- At most {max_changes} changes. If nothing should change, return an empty list and explain why.
- "summary": one or two short sentences saying what you propose (or why nothing). Do not think aloud.
- Write "summary" and every "reason" in {language}. Place fields stay in English (except name_ko).

Dramas (id: title):
{dramas}

Current places (JSON, hidden ones included):
{places}"""

# Gemini 가 이 모양으로만 답하게 합니다(자유 글이면 고르기 어려움).
RESPONSE_SCHEMA = {
    "type": "OBJECT",
    "properties": {
        "summary": {"type": "STRING"},
        "changes": {
            "type": "ARRAY",
            "items": {
                "type": "OBJECT",
                "properties": {
                    "action": {"type": "STRING", "enum": list(ACTIONS)},
                    "id": {"type": "STRING"},
                    "reason": {"type": "STRING"},
                    # 칸을 "선택"으로 두면 가벼운 모델이 좌표 등을 자주 빼먹어서, 모두 필수 + null 허용(null = 안 바꿈)으로 둡니다.
                    "fields": {
                        "type": "OBJECT",
                        "properties": {k: {**v, "nullable": True} for k, v in {
                            "name_en": {"type": "STRING"}, "name_ko": {"type": "STRING"}, "say": {"type": "STRING"},
                            "area": {"type": "STRING", "enum": list(admin.AREAS)}, "district": {"type": "STRING"},
                            "lat": {"type": "NUMBER"}, "lng": {"type": "NUMBER"},
                            "dramas": {"type": "ARRAY", "items": {"type": "STRING"}}, "story": {"type": "STRING"},
                        }.items()},
                        "required": list(admin.FIELDS),
                        "propertyOrdering": list(admin.FIELDS),
                    },
                },
                "required": ["action", "id", "reason", "fields"],
                "propertyOrdering": ["action", "id", "fields", "reason"],
            },
        },
    },
    "required": ["summary", "changes"],
}


def _spot_brief(p: dict) -> dict:
    """AI 에게 보내는 칸만. 정류장 등은 서버가 채우므로 빼서 입력을 줄입니다."""
    return {k: p.get(k) for k in ("id", *admin.FIELDS, "hidden")}


def build_payload(message: str, lang: str, spots: list[dict], dramas: list[dict]) -> dict:
    lang = i18n.normalize(lang)
    system = SYSTEM_PROMPT.format(
        max_changes=MAX_CHANGES,
        language=LANG_NAMES[lang],
        dramas="\n".join(f"- {d['id']}: {d['title_en']}" for d in dramas) or "(none)",
        places=json.dumps([_spot_brief(p) for p in spots], ensure_ascii=False),
    )
    return {
        "systemInstruction": {"parts": [{"text": system}]},
        "contents": [{"role": "user", "parts": [{"text": message}]}],
        "generationConfig": {
            "temperature": 0.3,
            "maxOutputTokens": 8000,
            "responseMimeType": "application/json",
            "responseSchema": RESPONSE_SCHEMA,
        },
    }


def parse_plan(data: dict) -> dict:
    """Gemini 응답 → {"summary", "changes"}. 모양이 틀리면 실패로 봅니다."""
    try:
        text = "".join(p.get("text", "") for p in data["candidates"][0]["content"]["parts"])
        plan = json.loads(text)
    except (KeyError, IndexError, TypeError, ValueError):
        raise ChatError(502, "ai_failed") from None
    if not isinstance(plan, dict) or not isinstance(plan.get("changes"), list):
        raise ChatError(502, "ai_failed")
    return {"summary": str(plan.get("summary") or "").strip(), "changes": plan["changes"]}


def review(changes: list, spots: list[dict], drama_ids: set[str]) -> list[dict]:
    """제안마다 저장 주소와 같은 규칙으로 검사해 errors 를 붙입니다. 모양이 틀린 제안은 버립니다."""
    by_id = {p["id"]: p for p in spots}
    taken = set(by_id)
    out = []
    for c in changes:
        if not isinstance(c, dict) or c.get("action") not in ACTIONS:
            continue
        action = c["action"]
        fields = c.get("fields") if isinstance(c.get("fields"), dict) else {}
        fields = admin.clean({k: v for k, v in fields.items() if k in admin.FIELDS and v is not None})
        spot_id = str(c.get("id") or "").strip()
        errors: dict[str, str] = {}
        before: dict = {}
        if action == "add":
            spot_id = spot_id or admin.slug(fields.get("name_en") or "")
            fields.setdefault("say", "")
            fields.setdefault("dramas", [])
            errors = admin.check_spot(fields)
            if not admin.ID_RE.match(spot_id):
                errors["id"] = "invalid"
            elif spot_id in taken:
                errors["id"] = "id_taken"
            taken.add(spot_id)  # 같은 제안 안에서 같은 id 를 두 번 넣지 않게
        else:
            row = by_id.get(spot_id)
            if row is None:
                errors["id"] = "not_found"
            elif action == "update":
                if not fields:
                    continue  # 바꿀 칸이 없는 수정은 의미가 없음
                errors = admin.check_spot({**row, **fields})
                before = {k: row.get(k) for k in fields}
            else:
                fields = {}
        if "dramas" in fields and admin.check_drama_ids(fields["dramas"], drama_ids):
            errors["dramas"] = "invalid"
        out.append({"action": action, "id": spot_id, "fields": fields, "before": before, "reason": str(c.get("reason") or "").strip(), "errors": errors})
        if len(out) >= MAX_CHANGES:
            break
    return out


def plan(message: str, lang: str, call: GeminiCall, spots: list[dict], dramas: list[dict]) -> dict:
    api_key = server_key()
    if not api_key:
        raise ChatError(503, "ai_unavailable")
    model = os.getenv("GEMINI_MODEL", "").strip() or DEFAULT_MODEL
    try:
        data = call(api_key, model, build_payload(message, lang, spots, dramas))
    except ChatError as e:
        # 챗봇과 같은 호출 함수라 코드를 관리자용으로 바꿔 돌려줍니다
        raise ChatError(e.status, "ai_busy" if e.status == 429 else "ai_failed") from None
    result = parse_plan(data)
    return {"summary": result["summary"], "changes": review(result["changes"], spots, {d["id"] for d in dramas})}


# ── 번역: 영어 여행지 하나를 9개 언어로 ──
TRANSLATE_LANGS = tuple(l for l in i18n.LANGS if l != i18n.DEFAULT)
TRANSLATE_MAX = {"name": 120, "district": 80, "say": 120, "story": 1200}  # 영어 한도보다 넉넉히(언어마다 길이가 다름)

TRANSLATE_PROMPT = """Translate one place of "Jeju Without a Car" (a bus guide for international travellers) from English into these languages: {langs}.
Fields per language: name (place name), district (area name), story (keep the friendly tone and meaning, do not add facts), say.
"say": only for "ja", the Korean name "{name_ko}" in katakana as a Japanese reader would say it, words separated by spaces (like "チョンバン ポッポ"). For every other language say is "".
Return every requested language exactly once.

English source:
name: {name_en}
district: {district}
story: {story}"""

TRANSLATE_SCHEMA = {
    "type": "OBJECT",
    "properties": {"translations": {"type": "ARRAY", "items": {
        "type": "OBJECT",
        "properties": {"lang": {"type": "STRING", "enum": list(TRANSLATE_LANGS)}, **{k: {"type": "STRING"} for k in TRANSLATE_MAX}},
        "required": ["lang", *TRANSLATE_MAX],
        "propertyOrdering": ["lang", *TRANSLATE_MAX],
    }}},
    "required": ["translations"],
}


def build_translate_payload(spot: dict) -> dict:
    prompt = TRANSLATE_PROMPT.format(
        langs=", ".join(f"{l} ({LANG_NAMES[l]})" for l in TRANSLATE_LANGS),
        name_ko=spot["name_ko"], name_en=spot["name_en"], district=spot["district"], story=spot["story"],
    )
    return {
        "contents": [{"role": "user", "parts": [{"text": prompt}]}],
        "generationConfig": {"temperature": 0.2, "maxOutputTokens": 12000, "responseMimeType": "application/json", "responseSchema": TRANSLATE_SCHEMA},
    }


# 한글 음절과 자모(자모는 풀어 쓴(NFD) 한글까지 잡으려고).
HANGUL_RE = re.compile("[\u1100-\u11ff\u3130-\u318f\ua960-\ua97f\uac00-\ud7a3\ud7b0-\ud7ff]")
PAREN_RE = re.compile(r"[(（][^()（）]*[)）]")


def _without_parens(text: str) -> str:
    """반각 · 전각 괄호 안 글을 지운 나머지. 겹친 괄호는 안쪽부터 지웁니다."""
    while (out := PAREN_RE.sub("", text)) != text:
        text = out
    return text


def has_stray_hangul(lang: str, vals: dict) -> bool:
    """한국어가 아닌 번역에 한글이 섞였는지. 2026-12-08 배포 일본어에서 '涯월'(涯月) · '협재(ヒョプチェ)…'(挟才)가 나왔음.
    소개(story)만 괄호 안 한글을 허용합니다 — 가게에서 보여 주라고 일부러 넣는 이름(예: omegi-tteok（오메기떡）)."""
    if lang == "ko":
        return False
    if any(HANGUL_RE.search(vals[k]) for k in ("name", "district", "say")):
        return True
    return HANGUL_RE.search(_without_parens(vals["story"])) is not None


def parse_translations(data: dict) -> dict[str, dict]:
    """Gemini 응답 → {lang: {name, district, say, story}}. 모르는 언어 · 글자가 아닌 칸 · 너무 긴 글은 버리고, 하나도 없으면 실패.
    한국어가 아닌 번역에 한글이 섞였으면 모두 실패(has_stray_hangul)."""
    try:
        text = "".join(p.get("text", "") for p in data["candidates"][0]["content"]["parts"])
        items = json.loads(text)["translations"]
    except (KeyError, IndexError, TypeError, ValueError):
        raise ChatError(502, "ai_failed") from None
    out: dict[str, dict] = {}
    for it in items if isinstance(items, list) else []:
        if not isinstance(it, dict) or it.get("lang") not in TRANSLATE_LANGS:
            continue
        vals = {k: it.get(k) for k in TRANSLATE_MAX}
        if not all(isinstance(v, str) and len(v.strip()) <= TRANSLATE_MAX[k] for k, v in vals.items()):
            continue
        vals = {k: v.strip() for k, v in vals.items()}
        if it["lang"] != "ja":
            vals["say"] = ""  # 읽는 법은 일본어만 가타카나, 나머지는 영어 로마자를 그대로 씀(data/i18n 과 같은 규칙)
        if vals["name"] and vals["story"]:  # 이름 · 소개가 빈 번역은 쓸모없어 버림(영어가 대신 나감)
            out[it["lang"]] = vals
    if any(has_stray_hangul(lg, v) for lg, v in out.items()):
        # 표는 파일 번역 위에 덮어 바로 화면에 나가므로 저장 전에 막습니다. 섞인 언어만 빼고 저장하면 200 이라
        # 웹 · 앱이 성공으로 보이고 표에 있던 잘못된 줄도 그대로 남음 → 아무것도 저장하지 않고 실패로 알려 다시 누르게 함
        raise ChatError(502, "ai_failed")
    if not out:
        raise ChatError(502, "ai_failed")
    return out


def translate(spot: dict, call: GeminiCall) -> dict[str, dict]:
    api_key = server_key()
    if not api_key:
        raise ChatError(503, "ai_unavailable")
    model = os.getenv("GEMINI_MODEL", "").strip() or DEFAULT_MODEL
    try:
        data = call(api_key, model, build_translate_payload(spot))
    except ChatError as e:
        raise ChatError(e.status, "ai_busy" if e.status == 429 else "ai_failed") from None
    found = parse_translations(data)
    if "ko" in found:
        found["ko"]["name"] = spot["name_ko"]  # 한국어 이름은 번역하지 않고 name_ko 그대로(data/i18n/ko.json 과 같은 규칙)
    return found
