#!/usr/bin/env bash
# Wait until the local stack answers: Service Bus emulator health, API, and the admin's /api proxy.
set -euo pipefail
for i in $(seq 1 100); do
  if curl -fsS http://localhost:5300/health >/dev/null 2>&1 && curl -fsS http://localhost:8081/healthz >/dev/null 2>&1 && curl -fsS http://localhost:8080/api/events >/dev/null 2>&1; then
    echo "stack ready"; exit 0
  fi
  sleep 3
done
echo "stack did not become ready" >&2; exit 1
