terraform {
  required_version = ">= 1.6"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.10"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }

  # Remote state in Azure Storage. The resource group, storage account,
  # container and key are passed at `terraform init` time via -backend-config
  # (see azure-pipelines.yml and AZURE.md). Run `infra/bootstrap/bootstrap.ps1`
  # (or bootstrap.sh) once before the first apply to create these.
  backend "azurerm" {}
}

provider "azurerm" {
  features {
    resource_group {
      prevent_deletion_if_contains_resources = false
    }
  }
}

provider "random" {}
