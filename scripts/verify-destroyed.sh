#!/usr/bin/env bash
# Exits non-zero if anything billable of this project remains. Tag indexes can lag, so every hit is confirmed with a direct call.
set -uo pipefail
source "$(dirname "$0")/lib.sh"
cd "$ROOT"
SUB="$(az_sub)" || { echo "az login needed"; exit 1; }
bad=0
check() { # name, expected-empty command output
  if [ -n "$2" ]; then echo "FAIL  $1: $2"; bad=1; else echo "ok    $1: none"; fi
}
echo "verify-destroyed $(date -u +%Y-%m-%dT%H:%M:%SZ) (subscription id redacted)"
exists="$(az group exists -n "$RG" --subscription "$SUB")"
if [ "$exists" = "false" ]; then echo "ok    resource group $RG exists: false"; else echo "FAIL  resource group $RG exists: $exists"; bad=1; fi
check "SQL servers"                 "$(az resource list --subscription "$SUB" --resource-type Microsoft.Sql/servers --query "[?tags.Project=='$SLUG'].name" -o tsv 2>/dev/null)"
check "Service Bus namespaces"      "$(az resource list --subscription "$SUB" --resource-type Microsoft.ServiceBus/namespaces --query "[?tags.Project=='$SLUG'].name" -o tsv 2>/dev/null)"
check "Container Apps environments" "$(az resource list --subscription "$SUB" --resource-type Microsoft.App/managedEnvironments --query "[?tags.Project=='$SLUG'].name" -o tsv 2>/dev/null)"
check "Container Apps"              "$(az resource list --subscription "$SUB" --resource-type Microsoft.App/containerApps --query "[?tags.Project=='$SLUG'].name" -o tsv 2>/dev/null)"
check "Function apps and plans"     "$(az resource list --subscription "$SUB" --resource-type Microsoft.Web/sites --query "[?tags.Project=='$SLUG'].name" -o tsv 2>/dev/null)$(az resource list --subscription "$SUB" --resource-type Microsoft.Web/serverfarms --query "[?tags.Project=='$SLUG'].name" -o tsv 2>/dev/null)"
check "Container registries"        "$(az resource list --subscription "$SUB" --resource-type Microsoft.ContainerRegistry/registries --query "[?tags.Project=='$SLUG'].name" -o tsv 2>/dev/null)"
check "Any resource tagged Project=$SLUG" "$(az resource list --subscription "$SUB" --tag Project=$SLUG --query '[].id' -o tsv 2>/dev/null)"
check "Log Analytics workspaces (incl. soft-deleted)" "$(az monitor log-analytics workspace list --subscription "$SUB" --query "[?tags.Project=='$SLUG'].name" -o tsv 2>/dev/null)$(az monitor log-analytics workspace list-deleted-workspaces --subscription "$SUB" --query "[?tags.Project=='$SLUG'].name" -o tsv 2>/dev/null)"
[ "$bad" = 0 ] && echo "RESULT: nothing billable left" || echo "RESULT: resources remain"
exit "$bad"
