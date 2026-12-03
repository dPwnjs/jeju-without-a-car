# 구조와 설계

## 층

```
web/src/app/page.tsx         화면 조립 (지도 · 카드 · 안내)
  └ components/              JejuMap, PlaceCard, LiveBuses, SetupGuide, DriverScreen, States
  └ hooks/                   usePlaces, useMyLocation, useArrivals   ← 불러오기 · 상태
      └ lib/api.ts           서버와 통하는 유일한 문
  └ lib/*.ts                 순수 함수 (거리, 축척, 보기 범위, 이름표 겹침, 문구) — 테스트 있음

app/lib/screens/             화면 (Map · Places · Naver Map 탭, 상세, 택시)   ← web 과 같은 내용을 탭으로 나눔
  └ widgets/                 JejuMap(CustomPainter), PlaceCard, LiveBuses, FilterChips
  └ controllers/             places · location · arrivals   ← 불러오기 · 상태 (web 의 hooks)
      └ api/api_client.dart  서버와 통하는 유일한 문
  └ lib/*.dart               순수 함수 (web 의 lib/*.ts 와 같은 공식 · 같은 테스트)

api/main.py
  └ routers/                 places · stops · system   ← 주소: 받아 넘기고 돌려주기만
      └ services/            places · stops · arrivals · geo · i18n   ← 일
          └ data/            places.json · stops.json · i18n/<lang>.json  ← 미리 고쳐 둔 자료 (번역은 언어마다 파일 하나)
  └ deps.py                  바깥 서버를 부르는 함수 주입 (테스트에서 가짜로)
  └ tools/build_stops.py     공공데이터 → data/stops.json
```

## 자료가 흐르는 길

1. 화면이 열리면 `usePlaces` → `GET /places` 로 26곳을 한 번 받습니다. 필터(지역·드라마)는 화면에서 거릅니다(26곳이라 서버를 다시 부를 필요가 없음).
2. **Show my location** → 폰 위치 → 제주 안이면 `GET /stops/nearest` → 그 정류장의 `GET /arrivals`.
3. 카드의 **Live buses** → `GET /arrivals?stations=<길 양쪽 번호>`. 서버가 제주 버스정보시스템을 정류장마다 부르고, 합치고, 정렬하고, 종점 이름을 영어로 바꿉니다.

## 왜 이렇게

- **실시간 버스를 서버가 대신 부르는 이유**: 제주 버스정보 서버는 http 이고 다른 사이트에서 부르는 것(CORS)을 허락하지 않아, https 웹 화면이 직접 부르면 브라우저가 막습니다. 응답 모양이 바뀌어도 서버 한 곳만 고치면 됩니다.
- **DB 대신 JSON 파일**: 여행지 26곳과 정류장 4,079곳은 사용자마다 바뀌지 않는 읽기 전용 자료입니다. 로그인·찜 같은 사용자 자료가 생기면 그때 Supabase 를 붙입니다.
- **지도를 직접 그린 이유**: 지도 타일 서비스 없이 해안선만 SVG 로 그려 가볍고 키가 필요 없습니다. 실제 길찾기는 네이버 지도로 넘기는 것이 이 서비스의 목적이라 도로가 없어도 됩니다.

## 테스트

| 어디 | 무엇 | 명령 |
|---|---|---|
| `api/tests/` | 주소 응답, 필터, 가까운 정류장, 도착 정보 합치기·정렬·영어 이름, 서버 고장 시 503 | `pytest` |
| `web/src/lib/*.test.ts` | 거리 공식(서버와 같은 값), 축척 막대, 보기 범위, 이름표 겹침, 문구 | `npm test` |
| `app/test/` | web 과 같은 순수 함수 시험 + api_client(가짜 서버) · 컨트롤러 · 화면 흐름(위젯) | `flutter test` |

바깥 서버(제주 BIS)는 테스트에서 부르지 않고 `deps.get_station_fetcher` 를 가짜로 바꿉니다.
