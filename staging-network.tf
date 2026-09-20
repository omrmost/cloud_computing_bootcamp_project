resource "azurerm_network_security_rule" "vpn_staging" {
  name                        = "Allow-VPN-Staging"
  priority                    = 220
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "8081"
  source_address_prefix       = "172.30.100.0/24"
  destination_address_prefix  = "10.0.2.10"
  resource_group_name         = azurerm_resource_group.project.name
  network_security_group_name = azurerm_network_security_group.services["RunnerSubnet"].name
}
