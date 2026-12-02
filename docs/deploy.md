# 배포 안내 (Vercel)

한 저장소에서 **서버(api)와 웹(web)을 Vercel 프로젝트 두 개로** 올립니다. 서버를 먼저 올려 주소를 받고, 그 주소를 웹에 넣습니다.

## 1. 서버 (api)

1. Vercel → **Add New → Project** → 이 저장소 → **Root Directory 를 `api`** 로 고릅니다(Edit 눌러서). Framework Preset 은 FastAPI 로 잡힙니다.
2. Environment Variables 에 `ALLOWED_ORIGINS` = 웹 주소(아직 모르면 비워 두고 3단계 뒤에 넣음).
3. **Deploy**. 끝나면 `https://<서버 프로젝트>.vercel.app/status` 를 열어 `"places": 26` 이 보이면 성공.

## 2. 웹 (web)

이미 있는 `jeju-without-a-car` 프로젝트를 그대로 씁니다. (예전 index.html 대신 web 폴더를 쓰게 바꿈)

1. 프로젝트 **Settings → General → Root Directory** 를 `web` 으로, **Framework Preset** 을 Next.js 로 바꿉니다.
2. **Settings → Environment Variables** 에 `NEXT_PUBLIC_API_URL` = 1단계 서버 주소(`https://<서버 프로젝트>.vercel.app`, 끝에 / 없이).
3. **Deployments → 가장 위 배포의 ⋯ → Redeploy**.

## 3. 서로 연결

1. 서버 프로젝트의 `ALLOWED_ORIGINS` 에 웹 주소(`https://<웹 프로젝트>.vercel.app`)를 넣고 서버도 Redeploy.
2. 웹을 열어 여행지 카드가 보이면 성공. "Can’t reach the server" 가 나오면 `NEXT_PUBLIC_API_URL` 이나 `ALLOWED_ORIGINS` 를 확인하고 **다시 배포**합니다(환경변수는 배포할 때 들어갑니다).

## 4. 실시간 버스 확인

버스 운행 시간에 `https://<서버 프로젝트>.vercel.app/arrivals/raw?station=406001505` 를 열어 원본 응답을 봅니다.
그다음 `…/arrivals?stations=406001505,406001506` 에 버스가 나오는지 봅니다. 결과는 [API 명세](api.md) 맨 아래에 적습니다.

## 막힐 때

| 증상 | 원인 | 고칠 곳 |
|---|---|---|
| "No framework detected" 또는 404 | Root Directory 를 안 정함 | Settings → General → Root Directory |
| 웹에서 "Can’t reach the server" | `NEXT_PUBLIC_API_URL` 비었거나 `ALLOWED_ORIGINS` 에 웹 주소 없음 | 값을 넣고 다시 배포 |
| 서버 주소를 열면 Vercel 로그인 화면 | 배포 하나만 가리키는 긴 주소를 씀 | `https://<프로젝트 이름>.vercel.app` 을 씀 |
| Live buses 가 늘 "not available" | 버스정보 서버가 Vercel 에서 막히거나 응답 모양이 다름 | `/arrivals/raw` 결과 확인 |
| `/arrivals/raw` 가 503 `CERTIFICATE_VERIFY_FAILED` | bus.jeju.go.kr 가 중간 인증서를 빠뜨림. 그쪽이 인증서를 바꾸면 `api/certs/` 의 것이 더는 맞지 않을 수 있음 | 터미널에서 `echo \| openssl s_client -connect bus.jeju.go.kr:443 -servername bus.jeju.go.kr \| openssl x509 -noout -issuer -ext authorityInfoAccess` 로 발급자와 "CA Issuers" 주소를 보고, 그 주소의 인증서를 PEM 으로 바꿔 `api/certs/` 파일을 교체 |
