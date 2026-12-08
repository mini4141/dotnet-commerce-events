# Proof index

## Phase 1: local (Docker Compose: SQL Server, Service Bus emulator, Azurite, API, Function, stub, admin)

| File | Proves |
|---|---|
| `phase1-local/tests/xunit-unit-api.trx` | C# and .NET 8 backend, CQRS handlers, API tests (4 pass) |
| `phase1-local/tests/xunit-integration.trx` | Order flows API, Service Bus emulator, Function, storefront stub; queue result; stored procedure (4 pass) |
| `phase1-local/tests/playwright-junit.xml` | React admin creates an order and sees `Synced` (1 pass) |
| `phase1-local/logs/headline.txt` | One order, one correlation id across command, event, status and stub |
| `phase1-local/logs/servicebus.txt` | API publish, Function trigger and adapter call, stub receive, same correlation id |
| `phase1-local/logs/servicebus-sync-result.json` | Function output message on the queue `sync-results` |
| `phase1-local/logs/sql-proc.txt` | T-SQL stored procedure `usp_event_sales` output |
| `phase1-local/logs/adapters.txt` | Shopify-like and BigCommerce-like stubs recorded calls |
| `phase1-local/logs/build.txt`, `ci-build-log.txt` | Build, and the Linux `scripts/build.sh` run in GitHub Actions |
| `phase1-local/screenshots/01-admin-orders.png` | React admin with synced orders and sales summary |
| `phase1-local/screenshots/02` to `06` | Headline log, Function log, SQL procedure, adapter calls, green CI run |

## Phase 2: Azure (partial)

| File | Proves |
|---|---|
| `phase2-cloud/logs/smoke.txt` | Same headline flow on Azure: order `New` to `Synced`, stub call with the same correlation id, sales from Azure SQL |
| `phase2-cloud/logs/headline.txt` | A second cloud order with its correlation id |
| `phase2-cloud/logs/appinsights-traces.txt` | Application Insights requests and dependencies: API to SQL, Function to Service Bus and to both stub endpoints |
| `phase2-cloud/resources.txt` | Deployed resources in `rg-dotnet-commerce-events` |

Not captured: cloud screenshots, cloud Playwright run, and the Function's own log lines in Application Insights (see `docs/DECISIONS.md`).

## Phase 3: destroy

| File | Proves |
|---|---|
| `phase3-destroy/destroy.txt` | Destroy output |
| `phase3-destroy/verify-destroyed.txt` | Group absent, no SQL, Service Bus, Container Apps, Function, registry or workspace left (exit 0) |
