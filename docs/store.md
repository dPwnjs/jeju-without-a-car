# 앱 스토어 배포 안내 (Google Play · App Store)

Flutter 앱(`app/`)을 두 스토어에 올리는 데 필요한 조건 · 비용 · 순서입니다. 2026-12-04 에 공식 안내를 보고 정리했습니다. **요금 · 정책은 바뀌므로 결제 전에 아래 [출처](#출처)를 한 번 더 확인하세요.**

## 1. 한눈에 비교

| | Google Play | App Store (Apple) |
|---|---|---|
| 가입 | Google Play Console 개발자 계정(개인 / 조직) | Apple Developer Program(개인 / 조직). 2단계 인증이 켜진 Apple 계정 필요 |
| 비용 | **25달러, 한 번만** | **99달러, 해마다**(나라에 따라 현지 통화) |
| 본인 확인 | 신분 확인 · 연락처(전화 · 이메일) 확인 | Apple 계정 본인 정보. 조직은 D-U-N-S 번호 |
| 올리기 전 시험 | **2023-11-13 이후 만든 개인 계정은 비공개 테스트에 12명 이상이 14일 연속 참여**해야 정식 출시 신청 가능(조직 계정은 면제) | TestFlight(선택). 심사는 보통 하루~며칠 |
| 올리는 파일 | `.aab`(App Bundle), 업로드 키로 서명 | Xcode 로 Archive → App Store Connect 업로드(자동 서명) |
| 개인정보 처리방침 URL | 필수 | 필수 |
| 계정 삭제 | 계정을 만드는 앱은 **앱 안 + 웹 링크** 둘 다 | 계정을 만드는 앱은 **앱 안에서** 삭제를 시작할 수 있어야 함(가이드라인 5.1.1(v)) |
| 데이터 설명 | Data safety(데이터 보안) 양식 | App Privacy(개인정보 '영양 성분표') |

## 2. 이 프로젝트에 이미 준비된 것

| 항목 | 값 · 위치 | 상태 |
|---|---|---|
| 앱 이름 | Jeju Without a Car (`AndroidManifest.xml` · `Info.plist`) | ✅ |
| 앱 ID | 안드로이드 `com.dpwnjs.jeju_without_a_car` · iOS `com.dpwnjs.jejuWithoutACar` | ✅ (한 번 올리면 바꿀 수 없음) |
| 버전 | `app/pubspec.yaml` 의 `version: 1.0.0+1`(이름 + 빌드 번호). 올릴 때마다 `+` 뒤 숫자를 올림 | ✅ |
| 개인정보 처리방침 URL | https://jeju-without-a-car.vercel.app/privacy | ✅ |
| 계정 삭제(앱 안) | 챗봇 탭 → "계정 삭제" → 확인 창 → `DELETE /auth/me` | ✅ |
| 계정 삭제 웹 링크(Google Play 용) | https://jeju-without-a-car.vercel.app/privacy#delete (영어 `#en-delete`) | ✅ |
| 가입 전 동의 | 로그인 창 필수 체크(서버가 강제, docs/api.md) | ✅ |
| 위치 권한 설명 | 안드로이드 · iOS 문구 있음. 위치는 서버에 저장하지 않음 | ✅ |
| 안드로이드 업로드 키 서명 | `android/app/build.gradle.kts` 가 `android/key.properties` 를 읽음(없으면 debug 키 — **debug 서명 파일은 Play 가 받지 않음**) | ✅ 설정 / ⏳ 키는 사용자가 만듦 |
| 배포 서버로 빌드 | `--dart-define-from-file=env.deployed.json` | ✅ |
| 앱 아이콘 · 스크린샷 · 소개 글 | 아이콘은 Flutter 기본 그대로, 스크린샷은 `portfolio/screens/` 에 일부 | ⏳ |

## 3. Google Play 올리기 (튜토리얼)

### 3-1. 계정 만들기 (사용자가 직접)
1. https://play.google.com/console 에서 개발자 계정 만들기 → **개인**을 고름.
2. 등록비 25달러 결제, 신분 확인 · 전화번호 확인. (카드 번호 · 신분증은 사용자가 직접 입력)
3. 확인이 끝날 때까지 며칠 걸릴 수 있음.

### 3-2. 업로드 키 만들기 (처음 한 번, 사용자가 직접)
비밀번호를 정해야 해서 사용자가 터미널에서 직접 합니다. 키 파일과 비밀번호를 잃어버리면 앱 업데이트가 어려워지니 **안전한 곳에 따로 백업**하세요(깃에는 올라가지 않음 — `android/.gitignore`).

```bash
keytool -genkey -v -keystore ~/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

그다음 `app/android/key.properties` 파일을 만들고 아래처럼 적습니다(비밀번호는 위에서 정한 것).

```
storePassword=<키 저장소 비밀번호>
keyPassword=<키 비밀번호>
keyAlias=upload
storeFile=/Users/<사용자>/upload-keystore.jks
```

### 3-3. 올릴 파일 만들기

```bash
cd app && flutter build appbundle --release --dart-define-from-file=env.deployed.json
```

결과: `app/build/app/outputs/bundle/release/app-release.aab` (2026-12-04 시험 빌드 54.7MB, 3분 20초).

### 3-4. Play Console 에서
1. **앱 만들기**: 이름, 기본 언어, 앱 / 무료 선택, 정책 동의.
2. **앱 콘텐츠** 채우기
   - 개인정보처리방침: `https://jeju-without-a-car.vercel.app/privacy`
   - 앱 액세스 권한: 챗봇만 로그인이 필요함 → 심사용 계정 안내(아래 [주의](#5-주의할-점))
   - 광고: 없음 · 콘텐츠 등급 설문 · 타겟층(만 14세 미만 가입 불가이므로 어린이 대상 아님)
   - **데이터 보안(Data safety)**: 아래 표대로
   - **계정 삭제**: "앱 안에서 삭제 가능" + 웹 링크 `https://jeju-without-a-car.vercel.app/privacy#delete`
3. **비공개 테스트** 트랙에 `.aab` 올리기 → 테스터 12명 이상(이메일 목록 또는 Google 그룹) 초대 → 테스터가 링크로 참여하고 설치 → **14일 연속 참여 유지**.
4. 14일이 지나면 **프로덕션 액세스 신청**(테스트 내용 질문에 답함) → 승인 뒤 프로덕션 트랙에 출시 → 심사.

#### 데이터 보안 양식 답(초안 — 처리방침과 같게)
| 데이터 | 수집 | 공유 | 목적 | 선택 여부 |
|---|---|---|---|---|
| 이메일 주소 | 예 | 아니요(처리 위탁 Supabase 는 '공유'가 아님) | 계정 관리 | 선택(챗봇을 쓸 때만) |
| 대략적 · 정확한 위치 | 예(보내기만, 저장 안 함 — '일시적 처리') | 아니요 | 앱 기능(가까운 정류장) | 선택 |
| 앱 내 메시지(챗봇 질문) | 예(저장 안 함) | Google Gemini 로 전송(처리 위탁) | 앱 기능 | 선택 |
- 전송 중 암호화: 예(HTTPS). 삭제 요청: 예(앱 안 · 웹).

## 4. App Store 올리기 (튜토리얼)

### 4-1. 계정 (사용자가 직접)
1. https://developer.apple.com/programs/enroll/ → Apple 계정(2단계 인증)으로 **개인** 등록 → 99달러/년 결제.
2. 승인되면 Xcode → Settings → Accounts 에 그 Apple 계정이 팀으로 보임. 지금 `Runner` 의 `DEVELOPMENT_TEAM` 은 그대로 둡니다(사용자 결정). 유료 팀이 따로 생기면 Xcode 에서 그 팀으로 바꿉니다.

### 4-2. App Store Connect 에서 앱 등록
1. https://appstoreconnect.apple.com → 앱 → ＋ 새 앱: 플랫폼 iOS, 이름, 기본 언어, 번들 ID `com.dpwnjs.jejuWithoutACar`, SKU(아무 고유 문자열).
2. **앱 개인정보**: 처리방침 URL `https://jeju-without-a-car.vercel.app/privacy`, 수집 데이터는 위 표와 같게(이메일 = 연락처 정보 · 앱 기능 · 사용자와 연결됨 · 추적 안 함 / 위치 · 사용자 콘텐츠는 저장하지 않음).
3. 스크린샷(6.9형 iPhone 등 요구 크기), 설명, 키워드, 지원 URL(GitHub 저장소 주소 가능), 연령 등급.

### 4-3. 빌드 올리기

```bash
cd app && flutter build ipa --release --dart-define-from-file=env.deployed.json
```

- 만든 `build/ios/archive/Runner.xcarchive` 를 Xcode Organizer 에서 열어 **Distribute App → App Store Connect** 로 올리거나, `build/ios/ipa/*.ipa` 를 Apple 의 Transporter 앱으로 올립니다.
- 수출 규정(암호화) 질문: HTTPS 만 쓰므로 보통 "표준 암호화만 사용"에 해당합니다. 매번 묻지 않게 하려면 `Info.plist` 에 `ITSAppUsesNonExemptEncryption = NO` 를 넣을 수 있습니다(아직 안 넣음).
- 올린 빌드는 TestFlight 에서 먼저 실제 iPhone 으로 확인 → 버전 페이지에서 빌드 고르기 → **심사에 제출**.

## 5. 주의할 점
- **심사용 로그인**: 챗봇은 이메일 코드로 로그인합니다. 심사자가 메일을 받을 수 없으니 심사 메모에 "로그인 없이 지도 · 여행지 · 실시간 버스를 쓸 수 있고, 챗봇만 로그인 필요"라고 적고, 필요하면 심사용 계정 방법을 준비합니다. 또 지금 Supabase 기본 메일 서버는 **시간당 2통**이라 실제 출시 전 SMTP 연결이 필요합니다(PROGRESS.md "사용자가 할 일").
- **메일 속 6자리 코드**: 무료 등급 + 기본 메일 서버에서는 메일 양식을 못 바꿔 코드가 아직 메일에 안 보입니다. SMTP 연결 뒤 양식에 `{{ .Token }}` 을 넣어야 앱 로그인이 됩니다.
- **AI 챗봇**: Google Play 는 AI 가 만든 내용에 대해 사용자가 신고할 수 있는 방법을 요구합니다(AI-Generated Content 정책) — 출시 전 정책 페이지를 확인하고 "답 신고" 같은 기능이 필요한지 정합니다. ⏳ 아직 없음.
- **위치 정보**: 한국에서 위치기반서비스를 제공하면 위치기반서비스사업 신고 대상인지 확인이 필요할 수 있습니다(이 앱은 위치를 저장하지 않음). 출시 전 확인 권장.
- **처리방침 문의처**는 지금 GitHub 이슈 주소입니다. 스토어는 보통 개발자 이메일도 공개하므로, 공개해도 되는 연락용 이메일을 정해 두세요.
- 처리방침 글을 바꾸면 서버 · 웹 · 앱 세 곳의 `PRIVACY_VERSION` 을 함께 올립니다(docs/api.md).

## 출처
- Google Play 신규 개인 계정 테스트 요건: https://support.google.com/googleplay/android-developer/answer/14151465
- Google Play 계정 삭제 요건: https://support.google.com/googleplay/android-developer/answer/13327111
- Apple 계정 삭제(5.1.1(v)): https://developer.apple.com/kr/support/offering-account-deletion-in-your-app/
- Apple Developer Program 요금 · 등록: https://developer.apple.com/help/account/membership/program-enrollment/
- Flutter 배포 안내: https://docs.flutter.dev/deployment/android · https://docs.flutter.dev/deployment/ios
