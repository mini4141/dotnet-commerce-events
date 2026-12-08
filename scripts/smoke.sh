#!/usr/bin/env bash
# Cloud smoke test: the same headline flow as locally, against the Azure endpoints. Usage: smoke.sh  (reads .local/cloud.env)
set -euo pipefail
source "$(dirname "$0")/lib.sh"
cd "$ROOT"
. .local/cloud.env
OUT="${SMOKE_OUT:-proof/phase2-cloud/logs/smoke.txt}"
mkdir -p "$(dirname "$OUT")"
CORR="cloud-$(date +%H%M%S)"
fail=0
{
  echo "# Cloud smoke test, correlation id $CORR"
  echo "1. GET /healthz";            curl -fsS "$API_URL/healthz"; echo
  echo "2. GET /events (seeded)";    curl -fsS "$API_URL/events" | head -c 300; echo
  echo "3. POST /orders (command, publishes to Service Bus)"
  curl -fsS -X POST "$API_URL/orders" -H 'Content-Type: application/json' -H "X-Correlation-Id: $CORR" \
    -d '{"eventId":1,"channel":"bigcommerce","items":[{"sku":"TICKET-VIP","qty":2}]}'; echo
  echo "4. poll GET /orders until the Function marks it Synced"
  synced=no
  for i in $(seq 1 60); do
    if curl -fsS "$API_URL/orders" | tr '}' '\n' | grep "$CORR" | grep -q '"status":"Synced"'; then synced=yes; echo "   Synced after ~$((i*2))s"; break; fi
    sleep 2
  done
  curl -fsS "$API_URL/orders" | tr '}' '\n' | grep "$CORR" | sed 's/$/}/'
  echo "5. storefront stub received the call with the same correlation id"
  curl -fsS "$STUB_URL/calls" | tr '}' '\n' | grep "$CORR" | head -1 | sed 's/$/}/'
  echo "6. GET /events/sales (stored procedure on Azure SQL)"; curl -fsS "$API_URL/events/sales"; echo
  echo "RESULT: synced=$synced"
} 2>&1 | tee "$OUT"
grep -q "RESULT: synced=yes" "$OUT"
