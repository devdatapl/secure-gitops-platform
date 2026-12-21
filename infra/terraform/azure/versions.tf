terraform {
  required_version = ">= 1.9"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.14"
    }
  }
  # Remote state in Azure Storage with Entra ID auth (no storage keys).
  # backend "azurerm" {
  #   resource_group_name  = "rg-tfstate"
  #   storage_account_name = "sttfstateXXXX"
  #   container_name       = "tfstate"
  #   key                  = "secure-gitops-platform.tfstate"
  #   use_azuread_auth     = true
  # }
}

provider "azurerm" {
  features {}
  storage_use_azuread = true
}
