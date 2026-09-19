variable "ssh_public_key_path" {
  description = "Path to the public SSH key on the local machine"
  type        = string
  default     = "~/.ssh/bootcamp-gitlab.pub"
}

locals {
  servers = {
    gitlab = {
      size    = "Standard_D2as_v7"
      subnet  = "GitLabSubnet"
      ip      = "10.0.1.10"
      disk_gb = 64
    }

    runner = {
      size    = "Standard_F1as_v7"
      subnet  = "RunnerSubnet"
      ip      = "10.0.2.10"
      disk_gb = 32
    }

    monitoring = {
      size    = "Standard_F1as_v7"
      subnet  = "MonitoringSubnet"
      ip      = "10.0.3.10"
      disk_gb = 32
    }
  }
}

resource "azurerm_network_interface" "servers" {
  for_each = local.servers

  name                = "nic-${each.key}"
  location            = azurerm_resource_group.project.location
  resource_group_name = azurerm_resource_group.project.name
  tags                = local.tags

  ip_configuration {
    name                          = "private"
    subnet_id                     = azurerm_subnet.project[each.value.subnet].id
    private_ip_address_allocation = "Static"
    private_ip_address            = each.value.ip
  }
}

resource "azurerm_linux_virtual_machine" "servers" {
  for_each = local.servers

  name                 = "vm-${each.key}"
  computer_name        = each.key
  location             = azurerm_resource_group.project.location
  resource_group_name  = azurerm_resource_group.project.name
  size                 = each.value.size
  admin_username       = "azureuser"
  disk_controller_type = "NVMe"
  secure_boot_enabled  = true
  vtpm_enabled         = true

  disable_password_authentication = true

  network_interface_ids = [
    azurerm_network_interface.servers[each.key].id
  ]

  admin_ssh_key {
    username   = "azureuser"
    public_key = file(pathexpand(var.ssh_public_key_path))
  }

  os_disk {
    name                 = "disk-${each.key}-os"
    caching              = "ReadWrite"
    storage_account_type = "StandardSSD_LRS"
    disk_size_gb         = each.value.disk_gb
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "24.04.202609040"
  }

  boot_diagnostics {}

  tags = local.tags

  depends_on = [
    azurerm_subnet_network_security_group_association.services,
    azurerm_network_security_rule.deny_other_inbound,
    azurerm_network_security_rule.services,
    azurerm_subnet_nat_gateway_association.services
  ]
}

output "server_private_ips" {
  value = {
    for name, nic in azurerm_network_interface.servers :
    name => nic.private_ip_address
  }
}