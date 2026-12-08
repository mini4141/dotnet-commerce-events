#!/usr/bin/env bash
# Linux build script used by the Jenkinsfile (and runnable by hand on any Linux or Git Bash box with the .NET 8 SDK and Node 20).
set -euo pipefail
cd "$(dirname "$0")/.."
echo "== .NET build and unit tests"
dotnet restore CommerceEvents.sln
dotnet build CommerceEvents.sln -c Release --no-restore
dotnet test tests/Api.Tests -c Release --no-build --logger "trx;LogFileName=xunit-unit-api.trx" --results-directory "${TEST_OUT:-TestResults}"
echo "== React admin"
(cd web && npm ci --no-audit --no-fund && npm run lint && npm run build)
echo "== Function app publish"
dotnet publish src/Functions/CommerceEvents.Functions.csproj -c Release --no-build -o "${PUBLISH_OUT:-artifacts/functions}"
echo "build ok"
