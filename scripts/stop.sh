#!/bin/bash
# scripts/start.sh 로 켠 서버(8000)와 웹(3000)을 끕니다.
# pid 파일이 없거나(다른 터미널에서 직접 켠 경우) 남은 것이 있으면 포트로 찾아 끕니다.
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
RUN="$ROOT/.run"

stop_one() {
  name="$1"; port="$2"; pidfile="$RUN/$3.pid"
  if [ -f "$pidfile" ]; then
    pid="$(cat "$pidfile")"
    # npm 이 띄운 next 같은 자식 프로세스까지 함께 끕니다
    pkill -TERM -P "$pid" 2>/dev/null
    kill -TERM "$pid" 2>/dev/null
    rm -f "$pidfile"
  fi
  sleep 1
  left="$(lsof -nP -t -iTCP:"$port" -sTCP:LISTEN 2>/dev/null)"
  if [ -n "$left" ]; then
    kill -TERM $left 2>/dev/null
    sleep 1
  fi
  if lsof -nP -iTCP:"$port" -sTCP:LISTEN >/dev/null 2>&1; then
    echo "  ❌ $name($port) 이(가) 아직 켜져 있습니다: lsof -nP -iTCP:$port -sTCP:LISTEN 으로 확인하세요."
  else
    echo "  ⏹  $name($port) 꺼짐"
  fi
}

stop_one "웹" 3000 web
stop_one "서버" 8000 api
