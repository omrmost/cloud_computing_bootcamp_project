terraform {
  required_version = ">= 1.6.0, < 2.0.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.81.0"
    }
  }
}

provider "azurerm" {
  features {}
}

locals {
  location = "eastus"

  tags = {
    project     = "bootcamp-gitlab"
    environment = "lab"
    managed_by  = "terraform"
  }

  subnets = {
    GatewaySubnet    = "10.0.0.0/27"
    GitLabSubnet     = "10.0.1.0/24"
    RunnerSubnet     = "10.0.2.0/24"
    MonitoringSubnet = "10.0.3.0/24"
  }
}

resource "azurerm_resource_group" "project" {
  name     = "rg-bootcamp-gitlab"
  location = local.location
  tags     = local.tags
}

resource "azurerm_virtual_network" "project" {
  name                = "vnet-bootcamp-gitlab"
  location            = azurerm_resource_group.project.location
  resource_group_name = azurerm_resource_group.project.name
  address_space       = ["10.0.0.0/16"]
  tags                = local.tags
}

resource "azurerm_subnet" "project" {
  for_each = local.subnets

  name                 = each.key
  resource_group_name  = azurerm_resource_group.project.name
  virtual_network_name = azurerm_virtual_network.project.name
  address_prefixes     = [each.value]
}

output "resource_group_name" {
  value = azurerm_resource_group.project.name
}

output "subnet_ids" {
  value = {
    for name, subnet in azurerm_subnet.project :
    name => subnet.id
  }
}