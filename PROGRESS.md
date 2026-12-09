# PROGRESS

## 완료한 것
- 발표 자료에 친구들의 반응 더함(2026-12-08 밤, 사용자 요청): `jeju_story.key` 16장(11번 「10 친구들의 반응」) · PPTX · PDF · 영상 2분 58초(3분 12초에서 내레이션 몇 문장을 빼고 줄임, 검수 장면에 사용 허락 글씨) · 자막 · 발표 대본 약 3:01. 대만 친구 말은 '간체 · 번체'로 씀(사용자 결정). 영상(`jeju_story.mp4`)만 사용자 요청으로 커밋 · 공개(2026-12-09, 링크로 보려고), 나머지 발표 파일은 커밋 안 함. 넣은 스크립트 scratchpad `kn/feedback.py`, 영상은 옛 scratchpad `kn/video.py`(고치기 전 `backup/video_before_feedback.py`).
- 제출 체크리스트 4단계(2026-12-08, 사용자 요청): ①GitHub README(쓴 기술 · 내가 한 일 · 막힌 것과 해결, 957c4b0) ②노션용 `portfolio/notion.md`(6dc324e) ③짧은 발표 7장 `portfolio/jeju_short.*`(d46ebef, 15장 복사본 — 원본은 그대로) ④발표 준비 `portfolio/presentation_prep.md`(462f551, 대본 · 시연 순서 · 예상 질문 3개). 7장 만든 스크립트는 scratchpad `/private/tmp/claude-501/s/047433658755/scratchpad/kn/short.py`(재부팅하면 사라질 수 있음, Keynote 를 직접 고쳐도 됨).
  남은 것(사용자): GitHub 프로필 Pin · 노션 붙여 넣고 게시 → 링크 주면 로그아웃 상태로 열어 확인 · 시간 재며 2번 연습 · 발표 PC 글꼴.
  곁 세션 PR #1(AI 번역 한글 거르기)이 우도 중국어 「电动滑板车」(전동 킥보드 뜻, 우도 전동 스쿠터와 다름)를 찾아 电动车 · 電動機車 로 고쳐 PR #1 에 올림(2a3010d) — PR 을 합치기 전까지 배포 서버는 옛 글.
- 일본어 번역 오류 고침(2026-12-08, 사용자 승인): 배포 DB `place_i18n`(관리자 AI 다시 번역)이 파일 번역보다 앞서서 애월 「涯월」 · 금능 소개 「협재」가 보였음 → 그 세 칸만 「涯月」 · 「挟才」로 고침, 배포 서버 · 일본어 웹 화면 확인. 번역이 이상하면 파일보다 DB 를 먼저 볼 것. ⏳ AI 번역에 한글이 섞이지 않게 서버에서 거르기(작업 카드로 제안만 함).
- 최종 발표 서사형 자료(2026-12-08, Keynote 15장 · 영상 2분 55초 · Minji 음성 · -15.9 LUFS · 발표 대본 2분 51초): `portfolio/jeju_story.key`(원본) · `.pptx` · `.pdf` · `.mp4` · `.srt` · `_script.txt`(영상 내레이션) · `_speech.md`(사람이 읽는 3분 발표 대본). 흐름: 나의 이야기 → 친구들의 어려움(「한글에 최적화된 정보」로 순화) → 구글 지도 실제 화면 → 왜 → 타겟 → 4단계 → 현장 기능 → 언어 · 드라마 · 챗봇 → **원어민 친구들의 검수**(중국어 · 러시아어 · 몽골어 · 힌디어 원어민, 몽골어 친구는 러시아어 · 힌디어 친구는 영어 화면을 봄, 모든 사진 사용 허락 — 사용자 확인) → API 6개 → 구조 → 숫자 · 관리자 AI 봇(이미 있는 기능) → **기대효과** → 마무리. 배운 점 · 다음 할 일 · 자동 테스트 숫자는 사용자 결정으로 뺌.
  사용자 결정(2026-12-08): 이번 발표 자료(15장 · 2분 55초 영상 · 대본)는 **커밋하지 않음** — 작업 파일로만 둠. 나중에 커밋하자고 하면 `portfolio/jeju_story*` · PROGRESS.md · docs/CHECKLIST.md 만 — 사용자 파일 `interview_script.*` · `jeju_final.*` · `midterm2_submission.txt` 는 빼고, 해외 선교 이야기와 친구들 얼굴 사진이 공개 저장소에 올라간다고 다시 알림.
  주의: **PPT 는 처음부터 다시 만들지 말고 기존 `jeju_story.key` 를 열어 고칠 것(사용자 요청, 사용자도 직접 고침)**. 영상은 그 Keynote 에서 내보낸 그림으로 만듦. 스크립트는 저장소 밖 `/private/tmp/claude-501/s/149691544321/scratchpad/kn/`(video.py · reviews.py · speech.py · patch_13_14.py · tts_batch.swift, Minji 는 `swift` 로만)에만 있어 재부팅하면 사라질 수 있음. 검수 영상 원본은 사용자 `~/Downloads/IMG_7522 · 7523 · 7528 · 2963 · 2964.MOV`.
- 커서 페이지네이션 점검(2026-12-07): 서버(여행지 · 드라마 id 순, 사용자 [가입일, id]) · 웹 · 앱 모두 커서 방식이고 검색어 · 거르기와 함께 동작. 고칠 결함 없음 → 빠진 테스트만 더함(pytest 184 · flutter test 170).
- 관리자 AI 번역 한글 섞임 막기(2026-12-08, 브랜치 `claude/distracted-bun-ab3a56` → PR #1, ⏳ main 에 안 합침 · 배포 안 함): 한국어가 아닌 번역의 이름 · 지역 · 일본어 읽는 법에 한글, 소개 괄호 밖 한글이 있으면 아무 언어도 저장하지 않고 502 `ai_failed`(`services/admin_ai.has_stray_hangul`). 같은 PR 에 외돌개 중국어 이름 外乭开 → 独立岩 · 獨立岩(비짓제주 · 관광공사 공식 표기, 乭 은 한국에서만 쓰는 한자), 우도 중국어 소개 电动滑板车 · 電動滑板車(전동 킥보드) → 电动车 · 電動機車. 다음(제안): 번역 프롬프트에 "한글을 쓰지 말 것" 한 줄.
- 관리자 AI ①서버(2026-12-07): `POST /admin/ai/plan` → Gemini 가 바꿀 것 목록(add · update · hide · show)만, 서버가 같은 규칙으로 errors 붙임, 저장 안 함. `services/admin_ai.py`.
  사용자 결정: 미리보기 후 적용 · 추가/수정/숨기기 · **AI 가 번역까지** · **웹 + 앱**. ✅ ②웹 AI 탭(`components/AdminAi.tsx` · `hooks/useAdminAi.ts` · `lib/adminAi.ts`). 다음:
  ③번역 서버 ✅(2026-12-07, 사용자 결정 b안: 영어를 고쳐도 번역은 그대로, 관리자가 "다시 번역"): `POST /admin/ai/translate/{id}` → 9개 언어 번역을 표 `place_i18n` 에 저장, `/places?lang=` 이 파일 번역 위에 칸별로 덮음. pytest 166.
  ③-2 웹 ✅(2026-12-07): 여행지 탭 「번역」 버튼 · AI 반영(추가 · 글 수정) 뒤 자동 번역 · 실패 안내. 배포 DB 에 `place_i18n` 적용함(사용자 승인). ⏳ 실제 Gemini 로 한 곳 번역해 품질 확인(배포 DB 에 씀).
  관리자 CRUD 점검(2026-12-07): 서버 · 웹에 여행지 · 드라마 · 사용자 목록 · 검색 · 추가 · 수정 · 숨김(지우기 없음, 규칙) 있음. 사용자 결정 순서: ②목록 거르기 ✅ → ①앱 관리자 화면(지금, 아래 ④).
  ④앱 관리자 화면 — ✅ A(2026-12-07): `lib/admin.dart` · `controllers/admin_controller.dart`(AdminAccessController · CursorListController · AdminSpotsController) · `screens/admin_screen.dart`, 들어가는 곳은 챗봇 계정 줄 「관리자」 링크. ✅ B 폼(2026-12-07): `admin.dart`(SpotForm · checkSpot · toInput · changedFields · fieldErrorKey) · `SpotFormController` · `screens/admin_spot_form_screen.dart` · api_client `_send`(PATCH) · 422 errors. ✅ C 드라마 탭(2026-12-07): `AdminDramasController` · `DramaFormController` · `screens/admin_drama_form_screen.dart` · 관리자 화면 탭(IndexedStack) · 공용 `AdminListSection`. ✅ D 사용자 탭(2026-12-07): `AdminUser`(models/place.dart) · api `adminUsers` · `setUserSuspended` · `AdminUsersController` · `AdminUsersView`(정지는 확인 창, 자기 계정은 단추 없음), `AdminListSection` 의 추가 단추 · 거르기는 없으면 안 그림. 날짜는 intl 이 없어 2026-12-07 꼴. ✅ E AI 탭(2026-12-07): `lib/admin_ai.dart`(web adminAi.ts) · `AiChange`/`AiPlan`(models/place.dart) · api `aiPlan` · `coordMapUrl` · `AdminAiController` · `AdminAiView`, 탭 순서 web 과 같게(여행지 · AI · 드라마 · 사용자), 반영하면 `ValueNotifier` 로 여행지 목록 다시 받음. **앱 관리자 A~E 끝.** 남은 것: 실제 관리자 로그인 확인(SMTP 연결 뒤), 칸 오류 색(Material 빨강 → 감귤색). 눈에 띈 것: 칸 오류 색이 Material 빨강(웹은 감귤색). 화면 확인은 임시 `lib/main_admin_demo.dart`(MockClient + SecretStore.memory 가짜 로그인)를 만들어 `flutter run -t` 로 보고 지움 — debug 빌드는 아이콘으로 안 열림.
  여행지 사진(사용자 결정 2026-12-07): **여행지마다 사진 1장, 주소(URL)만 입력**(업로드 · Storage 버킷 안 함). 칸 `photo: {url, credit, license} | null`, 저작권 있는 사진 금지(직접 찍음 · 공공누리 · CC 만, 출처 필수). 순서: 사진을 B 보다 먼저.
  사진 단위: ✅①서버 · 자료 모양(2026-12-07, pytest 179, 오류 칸 `photo.url` · `photo.credit` · `photo.license`, https 만, PATCH null = 빼기, AI 제안은 사진 버림 → `admin.SPOT_FIELDS` vs AI 용 `FIELDS`) → ②웹 카드: **보류**(2026-12-07, 사진 위 작은 출처 띠로 만들었다가 사용자가 "이상하다"며 카드 사진을 통째로 되돌림 ab261e4 → revert. 서버 photo 칸은 남김). 다시 할 때는 모양부터 사용자에게 확인 → ③앱 카드 `Image.network`(errorBuilder 로 숨김) → ④관리자 폼(웹 · 앱, 사진 세 칸 · 빼기) → ⑤사진 채우기(사용자가 고르거나 출처 분명한 것만).
  (원래 계획) 앱에는 관리자가 아직 하나도 없음. 웹 `components/Admin*.tsx` · `hooks/useAdmin*.ts` · `lib/admin*.ts` 를 옮김. 로그인은 이미 있는 `controllers/auth_controller.dart`(챗봇 이메일 코드) 토큰을 씀. 들어가는 곳: 로그인한 사람에게 `/admin/me` 가 200 이면 메뉴에 「관리자」가 보임(서버가 막으므로 숨김은 편의일 뿐).
    단위(화면 하나씩, 각각 flutter test · analyze → 시뮬레이터 확인 → 커밋): A 들어가기 + 여행지 목록(검색 · 상태/지역 거르기 · 더 보기 · 숨기기 · 번역) → B 여행지 추가 · 수정 폼(`lib/admin.ts` 검사 규칙을 `admin.dart` 로, `admin.test.ts` 경우를 `admin_test.dart` 에) → C 드라마 탭 → D 사용자 탭(정지 · 해제, 자기 계정 정지 단추 없음) → E AI 탭(제안 · 골라 반영 · 반영 뒤 번역).
    api_client 에 PATCH 와 인증 헤더 GET/POST 가 필요. 문구는 web en/ko 의 `admin.*` 를 gen_messages 로(키 그대로).
  주의: AI 좌표는 수백 m 틀릴 수 있음(지미봉 실측 비교). 화면 확인은 실제 Supabase 에 쓰지 않으려고 페이지 안 가짜 서버로 함.
- 여행지 카드 버튼 6개를 "이곳으로 가기 ▾" 로 접음(웹 · 앱, 2026-12-07). 10개 언어 `card.actionsShow/Hide`. ⏳ 앱 시뮬레이터 화면 확인 안 함.
- 우리들의 블루스 촬영지(2026-12-07): 새 6곳(고성오일시장 · 성산포항 · 가파도 · 비양도 · 신창풍차해안도로 · 금능해수욕장) + 올레시장 · 월정리 · 성산일출봉 태그, 드라마 `our-blues`, 36곳. 배포 Supabase 채움 · 태그 완료(배포 서버 36곳 확인). 금능해수욕장은 관리자가 먼저 넣은 글 · 번역을 그대로 둠(블루스 언급 없음). 뺀 곳 · 근거는 docs/data.md.
- 재혼황후 제주 촬영지 4곳 + 드라마(c4841db, 2026-12-07): 배포 Supabase 채움 · 배포 서버 30곳 확인. ⏳ 번역 9개 언어 독립 검토 안 됨, 웹 · 앱 화면 확인 안 함.
- 웹 화면을 Flutter 앱으로 옮김(브랜치 `my-jeju`). 안드로이드 에뮬레이터 · iOS 시뮬레이터 · 실제 iPhone(`MINI`)에서 배포 서버로 확인.
- 실시간 버스 인증서 문제를 서버에서 고침(`api/certs/`, main 에 배포됨).
- 실제 iPhone: debug 빌드는 아이콘으로 안 열림 → `flutter run -d MINI --release --dart-define-from-file=env.deployed.json` 으로 설치(app/README, CHECKLIST, 커밋 02d2e68).

## 지금 하던 것 — 여러 언어 지원(서버 · 웹 · 앱 틀 끝, 다음은 번역 채우기)
사용자가 고른 것(2026-12-03):
- 언어 10개: 영어(`en`, 기본) · 한국어(`ko`) · 日本語(`ja`) · 简体中文(`zh-Hans`) · 繁體中文(`zh-Hant`) · Русский(`ru`) · العربية(`ar`) · Bahasa Indonesia(`id`) · हिन्दी(`hi`) · Монгол(`mn`, 키릴 문자)
  - 말레이어는 안 함: 말레이시아 사람은 영어나 중국어를 잘해서(사용자 판단).
  - 아랍어는 오른쪽→왼쪽 배치를 새로 잡아 손봄(사용자 요청).
- 번역 범위: 화면 문구 + 26곳 여행지 내용(이름 · 소개 · 정류장 이름 · 지역). 서버가 `?lang=` 으로 받은 언어 값을 돌려줌(응답 모양 그대로, 없으면 영어).
- 읽는 법(say): 일본어만 가타카나, 나머지는 지금 로마자.
- 앱은 고른 언어를 `shared_preferences` 로 기억(설치 승인받음). 웹은 localStorage.
- 처음에는 폰 · 브라우저 언어를 따르고, 화면 위 언어 버튼으로 바꿈.

- 언어 칸: 앱 · 웹 **맨 위**에 한 줄 "🌐 English ▾" → 누르면 10개 목록(사용자 결정).
  - ✅ 웹: `lib/i18n.ts`(목록 · `matchLang` · `pickLang`) + `hooks/useLanguage.ts`(localStorage) + `components/LanguageBar.tsx`. 아직 고르기 · 기억만, 글자 번역 · `<html lang dir>` 은 다음.
  - ✅ 앱: `lib/i18n.dart` + `controllers/language_controller.dart`(LanguageStore 주입) + `language_store.dart`(shared_preferences) + `widgets/language_bar.dart`(HomeShell appBar). 아직 고르기 · 기억만.

  - ✅ 서버: `/places` · `/places/{id}` · `/stops/nearest` 에 `?lang=`. `services/i18n.py` 가 `data/i18n/<lang>.json`(places: id 로, stops: 한국어 이름으로)을 영어 위에 덮음. 모르는 언어 · 빈 칸은 영어. 규칙은 docs/api.md "언어" · docs/data.md "번역" · AGENTS.md. 번역 파일은 아직 없음(4번에서).

  - ✅ 앱: 웹 JSON → `dart run tool/gen_messages.dart` → `lib/messages.g.dart`(직접 고치지 않음, `test/messages_sync_test.dart` 가 같은지 봄). `i18n.dart` 의 `Translator`(웹과 같은 규칙), `i18n_scope.dart`(`context.tr`, 아랍어 rtl delegate — flutter_localizations 없이, `autoDirection`). 언어가 바뀌면 places 를 `?lang=` 으로 다시 받음. 지도는 `Directionality(ltr)`. 앱 전용 문구는 `en.json` 의 `app.*`.
  - ✅ 웹: 문구는 `web/src/lib/messages/<lang>.json`(납작한 키, 지금은 en 만). `lib/i18n.ts` 의 `translator`(없는 문구는 영어 · `tn` 복수형 · 아랍어 고립 문자 · `sentences`), `hooks/useLanguage.ts` 의 `useT()`. `api.ts` 에 lang, `usePlaces(lang)` · `useMyLocation(lang)`. `<html lang dir>` 은 page.tsx 의 effect. 왼쪽/오른쪽 → 시작/끝, 지도는 `dir="ltr"`. 서버 글에는 `dir="auto"`. brand.ts 에는 이름만 남김. 지도 이름표 폭은 `labelWidth`(한·중·일 글자 13px).

## 다음 할 일 (한 단위씩: 테스트 → 커밋 → 푸시)
1. ~~서버~~ 끝남
2. ~~웹~~ 끝남
3. ~~앱~~ 끝남
4. 번역 채우기 — 사용자가 "9개 한꺼번에"를 고름(2026-12-03): 언어마다 번역 에이전트 → 독립 검토 에이전트(워크플로), 결과는 scratchpad `tr/<lang>/web.json · api.json` 에 먼저 쓰고 `tr/check.py` 로 검사 → 프로젝트로 옮김(`web/src/lib/messages/<lang>.json` + `i18n.ts` 의 `MESSAGES` 등록 + 앱 `gen_messages` + `api/data/i18n/<lang>.json`) → vitest · pytest · flutter test → 화면 확인 → 언어마다 커밋. 정류장 번역은 26곳의 정류장만(나머지 가까운 정류장은 영어). say 는 일본어만 가타카나. 한국어는 name 을 name_ko 와 똑같이.
   - ✅ 1차(2026-12-03): zh-Hans · ja · ru · ar · ko — web(5개 파일) · i18n.ts · api i18n(5개) · 앱 messages.g.dart 재생성 · screens_test.dart ar/ko 테스트 수정 → 전체 테스트 86+37+39 통과 → 커밋 5612c21
   - ✅ 2차(2026-12-03): id · hi · mn · zh-Hant — 전체 테스트 86+37+39 통과 → 커밋 5a6c8b2
   - ✅ 웹 · API Vercel 배포 완료(2026-12-03).
5. 배포 후 웹 · 실제 iPhone 확인, CHECKLIST 갱신
   - my-jeju → main 합치기 허락(운영 배포는 main)
   - 실제 iPhone(`MINI`) 연결 · 잠금 해제 확인
   - 웹 · 앱 10개 언어 모두 확인

## 그다음 — 챗봇(Gemini) · 계획 확정(2026-12-03), 번역이 다 끝난 뒤 시작
사용자가 고른 것: 번역 먼저(4번 B), 그 밖은 모두 A.
- 범위: 제주 여행 · 이 서비스 질문만. 26곳 자료와 버스 · 네이버 지도 쓰는 법을 바탕으로 답하고, 관계없는 질문은 정중히 거절. 답은 고른 언어(lang)로.
- 자리(웹): 오른쪽 아래에 떠 있는 "💬 Ask" 단추 → 아래에서 올라오는 대화창. 앱도 비슷하게.
- 실시간 버스 질문은 처음엔 안 함(여행지 자료만). 잘 되면 다음 단위에서 함수 호출로 우리 `/arrivals` 를 쓰게.
- 구조: 키는 서버에만. 웹 · 앱 → 우리 서버 `POST /chat` → Gemini. 화면에서 Gemini 를 직접 부르지 않음(AGENTS.md).
- 단위: ① 서버(`docs/api.md` 먼저 → `POST /chat` · `services/chat.py` · `deps.py` 로 주입해 pytest 가짜 Gemini · 키 없음/한도 넘음은 안내 문구) ② 웹(`api.chat` · `useChat` · 대화창 · 기다리는 중/오류 상태 · 문구는 en.json) ③ 앱(같은 화면).
- 키 · 모델: `GEMINI_API_KEY`, `GEMINI_MODEL`(바뀔 수 있어 환경변수, 키를 넣은 뒤 쓸 수 있는 모델 확인). 새 패키지 없음(이미 있는 httpx 로 REST).
- 지킬 것: 메시지 길이 · 보내는 대화 수 제한, 대화는 서버에 저장 안 함, 대화창에 "개인정보는 적지 마세요"(무료 등급은 Google 이 입력을 개선에 쓸 수 있음 — 약관 확인해서 적기). `api/.env` 는 .gitignore 에 있음(확인함).

## 지금 할 일 — 챗봇 2차 (계획 확정 2026-12-04)
현재 상태: `main` 에 사용자 커밋 85a53aa(챗봇 기본형: `POST /chat` · web `Chat.tsx`/`useChat` · 앱 `chat_screen`)가 있고 **푸시 안 됨**.
✅ 0번 끝(2026-12-04): Gemini 를 httpx REST 로(`deps.get_gemini_call`), 실패는 503/429/502 + 정해진 detail, 기본 모델 `gemini-3.5-flash-lite`(2.5 flash 404 · 3.5 flash 무료 429), 실측 1.7~5.9초 · 입력 약 2,200토큰. 잘못 커밋된 파일 뺌. ✅ 1번 끝(2026-12-04): 웹 `lib/chat.ts`(+test) · `useChat`(대화 하나, 실패해도 유지, 다시 시도) · `Chat.tsx`(아래 시트, 예시 3, 글자 수, 오류 문구 4종, 시작/끝 속성, 토큰 색) · 10개 언어 문구. 앱은 문구 키만 맞춤(`chat.error`→`chat.error.failed`). 다음은 2번(로그인 · 무료 3번 · 본인 키).
- ✅ Supabase 준비(2026-12-04, CLI 3.5 설치 · 사용자 login): 무료 2개 한도라 `jeju_test_porject`(뭄바이)를 **멈춤**(사용자 선택, 90일 안에 다시 켜야 자료 유지) → 새 프로젝트 `jeju-without-a-car`(ref `bhboyaxmiyhwjlzghubb`, 서울). `api/.env` 에 `SUPABASE_URL` · `SUPABASE_PUBLISHABLE_KEY`(sb_publishable, 웹 · 앱 공개용) · `SUPABASE_SECRET_KEY`(sb_secret, 서버만) · `SUPABASE_DB_PASSWORD`. 이메일 로그인 켬, site_url 웹 주소, 돌아올 주소 웹 · localhost:3000 · 3012. 관리 API 토큰은 키체인 "Supabase CLI"(go-keyring-base64).
- ⚠️ 기본 메일 서버는 **로그인 메일 시간당 2통**(rate_limit_email_sent=2) — 시험용으로만. 실제 서비스 전에 SMTP(예: Resend) 연결 필요(사용자 결정).
- ✅ 2번 서버(137b829): `supabase/migrations/..._chat_usage.sql`(begin_chat 줄 잠금) · `/auth/email` · `/auth/refresh` · `/chat/quota` · `/chat/key-check`. Vercel 서버 프로젝트에 SUPABASE_* 3개 넣음(2026-12-04).
- ✅ 2번 웹(2026-12-04): `lib/auth.ts`(+test) · `hooks/useAuth`(로그인 토큰은 localStorage `chat.session`, # 읽고 지움, 만료 1분 전 연장) · `hooks/useOwnKey`(`chat.ownKey`) · `ChatLogin` · `ChatKeyForm` · 문구 28개 × 10개 언어. 브라우저로 로그인 → 3번 → 키 칸까지 확인.
- ✅ 배포(1fe4b53): 서버 · 웹 모두 실측 통과.
- ⏳ 사용자 확인: 본인 메일로 로그인 메일이 오는지(기본 메일 서버 제한), 맞는 본인 키 넣기.
- ✅ 3번(2026-12-04): 앱은 딥링크 대신 **메일 속 6자리 코드**(사용자 선택). 서버 `POST /auth/verify`(7cba3ab, 배포됨) · Supabase 코드 길이 6. 앱 `auth.dart` · `chat.dart` · `AuthController`(+`SecretStore`, `flutter_secure_storage` 설치 승인) · `ChatLogin` · `ChatKeyForm` · 새 문구 `app.chat.*` 9개 × 10개 언어(번역 → 독립 검토 워크플로). 검토 워크플로가 찾은 "키 칸 취소 안 됨"을 웹 · 앱 모두 고침. flutter test 118 · 웹으로 빌드해 실제 코드 로그인 → 답 확인.
- ⏳ **메일에 코드가 아직 안 보임**: 무료 등급 + 기본 메일 서버는 메일 양식을 못 바꿈(`entitlement_required`). 사용자가 SMTP 를 연결하면 → 내가 관리 API 로 magic link · confirmation 양식에 `{{ .Token }}` 넣기(문구는 이번 세션에서 만든 것: "Or enter this code in the app: …").
- ✅ iOS 시뮬레이터 확인(2026-12-04): 로그인 · 무료 3번 · 키 칸 · 다시 켜도 로그인 유지. ⏳ 실제 iPhone 은 SMTP 연결 뒤.
- 눈에 띈 것(안 고침): 아래 탭 "제주에 대해 물어보세요" 이름이 두 줄로 넘침(한국어).
- ✅ `mn` · `zh-Hant` 빠진 화면 문구(웹 · 앱 공통, 각 26개) 채움(2026-12-04).
- ✅ 언어 바꾸기 실패 시 "다시 시도" 안내(웹 · 앱, 2026-12-04). 참고: 로컬 uvicorn 은 번역 파일을 처음 읽은 뒤 기억(lru_cache)하므로 새 번역 파일을 넣으면 서버를 다시 켜야 함.
- ✅ 서버 번역 파일 id · hi · mn · zh-Hant 더함(2026-12-04, 2차 커밋에 빠져 있었음). mn `drama.title` 러시아어 → 영어 이름으로 고침.
- ✅ 로컬 시작 · 종료 `scripts/start.sh` · `stop.sh`(d0fa3ea).
- ✅ 개인정보 처리방침 `/privacy`(한 · 영) · 수집 · 이용 동의(2026-12-04): 로그인 창 필수 체크, 서버가 `consent` 가 `PRIVACY_VERSION` 과 다르면 400 `consent_required`, 동의 버전 · 시각을 Supabase user_metadata 에(새 가입 때만 저장됨). 버전은 api `config.py` · web `lib/privacy.ts` · app `lib/privacy.dart` 세 곳(pytest 가 맞춰 봄).
- ✅ ③ 계정 삭제 `DELETE /auth/me`(2026-12-04): 서버(관리자 API, cascade) · 웹 확인 칸 · 앱 확인 창. CORS 에 DELETE 더함. ⏳ 앱 시뮬레이터 화면.
- ✅ ④ `docs/store.md`(요금 · 조건은 2026-12-04 공식 안내로 확인) · 안드로이드 release 서명(key.properties, 없으면 debug) · 처리방침 `#delete`. ✅ ⑤ README 링크.
- ✅ 포트폴리오 PPT · PDF(632a9eb, 만든 스크립트는 scratchpad 라 다음 세션엔 없음). ✅ 소개 영상 `portfolio/jeju_intro.mp4`(2분 52초, 신경망 여성 내레이션 Minji(남성 Reed 는 어색해서 바꿈) · 자막 · 근거 숫자 카드 · 사용 방법 7단계 · 기대 효과, 이름 안 넣음. 만든 스크립트는 scratchpad/vid 라 다음 세션엔 없음). 다음: Discord 글 · Drive 글(사용자가 올림). ⏳ 앱에서 계정 삭제 창 확인(로그인 필요), 업로드 키(사용자), AI 답 신고 기능 필요 여부.
사용자가 고른 것: 로그인 = Supabase Auth **이메일 링크 먼저, Google 은 뒤에 더함** · 무료 = **계정마다 평생 3번** · 본인 키 = **그 기기에만 저장**(브라우저 localStorage / 폰), 질문 때만 헤더로 서버에 보내고 서버는 저장 · 기록 안 함.
단위(하나씩 테스트 → 확인 → 커밋 · 푸시):
0. 정리: Gemini 호출을 httpx REST 로(새 패키지 없음, deps.py 주입 유지), 오류 원문(`str(e)`)을 사용자에게 보이지 않게 정해진 안내로, 실수로 커밋된 `translation_result.json`(두 곳) · `web/AGENTS.md` 빼기. docs/api.md 먼저.
1. 웹 챗봇 다듬기: 오른쪽 아래 "💬 Ask" → 아래에서 올라오는 창, 26곳 · 버스 · 네이버 지도만 답하고 나머지 거절, 고른 언어로, 시간표 지어내지 않기, 예시 질문 3개, 질문 500자 · 앞 대화 10개 제한, 기다림 · 오류 · 서버 꺼짐 상태, "개인정보 적지 마세요". pytest · vitest(가짜 Gemini) + 실측(실제 키로 10문항: 언어 · 거절 · 응답 시간 · 토큰) + 브라우저 폰 폭 확인.
2. 제한 · 로그인 · 본인 키: 서버가 Supabase JWT 확인(httpx 로 `/auth/v1/user`), 무료 횟수는 서버가 Supabase 표에 셈(service_role, 원자적 증가), 3번 뒤 본인 키 칸(넣을 때 한 번 불러 확인), 1인 3초 1번 · 서버 키 하루 N번 · CORS 우리 주소만 · 키 로그 금지, 화면에 "무료 질문 n번 남음". 사용자 할 일: Supabase 대시보드에서 이메일(나중에 Google) 켜기, `SUPABASE_URL` · anon · service_role 를 `api/.env` · Vercel 에, 표 SQL 은 내가 줌.
3. 앱에 같은 기능(문구 · 계산 · 테스트 같게), 실제 iPhone 확인.

## 사용자가 할 일 (사람만 할 수 있는 것)
- **SMTP 연결**(앱 로그인에 필요): 메일 서비스(예: Gmail 앱 비밀번호, 또는 도메인이 있으면 Resend)를 만들고 Supabase 대시보드 → Authentication → SMTP Settings 에 넣기. 비밀번호 · 키는 사용자가 직접 입력.
- ~~챗봇 시작 전: `api/.env` 에 키~~ 됨(2026-12-03): 키가 `api/.env.example`(올라가는 파일)에 들어 있던 것을 커밋 전에 찾아 `api/.env`(무시되는 파일)로 옮김. 키는 한 번도 커밋 · 푸시되지 않음.
- 챗봇 배포 때: Vercel **서버** 프로젝트 → Settings → Environment Variables 에 `GEMINI_API_KEY` → 다시 배포. 무료 등급으로 둘지(한도 · 데이터 사용) 결제를 연결할지 정하기.
- 번역 5번(배포 확인) 때: `my-jeju` → `main` 합치기 허락(운영 배포는 main), 실제 iPhone(`MINI`)을 연결 · 잠금 해제해서 확인 도와주기.
- 할 수 있으면: 기계 번역을 원어민에게 검수받기(특히 아랍어 · 힌디어 · 몽골어).

## 지도 교체 (2026-12-07, 사용자 결정: MapLibre + OpenFreeMap positron)
- ✅ 웹: `components/JejuMap.tsx` 를 MapLibre 로(props · FocusRequest 그대로), 카메라 계산 `lib/mapCamera.ts`. 옛 `coast.ts` · `mapView.ts` 는 앱과 맞추려고 남겨 둠(앱도 바꾸면 정리).
- ✅ 웹: 바탕 지도 글자를 고른 언어로(`lib/mapLabels.ts`, 없으면 영어). 아랍어는 RTL 플러그인을 unpkg 에서 필요할 때만 받음.
- ✅ 처리방침에 OpenFreeMap · unpkg 안내(버전은 그대로, 사용자 결정).
- ✅ 앱: MapLibre(`maplibre_gl` 0.28.0) · `lib/map_camera.dart` · `lib/map_labels.dart` · `lib/map_surface.dart`(주입) · `widgets/maplibre_surface.dart`. iOS 최소 15.5. iOS 시뮬레이터 확인.
- 다음: 안드로이드 에뮬레이터 확인(JDK 21 필요), 실제 iPhone, 지도 정류장 모양(범례 네모와 맞추기), 옛 `coast` · `map_view` 정리 여부.

## 관리자 모드 + 커서 목록 (2026-12-07, 사용자 결정: 여행지는 Supabase 표로 · 관리자 화면은 웹만 · 문구는 영어+한국어)
- ✅ ① 서버(aa8a7b5): `routers/admin.py`(`require_admin`, `ADMIN_EMAILS`) · `services/admin.py`(검사 · 커서) · `services/place_store.py`(Supabase 표 / 메모리) · 마이그레이션 `..._admin.sql` 적용 · `tools/seed_places.py` 로 26곳 채움. 일반 `/places` · 챗봇 · `/status` 는 숨긴 곳 뺌. 약속은 docs/api.md "관리자 주소".
- ✅ ② 웹 `/admin`: `hooks/useAdmin.ts`(권한 확인 · 커서 목록) · `lib/admin.ts`(+test) · `AdminList` · `AdminSpots` · `AdminSpotForm` · `AdminUsers`. 가짜 서버로 폰 폭 확인. 실제 로그인은 ⏳.
- ✅ ③ `docs/admin-guide.md`(고객용 한 장).
- ✅ `ADMIN_EMAILS` 를 Vercel 서버 프로젝트 **`jeju-without-a-car-ppc4`** · `api/.env` 에 넣음, 사용자가 배포 웹 `/admin` 로그인 성공(2026-12-07).
- ⏳ 다른 가입자가 생기면 실제 이용 정지/해제 확인. 주의: 로컬 `api/.vercel` 은 앱이 안 쓰는 Vercel 프로젝트 `api` 에 연결돼 있음(거기에도 ADMIN_EMAILS 가 남음 — 지우려면 사용자 승인 필요).
- ⏳ 사용자: Vercel 서버 프로젝트 + `api/.env` 에 `ADMIN_EMAILS`. 실제 이용 정지는 가입자가 생긴 뒤 확인.
- 주의: 관리자가 고친 영어 글은 번역 파일(`data/i18n`)이 있는 언어에서는 안 보임(번역이 덮음). 새 여행지는 다른 언어에서 영어로 나감.

## 드라마 여러 개 (2026-12-07, 사용자 결정: 한 여행지에 여러 드라마 · 손님은 관심 드라마를 골라서 그 촬영지만 봄 · 이름은 영어+한국어)
- ✅ ① 서버: 표 `dramas`(+`data/dramas.json`, 폭싹 속았수다 10개 언어 이름) · `services/dramas.py` · `GET /dramas` · `/places?drama_id=` · `/admin/dramas`. 여행지는 `dramas: [id]`, 옛 `drama` 칸은 남김(옛 앱). DB 의 옛 줄(`drama: true`)은 `places.normalize` 가 읽을 때 바꿈.
- ✅ ② 웹: `lib/dramaFilter.ts`(+test) · `hooks/useDramas.ts` · 첫 화면 드라마 칩 · `PlaceCard` 의 `dramaTitle` · `JejuMap` 의 `dramaIds` · 관리자 `AdminDramas` · 폼 드라마 체크칸(`useAllDramas`). 새 화면 문구 4개 × 10개 언어, 관리자 문구 en+ko.
- ✅ ③ 앱: `lib/drama_filter.dart`(+test) · `PlacesController`(드라마 목록 · `setDrama`) · `widgets/drama_chips.dart` · 카드 이름표 · 지도 `dramaIds`. 앱 첫 지도 위치가 어긋나는 건 원래 있던 문제(⤢ 누르면 맞음).
- ✅ ④ `docs/admin-guide.md` 3번 드라마 탭(넣기 · 여행지에 체크 · 숨기기 · 촬영지 0곳이면 안 보임).
- 다음: 고객이 실제 드라마(우리들의 블루스 · 재혼황후)와 촬영지를 관리자 화면으로 넣음 — 촬영지 정보는 지어내지 않음.

## 주의할 점
- 아랍어는 오른쪽→왼쪽(RTL): 웹 `dir="rtl"` + 왼쪽/오른쪽 대신 시작/끝(logical) 속성, 앱 Directionality + `EdgeInsetsDirectional`. 지도 · 숫자 · 화살표 · 아래 탭 순서를 화면으로 확인.
- 한자는 언어마다 글꼴 모양이 달라 글자에 언어(locale)를 지정. Pretendard 에 없는 글자(아랍 · 데바나가리 · 키릴 등)는 시스템 글꼴로 넘어가는지 확인.
- 안내 "Keep your phone in English": 네이버 지도 지원 언어(한 · 영 · 일 · 중으로 알고 있음 — 먼저 확인)가 아니면(러 · 아랍 · 인니 · 힌디 · 몽골) "영어로 두세요" 유지.
- 번역은 기계 번역 → 원어민 검수 권장(docs/data.md 에 적음). 번역 파일을 넣으면 `test_real_translation_file_is_valid` 가 없는 id · 칸 이름 · 영어에 없는 note 를 잡음.
- 언어를 더하면 web `i18n.ts` · app `i18n.dart` · api `services/i18n.py`(LANGS) 셋 다(pytest 가 웹과 맞춰 봄).
- 웹 문구에서 빈 글은 "번역 안 함"(영어로). 그래서 언어마다 달라야 하는 띄어쓰기 같은 것은 문구가 아니라 코드(`joinSentences`: 。！？ 뒤는 붙임)로 둠.
- `next dev` 를 켜면 `web/AGENTS.md` 를 저절로 만듦 — 커밋하지 않고 지움(`agentRules: false` 로 끌 수 있음, 아직 안 함).
- 화면 확인: Playwright 없음. scratchpad 의 Chrome DevTools 스크립트(폰 흉내)로 찍음 — 세션이 바뀌면 다시 만들어야 함. 헤드리스 Chrome `--window-size=390` 은 창이 약 500px 아래로 안 줄어 오른쪽이 잘려 보임(버그 아님).
- 그 밖: 답은 한국어. pbxproj 의 DEVELOPMENT_TEAM 은 그대로. 메모리 8GB라 에뮬레이터와 시뮬레이터 동시 실행 금지. Vercel 운영 배포는 `main` 에서.
- 남은 ⏳: 실제 iPhone 실시간 버스 · 내 위치. (제안만 함: 네이버 지도를 Safari 거치지 않고 바로 열기)
