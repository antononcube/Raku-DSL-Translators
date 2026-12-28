#!/usr/bin/env bash
set -Eeuo pipefail

# Do not let the upstream service escape the reverse proxy.
HOST=127.0.0.1
PORT=9191
: "${LLM:=ChatGPT}"
: "${LLM_MODEL:=gpt-5.6-luna}"
app_pid=""
nginx_pid=""

stop_children() {
    for pid in "${app_pid}" "${nginx_pid}"; do
        [ -n "${pid}" ] && kill -TERM "${pid}" 2>/dev/null || true
    done
    for pid in "${app_pid}" "${nginx_pid}"; do
        [ -n "${pid}" ] && wait "${pid}" 2>/dev/null || true
    done
}

on_signal() {
    echo "Received termination signal; stopping Raku and NGINX." >&2
    stop_children
    exit 0
}
trap on_signal TERM INT

echo "Starting Raku service on ${HOST}:${PORT}." >&2
raku /app/bin/dsl-web-translation-service \
    --host="${HOST}" \
    --port="${PORT}" \
    --llm="${LLM}" \
    --llm-model="${LLM_MODEL}" &
app_pid=$!
echo "Raku service started with PID ${app_pid}." >&2

echo "Starting NGINX on port 8080." >&2
nginx -g 'daemon off;' &
nginx_pid=$!
echo "NGINX started with PID ${nginx_pid}." >&2

if wait -n "${app_pid}" "${nginx_pid}"; then
    status=0
else
    status=$?
fi

if kill -0 "${app_pid}" 2>/dev/null; then
    echo "NGINX exited with status ${status}; stopping Raku." >&2
else
    echo "Raku exited with status ${status}; stopping NGINX." >&2
fi
stop_children
exit "${status}"
