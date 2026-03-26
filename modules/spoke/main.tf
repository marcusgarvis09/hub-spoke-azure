###############################################################################
# MODULE: SPOKE — main.tf
# Deploys: Spoke VNet, workload subnet, NSG, VNet peering (both directions),
#          UDR (forces traffic through hub firewall), and a demo Linux VM
###############################################################################

# -----------------------------------------------------------------------------
# Spoke Virtual Network
# -----------------------------------------------------------------------------
resource "azurerm_virtual_network" "spoke" {
  name                = var.spoke_vnet_name
  location            = var.location
  resource_group_name = var.resource_group_name
  address_space       = var.spoke_vnet_address_space

  tags = var.common_tags
}

# -----------------------------------------------------------------------------
# Workload Subnet
# -----------------------------------------------------------------------------
resource "azurerm_subnet" "workload" {
  name                 = "snet-${var.spoke_label}-workload"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.spoke.name
  address_prefixes     = [var.workload_subnet_cidr]
}

# -----------------------------------------------------------------------------
# Network Security Group — east-west and north-south controls
# -----------------------------------------------------------------------------
resource "azurerm_network_security_group" "workload" {
  name                = "nsg-${var.spoke_label}-workload"
  location            = var.location
  resource_group_name = var.resource_group_name

  # ── INBOUND RULES ──────────────────────────────────────────────────────────

  # Allow Azure Bastion to reach VMs (required for browser-based RDP/SSH)
  security_rule {
    name                       = "Allow-Bastion-Inbound"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_ranges    = ["22", "3389"]
    source_address_prefix      = "AzureBastionSubnet"  # service tag
    destination_address_prefix = var.workload_subnet_cidr
  }

  # Allow inbound from hub management subnet (ops team access)
  security_rule {
    name                       = "Allow-Hub-Mgmt-Inbound"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_ranges    = ["22", "3389", "443"]
    source_address_prefix      = "10.0.3.0/28"   # hub mgmt subnet CIDR
    destination_address_prefix = var.workload_subnet_cidr
  }

  # Allow Azure Load Balancer health probes
  security_rule {
    name                       = "Allow-AzureLoadBalancer-Inbound"
    priority                   = 120
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "AzureLoadBalancer"
    destination_address_prefix = "*"
  }

  # DENY all other inbound — explicit default deny (belt-and-suspenders over Azure default)
  security_rule {
    name                       = "Deny-All-Inbound"
    priority                   = 4000
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  # ── OUTBOUND RULES ─────────────────────────────────────────────────────────

  # Allow outbound to Azure services (Key Vault, Storage, Monitor, etc.)
  security_rule {
    name                       = "Allow-AzureServices-Outbound"
    priority                   = 100
    direction                  = "Outbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_ranges    = ["443"]
    source_address_prefix      = var.workload_subnet_cidr
    destination_address_prefix = "AzureCloud"
  }

  # Allow outbound to hub (firewall inspection, management)
  security_rule {
    name                       = "Allow-Hub-Outbound"
    priority                   = 110
    direction                  = "Outbound"
    access                     = "Allow"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = var.workload_subnet_cidr
    destination_address_prefix = "10.0.0.0/16"  # hub address space
  }

  # DENY spoke-to-spoke direct traffic (must go through hub firewall)
  security_rule {
    name                       = "Deny-Spoke-to-Spoke-Direct"
    priority                   = 200
    direction                  = "Outbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = var.workload_subnet_cidr
    destination_address_prefix = "10.0.0.0/8"   # entire private range except hub handled above
  }

  tags = var.common_tags
}

# Associate NSG with workload subnet
resource "azurerm_subnet_network_security_group_association" "workload" {
  subnet_id                 = azurerm_subnet.workload.id
  network_security_group_id = azurerm_network_security_group.workload.id
}

# -----------------------------------------------------------------------------
# User Defined Route (UDR) — forces all egress through Azure Firewall
# This is what enforces north-south and east-west inspection
# -----------------------------------------------------------------------------
resource "azurerm_route_table" "spoke" {
  name                          = "rt-${var.spoke_label}"
  location                      = var.location
  resource_group_name           = var.resource_group_name
  disable_bgp_route_propagation = true   # prevent on-prem routes from overriding UDRs

  route {
    name                   = "default-to-firewall"
    address_prefix         = "0.0.0.0/0"
    next_hop_type          = "VirtualAppliance"
    next_hop_in_ip_address = var.firewall_private_ip
  }

  tags = var.common_tags
}

resource "azurerm_subnet_route_table_association" "spoke" {
  subnet_id      = azurerm_subnet.workload.id
  route_table_id = azurerm_route_table.spoke.id
}

# -----------------------------------------------------------------------------
# VNet Peering — Spoke → Hub
# -----------------------------------------------------------------------------
resource "azurerm_virtual_network_peering" "spoke_to_hub" {
  name                         = "peer-${var.spoke_label}-to-hub"
  resource_group_name          = var.resource_group_name
  virtual_network_name         = azurerm_virtual_network.spoke.name
  remote_virtual_network_id    = var.hub_vnet_id

  allow_virtual_network_access = true
  allow_forwarded_traffic      = true
  # Do NOT allow gateway transit here — the spoke uses the hub's gateway
  use_remote_gateways          = true   # spoke uses hub VPN Gateway for on-prem access
}

# -----------------------------------------------------------------------------
# VNet Peering — Hub → Spoke
# Must also be created from the hub side for peering to work
# -----------------------------------------------------------------------------
resource "azurerm_virtual_network_peering" "hub_to_spoke" {
  name                         = "peer-hub-to-${var.spoke_label}"
  resource_group_name          = var.resource_group_name
  virtual_network_name         = var.hub_vnet_name
  remote_virtual_network_id    = azurerm_virtual_network.spoke.id

  allow_virtual_network_access = true
  allow_forwarded_traffic      = true
  allow_gateway_transit        = true   # hub shares its VPN Gateway with spokes
}

# -----------------------------------------------------------------------------
# Demo VM — Ubuntu Linux to showcase Bastion access and NSG enforcement
# -----------------------------------------------------------------------------

# NIC for the demo VM
resource "azurerm_network_interface" "vm" {
  name                = "nic-vm-${var.spoke_label}"
  location            = var.location
  resource_group_name = var.resource_group_name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.workload.id
    private_ip_address_allocation = "Dynamic"
  }

  tags = var.common_tags
}

# Demo VM — t-shirt size B1s (cheapest, fine for a showcase)
resource "azurerm_linux_virtual_machine" "demo" {
  name                = "vm-${var.spoke_label}-demo"
  location            = var.location
  resource_group_name = var.resource_group_name
  size                = "Standard_B1s"

  admin_username                  = "azureadmin"
  disable_password_authentication = true

  network_interface_ids = [azurerm_network_interface.vm.id]

  admin_ssh_key {
    username   = "azureadmin"
    public_key = file("${path.root}/ssh_key.pub")
    # Generate with: ssh-keygen -t rsa -b 4096 -f ssh_key
    # Add ssh_key and ssh_key.pub to .gitignore — never commit private keys!
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts-gen2"
    version   = "latest"
  }

  tags = var.common_tags
}
