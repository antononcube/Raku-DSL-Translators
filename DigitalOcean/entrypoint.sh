#!/usr/bin/env bash
set -Eeuo pipefail

# Do not let the upstream service escape the reverse proxy.
HOST=127.0.0.1
PORT=9191
: "${LLM:=ChatGPT}"
: "${LLM_MODEL:=gpt-5.6-luna}"

term() {
    kill -TERM "${app_pid}" "${nginx_pid}" 2>/dev/null || true
    wait "${app_pid}" "${nginx_pid}" 2>/dev/null || true
}
trap term TERM INT

raku /app/bin/dsl-web-translation-service \
    --host="${HOST}" \
    --port="${PORT}" \
    --llm="${LLM}" \
    --llm-model="${LLM_MODEL}" &
app_pid=$!
nginx -g 'daemon off;' &
nginx_pid=$!

if wait -n "${app_pid}" "${nginx_pid}"; then
    status=0
else
    status=$?
fi
term
exit "${status}"
