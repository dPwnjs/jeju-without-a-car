# Jeju Without a Car · 제주 뚜벅이 가이드 — 차 없이 제주를 여행하는 외국인을 위한 버스 · 길 찾기 도우미

외국인 여행자가 **네이버 지도로 길을 찾고, 내릴 정류장과 실시간 버스를 확인하고, 10개 언어로 여행지를 읽고, 챗봇에게 물어보게** 돕는 웹 · 앱 서비스입니다.
함께공 기업 과제 "해외에서 한국 여행을 준비하는 외국인이 제주와 서귀포를 더 쉽게 알게 하려면?"에 대한 결과물입니다.

## 목차

1. [소개](#1-소개)
2. [화면](#2-화면)
3. [주소 (웹 · 서버 · 영상 · 포트폴리오)](#3-주소-웹--서버--영상--포트폴리오)
4. [구조 그림](#4-구조-그림)
5. [쓴 기술](#5-쓴-기술)
6. [내가 한 일](#6-내가-한-일)
7. [막힌 것과 해결](#7-막힌-것과-해결)
8. [배운 점](#8-배운-점)
9. [출처](#9-출처)

그 밖에: [다시 열었을 때 실행하기](#다시-열었을-때-실행하기) · [문서](#문서) · [처음 실행하기](#처음-실행하기)

## 1. 소개

한국에서는 구글 지도가 버스 길은 알려 주지만 걷는 길은 알려 주지 않아서, 차 없는 외국인은 정류장에서 내린 뒤가 막막합니다. 이 서비스는 그 빈칸을 메웁니다.

- **지도**: 제주 해안선 위에 여행지 36곳. 확대 · 축소, 내 위치(파란 점), 내릴 정류장과 걷는 길(점선)
- **여행지 카드**: 고른 언어로 이름 · 짧은 이야기, 한국어 이름과 읽는 법(say), 드라마 촬영지 표시(폭싹 속았수다 · 재혼황후 · 우리들의 블루스)
- **내릴 정류장 · 실시간 버스**: 공식 영어 이름, 걷는 거리와 시간, 🟢 몇 분 뒤 · 몇 정거장 전 (제주 버스정보시스템)
- **지도 앱으로 넘기기**: 네이버 지도 · 카카오맵 바로 열기, 한국어 이름 복사, 택시 기사님께 보여 줄 큰 글씨 화면
- **10개 언어**: English · 한국어 · 日本語 · 简体中文 · 繁體中文 · Русский · العربية(오른쪽→왼쪽) · Bahasa Indonesia · हिन्दी · Монгол
- **챗봇 "Ask"**: 여행지 자료 · 버스 · 네이버 지도 쓰는 법만 고른 언어로 답함(Gemini). 이메일 로그인 → 계정마다 무료 3번 → 그 뒤엔 본인 Gemini 키(내 기기에만 저장)
- **관리자 화면**: 여행지 · 드라마 · 사용자 관리(추가 · 수정 · 숨김 · 이용 정지). AI 에게 말로 부탁하면 바꿀 목록을 제안 → 관리자가 골라 반영 → 9개 언어 자동 번역. 서버가 관리자만 통과시킴
- **앱(Flutter)**: 웹과 같은 화면 · 문구 · 계산. 안드로이드 · iOS(실제 iPhone 설치까지 확인)

## 2. 화면

| 웹 (폰 폭) | 앱 (iOS 시뮬레이터) |
|---|---|
| <img src="portfolio/screens/web_home.png" width="260"><br>첫 화면 · 언어 칸 · 설명 | <img src="portfolio/screens/app_home.png" width="260"><br>앱 첫 화면 |
| <img src="portfolio/screens/web_live.png" width="260"><br>내릴 정류장 · 실시간 버스 | <img src="portfolio/screens/app_places.png" width="260"><br>여행지 카드 (영어) |
| <img src="portfolio/screens/web_chat.png" width="260"><br>"Ask" 챗봇 로그인 창 | <img src="portfolio/screens/app_language.png" width="260"><br>언어 고르기 목록 |

아랍어(오른쪽→왼쪽) 웹 화면: <img src="portfolio/screens/web_arabic.png" width="260">

## 3. 주소 (웹 · 서버 · 영상 · 포트폴리오)

| 무엇 | 어디 |
|---|---|
| 웹 (Vercel, 프로젝트 Domains 주소) | <https://jeju-without-a-car.vercel.app> |
| 서버 (Vercel, API 문서) | <https://jeju-without-a-car-ppc4.vercel.app/docs> |
| 소개 영상 (2분 52초) | [portfolio/jeju_intro.mp4](portfolio/jeju_intro.mp4) |
| 최종 발표 영상 (2분 58초, 원어민 친구들의 검수 · 반응 포함) | [▶ 브라우저에서 바로 보기](https://cdn.jsdelivr.net/gh/dPwnjs/jeju-without-a-car@bb88561d6c362396a002d4fb5be44f942809dd04/portfolio/jeju_story.mp4) · [파일](portfolio/jeju_story.mp4) (GitHub 파일 화면은 영상이 커서 재생하지 않아 jsDelivr 주소로 엶) |
| 포트폴리오 (PDF · PPT) | [portfolio/jeju_portfolio.pdf](portfolio/jeju_portfolio.pdf) · [portfolio/jeju_portfolio.pptx](portfolio/jeju_portfolio.pptx) |
| 코드 | <https://github.com/dPwnjs/jeju-without-a-car> |

웹 주소의 QR 코드입니다. 휴대폰 카메라로 찍으면 웹이 열립니다.

<img src="portfolio/qr_web.png" alt="웹으로 가는 QR 코드" width="180">

QR 은 `qrencode -o portfolio/qr_web.png -s 8 -m 2 "https://jeju-without-a-car.vercel.app"` 으로 만들었습니다(macOS: `brew install qrencode`).

### 제출물 파일 (`portfolio/`)

| 무엇 | 파일 | 상태 |
|---|---|---|
| 포트폴리오 PPT (발표용, 16:9, 12장) | [portfolio/jeju_portfolio.pptx](portfolio/jeju_portfolio.pptx) | ✅ |
| 포트폴리오 PDF (같은 내용) | [portfolio/jeju_portfolio.pdf](portfolio/jeju_portfolio.pdf) | ✅ |
| 짧은 발표 7장 (한 줄 소개 → 문제 → 시연 → 구조 → 내가 한 일 → 막힌 것과 해결 → 다음 계획, 발표자 노트 포함) | [Keynote](portfolio/jeju_short.key) · [PPTX](portfolio/jeju_short.pptx) · [PDF](portfolio/jeju_short.pdf) | ✅ |
| 소개 영상 (2분 52초, 한국어 내레이션 · 자막) — 왜 만들었나(제주 외국인 관광객 숫자 · 국적 · 여행 방식, 출처 표시) → 문제 → 사용 방법 7단계(iOS 시뮬레이터 · 배포 서버) → 기대 효과 | [portfolio/jeju_intro.mp4](portfolio/jeju_intro.mp4) | ✅ |


## 4. 구조 그림

```
[web  Next.js] ──┐                    ┌─ Supabase (Auth · PostgreSQL)    여행지 36곳 · 드라마 · 번역 · 이메일 로그인 · 무료 질문 횟수
                 │                    ├─ data/places.json · data/i18n/   처음 채우는 여행지 자료 + 9개 언어 번역(로컬 · 테스트용)
[app  Flutter] ──┴→ [api  FastAPI] ───┼─ data/stops.json                 정류장 4,079곳 (위치 · 공식 영어 이름)
                                      ├─ 제주 버스정보시스템              실시간 도착
                                      └─ Gemini                          챗봇 답 · 관리자 AI 제안 · 번역

[api/tools/build_stops.py]  공공데이터포털 파일 2개 → 우리 기준으로 합치기 → data/stops.json
```

- 화면(web · app)은 바깥 서버를 직접 부르지 않고 **반드시 우리 서버(api)를 거칩니다.** 키는 서버에만 있습니다.
- 서버는 `routers/`(주소) → `services/`(일) → `data/`(미리 고친 자료) 층으로 나눴고, 바깥 서버 호출은 `deps.py` 로 주입해 테스트에서 가짜로 바꿉니다.

| 폴더 | 내용 |
|---|---|
| `web/` | 웹 화면 (Next.js, Tailwind) |
| `app/` | 앱 화면 (Flutter — 안드로이드 · iOS · 웹). [app/README](app/README.md) |
| `api/` | 서버 (FastAPI) · 데이터 만드는 도구 · 테스트 |
| `supabase/` | DB 표 만들기 (SQL) — 챗봇 무료 횟수 · 관리자 · 여행지 · 드라마 · 번역 |
| `docs/` | 문서 (아래 "문서" 표) |
| `portfolio/` | 제출물 — 영상 · 포트폴리오 · 화면 캡처(`screens/`) |

## 5. 쓴 기술

| 부분 | 기술 |
|---|---|
| 웹 | Next.js 16 · React 19 · TypeScript · Tailwind CSS 4 · Vitest |
| 앱 | Flutter (Dart 3.9) — 안드로이드 · iOS, `http` · `shared_preferences` · `flutter_secure_storage` · `url_launcher` |
| 서버 | Python · FastAPI · httpx · pytest |
| DB · 로그인 | Supabase (PostgreSQL · Auth 이메일 로그인) |
| AI | Google Gemini API (챗봇 · 관리자 AI · 번역) — 개발은 Claude Code 와 함께 |
| 바깥 자료 | 제주 버스정보시스템 오픈 API · 공공데이터포털 정류장 파일 |
| 배포 | Vercel (웹 · 서버 두 프로젝트) |

## 6. 내가 한 일

혼자 만든 프로젝트입니다. 코드는 AI(Claude Code)와 함께 썼고, **무엇을 만들지 · 어떻게 나눌지 · 맞게 됐는지는 제가 정하고 확인했습니다.**

| 내가 정하고 확인한 것 | AI 가 도운 것 |
|---|---|
| 문제 고르기(차 없는 외국인의 "정류장에서 내린 뒤"), 대상 · 10개 언어 · 기능 범위 | 코드 초안 · 테스트 초안 |
| 구조 규칙(화면은 서버만 부름, 키는 서버에만, 층 나누기) — [AGENTS.md](AGENTS.md) | 규칙에 맞춘 코드 작성 |
| 여행지 36곳 · 드라마 촬영지 고르기, 사진은 저작권 분명한 것만 | 소개 글 · 9개 언어 번역 초안(다른 에이전트가 독립 검토) |
| 기능 하나씩 테스트 → 화면 확인 → 커밋, 확인 못 한 것은 ⏳ 로 기록 | 오류 원인 찾기 제안 |
| 실제 iPhone 설치, 원어민 친구들에게 직접 써 보게 하고 의견 듣기 | — |
| 무료 등급 · 개인정보 · 스토어 조건 확인과 결정 | 약관 · 문서 정리 |

강사 샘플 [제주 한 바퀴](https://github.com/lsy3709/jeju-hanbakwi)(날씨 · 취향으로 일정을 짜 주는 AI 플래너)의 뼈대 — web · app · api 세 폴더, 서버를 거치는 구조, 층 나누기, 테스트 습관 — 를 가져와서 주제를 바꿨습니다.

| 샘플 | 내 프로젝트 |
|---|---|
| 한국 여행자를 위한 일정 플래너 | **차 없는 외국인**의 "정류장에서 내린 뒤" 문제 |
| 한국관광공사 TourAPI → DB | 공공데이터포털 정류장 2개 파일을 합친 **정류장 4,079곳** + 직접 고른 여행지 36곳 |
| 날씨 API | **제주 버스정보시스템 실시간 도착** (서버에서 인증서 문제를 고쳐서 부름) |
| 한국어 화면 | **10개 언어**(화면 문구 + 여행지 내용), 아랍어 오른쪽→왼쪽 배치, 한국어 이름에 읽는 법 |
| AI 일정 짜기 · 구글 로그인 | **여행 질문 챗봇** — 이메일 로그인(앱은 메일 속 6자리 코드), 계정마다 무료 3번, 본인 키는 기기에만 |
| 안드로이드 앱 | 안드로이드 + **iOS**(시뮬레이터, 실제 iPhone 설치) |
| — | 네이버 지도 · 카카오맵으로 넘기기, 택시 기사님께 보여 주는 화면 |
| — | [개인정보 처리방침](https://jeju-without-a-car.vercel.app/privacy) · 가입 전 필수 동의(서버가 강제) · 앱 · 웹 안에서 **계정 삭제** — 스토어 조건까지 맞춤([스토어 안내](docs/store.md)) |
| — | **관리자 화면**(웹 · 앱) — AI 가 바꿀 목록을 제안하고 관리자가 골라 반영 |

## 7. 막힌 것과 해결

| 막힌 것 | 해결 |
|---|---|
| 제주 버스 서버를 브라우저에서 부르면 CORS · http 로 막힘 | 화면은 우리 서버만 부르고, 서버가 버스 서버를 대신 부름 |
| 배포 서버에서 버스 서버 인증서 오류 | 빠진 중간 인증서를 `api/certs/` 에 넣어 서버에서 고침 |
| 번역 파일이 빠져도 서버가 영어로 돌려줘서 몰랐음 | 언어 목록을 세 곳(웹 · 앱 · 서버)에 맞추는 규칙 + 테스트, 실패는 화면에 보이게 |
| Gemini 무료 등급은 모델마다 한도가 다름(404 · 429) | 실제로 불러 보고 모델을 고름, 모델 이름은 환경변수로 |
| Supabase 기본 메일 서버는 시간당 2통 · 양식 못 바꿈 | 앱은 딥링크 대신 메일 속 6자리 코드로 로그인, SMTP 연결은 다음 할 일로 |
| iPhone 에서 debug 빌드가 아이콘으로 안 열림 | release 빌드로 설치하는 방법을 찾아 문서에 남김 |
| 아랍어는 오른쪽→왼쪽이라 화면이 깨짐 | 왼쪽 · 오른쪽 대신 시작 · 끝 기준으로 바꾸고, 지도만 왼쪽→오른쪽으로 고정 |
| AI 번역에 한글이 섞여 나옴(일본어 「涯월」) | 배포 DB 번역을 직접 확인해 고침 — 번역은 반드시 사람이 다시 봄 |

## 8. 배운 점

- **화면은 서버만 부른다**: 제주 버스 서버는 브라우저에서 직접 부르면 CORS · http 로 막혔습니다. 서버를 거치게 하니 키 숨기기 · 오류 문구 통일 · 테스트(가짜 서버)까지 한 번에 풀렸습니다.
- **조용한 실패가 제일 무섭다**: 서버는 모르는 언어를 영어로 돌려주기 때문에, 번역 파일 4개가 커밋에서 빠진 것을 한참 뒤에야 찾았습니다. 앱도 언어를 바꾸다 실패하면 말없이 앞 언어로 남아 있어서 "다시 시도" 안내를 더했습니다. 실패는 눈에 보이게 만들어야 합니다.
- **AI 번역은 검토가 필요하다**: 언어마다 번역 → 다른 에이전트가 독립 검토하는 순서로 하니, 몽골어에서 동백을 '월계수'로 쓴 것 같은 오류가 잡혔습니다. 그 뒤 원어민 친구들(중국 · 러시아 · 몽골 · 인도)에게 직접 써 보게 하고 의견을 들었습니다.
- **무료 등급의 한계를 먼저 확인한다**: Supabase 기본 메일 서버는 시간당 2통, 메일 양식도 못 바꿉니다. Gemini 무료 등급은 모델마다 한도가 달라 실제로 불러 보고 모델을 골랐습니다.
- **폰은 PC와 다르다**: iPhone 에서 debug 빌드는 아이콘으로 열리지 않아 release 빌드로 설치해야 했고, 아랍어는 여백 · 정렬을 시작/끝 기준으로 바꿔야 했습니다.
- **작게 나눠 확인하고 기록한다**: 기능 하나씩 테스트(pytest 185 · vitest 90 · flutter test 183) → 화면 확인 → 커밋, 확인 못 한 것은 [체크리스트](docs/CHECKLIST.md)에 ⏳ 로 남겼습니다.

## 9. 출처

- 제주특별자치도 버스정류소현황 · 버스정류장외국어번역정보 — 공공데이터포털(data.go.kr)
- 제주 버스정보시스템 오픈 API — 실시간 도착
- 통계청 행정구역 경계(southkorea-maps) — 지도 그림
- Google Gemini API — 챗봇, Supabase — 로그인 · DB, Vercel — 배포
- 강사 샘플 [lsy3709/jeju-hanbakwi](https://github.com/lsy3709/jeju-hanbakwi) — 구조 · 문서 형식
- 여행지 소개 글 · 번역은 AI(Claude · Gemini)로 만들고 검토했습니다. 원어민 친구 4명이 직접 써 보고 의견을 줬지만, 10개 언어 전체를 원어민이 검수하지는 않았습니다.
- 소개 영상의 숫자(기사 원문에서 확인):
  - 2025년 제주 외국인 관광객 224만 2,187명(+17.7%), 국적별 중국 70.2% · 대만 10.4% · 일본 3.7% · 미국 2.5% · 홍콩 2.2% · 싱가포르 2.1% — 제주도관광협회 집계, [헤럴드경제 2026.2.2](https://biz.heraldcorp.com/article/10667544) · [머니투데이 2026.1.31](https://www.mt.co.kr/society/2026/01/31/2026013121534332900)
  - 외국인 개별여행객 90.1%, 택시 · 버스 이용률 30% 넘음 — 제주관광공사 「2024 제주도 방문관광객 실태조사」, [한국경제 2025.3.31](https://www.hankyung.com/article/2025033103377) · [세계일보 2025.4.1](https://www.segye.com/newsView/20250401511536)
  - 버스를 탄 외국인 하루 평균 1,135명(2024년 8~10월 버스 QR 결제) — 제주도 분석, [세계일보 2024.12.5](https://www.segye.com/newsView/20241205514494)
  - 구글 지도의 한국 내 길 안내 제한 — [뉴시스 2025.3.14](https://www.newsis.com/view/NISX20250314_0003099281), 네이버 지도 영어 · 중국어 · 일본어만 지원(방한 외국인 56.2% 사용) — 한국관광공사 자료, [아주경제 2024.10.9](https://www.ajunews.com/view/20241009094643618)
  - 내레이션은 macOS 신경망 음성(Minji)으로 만들었습니다.

## 다시 열었을 때 실행하기

처음 세팅(아래 "처음 실행하기")이 끝나 있다면, 명령 하나로 켜고 끕니다(macOS · Linux).

```bash
cd /Users/Smauel/Desktop/work/jeju-without-a-car
./scripts/start.sh     # 서버(8000) + 웹(3000)을 뒤에서 켜고, 켜질 때까지 기다림
./scripts/stop.sh      # 둘 다 끄기
```

- 켜진 뒤 브라우저에서 <http://localhost:3000>, API 문서는 <http://localhost:8000/docs>.
- 터미널을 닫아도 계속 돕니다. 기록은 `.run/api.log` · `.run/web.log`.
- 이미 켜져 있으면 그대로 둡니다. 코드를 바꿔 다시 켜려면 `stop.sh` → `start.sh`.

직접 따로 켜고 싶을 때(각 터미널에서 `Ctrl+C` 로 끔):

```bash
cd api && source .venv/bin/activate && uvicorn main:app --reload   # 터미널 1
cd web && npm run dev                                              # 터미널 2
```

`web/.env.local` 이 없어도 서버 주소는 `localhost:8000` 으로 자동 잡힙니다.

**앱 (선택) — Flutter**

```bash
cd /Users/Smauel/Desktop/work/jeju-without-a-car/app
flutter run -d chrome --dart-define-from-file=env.json
```

`env.json` 이 서버 `localhost:8000` 을 가리킵니다. 서버를 켜지 않고 배포 서버로 보려면 `env.deployed.json` 을 씁니다.

**막힐 때**
- `.venv` 가 없다는 말이 나오면 "처음 실행하기 › 1. 서버" 를 먼저 하세요.
- 3000 · 8000 포트가 이미 쓰이고 있다는 말이 나오면 `./scripts/stop.sh` 로 끄고 다시 켭니다(다른 터미널에서 직접 켠 것도 포트로 찾아 끔).
- 번역이 영어로만 나오면 서버를 껐다 다시 켜세요(번역 파일은 서버가 처음 읽을 때 기억합니다).
- 키(Gemini · Supabase)는 `api/.env` 에 있어야 챗봇이 동작합니다. 키 파일은 공개 저장소에 올라가지 않습니다.

## 문서

| 문서 | 내용 |
|---|---|
| [구조와 설계](docs/architecture.md) | 층 나누기, 자료가 흐르는 길, 테스트 |
| [API 명세](docs/api.md) | 서버 주소와 응답 모양 (웹이 쓰는 약속) |
| [데이터](docs/data.md) | 정류장 파일 합치는 방법, 여행지 고르기, 출처와 한계 |
| [배포 안내](docs/deploy.md) | Vercel 에 서버·웹 두 프로젝트로 올리는 순서 |
| [앱 스토어 안내](docs/store.md) | Google Play · App Store 가입 조건 · 비용 · 올리는 순서 |
| [개인정보 처리방침](https://jeju-without-a-car.vercel.app/privacy) | 수집 항목 · 위탁 · 동의서 · [계정 삭제 방법](https://jeju-without-a-car.vercel.app/privacy#delete) (글: `web/src/lib/privacy.ts`) |
| [체크리스트](docs/CHECKLIST.md) | 무엇을 확인했고 무엇이 남았는지 |

## 지키는 규칙

1. 화면(web)은 외부 API 를 직접 부르지 않고 **반드시 서버(api)를 거칩니다.** (제주 버스정보 서버는 브라우저에서 직접 부르면 CORS·http 문제로 막힘)
2. 외부 데이터는 미리 받아 **우리 기준으로 고쳐 `api/data/` 에** 둡니다.
3. 비밀 키(Gemini · Supabase)는 `api/.env` 와 Vercel 환경변수에만 둡니다(`.env` 는 git 에 올라가지 않음). 웹 · 앱에는 공개용 값만 들어갑니다.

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
