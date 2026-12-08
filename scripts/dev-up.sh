#!/usr/bin/env bash
# Start the whole stack locally: SQL Server, Service Bus emulator, Azurite, API, Function, storefront stub, React admin.
set -euo pipefail
source "$(dirname "$0")/lib.sh"
cd "$ROOT"
load_env
dc up -d --build
echo "Waiting for the web admin on http://localhost:8080 ..."
for i in $(seq 1 60); do
  if curl -fsS http://localhost:8081/healthz >/dev/null 2>&1 && curl -fsS http://localhost:8080/api/events >/dev/null 2>&1; then break; fi
  sleep 3
done
"$ROOT/scripts/seed.sh"
echo "Up: admin http://localhost:8080  api http://localhost:8081  stub http://localhost:8082"
