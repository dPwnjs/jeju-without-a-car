# API 명세

서버 주소: 로컬 `http://localhost:8000` · 배포 `https://<서버 프로젝트>.vercel.app`
모양의 기준은 `api/schemas.py`, 화면 쪽은 `web/src/lib/types.ts` 입니다. 바꿀 때는 이 문서부터 고칩니다.

| 주소 | 하는 일 |
|---|---|
| `GET /health` | 서버가 켜져 있는지 `{"status":"ok"}` |
| `GET /status` | 여행지 수, 정류장 수, 버스정보 서버 주소 |
| `GET /places?area=jeju\|seogwipo&drama=true&lang=` | 여행지 목록 `{"items": [Place]}` (조건은 모두 선택) |
| `GET /places/{id}?lang=` | 여행지 하나. 없으면 404 |
| `GET /stops/nearest?lat=&lng=&lang=` | 가장 가까운 정류장 `NearStop`. 제주 밖이면 404 |
| `GET /arrivals?stations=id1,id2` | 정류장(최대 4곳)의 실시간 버스를 합쳐서 `Arrivals`. 버스정보 서버가 안 되면 503 |
| `GET /arrivals/raw?station=id` | 버스정보 서버의 원본 응답 그대로 (항목 이름 확인용, 문서 화면에는 숨김) |
| `POST /chat` | 챗봇 대화 `ChatRequest` → `{"response": ""}`. 아래 [챗봇](#챗봇-post-chat) |

## 언어 (`lang`)

`en`(기본) · `ko` · `ja` · `zh-Hans` · `zh-Hant` · `ru` · `ar` · `id` · `hi` · `mn` 중 하나. 웹 `lib/i18n.ts` · 앱 `lib/i18n.dart` 의 목록과 같습니다.

- **응답 모양은 그대로**이고, 아래 칸에 그 언어 글이 들어갑니다. 화면이 바뀌지 않아도 되게 칸 이름(`name_en` 등)은 그대로 둡니다.
  - `Place`: `name_en` · `say` · `district` · `story` · `stop.name_en` · `stop.say` · `stop.note`
  - `NearStop`: `name_en` (번역해 둔 정류장일 때만 — 여행지의 정류장들)
- `name_ko` · `stop.name_ko` 는 언제나 한국어입니다(기사님께 보여 주거나 지도에서 찾을 때 씀).
- `say`(읽는 법)는 일본어만 가타카나, 나머지 언어는 영어와 같은 로마자입니다.
- 모르는 언어 값이나 번역이 없는 칸은 **영어**로 나갑니다(오류 아님). 그래서 번역을 조금씩 채워도 화면이 비지 않습니다.
- `Arrivals.toward_en`(버스 가는 쪽)은 아직 번역하지 않습니다(공식 영어 이름).
- 번역 자료: `api/data/i18n/<lang>.json` ([데이터 문서](data.md)).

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

## 챗봇 (`POST /chat`)

```json
{ "message": "Which places can I reach by bus?", "lang": "en",
  "history": [ { "role": "user", "content": "Hi" }, { "role": "model", "content": "Hello!" } ] }
```

- `message`: 1~500자. `history`: 앞 대화 최대 10개, `role` 은 `user` · `model`, 한 개 2000자까지. 넘으면 422.
- `lang` 은 위 [언어](#언어-lang) 목록. 모르는 값은 영어로 답합니다.
- 서버가 Gemini(`generateContent` REST)를 부릅니다. 키는 서버 환경변수 `GEMINI_API_KEY`, 모델은 `GEMINI_MODEL`(기본 `gemini-3.5-flash-lite` — 2.5 flash 는 새 사용자에게 닫힘, 3.5 flash 는 무료 한도 없음. 2026-12-04 확인). 대화는 서버에 저장하지 않습니다.
- 성공 200 `{"response": "…"}`. 실패는 상태 번호와 정해진 `detail` 만 돌려주고, Gemini 의 오류 원문은 화면에 보내지 않습니다(키 · 내부 정보가 섞일 수 있어서). 화면은 번호를 보고 그 언어 문구를 띄웁니다.

| 상태 | `detail` | 뜻 |
|---|---|---|
| 503 | `chat_unavailable` | 서버에 키가 없음 |
| 429 | `chat_busy` | Gemini 사용 한도를 넘음. 잠시 뒤 다시 |
| 502 | `chat_failed` | Gemini 가 오류 · 빈 답 · 시간 초과 |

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
