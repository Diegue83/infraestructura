terraform {
  required_version = ">= 1.9"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }

  # Estado remoto en Azure Storage (creado en la fase 0, fuera de este código)
  backend "azurerm" {
    resource_group_name  = "rg-tfstate"
    storage_account_name = "tfstatediegue83714"
    container_name       = "tfstate"
    key                  = "gestor.tfstate"
  }
}

provider "azurerm" {
  features {}
  # Azure for Students no permite registrar todos los proveedores automáticamente
  resource_provider_registrations = "none"
}
