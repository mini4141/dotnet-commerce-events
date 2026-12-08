#!/usr/bin/env bash
# Phase 2: deploy to Azure from this PC. terraform (registry first), push images, terraform (rest), publish the Function, wait for health.
set -euo pipefail
source "$(dirname "$0")/lib.sh"
cd "$ROOT"
load_env
mkdir -p .local
az account show >/dev/null || { echo "az login needed"; exit 1; }
SUB="$(az_sub)"
export ARM_SUBSCRIPTION_ID="$SUB" TF_VAR_subscription_id="$SUB"
[ -f .local/cloud-start.txt ] || date -u +%Y-%m-%dT%H:%M:%SZ > .local/cloud-start.txt
echo "cloud window started $(cat .local/cloud-start.txt)"

echo "== 1. terraform: resource group and registry"
tf init -input=false >/dev/null
tf apply -auto-approve -input=false -target=azurerm_container_registry.acr

ACR="$(tfout acr_name)"; LOGIN="$(tfout acr_login_server)"
TAG="${IMAGE_TAG:-v1}"
echo "== 2. images to $LOGIN"
dc build api storefront-stub web
az acr login --name "$ACR" --subscription "$SUB" >/dev/null
for pair in "api:dce-api" "storefront-stub:dce-storefront-stub" "web:dce-web"; do
  name="${pair%%:*}"; local_img="${pair##*:}"
  docker tag "$local_img" "$LOGIN/$name:$TAG"
  docker push "$LOGIN/$name:$TAG" | tail -1
done

echo "== 3. terraform: everything else"
tf apply -auto-approve -input=false -var "image_tag=$TAG"

echo "== 4. publish the Function app"
FUNC="$(tfout function_app)"; RG_NAME="$(tfout resource_group)"
rm -rf .local/func-publish .local/func.zip
dotnet_sdk dotnet publish src/Functions/CommerceEvents.Functions.csproj -c Release -o /src/.local/func-publish --nologo -v q | tail -2
python -c "
import os, sys, zipfile
src, out = sys.argv[1], sys.argv[2]
with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as z:
    for root, _, files in os.walk(src):
        for f in files:
            p = os.path.join(root, f)
            z.write(p, os.path.relpath(p, src).replace(os.sep, '/'))
" "$(winpath "$ROOT")/.local/func-publish" "$(winpath "$ROOT")/.local/func.zip"
az functionapp deployment source config-zip -g "$RG_NAME" -n "$FUNC" --src "$(winpath "$ROOT")/.local/func.zip" --subscription "$SUB" -o none 2>&1 | grep -v "Failed to fetch host key" || true
echo "waiting for the function to register"
for i in $(seq 1 40); do
  n="$(az functionapp function list -g "$RG_NAME" -n "$FUNC" --subscription "$SUB" --query 'length(@)' -o tsv 2>/dev/null || echo 0)"
  [ "${n:-0}" -ge 1 ] && break; sleep 10
done
echo "functions registered: ${n:-0}"

echo "== 5. wait for the API (it applies the schema and seeds on start)"
API="$(tfout api_url)"; WEB="$(tfout web_url)"; STUB="$(tfout stub_url)"
for i in $(seq 1 60); do curl -fsS "$API/events" 2>/dev/null | grep -q Harbour && break; sleep 5; done
curl -fsS "$API/events" | grep -q Harbour || { echo "API did not come up"; exit 1; }
cat > .local/cloud.env <<ENV
WEB_URL=$WEB
API_URL=$API
STUB_URL=$STUB
ENV
echo "deployed: $WEB"
