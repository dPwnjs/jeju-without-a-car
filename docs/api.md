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

## 제주 버스정보시스템 원본 응답 ⏳

`api/services/arrivals.py` 가 부르는 곳: `http://bus.jeju.go.kr/api/searchArrivalInfoList.do?station_id=<번호>` (키 없음)

원본의 감싼 구조와 항목 이름이 공개 문서로 확인되지 않아, 이름 후보 여러 개로 찾습니다(`KEYS`).
**배포 후** `/arrivals/raw?station=406001505` 를 열어 실제 항목 이름을 확인하고 여기 적은 뒤,
`KEYS` 의 각 목록 맨 앞으로 옮기고 그 응답을 `tests/test_arrivals.py` 에 실제 예시로 넣습니다.
