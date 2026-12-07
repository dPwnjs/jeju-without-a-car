"""관리자 일: 여행지 값 검사, id 만들기, 커서, 정류장 채우기. 화면 · DB 없이 테스트할 수 있게 순수 함수로 둡니다."""

import base64
import json
import re

from services import stops
from services.geo import distance_m, on_jeju

ID_RE = re.compile(r"^[a-z0-9-]{2,60}$")
AREAS = ("jeju", "seogwipo")
# 칸 이름 → 최대 글자 수. 화면 칸이 넘치지 않을 만큼(26곳 중 가장 긴 소개는 약 300자).
MAX_LEN = {"name_en": 80, "name_ko": 40, "say": 80, "district": 40, "story": 600}
REQUIRED = ("name_en", "name_ko", "area", "district", "lat", "lng", "story")
# AI 제안(admin_ai)이 쓰는 칸. 사진은 AI 가 주소를 지어낼 수 있어 넣지 않고, 관리자가 직접 넣는 칸은 SPOT_FIELDS
FIELDS = ("name_en", "name_ko", "say", "area", "district", "lat", "lng", "dramas", "story")
SPOT_FIELDS = (*FIELDS, "photo")
PHOTO_MAX_LEN = {"url": 500, "credit": 120, "license": 60}
DRAMA_MAX_LEN = {"title_en": 80, "title_ko": 40}
MAX_DRAMAS = 20  # 한 여행지에 붙일 수 있는 드라마 수


def check_spot(spot: dict) -> dict[str, str]:
    """잘못된 칸 → 코드(required · too_long · outside_jeju · invalid). 비었으면 통과."""
    errors: dict[str, str] = {}
    for f in REQUIRED:
        v = spot.get(f)
        if v is None or (isinstance(v, str) and not v.strip()):
            errors[f] = "required"
    for f, n in MAX_LEN.items():
        v = spot.get(f)
        if isinstance(v, str) and len(v.strip()) > n and f not in errors:
            errors[f] = "too_long"
    if "area" not in errors and spot.get("area") not in AREAS:
        errors["area"] = "invalid"
    lat, lng = spot.get("lat"), spot.get("lng")
    if "lat" not in errors and "lng" not in errors:
        if not on_jeju(lat, lng):
            # 어느 칸이 틀렸는지 모를 때는 둘 다 표시(화면이 두 칸 옆에 안내를 띄움)
            if not 33.1 < lat < 33.6:
                errors["lat"] = "outside_jeju"
            if not 126.1 < lng < 127.0:
                errors["lng"] = "outside_jeju"
    errors.update(check_photo(spot.get("photo")))
    return errors


def check_photo(photo) -> dict[str, str]:
    """사진 칸 검사. None 은 "사진 없음"이라 통과. 출처 · 근거가 빠진 사진은 받지 않음(저작권)."""
    if photo is None:
        return {}
    if not isinstance(photo, dict):
        return {"photo": "invalid"}
    errors: dict[str, str] = {}
    for f, n in PHOTO_MAX_LEN.items():
        v = photo.get(f)
        if not isinstance(v, str) or not v.strip():
            errors[f"photo.{f}"] = "required"
        elif len(v.strip()) > n:
            errors[f"photo.{f}"] = "too_long"
    url = photo.get("url")
    # http 는 https 웹 화면(섞인 내용) · iOS(ATS) 에서 막혀서 https 만
    if "photo.url" not in errors and not (url.startswith("https://") and len(url) > len("https://") and " " not in url):
        errors["photo.url"] = "invalid"
    return errors


def check_drama(d: dict) -> dict[str, str]:
    """드라마 이름 두 칸 검사. 코드는 여행지와 같음."""
    errors: dict[str, str] = {}
    for f, n in DRAMA_MAX_LEN.items():
        v = d.get(f)
        if v is None or not str(v).strip():
            errors[f] = "required"
        elif len(str(v).strip()) > n:
            errors[f] = "too_long"
    return errors


def check_drama_ids(ids, known: set[str]) -> str | None:
    """여행지에 붙일 드라마 id 들. 없는 id · 너무 많음은 invalid."""
    if not isinstance(ids, list) or len(ids) > MAX_DRAMAS or any(i not in known for i in ids):
        return "invalid"
    return None


def clean(spot: dict) -> dict:
    """앞뒤 공백을 지우고 소수점을 정리합니다(좌표 6자리 ≈ 10cm)."""
    out = {k: (v.strip() if isinstance(v, str) else v) for k, v in spot.items()}
    if isinstance(out.get("photo"), dict):
        # 사진은 세 칸만 남기고 공백을 지움(다른 칸이 저장되지 않게)
        out["photo"] = {f: (v.strip() if isinstance(v, str) else v) for f, v in out["photo"].items() if f in PHOTO_MAX_LEN}
    for f in ("lat", "lng"):
        if isinstance(out.get(f), float):
            out[f] = round(out[f], 6)
    return out


def slug(name: str) -> str:
    """영어 이름 → id. "Jeongbang Falls!" → "jeongbang-falls"."""
    s = re.sub(r"[^a-z0-9]+", "-", name.lower()).strip("-")
    return s[:60].strip("-")


def stop_for(lat: float, lng: float) -> dict:
    """좌표에서 가장 가까운 정류장. 관리자가 정류장 번호를 몰라도 실시간 버스가 나오게 서버가 채웁니다."""
    near = stops.nearest(lat, lng)
    return {
        "ids": near["ids"],
        "name_ko": near["name_ko"],
        "name_en": near["name_en"],
        "say": "",
        "lat": near["lat"],
        "lng": near["lng"],
        "walk_m": round(distance_m(near["lat"], near["lng"], lat, lng)),
        "note": None,
    }


# ── 커서: 속을 보지 말라는 뜻으로 base64url 로 감쌉니다(화면은 받은 그대로 돌려보냄) ──
class BadCursor(Exception):
    pass


def encode_cursor(value) -> str:
    return base64.urlsafe_b64encode(json.dumps(value, separators=(",", ":")).encode()).decode().rstrip("=")


def decode_cursor(cursor: str | None):
    if not cursor:
        return None
    try:
        return json.loads(base64.urlsafe_b64decode(cursor + "=" * (-len(cursor) % 4)))
    except ValueError:
        raise BadCursor() from None


def matches(q: str | None, *texts: str | None) -> bool:
    q = (q or "").strip().lower()
    return not q or any(q in (t or "").lower() for t in texts)


def page_by_id(
    rows: list[dict], q: str | None, after: str | None, limit: int, fields: tuple[str, ...] = ("name_en", "name_ko"),
    filters: dict | None = None,
) -> tuple[list[dict], str | None]:
    """id 순으로 after 다음부터 limit 개. 다음이 있으면 마지막 id 를 커서로. (메모리 저장소용, DB 는 같은 규칙을 쿼리로)
    filters = {칸: 값}(hidden · area). 값이 None 인 칸은 거르지 않습니다."""
    want = {k: v for k, v in (filters or {}).items() if v is not None}
    found = sorted(
        (r for r in rows if matches(q, r["id"], *(r.get(f) for f in fields)) and (after is None or r["id"] > after)
         and all(bool(r.get(k)) == v if k == "hidden" else r.get(k) == v for k, v in want.items())),
        key=lambda r: r["id"],
    )
    items = found[:limit]
    return items, (encode_cursor(items[-1]["id"]) if len(found) > limit else None)
