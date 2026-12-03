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
# 터미널 2 (안드로이드) — 에뮬레이터 켜고 앱 실행 (app 폴더)
flutter emulators                          # 에뮬레이터 이름 보기 (이 PC: Medium_Phone)
flutter emulators --launch Medium_Phone    # 에뮬레이터 켜기 (부팅 1~2분)
flutter devices                            # emulator-5554 가 보이면 준비 완료

cd app
flutter pub get
cp env.example.json env.json               # 처음 한 번 (Windows PowerShell 은 copy)
flutter run -d emulator-5554 --dart-define-from-file=env.json
```

```bash
# 터미널 2 (iOS · Mac + Xcode 만) — 시뮬레이터 켜고 앱 실행 (app 폴더)
xcrun simctl list devices available | grep iPhone   # 시뮬레이터 이름 보기 (이 PC: iPhone 17)
xcrun simctl boot "iPhone 17"                       # 시뮬레이터 켜기
flutter devices                                     # iPhone 17 (mobile) … (simulator) 가 보이면 준비 완료

cd app
flutter pub get
cp env.example.json env.json                        # 처음 한 번 (안드로이드와 같은 파일을 그대로 씀)
flutter run -d "iPhone 17" --dart-define-from-file=env.json
```

- **배포 서버에 붙이기**: 터미널 1(로컬 서버) 없이 `env.json` 자리에 `env.deployed.json` —
  `flutter run -d emulator-5554 --dart-define-from-file=env.deployed.json` (iOS 는 `-d "iPhone 17"`).
  배포 서버 주소는 비밀이 아니라서 `env.deployed.json` 은 저장소에 올려 두었습니다(`env.json` 은 각자 PC 용이라 올리지 않음).
  배포 서버는 https 라서 http 허용이 없는 release 빌드로도 됩니다: `flutter build apk --release --dart-define-from-file=env.deployed.json`
- 실행 중 단축키: `r` 핫 리로드 · `R` 다시 시작 · `q` 끝내기.
- 크롬으로 볼 때: `flutter run -d chrome --dart-define-from-file=env.json`
- `API_URL`(env.json): 안드로이드 에뮬레이터는 `http://10.0.2.2:8000`(에뮬레이터 안에서 "내 PC" 를 뜻함), 크롬과 iOS 시뮬레이터는 `http://localhost:8000`
  (둘 다 Mac 과 네트워크를 같이 써서 localhost 가 곧 내 PC. 10.0.2.2 를 적어 둬도 안드로이드가 아니면 자동으로 localhost 로 바꿈 — `lib/config.dart`),
  배포 서버는 `https://jeju-without-a-car-ppc4.vercel.app`.
- **메모리 8GB Mac 에서는 안드로이드 에뮬레이터와 iOS 시뮬레이터를 동시에 켜지 마세요.** 함께 켰을 때 스왑이 8.4GB 까지 차서 시뮬레이터가 몇 분씩 멈췄습니다.
  하나를 다 봤으면 끄고(안드로이드 `adb emu kill`, iOS `xcrun simctl shutdown "iPhone 17"`) 다른 것을 켜세요.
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

### iOS (Xcode) 에서 실행할 때

- **처음 iOS 빌드는 6~7분** 걸립니다(이 PC: 6분 37초). 두 번째부터는 20~30초.
- 시뮬레이터 위치를 제주로 옮기기: `xcrun simctl location "iPhone 17" set 33.2481,126.5636` (**위도 먼저** — 안드로이드 `adb emu geo fix` 와 순서가 반대, 서귀포).
- "Show my location" 을 처음 누르면 iOS 위치 권한 창이 뜨고, 아래 `Info.plist` 에 적은 문구가 나옵니다. **앱을 사용하는 동안 허용** 을 누르세요.
  (구글 "위치 정확도" 창 같은 것은 iOS 에는 없습니다.)
  권한을 명령으로 주거나 빼려면: `xcrun simctl privacy "iPhone 17" grant location com.dpwnjs.jejuWithoutACar` (빼기는 `revoke`).
  명령으로 준 경우 이미 떠 있던 권한 창은 그대로 남으니, 창이 뜨기 전에 주거나 시뮬레이터를 껐다 켜세요.
- 시뮬레이터를 처음 켠 뒤 `flutter run` 기록에 `Failed to index parameter …`, `ToolKitConversionError` 같은 줄이 잔뜩 나올 수 있습니다.
  시뮬레이터의 '단축어' 앱이 동작 목록을 색인하며 남기는 기록이라 앱 오류가 아닙니다(마지막에 `Errored: 0` 으로 끝남). `Flutter run key commands.` 가 보이면 실행된 것입니다.
- 시뮬레이터 화면 창: 이 PC 의 Xcode 27 에는 예전 `Simulator` 앱이 없어 `open -a Simulator` 가 안 됩니다. Xcode 27 에는 대신 `DeviceHub` 앱이 들어 있습니다(`open -a DeviceHub`).
  시뮬레이터는 창 없이도 돌아가고, 화면은 `xcrun simctl io "iPhone 17" screenshot 화면.png` 로 찍을 수 있습니다.
- 시뮬레이터에서는 release 로 실행할 수 없습니다. release 는 빌드만 확인합니다: `flutter build ios --release --no-codesign --dart-define-from-file=env.deployed.json`
- **실제 iPhone**: 케이블로 연결해 `flutter devices` 에 이름(이 Mac 에서는 `MINI`)이 보이면 `flutter run -d MINI --release --dart-define-from-file=env.deployed.json`.
  - **`--release` 를 붙이세요.** 붙이지 않은 debug 빌드는 iOS 14 부터 `flutter run`(또는 Xcode)이 붙어 있는 동안에만 열립니다.
    `flutter run` 을 끝낸 뒤 홈 화면 아이콘으로 열면 앱 대신 `In iOS 14+, debug mode Flutter apps can only be launched from Flutter tooling …` 글만 나옵니다(이 폰에서 실제로 겪음).
    release 는 서버 주소까지 빌드에 들어가 있어서 케이블을 뽑아도 아이콘으로 열립니다. 핫 리로드는 안 되니 고치면서 볼 때만 debug 로 실행하세요.
  - 폰이 잠겨 있으면 설치는 되어도 실행이 안 됩니다(`Unable to launch … could not be, unlocked`). 잠금을 풀고 아이콘을 누르면 됩니다.
  - 서명 팀이 필요합니다. 없다고 나오면 Xcode 로 `ios/Runner.xcworkspace` 를 열고 Runner → Signing & Capabilities → Team 에서 본인 Apple ID 를 고릅니다.
    팀이 정해지면 `ios/Runner.xcodeproj/project.pbxproj` 에 `DEVELOPMENT_TEAM = …` 이 적히는데, 이 값은 사람마다 다릅니다.
  - 실제 폰에서는 `localhost` 가 폰 자신을 뜻해 내 PC 서버에 닿지 않습니다. 배포 서버(`env.deployed.json`)로 실행하세요.

### iOS 설정 (샘플에 없던 것을 새로 만듦)

샘플 앱에는 `ios/` 가 없어서 Flutter 3.50 의 새 프로젝트 틀(`flutter create --platforms=ios --org com.dpwnjs`)로 만들고 아래만 바꿨습니다.

| | 값 | 이유 |
|---|---|---|
| 앱 ID(Bundle Identifier) | `com.dpwnjs.jejuWithoutACar` | 안드로이드 `com.dpwnjs.jeju_without_a_car` 와 같은 이름(iOS 는 `_` 를 못 써서 낙타 표기) |
| 홈 화면 이름 | `Jeju Without a Car` | 안드로이드 `android:label` 과 같게 (틀 기본값은 `Jeju Without A Car`) |
| 위치 권한 문구 `NSLocationWhenInUseUsageDescription` | "Your location is used only to sort places by distance and find the bus stop nearest to you." | iOS 는 이 문구가 없으면 권한 창 없이 위치를 거절합니다. 앱 문구라 영어 |
| 최소 iOS | 15.0 | 틀 기본값 그대로 |
| 플러그인(geolocator · url_launcher) | Swift Package Manager | Flutter 3.50 기본값이라 `Podfile`(CocoaPods)이 없습니다 |
| http 허용(ATS 예외) | 넣지 않음 | 앱의 http(dart:io)는 iOS 의 ATS 검사를 거치지 않아, 시뮬레이터에서 `http://localhost:8000` 이 예외 없이 됐습니다. 안드로이드는 debug 매니페스트에 허용을 넣었음 |
| `analysis_options.yaml` 의 `ios/**` 제외 | `flutter analyze` 가 스스로 넣음 | `ios/` 안에 생기는 플러그인 링크를 분석하지 않게 하려는 것. 지워도 다음 `flutter analyze` 때 다시 생깁니다 |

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
| `lib/brand.ts` | `brand.dart` (서비스 이름만) |
| `lib/messages/<lang>.json` (화면 문구) · `lib/i18n.ts` | `messages.g.dart`(웹 JSON 을 `dart run tool/gen_messages.dart` 로 옮긴 것) · `i18n.dart` · `i18n_scope.dart`(`context.tr`) |
| `dir="rtl"` · `ms-` `me-` `border-s` · 지도 `dir="ltr"` · 서버 글 `dir="auto"` | 언어에 따른 `Directionality` · `EdgeInsetsDirectional` `AlignmentDirectional` `BorderDirectional` · 지도 `Directionality(ltr)` · `autoDirection()` |
| `globals.css` 의 색 토큰 (밝음 · 어두움) | `theme.dart` 의 `Palette` (같은 이름 · 같은 값) |
| `navigator.geolocation` | `device_location.dart` (geolocator) — 컨트롤러에는 함수로 주입 |
| SVG 지도 + 끌기 · 두 손가락 확대 · 휠 | `CustomPainter` 로 같은 해안선을 그리고, 보기 범위 계산은 web 과 같은 함수 |

## 폴더 안내 (`lib/`)

화면은 "그리기"만, 상태와 불러오기는 컨트롤러가 맡습니다. 컨트롤러는 위젯 없이 `test/controllers/` 에서 시험합니다.

| 폴더·파일 | 하는 일 |
|---|---|
| `main.dart`, `app.dart` | 앱 시작점. api 와 위치 함수를 밖에서 받아 테스트에서 가짜를 넣을 수 있음 |
| `i18n.dart`, `i18n_scope.dart`, `messages.g.dart` | 고른 언어의 문구(`context.tr.t` · `tn`), 쓰는 방향, 문구 사전(만든 파일 — 직접 고치지 않음) |
| `app_scope.dart` | 화면 어디서든 api · 여행지 · 내 위치 · 탭 이동(+ "지도에서 여기 보여 줘")을 꺼내 쓰는 통로 |
| `screens/` | 탭 3개, 상세, 택시 화면. `home_shell.dart` 가 하단 탭(넓은 화면은 왼쪽 메뉴) |
| `controllers/` | `places_controller`(26곳 · 필터 · 고른 곳), `location_controller`(위치 · 가까운 정류장 · 안내 문구), `arrivals_controller`(실시간 버스) |
| `widgets/` | 지도, 여행지 카드, 실시간 버스, 필터 칩, 한국어 이름과 읽는 법, 상태 화면 |
| `models/place.dart` | 서버 응답 모양 (`docs/api.md`) |

## 이걸 바꾸려면 어디를 고치나

| 바꾸고 싶은 것 | 고칠 곳 |
|---|---|
| 서비스 이름 | `lib/brand.dart` (web 은 `web/src/lib/brand.ts` — 둘을 같이) |
| 화면 문구 (소개 · 버튼 · 안내, 모든 언어) | 웹 `web/src/lib/messages/<lang>.json` 만 고치고 → app 폴더에서 `dart run tool/gen_messages.dart` (`test/messages_sync_test.dart` 가 다르면 알려 줌) |
| 색 | `lib/theme.dart` 의 `Palette.light` · `Palette.dark` (web 은 `globals.css`) |
| 홈 화면 앱 이름, 위치 권한 문구 | `android/app/src/main/AndroidManifest.xml` 과 `ios/Runner/Info.plist` (둘을 같이) |
| 여행지 | 앱이 아니라 `api/data/places.json` |
| 서버 주소 · 응답 모양 | `docs/api.md` 먼저 → `api/schemas.py` → `web/src/lib/types.ts` · `app/lib/models/place.dart` |
