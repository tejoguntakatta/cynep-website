#!/usr/bin/env bash
# One-time bootstrap for the Terraform Azure backend.
#
# Creates a dedicated resource group, storage account, and blob container to
# hold the Terraform state file. Run this ONCE per environment, before the
# first `terraform init`. After this, the Azure DevOps pipeline (and any
# local terraform run) can use the backend.
#
# Usage:
#   ./bootstrap.sh <subscription-id> [location] [state-rg] [storage-account]
#
# Requires: Azure CLI (`az`) installed and `az login` already run.

set -euo pipefail

SUBSCRIPTION_ID="${1:?Usage: ./bootstrap.sh <subscription-id> [location] [state-rg] [storage-account]}"
LOCATION="${2:-eastus}"
STATE_RG_NAME="${3:-rg-cynep-tfstate}"
STORAGE_ACCOUNT_NAME="${4:-tfstatecynep$RANDOM}"
CONTAINER_NAME="tfstate"

echo "Bootstrapping Terraform state backend in subscription $SUBSCRIPTION_ID..."

az account set --subscription "$SUBSCRIPTION_ID"

echo "Ensuring resource group $STATE_RG_NAME in $LOCATION..."
az group create \
  --name "$STATE_RG_NAME" \
  --location "$LOCATION" \
  --tags purpose=terraform-state project=cynep \
  > /dev/null

echo "Creating storage account $STORAGE_ACCOUNT_NAME..."
az storage account create \
  --name "$STORAGE_ACCOUNT_NAME" \
  --resource-group "$STATE_RG_NAME" \
  --location "$LOCATION" \
  --sku Standard_LRS \
  --kind StorageV2 \
  --encryption-services blob \
  --min-tls-version TLS1_2 \
  --allow-blob-public-access false \
  --tags purpose=terraform-state project=cynep \
  > /dev/null

echo "Creating blob container '$CONTAINER_NAME'..."
KEY=$(az storage account keys list \
  --resource-group "$STATE_RG_NAME" \
  --account-name "$STORAGE_ACCOUNT_NAME" \
  --query "[0].value" -o tsv)

az storage container create \
  --name "$CONTAINER_NAME" \
  --account-name "$STORAGE_ACCOUNT_NAME" \
  --account-key "$KEY" \
  > /dev/null

cat <<EOF

Bootstrap complete. Pass these to terraform / Azure DevOps:

  TF_STATE_RG          = $STATE_RG_NAME
  TF_STATE_STORAGE     = $STORAGE_ACCOUNT_NAME
  TF_STATE_CONTAINER   = $CONTAINER_NAME
  TF_STATE_KEY         = cynep-website.tfstate

In Azure DevOps, add these to the 'cynep-prod' variable group.
EOF
