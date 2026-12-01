"""거리 계산. 화면과 서버가 같은 값을 쓰도록 공식 하나만 둡니다."""

from math import asin, cos, radians, sin, sqrt

EARTH_M = 6_371_000


def distance_m(lat1: float, lng1: float, lat2: float, lng2: float) -> float:
    """두 점 사이의 직선 거리(m). 하버사인 공식."""
    h = sin(radians(lat2 - lat1) / 2) ** 2 + cos(radians(lat1)) * cos(radians(lat2)) * sin(radians(lng2 - lng1) / 2) ** 2
    return 2 * EARTH_M * asin(sqrt(h))


def on_jeju(lat: float, lng: float) -> bool:
    """제주 본섬과 우도 근처인지 (지도와 '가까운 정류장'이 의미 있는 범위)."""
    return 33.1 < lat < 33.6 and 126.1 < lng < 127.0
