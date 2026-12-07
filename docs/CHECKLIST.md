# 체크리스트

✅ 확인함 · ⏳ 아직 (이유)

## 서버 (api)

| 항목 | 상태 | 어떻게 |
|---|---|---|
| 여행지 26곳, 지역·드라마 필터, 없는 id 404 | ✅ | pytest |
| 가까운 정류장 (서귀포 제주은행 80m), 제주 밖 404 | ✅ | pytest + uvicorn 실제 응답 |
| 도착 정보 합치기 · 같은 버스 한 번 · 빠른 순 · 종점 영어 이름 | ✅ | pytest (가짜 응답) |
| 버스정보 서버 고장 → 503 | ✅ | pytest |
| 여러 언어 `?lang=` (`/places` · `/places/{id}` · `/stops/nearest`) | ✅ 틀만 | pytest(가짜 `ja` 번역): 번역 칸만 바뀌고 `name_ko` 는 한국어, 없는 칸 · 모르는 언어(`fr` · `JA` · 빈 값)는 영어, 번역 뒤에도 영어 원본 그대로, 필터 · 404 그대로, 웹 언어 목록과 같음. 로컬 uvicorn: 세 주소 모두 `lang` 을 받고 지금은 번역 파일이 없어 영어. ⏳ 실제 번역(`data/i18n/<lang>.json`)은 다음 단계에서 채움 |
| 제주 버스정보시스템 실제 응답 | ✅ 고침 | 배포 후 503 `CERTIFICATE_VERIFY_FAILED` 였음 — bus.jeju.go.kr 가 https 로 넘기는데 중간 인증서(Sectigo DV R36)를 빠뜨림. `api/certs/` 에 그 한 장을 더해 검증은 켠 채 해결. 배포 서버 `/arrivals?stations=405000292,406000325` 200 (510번 3분 등), 웹 주소 Origin 으로 CORS 헤더 확인. 실제 응답 모양은 docs/api.md |
| Vercel 배포 | ✅ | 서버 `jeju-without-a-car-ppc4.vercel.app` (`/status` places 26 · stops 4,079), 웹 `jeju-without-a-car.vercel.app` (Root `web`, `NEXT_PUBLIC_API_URL` · `ALLOWED_ORIGINS` 연결, CORS 헤더 확인) |
| 챗봇 `POST /chat` (Gemini REST, 새 패키지 없음) | ✅ | pytest(가짜 Gemini 15개): 26곳 자료 · 고른 언어 · 앞 대화가 보내짐, 길이 넘침 422 는 Gemini 를 부르기 전에 막힘, 키 없음 503 · 한도 429 · 실패/빈 답 502 를 정해진 `detail` 로(오류 원문 안 보냄). 고치기 전에는 `google-genai` 가 requirements 에 없어 배포하면 서버 전체가 안 뜨는 상태였음 |
| 챗봇 실측(로컬 uvicorn + 실제 키) | ✅ | 기본 모델 `gemini-2.5-flash` 는 404(새 사용자에게 닫힘), `gemini-3.5-flash` 는 429(무료 한도 없음) → `gemini-3.5-flash-lite` 로. 영어 · 한국어 정방폭포 안내(서복전시관 138 m) 1.7~5.9초, 관계없는 질문은 일본어 · 아랍어로 거절, 질문당 입력 약 2,200토큰 · 출력 약 100토큰 |
| 챗봇 배포 서버 | ✅ | 키가 처음에 웹 프로젝트(`jeju-without-a-car`)에 들어가 503 이었음 → 서버 프로젝트(`jeju-without-a-car-ppc4`) Production 에 넣고 웹 쪽 키는 지운 뒤 다시 배포. 영어 정방폭포 안내 · 한국어 성산일출봉 정류장 안내 · 일본어 거절 200 (1.5~6.3초) |
| 챗봇 로그인 · 계정당 무료 3번 · 본인 키 · 연속(3초) · 하루(200번) 한도 | ✅ | pytest 85개(가짜 Supabase · 가짜 Gemini). 실제 Supabase + 실제 Gemini + 로컬 서버: 무료 2→1→0 뒤 403 `free_used_up`, 본인 키로 답(무료 그대로), 틀린 키 400 `own_key_invalid`, 동시에 3개 → 1개만 통과 · 2개 `too_fast`(줄 잠금), 공개 키로 표 · 함수 직접 부르기 막힘(42501 · 403), 서버 기록에 키 · 토큰 없음. 시험 계정은 지움 |
| 2번 배포 서버(Vercel, SUPABASE_* 3개) | ✅ | 배포 주소로 같은 실측: 로그인 없이 401, 무료 3→0 뒤 403, 바로 또 429 `too_fast`, 틀린 키 400, 맞는 키 확인 · 본인 키 답(무료 그대로), 연장 토큰, 공개 키 막힘, 시험 계정 지움. 배포 웹에서 챗봇을 열면 로그인 칸 |
| 앱용 코드 로그인 `POST /auth/verify` · `redirect_to` 없이 메일 보내기 | ✅ | pytest 93개. 실제 Supabase + 로컬 서버: 관리자 API 로 만든 6자리 코드로 200(토큰 · 남은 무료 3), 같은 코드 다시 400 `code_invalid`, 시험 계정 지움. Supabase 코드 길이 8→6 |
| 로그인 메일에 6자리 코드 넣기(메일 양식) | ⏳ | 무료 등급 + 기본 메일 서버는 양식 변경 불가(`entitlement_required`). 사용자가 SMTP 를 연결한 뒤 양식에 `{{ .Token }}` 을 넣음 |
| 앱 챗봇: 메일 속 6자리 코드 로그인 · 남은 무료 횟수 · 본인 키(폰 보안 저장소) · 웹과 같은 오류 문구 | ✅ | flutter test 118개(가짜 서버: 코드 로그인 · 연장 한 번만 · 연장 중 로그아웃 · 무료 다 씀 → 키 칸 · 틀린 키 지움 · 다시 시도 · 아랍어 배치). 앱을 웹으로 빌드해 폰 폭(375)에서 실제 Supabase + Gemini: 시험 주소로 코드 받기(메일만 건너뛴 로컬 서버) → 관리자 API 코드 "883 640"(띄어쓰기는 저절로 지움) → 남은 3 → 예시 질문에 실제 답(성산일출봉입구 1,017 m) → 남은 2. 시험 계정 지움 |
| 키 칸 "취소"가 거절된 키 뒤에 안 닫히던 버그(웹 · 앱) | ✅ 고침 | 독립 검토 워크플로가 찾음. 웹 `dismissError` · 앱 `dismissKeyError`, 앱 위젯 테스트로 확인. 웹은 lint · typecheck · vitest |
| 앱 챗봇 iOS 시뮬레이터(iPhone 17e) | ✅ | 메일만 건너뛴 로컬 서버 + 실제 Supabase · Gemini: 사용자가 이메일 입력 → 관리자 API 코드로 로그인 → 무료 3번 실제 답 → 남은 0 · "무료 질문 3번을 모두 썼어요" 키 칸(취소 없음), 틀린 키 안내. 앱을 다시 띄워도 로그인 유지(키체인). 시험 계정 지움. 시뮬레이터 글자 입력은 붙여넣기 허락 창 때문에 사용자가 직접 침 |
| 앱 챗봇 실제 iPhone | ⏳ | SMTP 연결 뒤 진짜 메일 코드로 확인 |
| 로그인 메일 실제 발송(사용자 메일) | ⏳ | Supabase 기본 메일 서버는 시간당 2통이고, 팀원이 아닌 주소에는 보내지 않을 수 있음(example.com 은 주소 자체가 거절돼 확인 못 함). 사용자 본인 메일로 배포 웹에서 확인 필요. 실제 서비스 전 SMTP(예: Resend) 연결 |
| 서버 번역 4개 언어(id · hi · mn · zh-Hant) 26곳 · 정류장 26개 | ✅ | 2차 커밋에 빠져 있던 `data/i18n/` 파일. 언어마다 번역 → 독립 검토 에이전트(id 6곳 · hi 11곳 · mn 4곳 · zh-Hant 1곳 고침). pytest 97, `/places?lang=` 로 4개 언어 응답 확인(로컬 · 배포 서버 둘 다). 원어민 검수 안 됨 |
| 개인정보 동의 필수(`/auth/email` 의 `consent`) | ✅ | pytest 103: 동의 없음 · 빈 값 · 옛 버전 → 400 `consent_required` · 메일 안 보냄, Supabase 로 `data.privacy_consent` · 시각 전달, 버전이 웹 · 앱과 같은지. 로컬 curl 로 400 확인. 동의 기록은 새 가입 때만 user_metadata 에 남음(기존 회원은 안 바뀜) |
| 계정 삭제 `DELETE /auth/me` | ✅ | pytest 115(로그인 필요 · 실패 502 · 설정 없음 503 · 관리자 API 에 비밀 키 · 404 는 성공 · CORS 에 DELETE). 실제 Supabase: 시험 계정 → 로컬 서버로 삭제 204 → 회원 404 · `chat_usage` 줄 사라짐(cascade) · 같은 토큰 다시 401. 처음엔 CORS 가 GET · POST 만 허용해 브라우저에서 "연결 안 됨"으로 보였음 → 고침 |

## 웹 (web)

| 항목 | 상태 | 어떻게 |
|---|---|---|
| lint · typecheck · test(52개) · build | ✅ | npm 명령 |
| 화면 문구 번역 틀(`messages/en.json` · `useT`) · `<html lang dir>` · 서버에 `?lang=` | ✅ 틀만 | vitest: 없는 문구는 영어, 복수형(러시아어 1 · 3 · 5 · 21 등)과 Intl.PluralRules 를 0~300 · 10개 언어로 비교, 아랍어 고립 문자, 문구 파일 검사(없는 키 · 자리 이름 · 복수형 꼴 · 여러 수에 쓰이는 꼴의 `{n}`, 일부러 틀린 사전으로 검사 자체도 시험), 지도 이름표 폭(한·중·일 글자는 넓게). 화면: Chrome DevTools 폰 흉내(390×844) + 로컬 서버, 커밋하지 않은 임시 일본어 문구 · 서버 번역으로 — ja: 화면 문구 · 카드 이름 · 가타카나 읽는 법 · 정류장 이름이 바뀜, 화면에서 언어를 바꾸면 `?lang=` 으로 다시 받고 저장. ar: `dir=rtl` 로 언어 칸 · 버튼 · 정류장 상자 줄이 오른쪽부터, 지도는 그대로, 영어로 대신 나온 문장 · 우도 안내의 마침표 순서 정상, 가로 넘침 없음. 서버를 끄면 오류 안내 + Try again. en 화면은 전과 같음. ⏳ 실제 번역은 번역 채우기 단계 |
| 몽골어(mn) · 번체 중국어(zh-Hant) 빠진 문구 채움(지도 · 실시간 버스 · 거리 · `app.*` 등 각 26개) | ✅ 웹 · 앱 화면 | `gen_messages` 다시 만듦, flutter test 118 · analyze, vitest 52 · lint · typecheck 통과. 배포 웹(폰 폭)에서 mn · zh-Hant 로 바꿔 첫 화면 · 지도 · 카드 · 이름표(aria)를 봄: 남은 영어는 언어 목록 이름과 한국어 읽는 법뿐. iOS 시뮬레이터(새 빌드 · 배포 서버): 일본어 → 몽골어로 바꾸니 여행지 이름 · 소개 · 정류장 · 필터가 몽골어로 바뀜. 예전에 깔려 있던 빌드는 모든 언어에서 여행지 글이 한국어로 남았음(옛 빌드 문제로 보임 — 새 빌드에선 재현 안 됨). 원어민 검수 안 됨 |
| 언어를 바꿨는데 여행지를 못 받으면 "다시 시도" 안내(웹 · 앱) | ✅ | 전에는 말없이 앞 언어 목록이 남아 번역이 없는 것처럼 보였음. 웹 `lib/placesState.ts`(+test 4) · 언어 칸 아래 알림, 앱 `PlacesController.stale` · `StaleBanner`(controller · 위젯 테스트). 문구 `places.langFailed` × 10개 언어. 로컬 웹에서 `/places` 를 일부러 실패시켜 몽골어로 바꾸니 알림(몽골어) → 다시 시도 → 사라짐. 앱은 위젯 테스트로만 확인(시뮬레이터에서 실패를 흉내 내지 않음) |
| 맨 위 언어 칸(10개 언어 고르기 · 기억) | ✅ | 헤드리스 Chrome(390×844): 브라우저 언어 `ja` → 日本語, `zh-TW` → 繁體中文, `ms-MY,fr` → English(없는 언어는 영어). العربية 를 고르면 저장되고 새로고침 뒤에도 유지. 언어 칸이 제목보다 위(맨 위 6px). 화면 글자 번역은 다음 단계라 아직 영어 |
| 서버와 함께 켜서: 카드 26개, 서귀포 필터 12개 | ✅ | Playwright (390×844) |
| 내 위치 → 가까운 정류장 · 그 정류장 실시간 버스 | ✅ | Playwright 위치 흉내 + 가짜 도착 응답 |
| Live buses 오류 상태 문구 | ✅ | 실제 서버 503 |
| Show on map → 지도 확대, 정류장 표시 | ✅ | 화면 캡처 |
| 지도를 오픈소스 지도로 교체(MapLibre `maplibre-gl@5.24.1` + OpenFreeMap positron, 어두운 화면은 dark) | ✅ 웹 | vitest(`mapCamera` 카메라 · 축척 4개) · lint · typecheck · build. 로컬(폰 폭 385): 26곳 핀 · 밝은/어두운 화면 자동 전환 · 핀 누르면 고른 핀 진하게 · 이름표 · 지역 필터(나머지 흐리게 + 범위 맞춤) · Show on map → 1 km 확대 · 정류장 · 걷는 길 · +/− · OSM 출처(ⓘ 로 접힘). ⏳ 앱(Flutter)은 아직 옛 SVG 지도 · 핀 키보드 선택은 빠짐(카드 목록으로 대신) · 지도 정류장 표시가 동그라미(범례는 네모) · 개인정보 처리방침에 OpenFreeMap(지도 그림 요청 시 IP) 미기재 |
| 바탕 지도 글자를 고른 언어로(없으면 영어 → 로마자 → 현지 이름, 한국어는 현지 이름) | ✅ 웹 | vitest(`mapLabels` 4개) · lint · typecheck · build. 로컬: en 은 영어만, ja 는 済州島 · 西帰浦市, 화면에서 ja → mn 으로 바꾸면 새로 고침 없이 영어로, ar 은 RTL 플러그인(`@mapbox/mapbox-gl-rtl-text@0.3.0`, 아랍어가 보일 때만 unpkg 에서 받음)으로 글자가 이어짐, ko 는 한국어 지명. 축척 글자도 언어를 바꾸면 바로 바뀜(전엔 지도를 움직여야 바뀜). 지도 자료에 ru · ar · id · hi 는 큰 지명만, mn 은 없음 → 영어로 나옴 |
| 개인정보 처리방침에 OpenFreeMap · unpkg(지도를 볼 때 기기가 직접 접속, IP 전달) 안내 | ✅ | 1항 · 4항에 한국어 · 영어 한 줄씩. 사용자 결정으로 시행일 버전(2026-12-04)은 그대로(동의 항목이 바뀌지 않아 재동의 · 옛 앱 400 을 피함). vitest 67(한·영 짜임 같음), 로컬 /privacy 에 네 줄 보임 |
| 실제 폰(iOS·Android)에서 위치 허용 | ⏳ | 배포 후 확인 |
| 챗봇 계산(`lib/chat.ts`): 보낼 수 있는지 · 앞 대화 10개 · 오류 번호 → 문구 | ✅ | vitest 4개(앱 `chat_test.dart` 는 3번 단위에서) |
| 챗봇 화면(폰 폭 375): 💬 단추 → 아래에서 올라오는 창, 예시 질문 3개, 실제 답, 이어서 물으면 앞 대화를 기억 | ✅ | 로컬 서버(실제 키) + 빌드한 웹을 브라우저 창에서: "성산일출봉은 어디서 내려요?" → 성산일출봉입구 1,017 m, "그 정류장에서 몇 분?" → 15~20분 |
| 챗봇 오류 · 다시 시도 | ✅ | 서버를 끄고 보내면 "서버에 연결할 수 없어요…" + 다시 시도, 앞 대화는 그대로. 서버를 켜고 다시 시도 → 같은 질문 한 번만 남고 답(성산항). 503 · 429 · 502 문구는 vitest 로만 |
| 챗봇 아랍어(오른쪽→왼쪽) · 10개 언어 문구 | ✅ | 단추 · 내 질문이 왼쪽, 답이 오른쪽으로 뒤집힘, 아랍어 예시 질문에 아랍어 답. 새 문구는 10개 언어 모두 넣음(기계 번역 — 원어민 검수 권장) |
| 챗봇 색(어두운 화면) | ✅ 고침 | 없는 색 이름(`rose` · `ink` · `bg-white`)을 쓰고 있어 어두운 화면에서 입력칸이 흰색이었음 → 토큰(`basalt` · `mist` · `tangerine`)으로 |
| 챗봇 로그인 계산(`lib/auth.ts`: 주소 # 읽기 · 만료 전 연장 · 이메일 · 키 모양) · 오류 detail → 문구 · 할 일 | ✅ | vitest |
| 챗봇 로그인 화면: 이메일 칸 · 잘못된 주소 안내 · 링크로 돌아오면 창이 열리고 주소의 토큰을 지움 · 만료된 링크 안내 · 로그아웃 | ✅ | 빌드한 웹(3012) + 로컬 서버(8012) + 실제 Supabase: 시험 계정에 관리자 API 로 만든 로그인 링크(메일 대신)로 들어옴. 같은 탭에서 # 만 바뀌는 경우(hashchange)도 고쳐서 확인 |
| 남은 무료 횟수 → 다 쓰면 본인 키 칸 | ✅ | 실제 질문 3번: 3→2→1→0, 세 번째 답 뒤 키 칸(제목 "무료 질문 3번을 모두 썼어요", AI Studio 링크, 이 기기에만 저장 안내). 새로고침해도 서버에서 0 을 받아 바로 키 칸. 틀린 키 → "키가 맞지 않아요" · 저장 안 함. 한국어 · 아랍어(오른쪽→왼쪽) · 폰 폭 375 캡처 |
| 맞는 본인 키 저장 → 그 키로 질문 | ⏳ | 실제 키를 화면에 넣는 것은 사용자가 직접(서버 쪽 본인 키 질문은 실측 ✅). 막힌 질문은 키 저장 뒤 저절로 다시 보냄 |
| 어두운 화면 | ⏳ | 토큰만 넣음, 화면으로 확인 전 |
| 개인정보 처리방침 `/privacy`(한 · 영) · 로그인 창 필수 동의 체크 | ✅ | vitest 58(처리방침 한 · 영 구조 같음) · lint · typecheck · build. 폰 폭 390: `/privacy` 표 4개 가로 넘침 없음, 로그인 창에서 이메일을 넣어도 체크 전에는 보내기 꺼짐 → 체크하면 켜짐(실제 메일은 안 보냄) |
| 계정 삭제 버튼 → 확인 칸 → 삭제 | ✅ | vitest 59(실패 문구 고르기). 폰 폭 390 + 로컬 서버 + 실제 Supabase 시험 계정: 계정 삭제 → 확인 문구 → 삭제 → 로그인 칸 위 "계정을 삭제했어요.", 저장된 로그인 지워짐, Supabase 회원 404 |
| 처리방침 `#delete` 계정 삭제 방법(Google Play 웹 링크용) | ✅ | 로컬 `/privacy` 에 `id="delete"` · `id="en-delete"`, lint · typecheck · vitest 59 |

## 앱 (app, Flutter)

샘플 앱(jeju-hanbakwi `main` 의 `app/`)의 뼈대를 가져와 web 화면을 옮겼습니다. 브랜치 `my-jeju`.

| 항목 | 상태 | 어떻게 |
|---|---|---|
| flutter analyze · flutter test(86개) | ✅ | 순수 함수(web 테스트와 같은 경우) · api_client(가짜 서버) · 컨트롤러 · 화면 흐름 |
| 맨 위 언어 칸(10개 언어 고르기 · 기억) | ✅ | 모든 탭 맨 위(Scaffold appBar). 테스트: `i18n_test`(web 과 같은 경우) · `language_controller_test`(저장소 고장 · 읽는 중 고르기) · 화면(10개 목록 · 고르면 저장 · 다른 탭에서도 맨 위). iPhone 17 시뮬레이터: 폰 언어 한국어 → 한국어로 시작, 목록 10개(아랍어 이름도 같은 줄에 맞춤), Монгол 을 고르고 앱을 껐다 켜도 Монгол(`shared_preferences`). 화면 글자 번역은 다음 단계 |
| 화면 문구 번역 틀(`messages.g.dart` · `context.tr`) · 아랍어 오른쪽→왼쪽 · 서버에 `?lang=` | ✅ 틀만 | 테스트: 웹과 같은 번역 규칙(없는 문구는 영어 · 러시아어 복수형 · 아랍어 고립 문자 · 문장 잇기), `messages.g.dart` 가 웹 JSON 과 같음 · 앱 코드가 쓰는 문구 이름이 영어 사전에 다 있음, `?lang=` 전달, 언어를 빨리 바꿀 때 늦게 온 옛 답 버림, 화면(가짜 일본어 사전으로 문구 · 서버 글이 바뀜, 아랍어는 rtl · 지도는 ltr, 한국어는 이름 한 번 · 읽는 법 없음 — 일부러 망가뜨려 실패하는 것도 확인). iPhone 17 시뮬레이터 + 로컬 서버: 언어를 바꾸면 `/places?lang=` 으로 다시 받음, 아랍어에서 탭 · 언어 칸 · 버튼 · 정류장 상자 줄이 오른쪽부터, 지도 · 확대 단추 · 축척은 그대로, 영어 소개 글은 왼쪽→오른쪽, 내 위치 → `/stops/nearest?lang=ar` · 실시간 버스, 한국어는 읽는 법 숨김, 앱 오류 기록 0. ⏳ 실제 번역은 다음 단계(번역 전이라 아랍어 화면의 영어 조각이 섞여 보이는 줄은 번역 뒤 다시 확인) |
| 서버와 함께 켜서: 26곳, 지도 · 필터 · 카드 · 읽는 법 | ✅ | `flutter build web` + 로컬 uvicorn, 크롬 390×844 캡처 |
| 지도를 MapLibre + OpenFreeMap(positron · 어두운 화면 dark)으로 교체, 지도 글자는 고른 언어(없으면 영어) | ✅ iOS 시뮬레이터 | `maplibre_gl` 0.28.0, iOS 최소 15.0→15.5(패키지 요구). 지도 엔진은 `AppScope.mapSurface` 로 주입(테스트는 가짜 `FakeMap`). flutter test 134 · analyze: 카메라 · 글자 식 · 스타일 고치기(web 과 같은 경우) + 핀 누르기 · Show on map 확대 · 걷는 길 · 필터 흐리게 · 섬 전체 · + 단추 · 언어가 지도로 넘어감. iPhone 17e 시뮬레이터 + 배포 서버: 섬 전체 · 핀 26곳 · 한국어 지명(한경면 · 대정읍) → 핀 누르면 진하게 + 이름 + 요약 카드 → 日本語로 바꾸니 지도 글자도 翰京面 · 西帰浦市, 고른 곳 그대로. 처음엔 섬이 위로 치우쳐 있었음(iOS 지도가 안전 영역 여백을 넣음) → 여백 0 으로 고침. ⏳ 안드로이드(JDK 21 필요, 에뮬레이터 확인 안 함) · 앱의 웹 빌드 · 실제 iPhone · 아랍어 지도 글자(폰 지도 엔진은 아랍어를 자체 처리한다고 알려져 있으나 확인 안 함) |
| 내 위치(서귀포 흉내) → 가까운 정류장 Jeju Bank · 가까운 곳 · 지도 이동 | ✅ | 크롬 위치 흉내 캡처 |
| Show on map → 지도 탭, 확대, 이름표 · 걷는 길 · 요약 카드 | ✅ | 캡처 + 위젯 테스트 |
| 실시간 버스 오류 문구(실제 서버 503) · 정상 목록 | ✅ | 오류 문구는 고치기 전 실제 503 캡처. 정상 목록은 서버 인증서를 고친 뒤 배포 서버로 확인(아래 배포 서버 줄) |
| 서버가 꺼져 있을 때 Try again | ✅ | 위젯 테스트 |
| 어두운 화면 | ✅ | 크롬 prefers-color-scheme: dark 캡처 |
| 안드로이드 에뮬레이터 빌드 · 실행 | ✅ | Medium_Phone (Android 17, API 37) 에서 `flutter run`. 샘플의 Gradle 8.12 는 이 PC 의 JDK 25 에서 안 돼서 Flutter 3.50 기본값(Gradle 9.5.0 · AGP 9.3.1 · Kotlin 2.4.20)으로 올림. 처음 빌드 약 10분 40초, 다음부터 14초. (지난번 "이 PC 에 에뮬레이터가 없다"는 기록은 확인 없이 적은 잘못이었음 — Android SDK · 에뮬레이터가 있었음) |
| 에뮬레이터 → 로컬 서버(10.0.2.2:8000) | ✅ | 서버 로그에 `GET /places` · `/stops/nearest` 200 |
| 에뮬레이터 → 배포 서버(`jeju-without-a-car-ppc4.vercel.app`) | ✅ | 로컬 서버를 끈 채 `env.deployed.json` 으로 **release** APK 를 만들어 설치(https 만 허용되는 빌드). 지도 핀 26곳 · Places 26곳 · 내 위치(서귀포) → Jeju Bank 0 m · Lee Jung-seop Street 160 m. 실시간 버스: 고치기 전에는 배포 서버 503 → "Live times aren't available" + Try again, 서버 인증서를 고쳐 배포한 뒤에는 앱을 다시 빌드하지 않고 동문시장 → 415번 11분 · 315번 12분 · low-floor 표시 |
| 위치 권한: 허용 → Jeju Bank · 지도 이동 · 실시간 버스(503 안내) / 거부 → "Location is blocked" 안내 | ✅ | `adb emu geo fix` 로 서귀포, 권한 창을 직접 눌러 확인 |
| 구글 "위치 정확도" 창을 읽는 사이 12초가 지나 위치 실패 | ✅ 고침 | 시간 제한을 30초로. 고친 뒤 권한 허용 → 약 6초에 위치 잡힘 |
| Open in Naver Map → 바깥 앱 | ✅ | 에뮬레이터엔 네이버 지도 앱이 없어 크롬으로 m.map.naver.com 검색 결과가 열림 |
| 택시 화면 · 상태 표시줄 글자색(밝음 · 어두움) | ✅ 고침 | 어두운 바탕에서 시계가 안 보이던 것을 바탕색에 맞춤. 에뮬레이터 어두운 모드에서도 캡처 |
| 지도 한 손가락 끌기(페이지 대신 지도가 움직임) · +/− | ✅ | 에뮬레이터 터치(`adb input swipe`)로 확인 |
| 지도 두 손가락 확대 | ⏳ (실제 손가락) | 안드로이드는 adb 로 두 손가락 터치를 흉내 낼 수 없음. iOS 시뮬레이터에서는 앱 안에 두 손가락 이벤트를 넣어 확인(아래 iOS 줄). 실제 폰 손가락으로는 아직 |
| 실제 폰(설치 · 네이버 지도 앱으로 넘기기) | ⏳ | 연결된 안드로이드 폰이 없어(`flutter devices`) 에뮬레이터로만 확인. iPhone 은 아래 iOS 줄 |
| 배포 서버(`API_URL` = vercel 주소)로 실행 | ✅ | `env.deployed.json` 으로 안드로이드(위 "에뮬레이터 → 배포 서버") · iOS(아래) 모두 확인. (이 줄은 안드로이드 확인 뒤에도 ⏳ 로 남아 있던 것을 바로잡음) |
| 로그인 필수 동의 체크 · 처리방침 열기 | ✅ 테스트 | flutter test 119 · analyze: 체크 전 보내기 꺼짐, 서버가 `consent_required` 면 다시 체크하게. ⏳ 시뮬레이터 화면은 계정 삭제(③)와 함께 확인 |
| 계정 삭제(확인 창) | ✅ 테스트 | flutter test 123 · analyze: 취소하면 그대로, 실패(502) 안내, 삭제하면 로그인 · 본인 키 지우고 로그인 칸 + 알림. ⏳ 시뮬레이터 화면(동의 칸 포함)은 중간 제출 마감(12/4 17:30) 뒤로 미룸 — 서버 · 웹은 실제로 확인함 |
| 스토어용 서명 · AAB | ✅ 빌드 / ⏳ 키 | `build.gradle.kts` 가 `android/key.properties` 를 읽고, 없으면 debug 키. `flutter build appbundle --release` 54.7MB(키 없이 → debug 서명이라 Play 에는 못 올림). 업로드 키는 비밀번호가 필요해 사용자가 직접(docs/store.md) |

### iOS (Xcode)

샘플에 `ios/` 가 없어 Flutter 3.50 틀로 새로 만듦(앱 ID `com.dpwnjs.jejuWithoutACar`, 위치 권한 문구, 이름). Xcode 27.2 · iPhone 17 시뮬레이터(iOS 27.2).

| 항목 | 상태 | 어떻게 |
|---|---|---|
| iOS 시뮬레이터 빌드 · 실행 | ✅ | 처음 `flutter build ios --simulator` 6분 37초, 다음부터 `flutter run` 19~27초. 플러그인은 Swift Package Manager(Podfile 없음) |
| 같은 env.json(10.0.2.2)으로 로컬 서버 연결 | ✅ 고침 | iOS 시뮬레이터에서는 10.0.2.2 가 안 닿아서 `resolveApiUrl` 을 "안드로이드가 아니면 localhost" 로 넓힘(크롬과 같은 규칙). config_test 에 경우 추가. 서버 로그에 `GET /places` · `/stops/nearest` · `/arrivals` 200 |
| http(로컬 서버) 허용 설정 | ✅ | iOS 는 ATS 예외 없이 `http://localhost:8000` 이 됨(앱의 http 는 dart:io 라 ATS 를 거치지 않음). 안드로이드처럼 따로 넣지 않음 |
| 26곳 · 지도 핀 · Places 카드 · 읽는 법 · 실시간 버스(351번 4분) | ✅ | 시뮬레이터 캡처 |
| 위치 권한 창의 설명 문구 | ✅ | `Info.plist` 의 `NSLocationWhenInUseUsageDescription` 영어 문구가 창에 나옴(캡처) |
| 위치 허용 → Jeju Bank 0 m · Lee Jung-seop Street 160 m · 지도 이동 · 실시간 버스 | ✅ | `xcrun simctl location` 으로 서귀포. 허용은 권한 창 버튼 대신 `xcrun simctl privacy … grant location` 으로 줌(시스템 창은 아래 도우미로 누를 수 없음). 이렇게 주면 떠 있던 권한 창이 남아서 시뮬레이터를 껐다 켬 |
| 위치 거부 → "Location is blocked …" | ✅ | `xcrun simctl privacy … revoke location` 뒤 버튼을 눌러 확인 |
| 택시 화면 상태 표시줄 · 어두운 화면 | ✅ | 어두운 바탕에서 시계 · 배터리가 흰색(iOS 는 `statusBarBrightness` 를 씀 — `statusBarFor` 에 이미 들어 있었음). `xcrun simctl ui … appearance dark` 캡처 |
| Open in Naver Map → 바깥 앱 | ✅ | 네이버 지도 앱이 없어 Safari 로 `map.naver.com` 이 열림. 메모리가 빠듯해 페이지 그리기는 느렸음 |
| 지도 한 손가락 끌기 · −/+ · 섬 전체 · 두 손가락 확대 | ✅ | 시뮬레이터에는 adb 같은 누르기 도구가 없어, `flutter run` 의 VM Service 로 앱 안에 손가락 이벤트를 넣음(진짜 마우스는 안 씀). 두 손가락: 20 km → 5 km, 끌기 뒤 페이지 제목 위치 그대로(지도만 움직임), − 두 번 10 km, 섬 전체 20 km |
| 배포 서버로 실행(로컬 서버 끔) | ✅ | `env.deployed.json`: 26곳, 동문시장 실시간 버스(351번 7분 · 415번 8분 …), 내 위치 → Jeju Bank · 880번 2분 · 510번 5분 |
| release 빌드 | ✅ | `flutter build ios --release --no-codesign --dart-define-from-file=env.deployed.json` 58초 · 18.9MB. 결과물(`build/ios/Release-iphoneos/Runner.app`)이 AOT(kernel_blob 없음)이고 배포 주소 · 위치 문구 · 이름이 들어간 것을 확인. 시뮬레이터는 release 실행을 못 해서 시뮬레이터에서는 debug 로만 실행. release 실행은 아래 실제 iPhone 줄 |
| `flutter run` 없이 아이콘으로 실행 | ✅ | 처음 흰 화면에서 멈춘 것처럼 보였던 것은 시뮬레이터 첫 부팅 색인 + 메모리 부족(안드로이드 에뮬레이터와 동시 실행, 스왑 8.4GB) 때문. 에뮬레이터를 끈 뒤 다시 해 보니 정상 화면 · `GET /places` |
| Xcode 에서 실제 iPhone 연결 | ✅ | `MINI`(iPhone 13 mini · iOS 27.2.1): `xcrun devicectl` 로 connected · 케이블 · 페어링됨 · 개발자 모드 켜짐 · 개발자 디스크 이미지 사용 가능. `xcodebuild -showdestinations`(Runner)에 MINI 가 오류 없이 나옴 |
| 실제 iPhone 에서 아이콘으로 실행 | ✅ 고침 | "mini 에서 작동이 안 됨": 깔려 있던 것이 debug 빌드라, 아이콘으로 열면 앱 대신 `In iOS 14+, debug mode Flutter apps can only be launched from Flutter tooling …` 글만 나옴(폰 화면 캡처). `flutter build ios --release --dart-define-from-file=env.deployed.json`(자동 서명, 48초 · 19.0MB)를 `xcrun devicectl device install app` 으로 덮어 설치(앱 자료 유지). 폰이 잠겨 있으면 실행이 거절됨(`could not be, unlocked`) — 잠금을 푼 뒤 실행하니 첫 화면이 폰의 어두운 모드로 나옴 |
| 실제 iPhone · 배포 서버 자료 · 네이버 지도 앱 | ✅ | 사용자가 누르는 동안 화면을 찍어 확인: Places 카드가 `/places` 자료로 채워짐(정류장 이름 · 읽는 법 · "240 m from the stop, about 4 min walk"). Open in Naver Map → Safari 를 거쳐 설치된 네이버 지도 앱에 `동문재래시장` 이 열림 |
| 실제 iPhone 실시간 버스 · 내 위치 | ⏳ | 사용자가 누른 화면을 아직 받지 못함. 위치 권한 창은 사람이 직접 눌러야 함 |
| 소개 영상 녹화(시뮬레이터 · 배포 서버) | ✅ | `xcrun simctl io … recordVideo` 로 2분 25초 녹화, 화면이 멈춘 55초를 AVFoundation 으로 잘라 1분 21초(`portfolio/jeju_intro.mp4`). 10초마다 뽑은 프레임으로 이메일 · 키가 안 보이는 것 확인. 녹화 중 앱 챗봇 탭의 동의 체크(한국어)와 체크 전 "코드 받기" 꺼짐도 확인. 계정 삭제 창은 로그인이 필요해 앱에서는 ⏳ |
| 소개 영상 다시 만들기(내레이션 · 근거 자료) | ✅ | 대본 14조각을 AVSpeechSynthesizer(Reed)로 읽힘(`say` 는 이 남성 음성에서 빈 소리가 나서 바꿈). 글자 · 그래프는 그림으로 그려 ffmpeg 로 합침(설치된 ffmpeg 에 drawtext 없음). 녹화는 화면이 멈추면 프레임이 없어 30fps 고정으로 바꾼 뒤 잘라 내레이션과 맞춤. 3초 간격 장면으로 화면 · 자막 순서 확인, 소리 -16 LUFS, 2분 55초. 숫자는 기사 원문에서 확인(README 출처). "버스 32.2%" 는 원문에서 못 찾아 쓰지 않음 |
| 내레이션 목소리 바꾸기(Reed → Minji) | ✅ | 남성 음성들은 모두 기계음 계열이라 어색함 → 이미 설치된 신경망 여성 음성 Minji(프리미엄)로 다시 만듦(사용자 선택). 컴파일한 실행 파일에서는 이 음성이 목록에 안 보여 `swift tts.swift` 로 실행. 27조각 모두 1초 넘음(빈 소리 없음), 2분 52초, -16 LUFS |
