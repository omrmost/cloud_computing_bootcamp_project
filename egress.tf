resource "azurerm_public_ip" "nat" {
  name                = "pip-nat-gitlab"
  location            = azurerm_resource_group.project.location
  resource_group_name = azurerm_resource_group.project.name

  allocation_method = "Static"
  sku               = "Standard"

  tags = local.tags
}

resource "azurerm_nat_gateway" "egress" {
  name                = "nat-bootcamp-gitlab"
  location            = azurerm_resource_group.project.location
  resource_group_name = azurerm_resource_group.project.name

  sku_name                = "Standard"
  idle_timeout_in_minutes = 10

  tags = local.tags
}

resource "azurerm_nat_gateway_public_ip_association" "egress" {
  nat_gateway_id       = azurerm_nat_gateway.egress.id
  public_ip_address_id = azurerm_public_ip.nat.id
}

resource "azurerm_subnet_nat_gateway_association" "services" {
  for_each = local.protected_subnets

  subnet_id      = azurerm_subnet.project[each.key].id
  nat_gateway_id = azurerm_nat_gateway.egress.id

  depends_on = [
    azurerm_nat_gateway_public_ip_association.egress,
    azurerm_virtual_network_gateway.vpn
  ]
}