# API 명세

서버 주소: 로컬 `http://localhost:8000` · 배포 `https://<서버 프로젝트>.vercel.app`
모양의 기준은 `api/schemas.py`, 화면 쪽은 `web/src/lib/types.ts` 입니다. 바꿀 때는 이 문서부터 고칩니다.

| 주소 | 하는 일 |
|---|---|
| `GET /health` | 서버가 켜져 있는지 `{"status":"ok"}` |
| `GET /status` | 여행지 수, 정류장 수, 버스정보 서버 주소 |
| `GET /places?area=jeju\|seogwipo&drama=true` | 여행지 목록 `{"items": [Place]}` (조건은 모두 선택) |
| `GET /places/{id}` | 여행지 하나. 없으면 404 |
| `GET /stops/nearest?lat=&lng=` | 가장 가까운 정류장 `NearStop`. 제주 밖이면 404 |
| `GET /arrivals?stations=id1,id2` | 정류장(최대 4곳)의 실시간 버스를 합쳐서 `Arrivals`. 버스정보 서버가 안 되면 503 |
| `GET /arrivals/raw?station=id` | 버스정보 서버의 원본 응답 그대로 (항목 이름 확인용, 문서 화면에는 숨김) |

## Place

```json
{
  "id": "jeongbang-falls", "name_en": "Jeongbang Falls", "name_ko": "정방폭포", "say": "jung-bang pok-po",
  "area": "seogwipo", "district": "Seogwipo City", "lat": 33.2448, "lng": 126.5719, "drama": false,
  "story": "One of the few waterfalls in Asia that drops straight into the sea. …",
  "stop": {
    "ids": ["406001505", "406001506", "406001747"], "name_ko": "서복전시관", "name_en": "Seobok Exhibition",
    "say": "suh-bok-jun-si-gwan", "lat": 33.24502, "lng": 126.57044, "walk_m": 138, "note": null
  }
}
```

- `stop.ids`: 같은 이름으로 250m 안에 있는 정류장(길 양쪽). 실시간 버스는 이 번호들로 묻습니다.
- `stop.walk_m`: 정류장 → 여행지 직선 거리. 배를 타야 하는 우도는 없고 `note` 에 안내가 있습니다.

## NearStop

```json
{ "ids": ["406000325"], "name_ko": "제주은행", "name_en": "Jeju Bank", "lat": 33.24808, "lng": 126.56356, "distance_m": 76 }
```

## Arrivals

```json
{
  "stations": ["406001505", "406001506"], "updated": "2026-12-01T06:46:00+00:00",
  "buses": [
    { "route": "201", "minutes": 4, "stops_away": 2, "toward_ko": "서귀포버스터미널",
      "toward_en": "Seogwipo Bus Terminal", "low_floor": true }
  ]
}
```

- 빨리 오는 순. 길 양쪽 정류장의 같은 버스는 한 번만.
- `minutes` 를 모르면 `null` (화면은 "On its way").
- `toward_en` 은 정류장 공식 영어 이름표로 바꾼 것. 모르면 `null`.
- Vercel 이 15초 동안 같은 답을 돌려줍니다(`Cache-Control: s-maxage=15`).

## 제주 버스정보시스템 원본 응답 ✅

`api/services/arrivals.py` 가 부르는 곳: `http://bus.jeju.go.kr/api/searchArrivalInfoList.do?station_id=<번호>` (키 없음)

2026-12-02 실제 응답으로 확인(서귀포 제주은행 `406000325`). **감싼 것 없이 목록 하나**가 오고, 숫자 항목은 숫자로 옵니다.

```json
[
  { "ARRV_STATION_ID": 406000325, "ROUTE_NUM": "510", "ROUTE_SUB_NM": "제주국제컨벤션센터",
    "PREDICT_TRAV_TM": 6, "REMAIN_STATION": 4, "LOW_PLATE_TP": "Y",
    "ROUTE_ID": 406151002, "VH_ID": 7997556, "PLATE_NO": "제주79자7556",
    "CURR_STATION_ID": 406000329, "CURR_STATION_NM": "중앙로터리" }
]
```

| 우리 항목 | 원본 항목 | 메모 |
|---|---|---|
| `route` | `ROUTE_NUM` | |
| `minutes` | `PREDICT_TRAV_TM` | 분 단위 |
| `stops_away` | `REMAIN_STATION` | |
| `toward_ko` | `ROUTE_SUB_NM` | 이 버스가 가는 쪽(종점 · 주요 경유지) |
| `low_floor` | `LOW_PLATE_TP` | `"Y"` / `"N"` |

모두 `KEYS` 각 목록의 맨 앞 이름과 같습니다. 이 응답은 `tests/test_arrivals.py` 의 `REAL_ROWS` 로 넣어 두었습니다.

**https 인증서**: http 로 불러도 https 로 넘겨 주는데(302), 그쪽 서버가 중간 인증서(Sectigo … CA DV R36)를 빠뜨리고 보냅니다.
Python 은 빠진 인증서를 스스로 받아 오지 않아 검증에 실패하므로 `api/certs/sectigo-dv-r36.pem` 을 믿을 목록에 더해 둡니다(검증은 켠 채).
그쪽이 인증서를 바꿔 다시 503 `CERTIFICATE_VERIFY_FAILED` 가 나면 [배포 문서](deploy.md)의 "막힐 때" 를 보세요.
