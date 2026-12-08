# .NET Commerce Events: reliable orders from ticketing to storefront

## Problem

Live-event organisers sell tickets while merchants sell goods, and every order has to reach the storefront systems reliably and traceably. This project is a small event-driven integration: a .NET 8 API accepts orders, SQL Server stores them, Azure Service Bus carries the event, an Azure Function pushes each order to a storefront adapter, and a React admin shows orders and sales per event. One order carries one correlation id through every hop.

## Architecture

```mermaid
flowchart LR
  W[React admin] --> A[.NET API]
  A -->|commands| S[(SQL Server)]
  A -->|event| B[[Service Bus topic orders]]
  B --> F[Azure Function]
  F --> SH[Shopify-like adapter]
  F --> BC[BigCommerce-like adapter]
  F --> S
  F --> Q[[queue sync-results]]
  A --> AI[App Insights]
```

## Stack to requirement

| Requirement | Where it is in the code | Proof |
|---|---|---|
| C# and .NET 8 backend | `src/Api` minimal API | xUnit report |
| Azure Functions and Service Bus | `src/Functions`, topic `orders`, queue `sync-results` | `servicebus.txt`, Azure smoke test |
| SQL Server and T-SQL | EF Core model, `sql/002-sales-proc.sql` | `sql-proc.txt` |
| CQRS | `Commands/` and `Queries/` MediatR handlers | unit tests |
| Shopify and BigCommerce integration | `src/Adapters` behind `IStorefrontAdapter` | `adapters.txt` |
| React frontend | `web/` React 18, TypeScript, Vite | `01-admin-orders.png`, Playwright |
| Azure deployment | `infra/` Terraform azurerm, Bicep example | `phase2-cloud/resources.txt` |
| Build engineering | `Jenkinsfile`, GitHub Actions, `scripts/build.sh` | `ci-build-log.txt` |
| Observability | structured JSON logs, Application Insights | `appinsights-traces.txt` |

## Screenshots

![Admin with synced orders](../proof/phase1-local/screenshots/01-admin-orders.png)
![Correlation id across API, Function and stub](../proof/phase1-local/screenshots/02-headline-correlation.png)
![Stored procedure output](../proof/phase1-local/screenshots/04-sql-stored-procedure.png)
![Green CI run](../proof/phase1-local/screenshots/06-ci-pipeline.png)
![Admin on Azure](../proof/phase2-cloud/screenshots/01-cloud-admin-orders.png)
![Application Insights traces on Azure](../proof/phase2-cloud/screenshots/03-cloud-function-and-servicebus-log.png)

## What was hard

- Azure Functions on a new subscription: classic Consumption had a quota of 0, so the app runs on Flex Consumption, which also changed how the zip is deployed.
- Application Insights in the isolated worker: the worker SDK crashed the host on a package version mismatch. Dropping it and letting the host forward the worker logs put the Function lines, with the correlation id, into Application Insights.
- The admin showed no data on Azure until nginx spoke HTTP/1.1 to the Container Apps ingress (HTTP/1.0 gets a 426).
- The Service Bus emulator needs SQL Server and a warm-up period; the stack has a readiness script so tests never race it.
- Destroying a Container Apps environment takes 15 to 25 minutes, and a resource-group delete leaves the Log Analytics workspace soft-deleted, so the verification script checks for that too.

## Cloud cost

About USD 5 across two windows (87 and 55 minutes) of Service Bus Standard, Flex Consumption Function, three Container Apps, serverless Azure SQL (2 GB) and ACR Basic. Everything was destroyed and verified afterwards.

## Reproduce

```bash
scripts/dev-up.sh && scripts/test-all.sh          # local, no cloud calls
az login && scripts/deploy.sh && scripts/smoke.sh # Azure
scripts/destroy.sh && scripts/verify-destroyed.sh
```
