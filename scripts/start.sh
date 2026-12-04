#!/bin/bash
# 로컬에서 서버(api, 8000)와 웹(web, 3000)을 뒤에서 켭니다. 끌 때는 scripts/stop.sh
# 터미널을 닫아도 계속 돌도록 nohup 으로 켜고, 기록은 .run/*.log, 프로세스 번호는 .run/*.pid 에 둡니다.
# macOS 기본 bash 3.2 에서도 돌게 배열 · 연관 배열을 쓰지 않습니다.
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
RUN="$ROOT/.run"
mkdir -p "$RUN"

port_busy() { lsof -nP -iTCP:"$1" -sTCP:LISTEN >/dev/null 2>&1; }

# 켜질 때까지 기다림(최대 60초). 안 켜지면 기록 끝부분을 보여 줍니다.
wait_up() {
  name="$1"; url="$2"; log="$3"
  i=0
  while [ $i -lt 60 ]; do
    if curl -s -o /dev/null "$url"; then echo "  ✅ $name: $url"; return 0; fi
    sleep 1; i=$((i + 1))
  done
  echo "  ❌ $name 이(가) 60초 안에 켜지지 않았습니다. 기록 끝부분:"
  tail -n 15 "$log"
  return 1
}

echo "▶ 서버 (api)"
if port_busy 8000; then
  echo "  이미 8000 포트에서 무언가 돌고 있어 그대로 둡니다. (다시 켜려면 scripts/stop.sh 먼저)"
elif [ ! -x "$ROOT/api/.venv/bin/uvicorn" ]; then
  echo "  ❌ api/.venv 가 없습니다. README 의 '처음 실행하기 › 1. 서버' 를 먼저 하세요."; exit 1
else
  # cd 를 따로 해야 $! 가 서버 자신의 번호가 되고, 감싸는 bash 가 이 터미널의 출력을 붙잡지 않습니다.
  (
    cd "$ROOT/api" || exit 1
    nohup .venv/bin/uvicorn main:app --port 8000 </dev/null >"$RUN/api.log" 2>&1 &
    echo $! >"$RUN/api.pid"
  )
  wait_up "서버" "http://localhost:8000/health" "$RUN/api.log" || exit 1
fi

echo "▶ 웹 (web)"
if port_busy 3000; then
  echo "  이미 3000 포트에서 무언가 돌고 있어 그대로 둡니다. (다시 켜려면 scripts/stop.sh 먼저)"
elif [ ! -d "$ROOT/web/node_modules" ]; then
  echo "  ❌ web/node_modules 가 없습니다. README 의 '처음 실행하기 › 2. 웹' 을 먼저 하세요."; exit 1
else
  (
    cd "$ROOT/web" || exit 1
    nohup npm run dev -- -p 3000 </dev/null >"$RUN/web.log" 2>&1 &
    echo $! >"$RUN/web.pid"
  )
  wait_up "웹" "http://localhost:3000" "$RUN/web.log" || exit 1
fi

echo ""
echo "브라우저에서 http://localhost:3000 을 여세요. API 문서: http://localhost:8000/docs"
echo "기록: .run/api.log · .run/web.log    끄기: scripts/stop.sh"
