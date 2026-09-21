resource "azurerm_network_security_rule" "monitoring_staging" {
  name                        = "Allow-Monitoring-Staging"
  priority                    = 230
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "8081"
  source_address_prefix       = "10.0.3.10/32"
  destination_address_prefix  = "10.0.2.10"
  resource_group_name         = azurerm_resource_group.project.name
  network_security_group_name = azurerm_network_security_group.services["RunnerSubnet"].name
}
