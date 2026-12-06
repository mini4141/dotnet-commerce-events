# SPECS.md: .NET Commerce Events

## 1. Summary

Event organisers sell tickets and merchants sell goods. Orders enter a .NET API, are stored in SQL Server, and published to Service Bus. Azure Functions pick them up and push them to storefront adapters. A React admin lists orders and sales per event.

**Demo story:**
1. Seed events and products.
2. Create a ticket order from the admin.
3. Watch the Service Bus message and the Function log with the correlation id.
4. See the storefront stub receive the order and the status turn to `Synced`.
5. Repeat on Azure and show Application Insights traces.

## 2. Requirement coverage matrix

Each row is a requirement found in the mapped jobs, in generic words (no company names). `Covered by` points to code or config. `Proof` points to a file in `proof/`.

| Requirement | Covered by | Proof |
|---|---|---|
| C# and .NET 8 backend | `src/Api` | `tests/xunit.trx` |
| Azure Functions and Service Bus | `src/Functions` | `logs/servicebus.txt` |
| SQL Server and T-SQL | `src/Data`, `sql/` | `logs/sql-proc.txt` |
| CQRS | `src/Api/Commands`, `Queries` | `tests/xunit.trx` |
| Shopify and BigCommerce integration | `src/Adapters` | `logs/adapters.txt` |
| React frontend | `web/` | `screenshots/01-admin-orders.png` |
| Azure cloud deployment | `infra/` | `phase2-cloud/resources.txt` |
| Build engineering: Jenkins, GitHub Actions, Linux | `Jenkinsfile`, `.github/`, `scripts/build.sh` | `logs/build.txt` |
| Observability | App Insights, structured logs | `phase2-cloud/screenshots/` |

Mapped jobs (internal, kept out of the repo): 15, 16, 17, 35. Headline items: .NET 8 on Azure, Service Bus and Functions, SQL Server, CQRS, React, build pipelines.

## 3. Architecture

```mermaid
flowchart LR
  W[React admin] --> A[.NET API]
  A -->|commands| S[(SQL Server)]
  A -->|event| B[[Service Bus]]
  B --> F[Azure Function]
  F --> SH[Shopify stub]
  F --> BC[BigCommerce stub]
  F --> S
  A --> AI[App Insights]
```

## 4. Repository layout

```
src/Api/  src/Functions/  src/Adapters/  src/Data/
web/                   React admin
sql/                   schema and stored procedure
infra/                 Terraform (and one Bicep example)
Jenkinsfile  scripts/  docs/  tests/  proof/
```

## 5. Features (end-to-end)

### F1: Orders API
- `POST /orders` (command) and `GET /orders` (query) with MediatR handlers.
- **Accept:** An order is stored and an event is published.

### F2: Sync function
- Service Bus trigger calls an adapter and updates the order status.
- **Accept:** Status moves from `New` to `Synced`.

### F3: Adapters
- Shopify-like and BigCommerce-like stubs behind one interface.
- **Accept:** Both stubs record a call.

### F4: React admin
- Orders table, event sales summary, create-order form.
- **Accept:** Screenshot shows a synced order.

### F5: Reporting procedure
- One T-SQL stored procedure for sales per event.
- **Accept:** The admin summary uses it.

## 6. Data model

- `events(id, name, starts_at, capacity)`
- `orders(id, event_id, total, status, correlation_id, created_at)`
- `order_items(id, order_id, sku, qty)`

## 7. Interfaces

- **HTTP:** `POST /orders`, `GET /orders`, `GET /events/{id}/sales`, `GET /healthz`.
- **Service Bus:** topic `orders` with subscription `sync`.

## 8. Test plan

| Layer | Test |
|---|---|
| unit | command and query handlers |
| integration | API to Service Bus emulator to Function |
| e2e | Playwright creates an order and sees `Synced` |
| smoke (cloud) | same flow against Azure |

## 9. Phase 1: Local

Docker Compose runs SQL Server, the Service Bus emulator, the API, Functions (func start) and the Vite app.

- [ ] `tests/`: test reports for every layer in §8
- [ ] `logs/`: output of the headline check and each requirement log named in §2
- [ ] `screenshots/01-...png` onward: one per screenshot named in §2, named NN-what-it-shows

## 10. Phase 2: Cloud (Azure)

| Local | Azure |
|---|---|
| SQL Server container | Azure SQL |
| Service Bus emulator | Service Bus namespace |
| func start | Azure Functions |
| API container | Container Apps |
| local logs | Application Insights |

`scripts/deploy.sh`:
1. `terraform apply` in `infra/`
2. push images to ACR, publish the Function app
3. run schema and seed
4. create an order and confirm `Synced` on Azure

- [ ] `screenshots/01-cloud-....png` for the headline behaviour on the cloud
- [ ] `logs/` smoke output, `resources.txt`

## 11. Phase 3: Destroy

Run `scripts/destroy.sh` (nothing blocks `terraform destroy` but delete the resource group last as a fallback, then `terraform destroy`). `verify-destroyed.sh` checks for no the resource group, SQL servers, Service Bus namespaces and Container Apps environments.

## 12. Out of scope

Payments, real storefront accounts, auth, seat maps.
