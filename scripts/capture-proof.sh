#!/usr/bin/env bash
# Capture proof for a phase. Usage: capture-proof.sh phase1 | phase2
# phase1 needs the local stack up (scripts/dev-up.sh). phase2 needs the cloud stack (scripts/deploy.sh sets .local/cloud.env).
set -euo pipefail
source "$(dirname "$0")/lib.sh"
cd "$ROOT"
load_env
case "${1:?phase1|phase2}" in
  phase1) P=proof/phase1-local; PFX=""; WEB=http://localhost:8080; API=http://localhost:8081; STUB=http://localhost:8082 ;;
  phase2) P=proof/phase2-cloud; PFX="cloud-"; . .local/cloud.env; WEB="$WEB_URL"; API="$API_URL"; STUB="$STUB_URL" ;;
  *) echo "phase1|phase2"; exit 2 ;;
esac
mkdir -p "$P/logs" "$P/screenshots" "$P/tests" .local
CORR="proof-$(date +%H%M%S)"

echo "== headline order ($CORR)"
curl -fsS -X POST "$API/orders" -H 'Content-Type: application/json' -H "X-Correlation-Id: $CORR" \
  -d '{"eventId":1,"channel":"shopify","items":[{"sku":"TICKET-GA","qty":2},{"sku":"MUG","qty":1}]}' > .local/headline-post.json
for i in $(seq 1 60); do
  curl -fsS "$API/orders" | grep -q "\"correlationId\":\"$CORR\"[^}]*" && curl -fsS "$API/orders" | tr '}' '\n' | grep "$CORR" | grep -q Synced && break
  sleep 2
done
{
  echo "# Headline: one order, one correlation id ($CORR)"
  echo "## 1. POST $API/orders -> command stored and event published"; cat .local/headline-post.json; echo
  echo "## 2. GET $API/orders (query) -> status after the Function ran"
  curl -fsS "$API/orders" | tr '}' '\n' | grep "$CORR" | sed 's/$/}/' ; echo
  echo "## 3. Storefront stub received the call with the same correlation id"
  curl -fsS "$STUB/calls" | tr '}' '\n' | grep "$CORR" | head -1 | sed 's/$/}/' ; echo
} > "$P/logs/headline.txt"

if [ "$1" = phase1 ]; then
  echo "== service logs"
  for s in api functions storefront-stub; do dc logs --no-color --no-log-prefix "$s" 2>&1 | grep -F "$CORR" > ".local/$s-$CORR.log" || true; done
  {
    echo "# Log lines carrying correlation id $CORR, in order of the flow"
    echo "## api (command handler, publish to topic orders)"; node scripts/logfmt.mjs "CreateOrderHandler|ServiceBusPublisher" < ".local/api-$CORR.log"
    echo "## functions (Service Bus trigger, adapter call, status Synced)"; grep -F "$CORR" ".local/functions-$CORR.log" | sed -E 's/^ +//' || true
    echo "## storefront-stub (adapter received the order)"; node scripts/logfmt.mjs "Stub" < ".local/storefront-stub-$CORR.log"
  } > "$P/logs/servicebus.txt"
  cp .local/api-$CORR.log "$P/logs/api-correlation.json" 2>/dev/null || true
  echo "== sql proc"
  { echo "> EXEC dbo.usp_event_sales  (sales per event, the admin summary reads this)"
    docker exec dce-sqlserver-1 /opt/mssql-tools18/bin/sqlcmd -C -S localhost -U sa -P "$(grep ^SA_PASSWORD= .env | cut -d= -f2-)" -d commerce -Q "EXEC dbo.usp_event_sales" -W
    echo; echo "> SELECT status, COUNT(*) FROM orders GROUP BY status"
    docker exec dce-sqlserver-1 /opt/mssql-tools18/bin/sqlcmd -C -S localhost -U sa -P "$(grep ^SA_PASSWORD= .env | cut -d= -f2-)" -d commerce -Q "SELECT status, COUNT(*) AS n FROM dbo.orders GROUP BY status" -W
  } > "$P/logs/sql-proc.txt"
  echo "== adapters"
  { echo "# Calls recorded by the Shopify-like and BigCommerce-like stubs (GET $STUB/calls)"; curl -fsS "$STUB/calls" | node -e 'let s="";process.stdin.on("data",d=>s+=d).on("end",()=>console.log(JSON.stringify(JSON.parse(s),null,2)))'; } > "$P/logs/adapters.txt"
  echo "== build"
  { echo "# dotnet build (Release, in a container)"; cat "$P/tests/build.log" 2>/dev/null
    echo; echo "# web: tsc and vite build"; (cd web && npm ci --no-audit --no-fund >/dev/null && npm run build 2>&1)
    echo; echo "# scripts/build.sh is what the Jenkinsfile and the GitHub Actions job run; the CI log is in ci-build-log.txt"
  } > "$P/logs/build.txt"
  if gh run list --branch main --status success --limit 1 --json databaseId --jq '.[0].databaseId' 2>/dev/null | grep -q .; then
    RUN="$(gh run list --branch main --status success --limit 1 --json databaseId --jq '.[0].databaseId')"
    gh run view "$RUN" --log 2>/dev/null | awk -F'	' '$2 ~ /Build, unit and API tests/ {sub(/^ï»¿/,"",$3); print $3}' | sed -E 's/\[[0-9;]*m//g' | head -300 > "$P/logs/ci-build-log.txt" || true
  fi
fi
dc logs --no-color --no-log-prefix functions 2>&1 | grep -E "Executed 'Functions.SyncOrder'|Function SyncOrder" | tail -8 > "$P/logs/function-executions.txt" 2>/dev/null || true

echo "== screenshots"
SPEC=.local/shots-spec.json
cat > "$SPEC" <<JSON
[
 {"file":"01-${PFX}admin-orders.png","url":"$WEB/","waitFor":"Synced","settleMs":2500},
 {"file":"02-${PFX}headline-correlation.png","textFile":"$(winpath "$ROOT")/$P/logs/headline.txt","title":"One order, one correlation id: API -> Service Bus -> Function -> storefront stub"},
 {"file":"03-${PFX}function-and-servicebus-log.png","textFile":"$(winpath "$ROOT")/$P/logs/$( [ "$1" = phase1 ] && echo servicebus.txt || echo function-executions.txt )","title":"Service Bus trigger and Function log"}
JSON
if [ "$1" = phase1 ]; then
  cat >> "$SPEC" <<JSON
 ,{"file":"04-sql-stored-procedure.png","textFile":"$(winpath "$ROOT")/$P/logs/sql-proc.txt","title":"T-SQL stored procedure dbo.usp_event_sales"}
 ,{"file":"05-storefront-adapters.png","textFile":"$(winpath "$ROOT")/$P/logs/adapters.txt","title":"Shopify-like and BigCommerce-like stub calls"}
JSON
  RUN="$(gh run list --branch main --status success --limit 1 --json databaseId --jq '.[0].databaseId' 2>/dev/null || true)"
  if [ -n "$RUN" ]; then
    cat >> "$SPEC" <<JSON
 ,{"file":"06-ci-pipeline.png","url":"https://github.com/mini4141/dotnet-commerce-events/actions/runs/$RUN","waitFor":"build-test","settleMs":3000}
JSON
  fi
fi
echo "]" >> "$SPEC"
(cd tests/e2e && npm ci --no-audit --no-fund >/dev/null && node shots.mjs "$(winpath "$ROOT")/$SPEC" "$(winpath "$ROOT")/$P/screenshots")
"$ROOT/scripts/redact.sh" "$P"/logs/*.txt "$P"/logs/*.json 2>/dev/null || true
echo "proof captured in $P"
