# Decisions

One line each: date, decision, reason.

- 2026-12-08: No toolchain installed with winget. The host has only .NET SDK 10, so every .NET build and test runs in `mcr.microsoft.com/dotnet/sdk:8.0` (packages cached in the named volume `dce-nuget`); Azure Functions Core Tools is replaced by the official `azure-functions/dotnet-isolated:4-dotnet-isolated8.0` image that hosts the worker. Reason: keeps the machine unchanged and matches the Linux CI.
- 2026-12-08: One SQL Server 2022 container serves both the app database and the Service Bus emulator backend. Reason: the emulator needs SQL Server, a second instance would only cost memory.
- 2026-12-08: Service Bus emulator pinned to 2.0.1, Azurite 3.38.0, SQL Server `2022-latest`, nginx 1.27, node 20 (container), .NET 8 images. Reason: pin to at least a minor tag.
- 2026-12-08: The admin is a Vite build served by nginx (with `/api` proxied to the API) instead of the Vite dev server in compose. Reason: one image for local and Azure Container Apps; the dev server is still `npm run dev`.
- 2026-12-08: Added `orders.channel` (`shopify` or `bigcommerce`) to the data model. Reason: the Function needs to pick the adapter and the admin needs to show both stubs recording a call.
- 2026-12-08: Added a Service Bus queue `sync-results` that the Function writes to (output binding) and a topic subscription `audit-test` used only by the integration test. Reason: the stack list names both a queue and a topic, and the test needs its own copy of every message.
- 2026-12-08: Schema, stored procedure and seed (`sql/*.sql`) are applied by the API at start (`DB_INIT`), locally and on Azure SQL, instead of a separate `sqlcmd` step. Reason: no SQL client on the host, and the demo never starts empty. `DB_CREATE=true` creates the database locally only.
- 2026-12-08: Integration test reads from the emulator subscription `audit-test`, then polls the API and the stub, so one test covers API, Service Bus, Function and storefront stub.
- 2026-12-08: Azure SQL (serverless, auto-pause) is reachable only through the `AllowAzureServices` firewall rule: no deployer IP and no open range. Reason: private endpoints cost money and the guardrails forbid opening database ports to the internet.
- 2026-12-08: Log Analytics retention is 30 days, the service minimum, not 1 day. The workspace is destroyed with the group (`permanently_delete_on_destroy`).
- 2026-12-08: Container Apps pull from ACR with the registry admin credential kept as a Container Apps secret, not a managed identity. Reason: fewer role assignments and nothing to clean up. The credential lives only in local Terraform state (gitignored).
- 2026-12-08: Images are built locally by compose and pushed with `docker push`; ACR Tasks is not used.
- 2026-12-08: API and stub have min replicas 1 during the showcase, the web app scales to zero. Reason: a cold API during the smoke test only adds flakiness; the stack lives under two hours.
