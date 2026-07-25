#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

port="${CORS_PROXY_PORT:-8080}"

if ! curl -sf -o /dev/null "http://localhost:$port/?url=" 2>/dev/null; then
  dart run tool/cors_proxy.dart "$port" &
  proxy_pid=$!
  trap 'kill "$proxy_pid" 2>/dev/null || true' EXIT

  for _ in $(seq 1 40); do
    curl -s -o /dev/null "http://localhost:$port/" && break
    sleep 0.25
  done
fi

flutter run -d chrome --dart-define=CORS_PROXY="http://localhost:$port/?url=" "$@"
