# Pruebas locales: no contactan Azure ni crean recursos reales.
# Requiere Terraform >= 1.7.
mock_provider "azurerm" {
  mock_resource "azurerm_resource_group" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg-techustart-dev"
    }
  }

  mock_resource "azurerm_virtual_network" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg-techustart-dev/providers/Microsoft.Network/virtualNetworks/vnet-techustart"
    }
  }

  mock_resource "azurerm_subnet" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg-techustart-dev/providers/Microsoft.Network/virtualNetworks/vnet-techustart/subnets/snet-techustart"
    }
  }

  mock_resource "azurerm_public_ip" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg-techustart-dev/providers/Microsoft.Network/publicIPAddresses/pip-techustart"
      ip_address = "192.0.2.10"
    }
  }

  mock_resource "azurerm_network_security_group" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg-techustart-dev/providers/Microsoft.Network/networkSecurityGroups/nsg-techustart"
    }
  }

  mock_resource "azurerm_network_interface" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg-techustart-dev/providers/Microsoft.Network/networkInterfaces/nic-techustart"
    }
  }

  mock_resource "azurerm_network_interface_security_group_association" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg-techustart-dev/providers/Microsoft.Network/networkInterfaces/nic-techustart"
    }
  }

  mock_resource "azurerm_linux_virtual_machine" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg-techustart-dev/providers/Microsoft.Compute/virtualMachines/vm-techustart"
    }
  }
}

run "plan_infraestructura" {
  command = plan

  assert {
    condition     = azurerm_resource_group.dev.location == "eastus" && azurerm_linux_virtual_machine.web.size == "Standard_B1s"
    error_message = "La region o el tamano predeterminado no coinciden con la consigna."
  }

  assert {
    condition     = contains(azurerm_virtual_network.dev.address_space, "10.0.0.0/16") && contains(azurerm_subnet.dev.address_prefixes, "10.0.1.0/24")
    error_message = "La red virtual o la subred no coinciden."
  }

  assert {
    condition     = azurerm_public_ip.web.allocation_method == "Static" && azurerm_public_ip.web.sku == "Standard"
    error_message = "La IP publica debe ser estatica y Standard."
  }

  assert {
    condition = (
      length([for r in azurerm_network_security_group.web.security_rule : r if r.direction == "Inbound" && r.access == "Allow"]) == 1 &&
      anytrue([for r in azurerm_network_security_group.web.security_rule : r.direction == "Inbound" && r.access == "Allow" && r.protocol == "Tcp" && r.destination_port_range == "80"]) &&
      anytrue([for r in azurerm_network_security_group.web.security_rule : r.direction == "Inbound" && r.access == "Deny" && r.protocol == "*" && r.destination_port_range == "*" && r.source_address_prefix == "*" && r.destination_address_prefix == "*"])
    )
    error_message = "Debe permitirse solo HTTP y denegarse el resto del trafico entrante."
  }

  assert {
    condition     = azurerm_linux_virtual_machine.web.disable_password_authentication && length(azurerm_linux_virtual_machine.web.admin_ssh_key) == 1 && azurerm_linux_virtual_machine.web.source_image_reference[0].publisher == "Canonical"
    error_message = "La VM debe usar Ubuntu de Canonical y autenticacion SSH sin contrasena."
  }

  assert {
    condition = (
      azurerm_linux_virtual_machine.web.custom_data == filebase64("${path.module}/scripts/install-apache.sh") &&
      strcontains(file("${path.module}/scripts/install-apache.sh"), "apt-get install -y apache2") &&
      strcontains(file("${path.module}/scripts/install-apache.sh"), "systemctl enable --now apache2")
    )
    error_message = "El script de Apache no esta configurado correctamente en custom_data."
  }
}

run "despliegue_simulado" {
  command = apply

  assert {
    condition     = azurerm_network_interface_security_group_association.web.network_security_group_id == azurerm_network_security_group.web.id && azurerm_network_interface_security_group_association.web.network_interface_id == azurerm_network_interface.web.id
    error_message = "El NSG no esta asociado a la interfaz."
  }

  assert {
    condition     = azurerm_network_interface.web.ip_configuration[0].subnet_id == azurerm_subnet.dev.id && azurerm_network_interface.web.ip_configuration[0].public_ip_address_id == azurerm_public_ip.web.id && contains(azurerm_linux_virtual_machine.web.network_interface_ids, azurerm_network_interface.web.id)
    error_message = "La VM, NIC, subred e IP no estan vinculadas."
  }

  assert {
    condition     = output.public_ip == "192.0.2.10"
    error_message = "El output no coincide con la IP ficticia configurada."
  }
}
