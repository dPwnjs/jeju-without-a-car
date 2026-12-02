# 체크리스트

✅ 확인함 · ⏳ 아직 (이유)

## 서버 (api)

| 항목 | 상태 | 어떻게 |
|---|---|---|
| 여행지 26곳, 지역·드라마 필터, 없는 id 404 | ✅ | pytest |
| 가까운 정류장 (서귀포 제주은행 80m), 제주 밖 404 | ✅ | pytest + uvicorn 실제 응답 |
| 도착 정보 합치기 · 같은 버스 한 번 · 빠른 순 · 종점 영어 이름 | ✅ | pytest (가짜 응답) |
| 버스정보 서버 고장 → 503 | ✅ | pytest |
| 제주 버스정보시스템 실제 응답 | ⏳ | 배포 후 `/arrivals/raw` 가 503 `CERTIFICATE_VERIFY_FAILED`. bus.jeju.go.kr 가 https 로 넘기는데 중간 인증서를 안 보내서 검증 실패. 인증서 묶음을 더하는 등 고쳐야 함 |
| Vercel 배포 | ✅ | 서버 `jeju-without-a-car-ppc4.vercel.app` (`/status` places 26 · stops 4,079), 웹 `jeju-without-a-car.vercel.app` (Root `web`, `NEXT_PUBLIC_API_URL` · `ALLOWED_ORIGINS` 연결, CORS 헤더 확인) |

## 웹 (web)

| 항목 | 상태 | 어떻게 |
|---|---|---|
| lint · typecheck · test(16개) · build | ✅ | npm 명령 |
| 서버와 함께 켜서: 카드 26개, 서귀포 필터 12개 | ✅ | Playwright (390×844) |
| 내 위치 → 가까운 정류장 · 그 정류장 실시간 버스 | ✅ | Playwright 위치 흉내 + 가짜 도착 응답 |
| Live buses 오류 상태 문구 | ✅ | 실제 서버 503 |
| Show on map → 지도 확대, 정류장 표시 | ✅ | 화면 캡처 |
| 실제 폰(iOS·Android)에서 위치 허용 | ⏳ | 배포 후 확인 |
| 어두운 화면 | ⏳ | 토큰만 넣음, 화면으로 확인 전 |

## 앱 (app, Flutter)

샘플 앱(jeju-hanbakwi `main` 의 `app/`)의 뼈대를 가져와 web 화면을 옮겼습니다. 브랜치 `my-jeju`.

| 항목 | 상태 | 어떻게 |
|---|---|---|
| flutter analyze · flutter test(49개) | ✅ | 순수 함수(web 테스트와 같은 경우) · api_client(가짜 서버) · 컨트롤러 · 화면 흐름 |
| 서버와 함께 켜서: 26곳, 지도 · 필터 · 카드 · 읽는 법 | ✅ | `flutter build web` + 로컬 uvicorn, 크롬 390×844 캡처 |
| 내 위치(서귀포 흉내) → 가까운 정류장 Jeju Bank · 가까운 곳 · 지도 이동 | ✅ | 크롬 위치 흉내 캡처 |
| Show on map → 지도 탭, 확대, 이름표 · 걷는 길 · 요약 카드 | ✅ | 캡처 + 위젯 테스트 |
| 실시간 버스 오류 문구(실제 서버 503) | ✅ | 캡처. 정상 목록은 위젯 테스트(가짜 응답)로만 확인 |
| 서버가 꺼져 있을 때 Try again | ✅ | 위젯 테스트 |
| 어두운 화면 | ✅ | 크롬 prefers-color-scheme: dark 캡처 |
| 안드로이드 에뮬레이터 · 실제 폰(위치 권한, 네이버 지도 앱으로 넘기기) | ⏳ | 이 PC 에 에뮬레이터가 없어 크롬으로만 확인 |
| 지도 두 손가락 확대 · 끌기 손맛 | ⏳ | 마우스 휠 · 버튼만 확인. 터치는 실제 폰에서 |
| 배포 서버(`API_URL` = vercel 주소)로 실행 | ⏳ | 로컬 서버로만 확인 |
