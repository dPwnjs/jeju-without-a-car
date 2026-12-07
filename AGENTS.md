# AI 코딩 도구에게 주는 프로젝트 규칙

## 구조

- `web/`(Next.js)와 `app/`(Flutter)는 화면만 담당합니다. 데이터는 **반드시 `api/`(FastAPI)의 주소를 불러서** 얻습니다.
- 화면 코드에서 외부 API(제주 버스정보시스템 등)를 직접 부르지 않습니다.
- 언어 목록은 웹 `web/src/lib/i18n.ts` · 앱 `app/lib/i18n.dart` · 서버 `api/services/i18n.py`(`LANGS`) 세 곳이 같아야 합니다. 언어를 더하면 셋 다 고칩니다(서버는 모르는 언어를 영어로 돌려주므로 빠뜨려도 오류가 나지 않아 눈치채기 어렵습니다).
- 서버의 주소·응답 모양을 바꾸면 `docs/api.md` 를 먼저 고치고, `api/schemas.py` 와 `web/src/lib/types.ts`, `app/lib/models/place.dart` 를 함께 맞춥니다.

## 서버 (api)

- 층을 지킵니다: `routers/`(주소 — 받아 넘기고 돌려주기만) → `services/`(일) → `data/`(미리 고친 자료).
- 관리자 주소는 `routers/admin.py` 의 `require_admin` 으로 서버가 막습니다(메뉴 숨기기만으로는 안 됨). 지우지 않고 숨김 · 이용 정지로 합니다.
- 외부 서버를 부르는 함수는 `deps.py` 로 주입해서 테스트에서 가짜로 바꿀 수 있게 합니다.
- 여행지(영어, 기준)는 배포 서버에서는 Supabase 표 `places` 에 있고 관리자 화면(`/admin`)으로 고칩니다. `data/places.json` 은 처음 채우는 자료(`tools/seed_places.py`)이자 로컬 · 테스트용입니다. 다른 언어 글은 `data/i18n/<lang>.json` 에만 적습니다(없는 칸은 영어로 나감). 드라마도 같은 규칙(Supabase 표 `dramas`, 처음 자료 `data/dramas.json`)이고, 여행지의 `drama`(true/false)는 이미 설치된 옛 앱 때문에 남겨 둡니다(새 화면은 `dramas`). 정류장 자료는 `tools/build_stops.py` 로만 만듭니다.
- 고친 뒤 `pytest` 가 모두 통과해야 합니다. 기능을 더하면 테스트도 더합니다.

## 화면 (web)

- 층을 지킵니다: `app/`(화면 조립) → `hooks/`(상태·불러오기) → `lib/api.ts`(서버). 화면 파일에서 `fetch` 를 직접 부르지 않습니다.
- 계산은 순수 함수(`lib/*.ts`)로 빼서 화면 없이 테스트합니다.
- 색은 `globals.css` 의 토큰 한 곳에서만 정의합니다. 서비스 이름은 `lib/brand.ts`, 화면 문구는 `lib/messages/<lang>.json` 에 둡니다.
- 화면 문구는 **영어가 기준**(`messages/en.json`)이고 고른 언어로 바꿔 보여 줍니다(없는 문구는 영어). 화면에 글자를 직접 쓰지 말고 `useT()` 의 `t` · `tn`(수에 따라 바뀌는 말)을 씁니다. 문구를 더하면 `en.json` 에 먼저 넣습니다.
- 한국어 이름에는 읽는 법(say)을 붙입니다(한국어 화면에서는 뺌).
- 아랍어는 오른쪽→왼쪽이라 왼쪽 · 오른쪽 대신 시작 · 끝 속성(`ms-` `me-` `ps-` `pe-` `border-s` `start-` `end-`)을 씁니다. 지도처럼 뒤집으면 안 되는 곳만 `dir="ltr"` 로 묶습니다.
- 불러오는 중 · 결과 없음 · 오류 상태를 항상 만듭니다. 서버가 꺼져 있어도 화면이 죽지 않아야 합니다.
- `npm run lint`, `npm run typecheck`, `npm test`, `npm run build` 가 통과해야 합니다.

## 앱 (app)

- web 화면을 옮긴 것이라 문구 · 색 · 계산이 web 과 같아야 합니다. 한쪽을 고치면 다른 쪽도 고칩니다(`brand.ts`↔`brand.dart`, `globals.css`↔`theme.dart`, `lib/*.ts`↔`lib/*.dart`).
- 층을 지킵니다: `screens/`(그리기) → `controllers/`(상태·불러오기) → `api/api_client.dart`(서버). 화면에서 http 를 직접 부르지 않습니다.
- 화면 문구는 web `messages/<lang>.json` 이 원본입니다. 고친 뒤 app 폴더에서 `dart run tool/gen_messages.dart` 로 `lib/messages.g.dart` 를 다시 만들고(직접 고치지 않음), 화면에서는 `context.tr` 의 `t` · `tn` 으로 씁니다. 앱에만 있는 문구는 `app.` 으로 시작하는 이름으로 `en.json` 에 넣습니다.
- 아랍어(오른쪽→왼쪽)를 위해 `EdgeInsetsDirectional` · `AlignmentDirectional` · `BorderDirectional` 처럼 시작 · 끝을 씁니다. 지도만 `Directionality(ltr)` 로 묶고, 서버 글(이름 · 이야기 · 안내)에는 `autoDirection()` 을 붙입니다.
- 폰 기능(위치 등)은 함수로 주입해서 테스트에서 가짜로 바꿀 수 있게 합니다(`device_location.dart` → `Locator`).
- 앱 이름 · 권한 문구 같은 폰 설정은 `android/app/src/main/AndroidManifest.xml` 과 `ios/Runner/Info.plist` 를 함께 고칩니다.
- 계산은 순수 함수(`lib/*.dart`)로 두고 화면 없이 테스트합니다. web 의 `*.test.ts` 와 같은 경우를 `test/*_test.dart` 에도 둡니다.
- `flutter analyze`, `flutter test` 가 통과해야 합니다.

## 일하는 순서

- 기능 하나씩, 단위 테스트 → 로컬 실행 → 화면 확인 뒤에 커밋합니다.
- 커밋 메시지에 무엇을 확인했는지 적고 `docs/CHECKLIST.md` 를 갱신합니다. 확인하지 못한 것은 ⏳ 로 남기고 이유를 적습니다.

## 글

- 주석, 문서, 커밋 메시지는 한국어로 씁니다. 주석은 "무엇"보다 "왜"를 적습니다.
