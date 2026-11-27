#!/usr/bin/env bash
# HostIt: the Azure commands from the AI-200 challenge, in order.
set -e
az group create -n rg-kora-ai -l northeurope
az acr create -g rg-kora-ai -n koraaiacr --sku Basic
az acr build -r koraaiacr -t recipe-api:v1 recipe-api
az acr repository show-tags -n koraaiacr --repository recipe-api -o table
az extension add --name containerapp --upgrade
az containerapp env create -g rg-kora-ai -n kora-ai-env -l northeurope
az containerapp create -g rg-kora-ai -n recipe-api --environment kora-ai-env --image koraaiacr.azurecr.io/recipe-api:v1 --registry-server koraaiacr.azurecr.io --registry-identity system --target-port 8080 --ingress external --revision-suffix v1
az containerapp show -g rg-kora-ai -n recipe-api --query properties.configuration.ingress.fqdn -o tsv
az containerapp update -g rg-kora-ai -n recipe-api --min-replicas 0 --max-replicas 5
az containerapp revision set-mode -g rg-kora-ai -n recipe-api --mode multiple
az acr build -r koraaiacr -t recipe-api:v2 recipe-api
az containerapp update -g rg-kora-ai -n recipe-api --image koraaiacr.azurecr.io/recipe-api:v2 --revision-suffix v2
v1_revision=$(az containerapp revision list -g rg-kora-ai -n recipe-api --query "[?properties.active && properties.template.containers[0].image=='koraaiacr.azurecr.io/recipe-api:v1'].name | [0]" -o tsv)
if [ -z "$v1_revision" ]; then
  echo "No active v1 revision found" >&2
  exit 1
fi
az containerapp ingress traffic set -g rg-kora-ai -n recipe-api --revision-weight "${v1_revision}=80" recipe-api--v2=20
az containerapp revision list -g rg-kora-ai -n recipe-api -o table
az containerapp logs show -g rg-kora-ai -n recipe-api --type system
