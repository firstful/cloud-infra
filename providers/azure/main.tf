terraform {
  required_version = ">= 1.6"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }

  # Same free-tier OCI Object Storage bucket as other providers, separate state key.
  backend "s3" {
    bucket                      = "cloud-infra-tfstate"
    key                         = "azure/terraform.tfstate"
    region                      = "us-chicago-1"
    endpoint                    = "https://ax7uafe99q6d.compat.objectstorage.us-chicago-1.oraclecloud.com"
    skip_credentials_validation = true
    skip_region_validation      = true
    skip_requesting_account_id  = true
    skip_metadata_api_check     = true
    skip_s3_checksum            = true
    use_path_style              = true
  }
}

provider "azurerm" {
  features {}

  subscription_id = var.subscription_id
  tenant_id       = var.tenant_id

  # For local bootstrap you can use Azure CLI auth (az login) by setting
  # use_cli=true and leaving client_id/client_secret null. CI uses an SP.
  use_cli       = var.use_cli
  client_id     = var.client_id
  client_secret = var.client_secret
}
