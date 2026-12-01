from services.geo import distance_m
from services.stops import english_name


def test_distance_formula():
    # 제주시청 ↔ 서귀포시청 직선 약 27km
    assert 26_000 < distance_m(33.4996, 126.5312, 33.2541, 126.5600) < 29_000


def test_nearest_stop_near_jeju_bank_seogwipo(client):
    stop = client.get("/stops/nearest", params={"lat": 33.2475, "lng": 126.5640}).json()
    assert stop["name_ko"] == "제주은행"
    assert stop["name_en"] == "Jeju Bank"
    assert stop["distance_m"] < 150
    assert stop["ids"]


def test_nearest_stop_outside_jeju(client):
    assert client.get("/stops/nearest", params={"lat": 37.56, "lng": 126.97}).status_code == 404


def test_english_names():
    assert english_name("서복전시관") == "Seobok Exhibition"
    assert english_name("제주국제공항") == "Jeju International Airport"  # 정류장 이름이 아닌 종점
    assert english_name("없는정류장") is None
