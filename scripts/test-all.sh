#!/usr/bin/env bash
# Run every local test layer: xUnit unit and API tests, Service Bus integration tests against the stack, Playwright e2e.
# Reports go to $TEST_OUT (default proof/phase1-local/tests). Exits non-zero on the first failing layer.
set -euo pipefail
source "$(dirname "$0")/lib.sh"
cd "$ROOT"
load_env
OUT="${TEST_OUT:-proof/phase1-local/tests}"
mkdir -p "$OUT"

echo "== build (warnings as errors off, release)"
dotnet_sdk dotnet build CommerceEvents.sln -c Release --nologo -v q 2>&1 | tee "$OUT/build.log" | tail -3

echo "== layer 1: unit and API tests (xUnit, WebApplicationFactory)"
dotnet_sdk dotnet test tests/Api.Tests -c Release --nologo --logger "trx;LogFileName=xunit-unit-api.trx" --results-directory "$OUT" 2>&1 | tee "$OUT/xunit-unit-api.log" | tail -5

echo "== stack"
dc up -d --build
for i in $(seq 1 60); do curl -fsS http://localhost:8080/api/events >/dev/null 2>&1 && break; sleep 3; done
"$ROOT/scripts/seed.sh"

echo "== layer 2: integration tests (API -> Service Bus emulator -> Function -> storefront stub)"
SB="Endpoint=sb://servicebus;SharedAccessKeyName=RootManageSharedAccessKey;SharedAccessKey=SAS_KEY_VALUE;UseDevelopmentEmulator=true;"
PROOF_DIR="/src/${PROOF_LOGS:-proof/phase1-local/logs}" DOTNET_NETWORK=dce_default API_URL=http://api:8080 STUB_URL=http://storefront-stub:8080 SERVICEBUS_CONNECTION="$SB" \
  dotnet_sdk dotnet test tests/Integration.Tests -c Release --nologo --logger "trx;LogFileName=xunit-integration.trx" --results-directory "$OUT" 2>&1 | tee "$OUT/xunit-integration.log" | tail -5

echo "== layer 3: Playwright e2e (admin creates an order and sees Synced)"
(cd tests/e2e && npm ci --no-audit --no-fund >/dev/null && PW_CHANNEL="${PW_CHANNEL-chrome}" JUNIT_OUT="$(winpath "$ROOT")/$OUT/playwright-junit.xml" npx playwright test 2>&1 | tee "$ROOT/$OUT/playwright.log" | tail -8)
echo "ALL LAYERS GREEN"
