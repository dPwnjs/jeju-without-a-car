from services.arrivals import ArrivalsUnavailable, find_rows, to_bus

ROW_201 = {"ROUTE_NUM": "201", "PREDICT_TRAV_TM": "5", "REMAIN_STATION": "3", "ROUTE_SUB_NM": "서귀포버스터미널", "LOW_PLATE_TP": "1"}
ROW_600 = {"ROUTE_NUM": "600", "PREDICT_TRAV_TM": "12", "REMAIN_STATION": "6", "ROUTE_SUB_NM": "제주국제공항", "LOW_PLATE_TP": "0"}


# 실제 응답에서 그대로 옮긴 행 (2026-12-02, 서귀포 제주은행 406000325). 감싼 것 없이 목록 하나가 옵니다.
REAL_ROWS = [
    {"ARRV_STATION_ID": 406000325, "ROUTE_SUB_NM": "제주국제컨벤션센터", "VH_ID": 7997556, "ROUTE_ID": 406151002,
     "ROUTE_NUM": "510", "PLATE_NO": "제주79자7556", "CURR_STATION_ID": 406000329, "PREDICT_TRAV_TM": 6,
     "REMAIN_STATION": 4, "CURR_STATION_NM": "중앙로터리", "LOW_PLATE_TP": "Y"},
    {"ARRV_STATION_ID": 406000325, "ROUTE_SUB_NM": "강창학종합경기장", "VH_ID": 7983212, "ROUTE_ID": 406264302,
     "ROUTE_NUM": "643", "PLATE_NO": "제주79아3212", "CURR_STATION_ID": 406000153, "PREDICT_TRAV_TM": 7,
     "REMAIN_STATION": 5, "CURR_STATION_NM": "서귀중앙여자중학교", "LOW_PLATE_TP": "N"},
]


def test_real_response_shape():
    """실제 응답: 맨 바깥이 목록, 숫자는 숫자로, 저상버스는 Y/N."""
    from services.arrivals import get_arrivals

    data = get_arrivals(["406000325"], fetch=lambda _: REAL_ROWS)
    assert data["buses"] == [
        {"route": "510", "minutes": 6, "stops_away": 4, "toward_ko": "제주국제컨벤션센터",
         "toward_en": "Jeju International Convention Center", "low_floor": True},
        {"route": "643", "minutes": 7, "stops_away": 5, "toward_ko": "강창학종합경기장",
         "toward_en": "Kang Chang Hak Stadium", "low_floor": False},
    ]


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


# ── 버스정보 서버 인증서 ──
# bus.jeju.go.kr 가 중간 인증서를 빠뜨려 배포 서버에서 늘 503 이던 것을 고친 부분입니다(certs/ 머리말).

def _common_name(cert: dict) -> str:
    return dict(pair for rdn in cert["subject"] for pair in rdn).get("commonName", "")


def test_bus_ssl_context_still_verifies():
    """빠진 인증서를 채웠을 뿐 검증은 꺼지지 않아야 합니다."""
    import ssl

    from services.arrivals import bus_ssl_context

    context = bus_ssl_context()
    assert context.verify_mode == ssl.CERT_REQUIRED
    assert context.check_hostname is True


def test_missing_intermediate_is_bundled_and_not_expired():
    """중간 인증서가 실제로 실렸는지, 그리고 아직 유효한지 (2036-03 에 이 테스트가 먼저 알려 줌)."""
    import ssl
    import time

    from services.arrivals import bus_ssl_context

    certs = [c for c in bus_ssl_context().get_ca_certs() if _common_name(c) == "Sectigo Public Server Authentication CA DV R36"]
    assert len(certs) == 1
    assert ssl.cert_time_to_seconds(certs[0]["notAfter"]) > time.time()
