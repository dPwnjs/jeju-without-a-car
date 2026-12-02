"""실시간 버스 도착: 제주 버스정보시스템(BIS) 오픈 API → 우리 모양.

- 키가 필요 없는 공개 API 입니다. 화면(브라우저)이 직접 부르면 보안 규칙(CORS·http)에 막혀서 서버가 대신 부릅니다.
- 응답의 감싼 구조와 항목 이름이 공개 문서에 분명하지 않아, 항목 이름 후보를 여러 개 두고 찾습니다.
  실제 응답으로 확인한 이름은 docs/api.md 에 적고, 여기 후보 목록 맨 앞으로 옮깁니다.
"""

import ssl
from datetime import datetime, timezone
from pathlib import Path

import certifi
import httpx

from config import settings
from services.stops import english_name

ARRIVAL_PATH = "/searchArrivalInfoList.do"

# bus.jeju.go.kr 가 빠뜨리는 중간 인증서. 이유는 파일 머리말에 있습니다.
EXTRA_CA = Path(__file__).parent.parent / "certs" / "sectigo-dv-r36.pem"


def bus_ssl_context() -> ssl.SSLContext:
    """평소 믿는 루트 인증서(certifi) + 버스정보 서버가 빠뜨린 중간 인증서.

    검증을 끄는(verify=False) 대신 빠진 한 장만 채웁니다. 다른 사이트 인증서는 지금과 똑같이 검사됩니다.
    """
    context = ssl.create_default_context(cafile=certifi.where())
    context.load_verify_locations(cafile=EXTRA_CA)
    return context


# http 주소로 불러도 https 로 넘겨 주므로(302) 넘어간 곳의 인증서 검사에 위 묶음을 씁니다.
_http = httpx.Client(timeout=8, follow_redirects=True, verify=bus_ssl_context())

KEYS = {
    "route": ["ROUTE_NUM", "ROUTE_NO", "ROUTE_NM", "ROUTE_NAME"],
    "minutes": ["PREDICT_TRAV_TM", "PREDICT_TM", "ARRV_PREDICT_TM", "REMAIN_TM", "REMAIN_TIME", "ARR_TIME"],
    "stops": ["REMAIN_STATION", "REMAIN_STATION_CNT", "REMAIN_STN_CNT", "REMAIN_STOP"],
    "toward": ["ROUTE_SUB_NM", "DEST_NM", "DESTINATION", "END_STATION_NM", "LAST_STATION_NM", "DIR_NM"],
    "low": ["LOW_PLATE_TP", "LOW_FLOOR", "LOW_PLATE_YN"],
}


class ArrivalsUnavailable(Exception):
    """버스정보 서버가 응답하지 않거나 읽을 수 없는 응답을 줄 때."""


def pick(row: dict, names: list[str]):
    """후보 이름 중 값이 있는 첫 항목 (대소문자 무시)."""
    lower = {str(k).lower(): v for k, v in row.items()}
    for name in names:
        value = lower.get(name.lower())
        if value not in (None, ""):
            return value
    return None


def find_rows(node, depth: int = 0) -> list[dict]:
    """응답 어디에 있든 첫 번째 '객체 목록'을 찾습니다."""
    if depth > 6:
        return []
    if isinstance(node, list):
        if node and isinstance(node[0], dict):
            return node
        for item in node:
            rows = find_rows(item, depth + 1)
            if rows:
                return rows
    elif isinstance(node, dict):
        for value in node.values():
            rows = find_rows(value, depth + 1)
            if rows:
                return rows
    return []


def _int(value) -> int | None:
    try:
        return int(float(value))
    except (TypeError, ValueError):
        return None


def to_bus(row: dict) -> dict:
    minutes = _int(pick(row, KEYS["minutes"]))
    if minutes is not None and minutes > 180:  # 초 단위로 온 값
        minutes = round(minutes / 60)
    toward = pick(row, KEYS["toward"])
    low = pick(row, KEYS["low"])
    return {
        "route": None if pick(row, KEYS["route"]) is None else str(pick(row, KEYS["route"])),
        "minutes": minutes,
        "stops_away": _int(pick(row, KEYS["stops"])),
        "toward_ko": toward,
        "toward_en": english_name(toward),
        "low_floor": low not in (None, "", "0", 0, "N", "n"),
    }


def merge(buses: list[dict]) -> list[dict]:
    """길 양쪽 정류장의 결과를 합치고 같은 버스는 한 번만, 빨리 오는 순으로."""
    seen, out = set(), []
    for bus in buses:
        key = (bus["route"], bus["minutes"], bus["toward_ko"])
        if key in seen or (bus["route"] is None and bus["minutes"] is None):
            continue
        seen.add(key)
        out.append(bus)
    return sorted(out, key=lambda b: 999 if b["minutes"] is None else b["minutes"])


def fetch_station(station_id: str) -> dict:
    """정류장 한 곳의 원본 응답(JSON)."""
    try:
        response = _http.get(settings.bus_api_base + ARRIVAL_PATH, params={"station_id": station_id})
        response.raise_for_status()
        return response.json()
    except (httpx.HTTPError, ValueError) as error:
        raise ArrivalsUnavailable(str(error)) from error


def get_arrivals(station_ids: list[str], fetch=fetch_station) -> dict:
    """정류장 여러 곳(보통 길 양쪽 두 곳)의 도착 정보를 합쳐 돌려줍니다."""
    buses = []
    for station_id in station_ids:
        buses += [to_bus(row) for row in find_rows(fetch(station_id))]
    return {
        "stations": station_ids,
        "updated": datetime.now(timezone.utc).isoformat(timespec="seconds"),
        "buses": merge(buses),
    }
