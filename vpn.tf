data "azurerm_client_config" "current" {}

locals {
  vpn_client_cidr = "172.30.100.0/24"
}

resource "azurerm_public_ip" "vpn" {
  name                = "pip-vpn-gitlab"
  location            = azurerm_resource_group.project.location
  resource_group_name = azurerm_resource_group.project.name

  allocation_method = "Static"
  sku               = "Standard"
  zones             = ["1", "2", "3"]

  tags = local.tags
}

resource "azurerm_virtual_network_gateway" "vpn" {
  name                = "vpngw-bootcamp-gitlab"
  location            = azurerm_resource_group.project.location
  resource_group_name = azurerm_resource_group.project.name

  type          = "Vpn"
  vpn_type      = "RouteBased"
  sku           = "VpnGw1AZ"
  generation    = "Generation1"
  active_active = false
  bgp_enabled   = false

  ip_configuration {
    name                          = "gateway-ip"
    public_ip_address_id          = azurerm_public_ip.vpn.id
    private_ip_address_allocation = "Dynamic"
    subnet_id                     = azurerm_subnet.project["GatewaySubnet"].id
  }

  vpn_client_configuration {
    address_space        = [local.vpn_client_cidr]
    vpn_client_protocols = ["OpenVPN"]
    vpn_auth_types       = ["AAD"]

    aad_tenant = "https://login.microsoftonline.com/${data.azurerm_client_config.current.tenant_id}"
    aad_issuer = "https://sts.windows.net/${data.azurerm_client_config.current.tenant_id}/"

    aad_audience = "c632b3df-fb67-4d84-bdcf-b95ad541b5c8"
  }

  tags = local.tags
}

output "vpn_gateway_name" {
  value = azurerm_virtual_network_gateway.vpn.name
}