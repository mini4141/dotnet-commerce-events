# .NET Commerce Events

[![ci](https://github.com/mini4141/dotnet-commerce-events/actions/workflows/ci.yml/badge.svg)](https://github.com/mini4141/dotnet-commerce-events/actions/workflows/ci.yml)

An event-driven ticketing and storefront integration on .NET 8. A minimal API takes orders (CQRS with MediatR) and stores them in SQL Server, publishes an event to Azure Service Bus, and an Azure Function pushes the order to a Shopify-like or BigCommerce-like storefront adapter. A React admin shows orders and sales per event. One order carries the same correlation id through every hop.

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

Proof and write-up: [`proof/README.md`](proof/README.md), [`docs/PORTFOLIO.md`](docs/PORTFOLIO.md).

## Layout

| Path | What |
|---|---|
| `src/Api` | Minimal API, MediatR commands and queries, FluentValidation, Service Bus publisher |
| `src/Functions` | Isolated-worker Azure Function, Service Bus trigger on topic `orders` |
| `src/Adapters` | `IStorefrontAdapter` with Shopify-like and BigCommerce-like HTTP implementations |
| `src/Data` | EF Core model, stored procedure call, schema runner |
| `src/StorefrontStub` | Local stand-in for both storefront APIs, records every call |
| `web/` | React 18, TypeScript, Vite admin |
| `sql/` | Schema, stored procedure `usp_event_sales`, seed |
| `infra/` | Terraform (azurerm) and one Bicep example |
| `tests/` | xUnit unit and API tests, integration tests, Playwright e2e |
| `Jenkinsfile`, `scripts/build.sh`, `.github/` | Build tooling |

## Quickstart (local)

Needs Docker Desktop and Git Bash. Node 20 or newer is only needed for the e2e test.

```bash
scripts/dev-up.sh        # SQL Server, Service Bus emulator, Azurite, API, Function, stub, admin
# admin http://localhost:8080   api http://localhost:8081   stub http://localhost:8082
scripts/test-all.sh      # unit, API, integration, Playwright; reports in proof/phase1-local/tests
scripts/capture-proof.sh phase1
scripts/dev-down.sh      # remove containers, network and volumes
```

## Deploy and destroy (Azure)

Runs from a PC that is logged in with `az login`. GitHub Actions never holds cloud credentials.

```bash
scripts/deploy.sh            # terraform, push images to ACR, publish the Function, wait for health
scripts/smoke.sh             # headline flow against the Azure endpoints
scripts/capture-proof.sh phase2
scripts/destroy.sh           # terraform destroy, then delete the resource group as a fallback
scripts/verify-destroyed.sh  # exits non-zero if anything billable remains
```

Everything lives in the resource group `rg-dotnet-commerce-events` (region `southeastasia`) and is tagged `Project`, `Ephemeral`, `ManagedBy`, `Owner`. The stack is meant to live for under two hours.
