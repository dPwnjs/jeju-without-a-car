# API 명세

서버 주소: 로컬 `http://localhost:8000` · 배포 `https://<서버 프로젝트>.vercel.app`
모양의 기준은 `api/schemas.py`, 화면 쪽은 `web/src/lib/types.ts` 입니다. 바꿀 때는 이 문서부터 고칩니다.

| 주소 | 하는 일 |
|---|---|
| `GET /health` | 서버가 켜져 있는지 `{"status":"ok"}` |
| `GET /status` | 여행지 수, 정류장 수, 버스정보 서버 주소 |
| `GET /places?area=jeju\|seogwipo&drama_id=&drama=true&lang=` | 여행지 목록 `{"items": [Place]}` (조건은 모두 선택). `drama_id` 는 그 드라마 촬영지만 |
| `GET /dramas?lang=` | 촬영지가 있는 드라마 목록 `{"items": [Drama]}`. 아래 [드라마](#drama) |
| `GET /places/{id}?lang=` | 여행지 하나. 없으면 404 |
| `GET /stops/nearest?lat=&lng=&lang=` | 가장 가까운 정류장 `NearStop`. 제주 밖이면 404 |
| `GET /arrivals?stations=id1,id2` | 정류장(최대 4곳)의 실시간 버스를 합쳐서 `Arrivals`. 버스정보 서버가 안 되면 503 |
| `GET /arrivals/raw?station=id` | 버스정보 서버의 원본 응답 그대로 (항목 이름 확인용, 문서 화면에는 숨김) |
| `POST /chat` | 챗봇 대화(로그인 필요). 아래 [챗봇](#챗봇-post-chat) |
| `GET /chat/quota` | 남은 무료 질문 수(로그인 필요) |
| `POST /chat/key-check` | 본인 Gemini 키가 되는지 확인(로그인 필요) |
| `POST /auth/email` · `POST /auth/verify` · `POST /auth/refresh` | 이메일 로그인 링크 보내기(개인정보 동의 필수) · 메일 속 코드로 로그인(앱) · 로그인 연장(Supabase 를 서버가 대신 부름) |
| `DELETE /auth/me` | 계정 삭제(로그인 필요). 되돌릴 수 없음 |
| `/admin/*` | 관리자만(사용자 · 여행지 관리). 아래 [관리자 주소](#관리자-주소-admin) |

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
  "area": "seogwipo", "district": "Seogwipo City", "lat": 33.2448, "lng": 126.5719, "drama": false, "dramas": [],
  "photo": { "url": "https://…/jeongbang.jpg", "credit": "Jeju Tourism Organization", "license": "KOGL Type 1" },
  "story": "One of the few waterfalls in Asia that drops straight into the sea. …",
  "stop": {
    "ids": ["406001505", "406001506", "406001747"], "name_ko": "서복전시관", "name_en": "Seobok Exhibition",
    "say": "suh-bok-jun-si-gwan", "lat": 33.24502, "lng": 126.57044, "walk_m": 138, "note": null
  }
}
```

- `stop.ids`: 같은 이름으로 250m 안에 있는 정류장(길 양쪽). 실시간 버스는 이 번호들로 묻습니다.
- `stop.walk_m`: 정류장 → 여행지 직선 거리. 배를 타야 하는 우도는 없고 `note` 에 안내가 있습니다.

- `dramas`: 이 여행지가 촬영지인 드라마 id 들(숨긴 드라마는 빠짐). 여러 개일 수 있습니다. 이름은 `GET /dramas` 에서 얻습니다.
- `drama`: `dramas` 가 하나라도 있으면 `true`. **이미 설치된 옛 앱**이 읽는 칸이라 남겨 둡니다(새 화면은 `dramas` 를 씀).

- `photo`: 여행지 사진 1장 또는 `null`(없음). 저장하지 않고 **주소만** 둡니다(사진은 원래 사이트에 있음). `credit` 은 출처(찍은 사람 · 기관), `license` 는 쓸 수 있는 근거(직접 찍음 · 공공누리 · CC 같은 것만, 저작권 있는 사진 금지). 원래 사이트가 사진을 지우면 깨지므로 화면은 불러오지 못하면 사진 자리를 숨깁니다. 번역(`?lang=`)은 이 칸을 건드리지 않습니다.

## Drama

```json
{ "id": "when-life-gives-you-tangerines", "title": "When Life Gives You Tangerines", "title_ko": "폭싹 속았수다", "places": 8 }
```

- `title` 은 `lang` 언어(한국어는 `title_ko`, 번역이 없으면 영어). `places` 는 보이는 촬영지 수.
- 숨긴 드라마 · 보이는 촬영지가 없는 드라마는 목록에 나오지 않습니다. 촬영지가 많은 순.
- 화면은 사용자가 **고른 드라마의 촬영지만** 표시합니다(모든 여행지에 드라마 이름을 붙이지 않음).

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

머리글(header)
- `Authorization: Bearer <access_token>` — **필수**. Supabase 로그인 토큰. 서버가 Supabase 에 물어 누구인지 확인합니다.
- `X-Gemini-Key: <키>` — 선택. 사용자 본인 Gemini 키. 있으면 무료 횟수를 쓰지 않고 이 키로 부릅니다. 서버는 **저장 · 기록하지 않고** 그 요청에만 씁니다(키는 그 기기에만 저장).

규칙
- `message`: 1~500자. `history`: 앞 대화 최대 10개, `role` 은 `user` · `model`, 한 개 2000자까지. 넘으면 422(로그인 · 횟수보다 먼저 막음).
- `lang` 은 위 [언어](#언어-lang) 목록. 모르는 값은 영어로 답합니다.
- **무료 질문은 계정마다 평생 3번**(서버 키 사용). 실패한 질문은 세지 않습니다(돌려 줌).
- 한 사람은 **3초에 1번**까지(본인 키도). 서버 키 전체는 **하루 `CHAT_DAILY_LIMIT`번**(기본 200, 한국 시간이 아닌 UTC 날짜).
- 횟수는 Supabase 표 `chat_usage` · `chat_daily` 에 서버만(비밀 키) 씁니다. 화면에서는 읽지도 고치지도 못합니다(RLS, 함수 실행 권한 없음). → `supabase/migrations/`
- 서버가 Gemini(`generateContent` REST)를 부릅니다. 서버 키는 환경변수 `GEMINI_API_KEY`, 모델은 `GEMINI_MODEL`(기본 `gemini-3.5-flash-lite` — 2.5 flash 는 새 사용자에게 닫힘, 3.5 flash 는 무료 한도 없음. 2026-12-04 확인). 대화는 서버에 저장하지 않습니다.

성공 200
```json
{ "response": "…", "free_left": 2 }
```
`free_left` 는 남은 무료 질문 수. 본인 키로 물었으면 `null`.

실패는 상태 번호와 정해진 `detail` 만 돌려주고, Gemini 의 오류 원문은 보내지 않습니다(키 · 내부 정보가 섞일 수 있어서). 화면은 `detail` 을 보고 그 언어 문구를 띄웁니다.

| 상태 | `detail` | 뜻 | 화면 |
|---|---|---|---|
| 401 | `login_required` | 토큰이 없거나 만료 | 로그인 창 |
| 403 | `free_used_up` | 무료 3번을 다 씀, 본인 키 없음 | 본인 키 칸 |
| 400 | `own_key_invalid` | 본인 키가 틀림 | 키 다시 넣기 |
| 429 | `too_fast` | 3초 안에 또 보냄 | 잠시 뒤 |
| 429 | `daily_limit` | 서버 키의 오늘 한도를 다 씀 | 내일 또는 본인 키 |
| 429 | `chat_busy` | Gemini 사용 한도를 넘음(서버 키 또는 본인 키) | 잠시 뒤 |
| 503 | `chat_unavailable` | 서버에 Gemini 키 · Supabase 설정이 없음 | |
| 502 | `chat_failed` | Gemini 가 오류 · 빈 답 · 시간 초과 | 다시 시도 |

### `GET /chat/quota`
`Authorization` 필수 → `{ "free_left": 3, "free_total": 3 }`

### `POST /chat/key-check`
`Authorization` · `X-Gemini-Key` 필수 → 200 `{ "ok": true }`, 틀린 키는 400 `own_key_invalid`. Gemini 의 모델 목록을 한 번 불러 봅니다(질문 횟수 · 비용 없음).

### 로그인 (`/auth/*`)
화면 코드에서 외부 API 를 부르지 않는다는 규칙(AGENTS.md) 때문에, Supabase 로그인도 서버를 거칩니다.
- `POST /auth/email` `{ "email": "a@b.c", "redirect_to": "https://…", "consent": "2026-12-04" }` → 204. Supabase 가 로그인 링크 메일을 보냅니다. `redirect_to` 는 Supabase 에 등록한 주소만 됩니다. 메일 한도를 넘으면 429 `email_rate_limit`(기본 메일 서버는 시간당 2통).
  - **`consent` 필수**: 사람이 동의한 개인정보 처리방침의 버전(지금 `2026-12-04`). 처음 로그인이 곧 회원 가입이라(Supabase `create_user`), 동의 없이는 메일을 보내지 않습니다. 없거나 지금 버전과 다르면 400 `consent_required`.
  - 서버는 Supabase 에 `data: { privacy_consent: 버전, privacy_consented_at: ISO 시각 }` 을 함께 넘겨 회원 정보(`user_metadata`)에 남깁니다. Supabase 는 이 값을 **새로 가입할 때만** 저장합니다(이미 있는 회원은 그대로).
  - 버전은 서버 `config.PRIVACY_VERSION` · 웹 `lib/privacy.ts` · 앱 `lib/privacy.dart` 세 곳이 같아야 합니다(테스트가 맞춰 봄). 처리방침을 바꾸면 셋 다 올립니다.
  - 앱은 `redirect_to` 를 빼고 보냅니다. 그러면 링크는 Supabase 의 Site URL(배포 웹)로 갑니다. 앱은 링크 대신 아래 코드로 로그인합니다.
- 링크를 누르면 `redirect_to#access_token=…&refresh_token=…&expires_in=3600` 으로 돌아옵니다. 화면이 이 값을 그 기기에 저장합니다.
- 메일에는 링크와 함께 **6자리 코드**도 들어 있습니다(Supabase 메일 양식 `{{ .Token }}`, 코드 길이 설정 6). 앱은 링크로 돌아올 수 없어서 이 코드를 씁니다.
- `POST /auth/verify` `{ "email": "a@b.c", "code": "123456" }` → `{ "access_token", "refresh_token", "expires_in" }`. 틀리거나 만료된 코드(1시간)는 400 `code_invalid`, 너무 자주 시도하면 429 `too_many_tries`.
- `POST /auth/refresh` `{ "refresh_token": "…" }` → `{ "access_token", "refresh_token", "expires_in" }`. 틀리면 401 `login_required`.
- `DELETE /auth/me` (`Authorization: Bearer <access_token>` 필수) → 204. 계정 삭제: Supabase 회원(이메일 · 동의 기록)을 지우고, 무료 질문 횟수 기록(`chat_usage`)도 함께 지워집니다(`on delete cascade`). 되돌릴 수 없습니다. 개인정보 처리방침의 "계정 삭제"이자 앱 스토어(계정을 만드는 앱은 앱 안에서 삭제 가능해야 함) 조건입니다. 토큰이 틀리면 401 `login_required`, 로그인 설정이 없으면 503 `chat_unavailable`.
  - 같은 이메일로 다시 가입하면 무료 3번이 다시 생깁니다(알고 둠: 메일 한도 · 하루 한도가 남용을 막음).

## 관리자 주소 (`/admin`)

웹 · 앱을 넘겨받은 고객이 개발자 없이 사용자와 여행지를 관리하는 주소입니다. 사용법은 [관리자 사용법](admin-guide.md)에 있습니다.

- **누가**: `Authorization: Bearer <access_token>` 의 계정 이메일이 서버 환경변수 `ADMIN_EMAILS`(쉼표로 여러 개, 대소문자 무시)에 있어야 합니다. 화면에서 메뉴를 숨기는 것만으로는 막을 수 없어서 **서버가 막습니다**.
  - 토큰이 없거나 틀림 → 401 `login_required`, 관리자가 아님 → 403 `admin_only`, Supabase 설정이 없음 → 503 `admin_unavailable`
- **지우지 않습니다**. 여행지는 "숨김", 사용자는 "이용 정지"로 합니다. 되돌릴 수 있고, 다른 자료가 가리키는 대상을 깨뜨리지 않습니다.
- 여행지는 Supabase 표 `places`(영어, 기준)에 있습니다. `api/data/places.json` 은 처음 채우는 자료(`api/tools/seed_places.py`)이자, Supabase 설정이 없는 로컬 · 테스트에서 쓰는 자료입니다. 다른 언어 글은 지금처럼 `data/i18n/<lang>.json` 이라, 관리자가 고친 영어 글은 번역이 없는 언어(영어 포함)에만 보입니다.
- 일반 `/places` · `/places/{id}` · 챗봇 · `/status` 에서 **숨긴 여행지는 빠집니다**(상세는 404).

### 목록 나눠 받기 (커서)
`?q=검색어&cursor=…&limit=20` → `{ "items": [...], "next_cursor": "…" | null }`
- 한 번에 `limit` 개(1~50, 기본 20). `next_cursor` 를 다음 요청의 `cursor` 로 보내면 "방금 받은 마지막 것 다음부터" 줍니다. `null` 이면 끝입니다.
- 쪽 번호가 아니라 커서라서, 보는 사이에 추가 · 숨김이 있어도 겹치거나 빠지지 않습니다. 커서는 속을 보지 말고 그대로 돌려보냅니다(틀린 값은 400 `bad_cursor`).
- 여행지는 `id` 순, 사용자는 가입이 최근인 순입니다.

### 여행지 `/admin/spots`
| 주소 | 하는 일 |
|---|---|
| `GET /admin/spots?q=&hidden=&area=&cursor=&limit=` | 숨긴 것까지 모두. `q` 는 id · 영어 이름 · 한국어 이름에서 찾음. `hidden`(`true` 숨긴 것만 · `false` 보이는 것만) · `area`(`jeju` · `seogwipo`)로 거름, 없으면 전부 |
| `POST /admin/spots` | 추가 → 201 `AdminSpot` |
| `PATCH /admin/spots/{id}` | **보낸 칸만** 고침 → `AdminSpot` |
| `POST /admin/spots/{id}/hide` · `/show` | 숨김 · 다시 보이기 → `AdminSpot` |

`AdminSpot` = `Place` + `"hidden": false`.

추가 · 수정에 보내는 칸: `id`(추가 때만, 없으면 영어 이름으로 만듦, 소문자 · 숫자 · `-` 2~60자) · `name_en` · `name_ko` · `say` · `area`(`jeju` · `seogwipo`) · `district` · `lat` · `lng` · `dramas`(드라마 id 목록, 숨긴 드라마도 됨, 없는 id 는 `invalid`) · `story` · `photo`(`{url, credit, license}` 또는 `null`). (`drama` 는 `dramas` 에서 서버가 정함)
- `photo`: 수정 때 `null` 을 보내면 사진을 뺍니다(안 보내면 그대로). 세 칸 모두 필요하고, `url` 은 `https://` 로 시작하는 500자 이하(http 는 https 웹 화면 · iOS 에서 막힘), `credit` 120자 · `license` 60자 이하. 틀리면 오류 칸 이름이 `photo.url` · `photo.credit` · `photo.license` 입니다(코드는 아래와 같음, 사진이 객체가 아니면 `photo`: `invalid`). AI 제안(`/admin/ai/plan`)은 사진을 다루지 않습니다(주소를 지어낼 수 있어서).
- 정류장(`stop`)은 서버가 좌표에서 가장 가까운 정류장으로 채웁니다(수정 때는 좌표가 바뀔 때만 다시).
- 잘못된 값은 422 `{ "detail": { "errors": { "칸 이름": "코드" } } }`. 코드: `required`(비었음) · `too_long` · `outside_jeju`(좌표가 제주 밖) · `invalid`. 같은 id 가 있으면 409 `id_taken`, 없는 id 는 404 `not_found`.

### 드라마 `/admin/dramas`
| 주소 | 하는 일 |
|---|---|
| `GET /admin/dramas?q=&hidden=&cursor=&limit=` | 숨긴 것까지 모두. `q` 는 id · 영어 · 한국어 이름에서 찾음. `hidden` 은 여행지와 같음 |
| `POST /admin/dramas` | 추가 `{ "id"?, "title_en", "title_ko" }` → 201 `AdminDrama` |
| `PATCH /admin/dramas/{id}` | 보낸 칸만 고침 → `AdminDrama` |
| `POST /admin/dramas/{id}/hide` · `/show` | 숨김 · 다시 보이기. 숨기면 `/dramas` 와 여행지의 `dramas` 에서 빠짐(여행지 쪽 연결은 남아 있어 다시 보이면 돌아옴) |

`AdminDrama` = `{ "id", "title_en", "title_ko", "hidden": false, "places": 8 }` (`places` 는 연결된 여행지 수, 숨긴 여행지 포함)
- 이름 칸은 영어(80자) · 한국어(40자) 둘. 다른 언어 화면은 영어 이름(처음부터 있던 폭싹 속았수다는 10개 언어 이름이 `api/data/dramas.json` 에 있음).
- 잘못된 값은 여행지와 같은 422 `errors`, 같은 id 409 `id_taken`, 없는 id 404 `not_found`.

### 사용자 `/admin/users`
| 주소 | 하는 일 |
|---|---|
| `GET /admin/users?q=&cursor=&limit=` | `{ "items": [AdminUser], "next_cursor" }`. `q` 는 이메일에서 찾음 |
| `POST /admin/users/{id}/suspend` · `/unsuspend` | 이용 정지 · 해제 → `AdminUser` |

`AdminUser` = `{ "id", "email", "created_at", "last_sign_in_at" | null, "suspended": false }`
- 정지는 Supabase 의 `ban_duration` 입니다. 정지된 계정은 로그인 · 로그인 연장이 안 됩니다.
- **자기 자신은 정지할 수 없습니다** → 400 `cannot_suspend_self`(관리자가 스스로 잠기지 않게).

### AI 에게 시키기 `POST /admin/ai/plan`
관리자가 말로 시키면(예: "성산 근처 오름 2곳 추가해 줘", "소개글을 짧게 정리해 줘") Gemini 가 **바꿀 것 목록(제안)만** 만듭니다. 이 주소는 아무것도 저장하지 않습니다. 화면이 제안을 보여 주고, 관리자가 고른 것만 위의 여행지 주소(`POST /admin/spots` · `PATCH` · `/hide` · `/show`)로 반영합니다. AI 는 좌표 · 설명을 틀리게 지어낼 수 있어서 사람이 확인하게 하려는 것입니다.

보내기 `{ "message": "…", "lang": "ko" }` (`message` 1~1000자, `lang` 은 요약 · 이유를 쓸 언어, 모르는 값은 영어)

받기
```json
{
  "summary": "오름 2곳을 추가하고 1곳 소개를 줄였습니다.",
  "changes": [
    { "action": "add", "id": "darangshi-oreum", "fields": { "name_en": "…", "name_ko": "…", "say": "…", "area": "jeju", "district": "…", "lat": 33.47, "lng": 126.82, "dramas": [], "story": "…" }, "reason": "…", "errors": {} },
    { "action": "update", "id": "jeongbang-falls", "fields": { "story": "…" }, "before": { "story": "지금 값" }, "reason": "…", "errors": {} },
    { "action": "hide", "id": "…", "fields": {}, "reason": "중복", "errors": {} }
  ]
}
```
- `action`: `add` · `update`(바꿀 칸만) · `hide` · `show`. 지우기는 없습니다.
- `before`: `update` 일 때 바꿀 칸의 지금 값(화면이 "이전 → 이후"로 보여 주려고). 그 밖에는 `{}`.
- 서버가 각 제안을 여행지 추가 · 수정과 **같은 규칙으로 미리 검사**해 `errors` 에 칸별 코드(`required` · `too_long` · `outside_jeju` · `invalid`, 그리고 `id`: `id_taken` · `not_found`)를 넣습니다. `errors` 가 빈 것만 반영할 수 있습니다.
- 한 번에 최대 10개. 바꿀 것이 없으면 `changes` 는 빈 목록이고 `summary` 에 이유가 있습니다.
- 서버 키(`GEMINI_API_KEY`)만 씁니다. 키 없음 503 `ai_unavailable` · 한도 넘음 429 `ai_busy` · 실패 502 `ai_failed`.

### AI 번역 `POST /admin/ai/translate/{id}`
영어 여행지 하나(이름 · 지역 · 소개)를 Gemini 로 9개 언어(`ko` `ja` `zh-Hans` `zh-Hant` `ru` `ar` `id` `hi` `mn`)로 번역해 표 `place_i18n` 에 저장합니다(마이그레이션 `20261207200000_place_i18n.sql`). 보내는 내용 없음. 받기 `{ "langs": ["ar", "hi", …] }` — 저장한 언어. 다시 부르면 같은 칸을 덮습니다.
- 일반 주소(`/places` · `/places/{id}` `?lang=`)는 파일 번역(`data/i18n`) 위에 이 표를 **칸별로 덮어** 보여 줍니다(표가 더 새것). 표에 없는 칸 · 언어는 파일 → 영어.
- 영어 글을 고쳐도 번역은 **자동으로 안 바뀝니다**(사용자 결정 b안). 관리자가 이 주소를 다시 불러 갱신합니다.
- 모르는 언어 · 글자가 아닌 칸 · 너무 긴 글(소개 1200자 초과 등) · 이름이나 소개가 빈 번역은 버립니다. 쓸 만한 번역이 하나도 없으면 502 `ai_failed`.
- 한국어(`ko`)가 아닌 번역의 `name` · `district` · 일본어 `say`(다른 언어는 비움)에 한글이 있거나 `story` 의 **괄호 밖**에 한글이 있으면(예: `涯월`, `협재(ヒョプチェ)…`) **아무 언어도 저장하지 않고** 502 `ai_failed` 입니다(관리자가 다시 부름). 표는 파일 번역 위에 덮어 바로 화면에 나가기 때문입니다. `story` 의 괄호(반각 · 전각) 안 한글은 됩니다 — 가게에서 보여 주라고 일부러 넣는 이름(예: `omegi-tteok（오메기떡）`).
- 없는 여행지 404 `not_found`(숨긴 곳은 됨). 키 없음 503 `ai_unavailable` · 한도 429 `ai_busy` · 실패 `ai_failed`.

### `GET /admin/me`
관리자면 200 `{ "email": "…" }`, 아니면 위와 같은 401 · 403. 웹 `/admin` 이 들어갈 수 있는지 먼저 물어볼 때 씁니다.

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
