def test_all_26_places(client):
    items = client.get("/places").json()["items"]
    assert len(items) == 26
    assert len({p["id"] for p in items}) == 26  # id 가 겹치지 않음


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
    assert drama and all(p["drama"] for p in drama)


def test_bad_area_is_rejected(client):
    assert client.get("/places", params={"area": "busan"}).status_code == 422


def test_one_place(client):
    assert client.get("/places/jeongbang-falls").json()["name_ko"] == "정방폭포"
    assert client.get("/places/nowhere").status_code == 404
