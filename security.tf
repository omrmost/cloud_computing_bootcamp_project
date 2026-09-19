locals {
  protected_subnets = {
    GitLabSubnet     = "nsg-gitlab"
    RunnerSubnet     = "nsg-runner"
    MonitoringSubnet = "nsg-monitoring"
  }

  service_rules = {
    gitlab_https = {
      subnet   = "GitLabSubnet"
      priority = 100
      port     = "443"
      sources  = ["10.0.2.0/24", "10.0.3.0/24"]
    }

    gitlab_metrics = {
      subnet   = "GitLabSubnet"
      priority = 110
      port     = "9100"
      sources  = ["10.0.3.0/24"]
    }

    runner_metrics = {
      subnet   = "RunnerSubnet"
      priority = 110
      port     = "9100"
      sources  = ["10.0.3.0/24"]
    }
  }
}

resource "azurerm_network_security_group" "services" {
  for_each = local.protected_subnets

  name                = each.value
  location            = azurerm_resource_group.project.location
  resource_group_name = azurerm_resource_group.project.name
  tags                = local.tags
}

resource "azurerm_subnet_network_security_group_association" "services" {
  for_each = local.protected_subnets

  subnet_id                 = azurerm_subnet.project[each.key].id
  network_security_group_id = azurerm_network_security_group.services[each.key].id
}

resource "azurerm_network_security_rule" "deny_other_inbound" {
  for_each = local.protected_subnets

  name                        = "Deny-Other-Inbound"
  priority                    = 4096
  direction                   = "Inbound"
  access                      = "Deny"
  protocol                    = "*"
  source_port_range           = "*"
  destination_port_range      = "*"
  source_address_prefix       = "*"
  destination_address_prefix  = "*"
  resource_group_name         = azurerm_resource_group.project.name
  network_security_group_name = azurerm_network_security_group.services[each.key].name
}

resource "azurerm_network_security_rule" "services" {
  for_each = local.service_rules

  name                        = each.key
  priority                    = each.value.priority
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = each.value.port
  source_address_prefixes     = each.value.sources
  destination_address_prefix  = local.subnets[each.value.subnet]
  resource_group_name         = azurerm_resource_group.project.name
  network_security_group_name = azurerm_network_security_group.services[each.value.subnet].name
}

resource "azurerm_network_security_rule" "vpn_ssh" {
  for_each = local.protected_subnets

  name                        = "Allow-VPN-SSH"
  priority                    = 200
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "22"
  source_address_prefix       = local.vpn_client_cidr
  destination_address_prefix  = local.subnets[each.key]
  resource_group_name         = azurerm_resource_group.project.name
  network_security_group_name = azurerm_network_security_group.services[each.key].name
}

resource "azurerm_network_security_rule" "vpn_gitlab" {
  name                        = "Allow-VPN-GitLab-HTTPS"
  priority                    = 210
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "443"
  source_address_prefix       = local.vpn_client_cidr
  destination_address_prefix  = "10.0.1.10"
  resource_group_name         = azurerm_resource_group.project.name
  network_security_group_name = azurerm_network_security_group.services["GitLabSubnet"].name
}

resource "azurerm_network_security_rule" "vpn_grafana" {
  name                        = "Allow-VPN-Grafana"
  priority                    = 210
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "3000"
  source_address_prefix       = local.vpn_client_cidr
  destination_address_prefix  = "10.0.3.10"
  resource_group_name         = azurerm_resource_group.project.name
  network_security_group_name = azurerm_network_security_group.services["MonitoringSubnet"].name
}