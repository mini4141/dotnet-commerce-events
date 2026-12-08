#!/usr/bin/env bash
# Demo data: events come from sql/003-seed.sql at API start. This adds a few demo orders (only if there are none).
set -euo pipefail
API="${API_URL:-http://localhost:8081}"
count="$(curl -fsS "$API/orders" | { grep -o '"id"' || true; } | wc -l)"
if [ "$count" -gt 0 ]; then echo "seed: $count orders exist, skipping"; exit 0; fi
post() {
  curl -fsS -X POST "$API/orders" -H 'Content-Type: application/json' -H "X-Correlation-Id: seed-$1" \
    -d "{\"eventId\":$2,\"channel\":\"$3\",\"items\":[{\"sku\":\"$4\",\"qty\":$5}]}" >/dev/null
}
post 1 1 shopify TICKET-GA 2
post 2 1 bigcommerce TICKET-VIP 1
post 3 2 shopify SHIRT-M 3
echo "seed: 3 demo orders created"
