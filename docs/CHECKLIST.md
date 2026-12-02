# 체크리스트

✅ 확인함 · ⏳ 아직 (이유)

## 서버 (api)

| 항목 | 상태 | 어떻게 |
|---|---|---|
| 여행지 26곳, 지역·드라마 필터, 없는 id 404 | ✅ | pytest |
| 가까운 정류장 (서귀포 제주은행 80m), 제주 밖 404 | ✅ | pytest + uvicorn 실제 응답 |
| 도착 정보 합치기 · 같은 버스 한 번 · 빠른 순 · 종점 영어 이름 | ✅ | pytest (가짜 응답) |
| 버스정보 서버 고장 → 503 | ✅ | pytest |
| 제주 버스정보시스템 실제 응답 | ✅ 고침 | 배포 후 503 `CERTIFICATE_VERIFY_FAILED` 였음 — bus.jeju.go.kr 가 https 로 넘기는데 중간 인증서(Sectigo DV R36)를 빠뜨림. `api/certs/` 에 그 한 장을 더해 검증은 켠 채 해결. 배포 서버 `/arrivals?stations=405000292,406000325` 200 (510번 3분 등), 웹 주소 Origin 으로 CORS 헤더 확인. 실제 응답 모양은 docs/api.md |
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
