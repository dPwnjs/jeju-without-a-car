// 개인정보 처리방침 · 수집 · 이용 동의서의 글. /privacy 페이지가 그리고, 앱은 이 페이지 주소를 엽니다(스토어 등록용 URL 도 같음).
// 글을 바꾸면 PRIVACY_VERSION(시행일)을 올리고 서버 config.PRIVACY_VERSION · 앱 lib/privacy.dart 도 같이 올립니다.
// 버전이 바뀌면 서버가 옛 버전 동의를 받지 않으므로(400 consent_required) 다시 동의를 받게 됩니다.
// 법적 문서라 한국어가 기준이고, 외국인 이용자를 위해 영어를 함께 둡니다(다른 언어는 영어를 봄).

export const PRIVACY_VERSION = "2026-12-04";
export const PRIVACY_PATH = "/privacy";
const CONTACT = "https://github.com/dPwnjs/jeju-without-a-car/issues";

export type PrivacyTable = { head: string[]; rows: string[][] };
/** id: 바로 가는 주소(#…). 계정 삭제 안내는 Google Play 의 "계정 삭제 웹 링크"로 /privacy#delete 를 씁니다. */
export type PrivacySection = { id?: string; title: string; body?: string[]; table?: PrivacyTable };
export type PrivacyDoc = { lang: "ko" | "en"; title: string; effective: string; intro: string; sections: PrivacySection[]; consentTitle: string; consent: PrivacySection[] };

export const PRIVACY: PrivacyDoc[] = [
  {
    lang: "ko",
    title: "개인정보 처리방침",
    effective: `시행일: ${PRIVACY_VERSION}`,
    intro:
      "Jeju Without a Car(이하 '서비스')는 차 없이 제주를 여행하는 사람을 돕는 학생 프로젝트입니다. 지도 · 여행지 · 실시간 버스는 로그인 없이 쓸 수 있고, 챗봇(Ask)을 쓸 때만 이메일로 로그인(회원 가입)합니다. 서비스는 「개인정보 보호법」에 따라 아래와 같이 개인정보를 처리합니다.",
    sections: [
      {
        title: "1. 처리하는 개인정보 항목",
        body: [
          "[필수] 이메일 주소 — 챗봇 로그인(처음 로그인이 곧 회원 가입)",
          "[자동 생성] 가입 · 로그인 시각, 무료 질문 사용 횟수, 처리방침 동의 버전 · 시각",
          "[이용 중 전송, 저장 안 함] 챗봇 질문 내용 — 답을 만들기 위해 Google Gemini 에 보내며, 서비스의 서버 · 데이터베이스에는 저장하지 않습니다.",
          "[이용 중 전송, 저장 안 함] '내 위치' 좌표 — 가장 가까운 정류장을 찾을 때만 서버에 보내고 저장하지 않습니다.",
          "[기기에만 저장] 본인 Gemini 키 — 이용자의 브라우저 · 폰에만 저장하고, 질문할 때만 서버를 거쳐 Google 로 전달하며 저장 · 기록하지 않습니다.",
          "[자동 수집] 접속 기록(IP 주소, 접속 시각, 요청 주소) — 서버를 운영하는 호스팅 업체(Vercel)의 운영 기록에 남습니다.",
          "[지도를 볼 때 전송, 서비스는 받지 않음] 접속 정보(IP 주소, 브라우저 · 앱 정보) — 지도 그림 · 글꼴은 이용자 기기가 OpenFreeMap 에서, 아랍어 지도 글자 도구는 아랍어 화면에서만 unpkg 에서 직접 받습니다.",
        ],
      },
      {
        title: "2. 처리 목적",
        body: ["로그인과 본인 확인", "계정마다 무료 질문 횟수(3번) 관리와 남용 방지", "질문에 대한 답 만들기", "서비스 운영 · 오류 확인"],
      },
      {
        title: "3. 보유 · 이용 기간",
        body: [
          "계정을 삭제할 때까지 보유합니다. 챗봇 화면의 '계정 삭제'를 누르면 이메일 · 무료 질문 횟수 기록을 바로 지웁니다.",
          "접속 기록은 호스팅 업체(Vercel)의 보관 기간에 따릅니다.",
        ],
      },
      {
        title: "4. 처리 위탁 및 국외 이전",
        body: [
          "서비스는 아래 업체에 처리를 맡깁니다. 이용할 때 네트워크로 전송되며, 각 업체의 보관 기간과 정책을 따릅니다.",
          "지도는 OpenStreetMap 자료를 OpenFreeMap(openfreemap.org)이 무료로 내주는 것을 쓰며, 아랍어 지도 글자 도구는 unpkg(unpkg.com)에서 받습니다. 이 두 곳에는 이용자 기기가 직접 접속하므로 IP 주소 등 접속 정보가 전달되고, 서비스는 그 정보를 받거나 저장하지 않습니다. 각 업체의 정책을 따릅니다.",
        ],
        table: {
          head: ["받는 곳", "맡기는 일", "항목", "위치"],
          rows: [
            ["Supabase Inc.", "로그인 · 회원 정보 · 무료 횟수 저장", "이메일, 가입 · 로그인 시각, 횟수, 동의 기록", "대한민국(서울 리전)"],
            ["Google LLC", "챗봇 답 만들기(Gemini API)", "질문 내용, 앞선 대화 최대 10개", "미국 등"],
            ["Vercel Inc.", "서버 · 웹 운영", "접속 기록(IP 등)", "미국 등"],
          ],
        },
      },
      {
        title: "5. 동의를 거부할 권리",
        body: ["개인정보 수집 · 이용에 동의하지 않을 수 있습니다. 동의하지 않으면 챗봇만 쓸 수 없고, 지도 · 여행지 · 실시간 버스 등 다른 기능은 그대로 쓸 수 있습니다."],
      },
      { title: "6. 만 14세 미만", body: ["만 14세 미만은 가입할 수 없습니다."] },
      {
        title: "7. 이용자의 권리",
        body: [
          "언제든지 개인정보 열람 · 정정 · 삭제 · 처리 정지를 요구할 수 있습니다.",
          "계정 삭제는 챗봇 화면에서 바로 할 수 있고, 그 밖의 요청은 아래 문의처로 보내 주세요.",
        ],
      },
      { title: "8. 문의처", body: [`운영: Jeju Without a Car 프로젝트(학생 프로젝트) · 문의: ${CONTACT}`] },
      { title: "9. 처리방침의 변경", body: ["내용이 바뀌면 이 페이지와 시행일을 고치고, 챗봇에 다시 로그인할 때 새로 동의를 받습니다."] },
      {
        id: "delete",
        title: "10. 계정 삭제 방법 (Jeju Without a Car 웹 · 앱)",
        body: [
          "앱: 아래 탭 '제주에 대해 물어보세요'(영어 'Ask about Jeju', 챗봇) → 로그인한 상태에서 위쪽 '계정 삭제' → '삭제'.",
          "웹: https://jeju-without-a-car.vercel.app 오른쪽 아래 챗봇 단추 → 로그인한 상태에서 '계정 삭제' → '삭제'.",
          "지우는 것: 이메일 · 가입 · 로그인 시각 · 동의 기록(Supabase 회원 정보)과 무료 질문 횟수 기록. 바로 지워지며 되돌릴 수 없습니다. 보관하는 정보는 없습니다(접속 기록은 Vercel 의 보관 기간에 따름).",
          `로그인할 수 없으면 문의처(${CONTACT})에 가입한 이메일을 적지 말고 삭제를 요청해 주세요 — 안내에 따라 본인 확인 뒤 지웁니다.`,
        ],
      },
    ],
    consentTitle: "개인정보 수집 · 이용 동의서",
    consent: [
      {
        title: "챗봇 로그인(회원 가입)을 위한 개인정보 수집 · 이용",
        table: {
          head: ["수집 목적", "수집 항목", "보유 · 이용 기간"],
          rows: [
            ["로그인 · 본인 확인, 무료 질문 횟수 관리", "[필수] 이메일 주소", "계정 삭제 시까지"],
            ["질문에 대한 답 만들기(Google Gemini 로 전송)", "질문 내용(저장하지 않음)", "답을 만든 뒤 보관하지 않음"],
          ],
        },
        body: [
          "동의를 거부할 수 있으며, 거부하면 챗봇만 쓸 수 없습니다(다른 기능은 로그인 없이 이용 가능).",
          "로그인 창의 '[필수] 만 14세 이상이며 개인정보 수집 · 이용에 동의합니다'에 체크하면 이 동의서와 위 처리방침에 동의한 것으로 봅니다.",
        ],
      },
    ],
  },
  {
    lang: "en",
    title: "Privacy Policy",
    effective: `Effective: ${PRIVACY_VERSION}`,
    intro:
      "Jeju Without a Car (the “Service”) is a student project that helps people travel Jeju without a car. The map, places and live buses work without signing in. You only sign in with your email (which creates an account) to use the chatbot (Ask). We handle personal information as follows, in line with Korea’s Personal Information Protection Act.",
    sections: [
      {
        title: "1. What we collect",
        body: [
          "[Required] Email address — to sign in to the chatbot (your first sign-in creates an account).",
          "[Created automatically] Sign-up and sign-in times, how many free questions you’ve used, and which version of this policy you agreed to and when.",
          "[Sent, not stored] Your chatbot questions — sent to Google Gemini to write the answer. We don’t store them on our server or database.",
          "[Sent, not stored] Your “my location” coordinates — sent only to find the nearest bus stop, not stored.",
          "[Kept on your device only] Your own Gemini key — stored only in your browser or phone, passed through our server to Google only when you ask a question, never stored or logged.",
          "[Collected automatically] Access logs (IP address, time, requested address) — kept in the hosting provider’s (Vercel) operation logs.",
          "[Sent when you view the map, not received by us] Connection information (IP address, browser/app details) — your device loads map images and fonts directly from OpenFreeMap, and the Arabic map-text tool from unpkg only on the Arabic screen.",
        ],
      },
      {
        title: "2. Why we use it",
        body: ["Signing you in", "Counting your free questions (3 per account) and preventing abuse", "Writing answers to your questions", "Running the Service and fixing errors"],
      },
      {
        title: "3. How long we keep it",
        body: [
          "Until you delete your account. Tap “Delete account” in the chatbot to erase your email and question count right away.",
          "Access logs follow the hosting provider’s (Vercel) retention period.",
        ],
      },
      {
        title: "4. Processors and transfers abroad",
        body: [
          "We use the companies below. Data is sent over the network when you use the Service, and each company’s own retention and policies apply.",
          "The map uses OpenStreetMap data served free by OpenFreeMap (openfreemap.org), and the Arabic map-text tool is loaded from unpkg (unpkg.com). Your device connects to these two directly, so connection information such as your IP address reaches them; the Service does not receive or store it. Their own policies apply.",
        ],
        table: {
          head: ["Recipient", "What they do", "Data", "Location"],
          rows: [
            ["Supabase Inc.", "Sign-in, account and free-question count storage", "Email, sign-up/sign-in times, count, consent record", "Korea (Seoul region)"],
            ["Google LLC", "Writing chatbot answers (Gemini API)", "Your question, up to 10 earlier messages", "United States and others"],
            ["Vercel Inc.", "Running the server and website", "Access logs (IP etc.)", "United States and others"],
          ],
        },
      },
      {
        title: "5. Your right to refuse",
        body: ["You can refuse. If you do, only the chatbot is unavailable; the map, places and live buses still work."],
      },
      { title: "6. Children under 14", body: ["People under 14 can’t create an account."] },
      {
        title: "7. Your rights",
        body: [
          "You can ask to see, correct, delete or stop the processing of your information at any time.",
          "You can delete your account right in the chatbot. For anything else, contact us below.",
        ],
      },
      { title: "8. Contact", body: [`Operator: the Jeju Without a Car project (student project) · Contact: ${CONTACT}`] },
      { title: "9. Changes", body: ["If this policy changes, we update this page and its effective date, and ask for your agreement again the next time you sign in to the chatbot."] },
      {
        id: "delete",
        title: "10. How to delete your account (Jeju Without a Car web and app)",
        body: [
          "App: bottom tab “Ask about Jeju” (chatbot) → while signed in, tap “Delete account” at the top → “Delete”.",
          "Web: https://jeju-without-a-car.vercel.app → chatbot button at the bottom corner → while signed in, “Delete account” → “Delete”.",
          "What is deleted: your email, sign-up/sign-in times and consent record (Supabase account) and your free-question count. Deletion is immediate and can’t be undone. Nothing is kept (access logs follow Vercel’s retention period).",
          `If you can’t sign in, ask us to delete your account at ${CONTACT} (don’t post your email publicly) — we’ll verify it’s you, then delete it.`,
        ],
      },
    ],
    consentTitle: "Consent to the collection and use of personal information",
    consent: [
      {
        title: "Personal information for chatbot sign-in (account creation)",
        table: {
          head: ["Purpose", "Data", "Kept for"],
          rows: [
            ["Signing in, counting free questions", "[Required] Email address", "Until you delete your account"],
            ["Writing answers (sent to Google Gemini)", "Your question (not stored)", "Not kept after the answer"],
          ],
        },
        body: [
          "You can refuse; then only the chatbot is unavailable (everything else works without signing in).",
          "Ticking “[Required] I’m 14 or older and agree to the collection and use of my personal information” in the sign-in box means you agree to this consent form and the policy above.",
        ],
      },
    ],
  },
];
