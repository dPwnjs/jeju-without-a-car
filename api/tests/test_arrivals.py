from services.arrivals import ArrivalsUnavailable, find_rows, to_bus

ROW_201 = {"ROUTE_NUM": "201", "PREDICT_TRAV_TM": "5", "REMAIN_STATION": "3", "ROUTE_SUB_NM": "서귀포버스터미널", "LOW_PLATE_TP": "1"}
ROW_600 = {"ROUTE_NUM": "600", "PREDICT_TRAV_TM": "12", "REMAIN_STATION": "6", "ROUTE_SUB_NM": "제주국제공항", "LOW_PLATE_TP": "0"}


def test_row_becomes_bus_with_english_destination():
    bus = to_bus(ROW_201)
    assert bus == {"route": "201", "minutes": 5, "stops_away": 3, "toward_ko": "서귀포버스터미널",
                   "toward_en": "Seogwipo Bus Terminal", "low_floor": True}


def test_seconds_are_turned_into_minutes():
    assert to_bus({"ROUTE_NUM": "1", "PREDICT_TRAV_TM": "300"})["minutes"] == 5


def test_rows_are_found_anywhere():
    assert find_rows({"a": {"b": [ROW_201]}}) == [ROW_201]
    assert find_rows({"nothing": 1}) == []


def test_both_sides_merged_and_sorted(client, use_bis):
    use_bis({"406001505": [ROW_600, ROW_201], "406001506": [ROW_201]})
    data = client.get("/arrivals", params={"stations": "406001505,406001506"}).json()
    assert [b["route"] for b in data["buses"]] == ["201", "600"]  # 같은 버스 한 번, 빨리 오는 순
    assert data["stations"] == ["406001505", "406001506"]


def test_no_buses(client, use_bis):
    use_bis({})
    assert client.get("/arrivals", params={"stations": "406001505"}).json()["buses"] == []


def test_server_down_gives_503(client, use_bis):
    def down(_):
        raise ArrivalsUnavailable("timeout")

    use_bis(fetch=down)
    assert client.get("/arrivals", params={"stations": "406001505"}).status_code == 503


def test_bad_station_ids(client, use_bis):
    use_bis({})
    assert client.get("/arrivals", params={"stations": "abc"}).status_code == 400
    assert client.get("/arrivals", params={"stations": "1,2,3,4,5"}).status_code == 400
