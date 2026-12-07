def test_all_36_places(client):
    items = client.get("/places").json()["items"]
    assert len(items) == 36
    assert len({p["id"] for p in items}) == 36  # id 가 겹치지 않음


def test_every_place_has_a_stop_with_ids(client):
    for p in client.get("/places").json()["items"]:
        assert p["stop"]["ids"], p["id"]
        assert p["stop"]["name_ko"]
        # 걸어갈 거리 아니면 안내 문구 중 하나는 있어야 화면이 비지 않습니다
        assert p["stop"]["walk_m"] is not None or p["stop"]["note"], p["id"]


def test_filter_by_area_and_drama(client):
    seogwipo = client.get("/places", params={"area": "seogwipo"}).json()["items"]
    assert seogwipo and all(p["area"] == "seogwipo" for p in seogwipo)
    drama = client.get("/places", params={"drama": "true"}).json()["items"]
    assert drama and all(p["drama"] and p["dramas"] for p in drama)  # 옛 앱이 쓰는 drama=true 도 그대로


def test_dramas_list_and_filter_by_drama(client):
    items = client.get("/dramas", params={"lang": "ja"}).json()["items"]
    assert items == [{"id": "our-blues", "title": "私たちのブルース", "title_ko": "우리들의 블루스", "places": 9},
                     {"id": "when-life-gives-you-tangerines", "title": "おつかれさま", "title_ko": "폭싹 속았수다", "places": 8},
                     {"id": "the-remarried-empress", "title": "再婚承認を要求します", "title_ko": "재혼황후", "places": 4}]
    assert client.get("/dramas", params={"lang": "id"}).json()["items"][1]["title"] == "When Life Gives You Tangerines"
    only = client.get("/places", params={"drama_id": "when-life-gives-you-tangerines"}).json()["items"]
    assert len(only) == 8 and all("when-life-gives-you-tangerines" in p["dramas"] for p in only)
    assert client.get("/places", params={"drama_id": "nope"}).json()["items"] == []


def test_remarried_empress_spots(client):
    """재혼황후 제주 촬영지 4곳(서울신문 2026-11-23, 제주콘텐츠진흥원 자료): 정류장 · 걷는 거리가 붙어 있어야 함."""
    only = client.get("/places", params={"drama_id": "the-remarried-empress"}).json()["items"]
    assert {p["id"] for p in only} == {"jeju-stone-park", "mulyeongari-oreum", "sanghyowon", "sky-water-show"}
    assert all(p["stop"]["ids"] and 0 < p["stop"]["walk_m"] < 1000 for p in only)


def test_our_blues_spots(client):
    """우리들의 블루스 촬영지(중앙일보 2022-05-19 GO로케 외): 새 6곳 + 원래 있던 3곳. 섬 두 곳은 정류장 대신 배 안내."""
    only = {p["id"]: p for p in client.get("/places", params={"drama_id": "our-blues"}).json()["items"]}
    assert set(only) == {"goseong-market", "seongsan-port", "gapado-island", "biyangdo-island", "sinchang-windmill-road",
                         "geumneung-beach", "olle-market", "woljeong-beach", "seongsan-ilchulbong"}
    for pid, p in only.items():
        assert p["stop"]["ids"]
        if pid in ("gapado-island", "biyangdo-island"):
            assert p["stop"]["walk_m"] is None and "ferry" in p["stop"]["note"]
        else:
            assert p["stop"]["walk_m"] is not None and p["stop"]["walk_m"] < 1100


def test_bad_area_is_rejected(client):
    assert client.get("/places", params={"area": "busan"}).status_code == 422


def test_one_place(client):
    assert client.get("/places/jeongbang-falls").json()["name_ko"] == "정방폭포"
    assert client.get("/places/nowhere").status_code == 404
