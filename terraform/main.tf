resource "azurerm_resource_group" "rg" {
  name     = "rg-${var.prefijo}-devops"
  location = var.ubicacion
  tags     = var.etiquetas
}

# ---------------- Red ----------------
resource "azurerm_virtual_network" "vnet" {
  name                = "vnet-${var.prefijo}"
  address_space       = ["10.10.0.0/16"]
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  tags                = var.etiquetas
}

resource "azurerm_subnet" "app" {
  name                 = "snet-app"
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = ["10.10.1.0/24"]
}

resource "azurerm_network_security_group" "nsg" {
  name                = "nsg-${var.prefijo}"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  tags                = var.etiquetas

  security_rule {
    name                       = "ssh"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = var.origen_ssh
    destination_address_prefix = "*"
  }

  dynamic "security_rule" {
    for_each = var.puertos_publicos
    content {
      name                       = security_rule.key
      priority                   = 200 + index(keys(var.puertos_publicos), security_rule.key) * 10
      direction                  = "Inbound"
      access                     = "Allow"
      protocol                   = "Tcp"
      source_port_range          = "*"
      destination_port_range     = tostring(security_rule.value)
      source_address_prefix      = "*"
      destination_address_prefix = "*"
    }
  }
}

resource "azurerm_subnet_network_security_group_association" "app" {
  subnet_id                 = azurerm_subnet.app.id
  network_security_group_id = azurerm_network_security_group.nsg.id
}

resource "azurerm_public_ip" "pip" {
  name                = "pip-${var.prefijo}"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  allocation_method   = "Static"
  sku                 = "Standard"
  domain_name_label   = "${var.prefijo}-devops-diegue83"
  tags                = var.etiquetas
}

resource "azurerm_network_interface" "nic" {
  name                = "nic-${var.prefijo}"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  tags                = var.etiquetas

  ip_configuration {
    name                          = "principal"
    subnet_id                     = azurerm_subnet.app.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.pip.id
  }
}

# ---------------- Cómputo ----------------
resource "azurerm_linux_virtual_machine" "vm" {
  name                            = "vm-${var.prefijo}"
  location                        = azurerm_resource_group.rg.location
  resource_group_name             = azurerm_resource_group.rg.name
  size                            = var.tamano_vm
  admin_username                  = var.usuario_admin
  disable_password_authentication = true
  network_interface_ids           = [azurerm_network_interface.nic.id]
  tags                            = var.etiquetas

  admin_ssh_key {
    username   = var.usuario_admin
    public_key = file(pathexpand(var.ruta_llave_publica))
  }

  os_disk {
    name                 = "osdisk-${var.prefijo}"
    caching              = "ReadWrite"
    storage_account_type = "StandardSSD_LRS"
    disk_size_gb         = 30
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server-arm64"
    version   = "latest"
  }
}

# ---------------- Operación y costos ----------------
resource "azurerm_dev_test_global_vm_shutdown_schedule" "apagado" {
  virtual_machine_id    = azurerm_linux_virtual_machine.vm.id
  location              = azurerm_resource_group.rg.location
  enabled               = true
  daily_recurrence_time = var.hora_apagado
  timezone              = "Central Standard Time (Mexico)"
  tags                  = var.etiquetas

  notification_settings {
    enabled = false
  }
}

resource "azurerm_consumption_budget_resource_group" "presupuesto" {
  name              = "presupuesto-${var.prefijo}"
  resource_group_id = azurerm_resource_group.rg.id
  amount            = var.presupuesto_mensual
  time_grain        = "Monthly"

  time_period {
    start_date = "2026-12-01T00:00:00Z"
  }

  notification {
    enabled        = true
    threshold      = 80
    operator       = "GreaterThan"
    threshold_type = "Forecasted"
    contact_roles  = ["Owner"]
  }
}
