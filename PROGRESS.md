# PROGRESS

## Baseline (operation 4, 2026-12-08)
- Free on C: 50.23 GB; docker_data.vhdx 7.91 GB (8,497,659,904 bytes)
- Docker: images 3 (pgvector/pgvector:pg17, alpine/ollama:0.33.2, timescaledb:<none>), containers 3 (roblox-trend-analytics-postgres-1, casebook-embeddings, casebook-vector-db), volumes 10, networks bridge/host/none/kind/casebook_default/roblox-trend-analytics_default, build cache 0
- kind clusters: none. Azure group rg-dotnet-commerce-events: absent
- Caches at baseline: ~/.nuget 1507 MB, npm-cache (LocalAppData) 1745 MB, ~/.terraform.d 1512 MB, ~/.cache 371 MB, ~/.kube 85 MB, pip 145 MB
- Compose project / label for this project: `dce`; named volume `dce-nuget`

## Phase 0 scaffold
- [x] layout, README, PROGRESS, DECISIONS, .gitignore, .gitattributes, .env.example, CI workflow

## Coverage matrix (SPECS §2)
- [x] C# and .NET 8 backend (src/Api)  - [x] Azure Functions and Service Bus (src/Functions)  - [x] SQL Server and T-SQL (sql/, src/Data)
- [x] CQRS  - [x] Shopify and BigCommerce adapters  - [x] React frontend  - [ ] Azure deployment (phase 2)
- [x] Build engineering (Jenkinsfile, GitHub Actions, scripts/build.sh)  - [ ] Observability on Azure (phase 2)

## Phase 1 local
- [x] tests/ reports: xUnit unit and API (4), integration against the Service Bus emulator (4), Playwright e2e (1), all green; CI green on main
- [x] logs/: headline.txt, servicebus.txt, sql-proc.txt, adapters.txt, build.txt, ci-build-log.txt
- [x] screenshots 01 to 06

## Phase 2 cloud (partial)
- [x] smoke test on Azure (logs/smoke.txt), resources.txt, Application Insights request and dependency telemetry
- [ ] cloud screenshots and cloud Playwright run: not captured (stack destroyed on request)
- [ ] worker log lines in Application Insights: not working, see docs/DECISIONS.md
- Window 2026-12-08 10:09:51Z to 11:36:59Z (87 min). Cost estimate under USD 3 (Service Bus Standard, Flex Function, Container Apps, serverless SQL, ACR Basic).

## Phase 3 destroy
- [x] destroy.sh (terraform errored, group delete fallback), workspace purged, verify-destroyed.sh exit 0 (proof/phase3-destroy/)

## Phase 4 write-up
- [x] docs/PORTFOLIO.md, README.md, proof/README.md, docs/AI_USAGE.md
