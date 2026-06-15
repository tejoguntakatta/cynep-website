<#
  One-time bootstrap for the Terraform Azure backend.

  Creates a dedicated resource group, storage account, and blob container to
  hold the Terraform state file. Run this ONCE per environment, before the
  first `terraform init`. After this, the Azure DevOps pipeline (and any
  local terraform run) can use the backend.

  Usage:
    .\bootstrap.ps1 -SubscriptionId <id> [-Location eastus] [-StateRgName tfstate-rg] [-StorageAccountName tfstate$(Get-Random)]

  Requires: Azure CLI (`az`) installed and `az login` already run.
#>

[CmdletBinding()]
param(
  [Parameter(Mandatory=$true)]
  [string]$SubscriptionId,

  [string]$Location = "eastus",

  [string]$StateRgName = "rg-cynep-tfstate",

  [string]$StorageAccountName = "tfstatecynep$((Get-Random -Maximum 9999).ToString('0000'))",

  [string]$ContainerName = "tfstate"
)

$ErrorActionPreference = "Stop"

Write-Host "Bootstrapping Terraform state backend in subscription $SubscriptionId..." -ForegroundColor Cyan

az account set --subscription $SubscriptionId | Out-Null

Write-Host "Ensuring resource group $StateRgName in $Location..." -ForegroundColor Gray
az group create --name $StateRgName --location $Location --tags purpose=terraform-state project=cynep | Out-Null

Write-Host "Creating storage account $StorageAccountName..." -ForegroundColor Gray
az storage account create `
  --name $StorageAccountName `
  --resource-group $StateRgName `
  --location $Location `
  --sku Standard_LRS `
  --kind StorageV2 `
  --encryption-services blob `
  --min-tls-version TLS1_2 `
  --allow-blob-public-access false `
  --tags purpose=terraform-state project=cynep | Out-Null

Write-Host "Creating blob container '$ContainerName'..." -ForegroundColor Gray
$key = az storage account keys list --resource-group $StateRgName --account-name $StorageAccountName --query "[0].value" -o tsv
az storage container create `
  --name $ContainerName `
  --account-name $StorageAccountName `
  --account-key $key | Out-Null

Write-Host ""
Write-Host "Bootstrap complete. Pass these to terraform / Azure DevOps:" -ForegroundColor Green
Write-Host ""
Write-Host "  TF_STATE_RG          = $StateRgName"
Write-Host "  TF_STATE_STORAGE     = $StorageAccountName"
Write-Host "  TF_STATE_CONTAINER   = $ContainerName"
Write-Host "  TF_STATE_KEY         = cynep-website.tfstate"
Write-Host ""
Write-Host "In Azure DevOps, add these to the 'cynep-prod' variable group." -ForegroundColor Yellow
