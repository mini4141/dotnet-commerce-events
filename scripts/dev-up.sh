#!/usr/bin/env bash
# Start the whole stack locally: SQL Server, Service Bus emulator, Azurite, API, Function, storefront stub, React admin.
set -euo pipefail
source "$(dirname "$0")/lib.sh"
cd "$ROOT"
load_env
dc up -d --build
"$ROOT/scripts/wait-ready.sh"
"$ROOT/scripts/seed.sh"
echo "Up: admin http://localhost:8080  api http://localhost:8081  stub http://localhost:8082"
