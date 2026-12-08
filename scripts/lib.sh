#!/usr/bin/env bash
# Shared settings. Source this file.
export MSYS_NO_PATHCONV=1
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
winpath() { cygpath -m "$1" 2>/dev/null || echo "$1"; }  # native Windows tools need C:/ paths
export COMPOSE_PROJECT_NAME=dce
SLUG=dotnet-commerce-events
RG=rg-$SLUG
LOCATION=southeastasia
export TF_IN_AUTOMATION=1
export TF_PLUGIN_CACHE_DIR="$(winpath "$HOME")/.terraform.d/plugin-cache"
tf() { terraform -chdir="$(winpath "$ROOT")/infra" "$@"; }
tfout() { tf output -raw "$1"; }
dc() { docker compose -f "$(winpath "$ROOT")/docker-compose.yml" --env-file "$(winpath "$ROOT")/.env" "$@"; }
# .NET SDK in a container (the host has no .NET 8). Packages cached in the named volume dce-nuget.
dotnet_sdk() {
  docker run --rm --label project=dce -v "$(winpath "$ROOT"):/src" -w //src -v dce-nuget:/root/.nuget/packages \
    -e API_URL -e STUB_URL -e SERVICEBUS_CONNECTION -e PROOF_DIR --network "${DOTNET_NETWORK:-bridge}" \
    mcr.microsoft.com/dotnet/sdk:8.0 "$@"
}
load_env() { [ -f "$ROOT/.env" ] || cp "$ROOT/.env.example" "$ROOT/.env"; }  # compose reads .env itself (values contain semicolons, so do not source it)
# Azure: always pass the subscription explicitly
az_sub() { az account show --query id -o tsv; }
