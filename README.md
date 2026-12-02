# Jeju Without a Car · 제주 뚜벅이 가이드

차 없이 제주를 여행하는 **영어권 외국인**이 네이버 지도로 길을 찾고, 내릴 정류장과 실시간 버스를 확인하게 돕는 웹 서비스.
함께공 기업 과제 "해외에서 한국 여행을 준비하는 외국인이 제주와 서귀포를 더 쉽게 알게 하려면?"에 대한 결과물입니다.

```
[web  Next.js] ──┐
[app  Flutter] ──┴→ [api  FastAPI] ───┬─ data/places.json   여행지 26곳 (이야기 · 읽는 법 · 내릴 정류장)
                                      ├─ data/stops.json    정류장 4,079곳 (위치 · 공식 영어 이름)
                                      └─ 제주 버스정보시스템  실시간 도착 (키 없음)

[api/tools/build_stops.py]  공공데이터포털 파일 2개 → 우리 기준으로 합치기 → data/stops.json
```

| 폴더 | 내용 |
|---|---|
| `web/` | 화면 (Next.js, Tailwind) — 지도, 여행지 카드, 네이버 지도 세팅 안내 |
| `app/` | 앱 (Flutter) — web 화면을 옮긴 것. 안드로이드 · 크롬. [app/README](app/README.md) |
| `api/` | 서버 (FastAPI) · 데이터 만드는 도구 · 테스트 |
| `docs/` | 문서 (아래 표) |

## 무엇을 하나

- **지도**: 제주 해안선 위에 여행지 26곳. 확대·축소, 축척 막대, 내 위치(파란 점), 내릴 정류장과 걷는 길(점선)
- **여행지 카드**: 영어 이름 · 한국어 이름과 읽는 법(oo-do) · 짧은 이야기 · 드라마 촬영지 표시
- **내릴 정류장**: 공식 영어 이름 · 걷는 거리와 시간 · 🟢 실시간 버스(몇 분 뒤, 몇 정거장 전, 어디 방면)
- **지도 앱으로 넘기기**: 네이버 지도 · 카카오맵에서 바로 열기, 한국어 이름 복사, 택시 기사님께 보여 줄 큰 글씨 화면
- **내 위치**: 가까운 순 정렬, 가장 가까운 정류장과 그 정류장의 실시간 버스

## 문서

| 문서 | 내용 |
|---|---|
| [구조와 설계](docs/architecture.md) | 층 나누기, 자료가 흐르는 길, 테스트 |
| [API 명세](docs/api.md) | 서버 주소와 응답 모양 (웹이 쓰는 약속) |
| [데이터](docs/data.md) | 정류장 파일 합치는 방법, 여행지 고르기, 출처와 한계 |
| [배포 안내](docs/deploy.md) | Vercel 에 서버·웹 두 프로젝트로 올리는 순서 |
| [체크리스트](docs/CHECKLIST.md) | 무엇을 확인했고 무엇이 남았는지 |

## 지키는 규칙

1. 화면(web)은 외부 API 를 직접 부르지 않고 **반드시 서버(api)를 거칩니다.** (제주 버스정보 서버는 브라우저에서 직접 부르면 CORS·http 문제로 막힘)
2. 외부 데이터는 미리 받아 **우리 기준으로 고쳐 `api/data/` 에** 둡니다.
3. 비밀 키는 지금 필요 없습니다. 생기면 `api/.env` 에만 둡니다(`.env` 는 git 에 올라가지 않음).

## 처음 실행하기

준비물: Node.js 22 이상 · Python 3.12 이상. 폴더는 영문 경로에 두세요.

### 1. 서버 (api)

```bash
cd api
python -m venv .venv
.venv\Scripts\activate            # macOS·Linux: source .venv/bin/activate
pip install -r requirements-dev.txt
copy .env.example .env            # macOS·Linux: cp .env.example .env
uvicorn main:app --reload
```

`http://localhost:8000/docs` 에서 주소를 직접 눌러 볼 수 있습니다. 테스트는 `pytest`.

### 2. 웹 (web)

```bash
cd web
npm install
copy .env.local.example .env.local
npm run dev
```

`http://localhost:3000`. 검사: `npm run lint` · `npm run typecheck` · `npm test` · `npm run build`

### 3. 앱 (app, Flutter)

서버(1번)를 켜 둔 채로 (내 PC 서버 대신 **배포 서버**에 붙이려면 `env.json` 자리에 `env.deployed.json` — 서버를 켤 필요 없음):

```bash
flutter emulators --launch Medium_Phone   # 안드로이드 에뮬레이터 켜기 (이름은 flutter emulators 로 확인)
cd app
flutter pub get
cp env.example.json env.json      # Windows: copy
flutter run -d emulator-5554 --dart-define-from-file=env.json   # 에뮬레이터
flutter run -d chrome --dart-define-from-file=env.json          # 또는 크롬
flutter run -d emulator-5554 --dart-define-from-file=env.deployed.json   # 배포 서버(Vercel)에 붙여서
```

iOS(Mac + Xcode)도 같은 `env.json` 으로 됩니다(시뮬레이터에서는 10.0.2.2 를 localhost 로 자동으로 바꿈):

```bash
xcrun simctl boot "iPhone 17"     # iOS 시뮬레이터 켜기 (이름은 xcrun simctl list devices available 로 확인)
cd app
flutter run -d "iPhone 17" --dart-define-from-file=env.json            # 로컬 서버
flutter run -d "iPhone 17" --dart-define-from-file=env.deployed.json   # 배포 서버
```

검사: `flutter analyze` · `flutter test`. 처음 빌드는 안드로이드 10분쯤, iOS 7분쯤 걸립니다. 메모리 8GB Mac 에서는 에뮬레이터와 시뮬레이터를 동시에 켜지 마세요. 자세한 내용은 [app/README](app/README.md).

## 데이터 다시 만들기

```bash
cd api
python -m tools.build_stops     # data/raw 의 공공데이터 파일 → data/stops.json
```

## 쓰는 외부 자료 (모두 무료)

제주특별자치도 버스정류소현황 · 버스정류장외국어번역정보(공공데이터포털) · 제주 버스정보시스템 오픈 API · 통계청 행정구역 경계(southkorea-maps, 지도 그림)
