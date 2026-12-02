# Jeju Without a Car — 앱 (Flutter)

`web/`(Next.js) 화면을 그대로 옮긴 Flutter 앱입니다. 같은 서버(`api/`)의 세 주소만 씁니다.
뼈대(설정 읽기 · 테마 토큰 · `api_client` 한 곳 · 컨트롤러 · 상태 화면 · 테스트 방식)는 수업 샘플 앱(제주 한 바퀴)에서 가져왔고,
내용은 이 서비스의 web 화면으로 바꿨습니다.

## 실행 방법

터미널 두 개를 씁니다. **서버를 먼저** 켜야 앱에 여행지가 나옵니다.

```bash
# 터미널 1 — 서버 (api 폴더)
cd api
source .venv/bin/activate          # Windows: .venv\Scripts\activate   (처음이면 루트 README 의 "1. 서버" 로 .venv 부터)
uvicorn main:app --reload          # http://localhost:8000/status 가 열리면 준비 완료
```

```bash
# 터미널 2 — 에뮬레이터 켜고 앱 실행 (app 폴더)
flutter emulators                          # 에뮬레이터 이름 보기 (이 PC: Medium_Phone)
flutter emulators --launch Medium_Phone    # 에뮬레이터 켜기 (부팅 1~2분)
flutter devices                            # emulator-5554 가 보이면 준비 완료

cd app
flutter pub get
cp env.example.json env.json               # 처음 한 번 (Windows PowerShell 은 copy)
flutter run -d emulator-5554 --dart-define-from-file=env.json
```

- **배포 서버에 붙이기**: 터미널 1(로컬 서버) 없이 `flutter run -d emulator-5554 --dart-define-from-file=env.deployed.json`.
  배포 서버 주소는 비밀이 아니라서 `env.deployed.json` 은 저장소에 올려 두었습니다(`env.json` 은 각자 PC 용이라 올리지 않음).
  배포 서버는 https 라서 http 허용이 없는 release 빌드로도 됩니다: `flutter build apk --release --dart-define-from-file=env.deployed.json`
- 실행 중 단축키: `r` 핫 리로드 · `R` 다시 시작 · `q` 끝내기.
- 크롬으로 볼 때: `flutter run -d chrome --dart-define-from-file=env.json`
- `API_URL`(env.json): 에뮬레이터는 `http://10.0.2.2:8000`(에뮬레이터 안에서 "내 PC" 를 뜻함), 크롬은 `http://localhost:8000`(10.0.2.2 를 적어 둬도 크롬에서는 자동으로 바꿈), 배포 서버는 `https://jeju-without-a-car-ppc4.vercel.app`.
- 로컬 서버는 https 가 아닌 http 라서, debug 빌드에만 http 를 허용해 두었습니다(`android/app/src/debug/AndroidManifest.xml`).
- **처음 안드로이드 빌드는 10분쯤** 걸립니다(Gradle · NDK · SDK Platform 을 내려받음). 두 번째부터는 15초 안팎.
- 에뮬레이터 위치를 제주로 옮기기: 에뮬레이터 옆 `⋯` → Location 에서 고르거나, `adb emu geo fix 126.5636 33.2481` (경도 먼저, 서귀포).
- "Show my location" 을 처음 누르면 위치 권한 창 → 구글 "위치 정확도(Location Accuracy)" 창이 이어서 뜰 수 있습니다. **Turn on** 을 누르세요.

### 샘플과 다르게 바꾼 안드로이드 빌드 설정

`android/` 의 Gradle 버전을 **설치된 Flutter 3.50 이 새 프로젝트에 쓰는 값**으로 올렸습니다.
Android Studio 에 들어 있는 JDK 25 는 Gradle 9.1 이상에서만 돌아서, 샘플 값으로는 빌드가 되지 않습니다(`flutter analyze --suggestions` 가 ✗ 로 알려 줌).

| | 샘플 | 지금 |
|---|---|---|
| Gradle | 8.12 | 9.5.0 |
| Android Gradle Plugin | 8.9.1 | 9.3.1 |
| Kotlin | 2.1.0 | 2.4.20 |
| Java 대상 | 11 | 17 |

JDK 17 이상이면 어느 PC 에서나 됩니다. 다만 Flutter 가 이보다 오래된 버전이면 AGP 9 를 모를 수 있으니 `flutter upgrade` 로 올리세요.

## 검사 명령

```bash
flutter analyze   # 정적 분석
flutter test      # 단위 · 위젯 테스트
```

## web 화면 → 앱 화면

web 은 한 페이지에 세로로 쌓았고, 앱은 같은 구역을 아래 탭 3개로 나눴습니다.

| web (한 페이지) | 앱 | 파일 |
|---|---|---|
| 머리(제주/서귀포 · 소개) + Map 구역 | **Map** 탭 | `screens/map_screen.dart`, `widgets/jeju_map.dart` |
| Places 구역(카드 목록) | **Places** 탭 | `screens/places_screen.dart`, `widgets/place_card.dart` |
| Set up Naver Map + 아래 안내 글 | **Naver Map** 탭 | `screens/setup_screen.dart` |
| 지도 요약의 "Read about it"(카드로 스크롤) | 상세 화면을 띄움 | `screens/place_detail_screen.dart` |
| 택시 기사님 화면 | 전체 화면 | `screens/driver_screen.dart` |
| 복사 후 토스트 | SnackBar | `widgets/place_actions.dart` |

| web | 앱 |
|---|---|
| `lib/api.ts` | `api/api_client.dart` — 서버와 통하는 **유일한 문** |
| `lib/types.ts` | `models/place.dart` |
| `hooks/usePlaces` · `useMyLocation` · `useArrivals` | `controllers/places_controller` · `location_controller` · `arrivals_controller` |
| `lib/format.ts` · `geo.ts` · `mapView.ts` · `coast.ts` · `links.ts` | `format.dart` · `geo.dart` · `map_view.dart` · `coast.dart` · `links.dart` (같은 테스트를 옮겨 둠) |
| `lib/brand.ts` | `brand.dart` |
| `globals.css` 의 색 토큰 (밝음 · 어두움) | `theme.dart` 의 `Palette` (같은 이름 · 같은 값) |
| `navigator.geolocation` | `device_location.dart` (geolocator) — 컨트롤러에는 함수로 주입 |
| SVG 지도 + 끌기 · 두 손가락 확대 · 휠 | `CustomPainter` 로 같은 해안선을 그리고, 보기 범위 계산은 web 과 같은 함수 |

## 폴더 안내 (`lib/`)

화면은 "그리기"만, 상태와 불러오기는 컨트롤러가 맡습니다. 컨트롤러는 위젯 없이 `test/controllers/` 에서 시험합니다.

| 폴더·파일 | 하는 일 |
|---|---|
| `main.dart`, `app.dart` | 앱 시작점. api 와 위치 함수를 밖에서 받아 테스트에서 가짜를 넣을 수 있음 |
| `app_scope.dart` | 화면 어디서든 api · 여행지 · 내 위치 · 탭 이동(+ "지도에서 여기 보여 줘")을 꺼내 쓰는 통로 |
| `screens/` | 탭 3개, 상세, 택시 화면. `home_shell.dart` 가 하단 탭(넓은 화면은 왼쪽 메뉴) |
| `controllers/` | `places_controller`(26곳 · 필터 · 고른 곳), `location_controller`(위치 · 가까운 정류장 · 안내 문구), `arrivals_controller`(실시간 버스) |
| `widgets/` | 지도, 여행지 카드, 실시간 버스, 필터 칩, 한국어 이름과 읽는 법, 상태 화면 |
| `models/place.dart` | 서버 응답 모양 (`docs/api.md`) |

## 이걸 바꾸려면 어디를 고치나

| 바꾸고 싶은 것 | 고칠 곳 |
|---|---|
| 서비스 이름, 소개 문구 | `lib/brand.dart` (web 은 `web/src/lib/brand.ts` — 둘을 같이) |
| 색 | `lib/theme.dart` 의 `Palette.light` · `Palette.dark` (web 은 `globals.css`) |
| 여행지 | 앱이 아니라 `api/data/places.json` |
| 서버 주소 · 응답 모양 | `docs/api.md` 먼저 → `api/schemas.py` → `web/src/lib/types.ts` · `app/lib/models/place.dart` |
