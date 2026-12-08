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
