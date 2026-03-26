###############################################################################
# MODULE: HUB — main.tf
# Deploys: Hub VNet, Azure Firewall, Azure Bastion, VPN Gateway
###############################################################################

# -----------------------------------------------------------------------------
# Hub Virtual Network
# -----------------------------------------------------------------------------
resource "azurerm_virtual_network" "hub" {
  name                = var.hub_vnet_name
  location            = var.location
  resource_group_name = var.resource_group_name
  address_space       = var.hub_vnet_address_space

  tags = var.common_tags
}

# -----------------------------------------------------------------------------
# Subnets — Azure requires exact names for Firewall, Bastion, and Gateway
# -----------------------------------------------------------------------------

# VPN Gateway subnet — MUST be named "GatewaySubnet"
resource "azurerm_subnet" "gateway" {
  name                 = "GatewaySubnet"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.hub.name
  address_prefixes     = [var.gateway_subnet_cidr]
}

# Azure Firewall subnet — MUST be named "AzureFirewallSubnet"
resource "azurerm_subnet" "firewall" {
  name                 = "AzureFirewallSubnet"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.hub.name
  address_prefixes     = [var.firewall_subnet_cidr]
}

# Azure Bastion subnet — MUST be named "AzureBastionSubnet"
resource "azurerm_subnet" "bastion" {
  name                 = "AzureBastionSubnet"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.hub.name
  address_prefixes     = [var.bastion_subnet_cidr]
}

# Management subnet — custom name, used for jump-box or mgmt VMs
resource "azurerm_subnet" "mgmt" {
  name                 = "snet-mgmt"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.hub.name
  address_prefixes     = [var.mgmt_subnet_cidr]
}

# -----------------------------------------------------------------------------
# Azure Firewall — Standard SKU with Firewall Policy
# -----------------------------------------------------------------------------

resource "azurerm_public_ip" "firewall" {
  name                = "pip-firewall-${var.hub_vnet_name}"
  location            = var.location
  resource_group_name = var.resource_group_name
  allocation_method   = "Static"
  sku                 = "Standard"

  tags = var.common_tags
}

# Firewall Policy — rule collections are defined in the security module
resource "azurerm_firewall_policy" "main" {
  name                = "fwpol-hub-main"
  location            = var.location
  resource_group_name = var.resource_group_name
  sku                 = "Standard"

  # Enable DNS proxy so spoke VMs use the firewall as their DNS resolver
  dns {
    proxy_enabled = true
  }

  tags = var.common_tags
}

resource "azurerm_firewall" "main" {
  name                = "fw-hub-${var.hub_vnet_name}"
  location            = var.location
  resource_group_name = var.resource_group_name
  sku_name            = "AZFW_VNet"
  sku_tier            = "Standard"
  firewall_policy_id  = azurerm_firewall_policy.main.id

  ip_configuration {
    name                 = "fw-ip-config"
    subnet_id            = azurerm_subnet.firewall.id
    public_ip_address_id = azurerm_public_ip.firewall.id
  }

  tags = var.common_tags
}

# -----------------------------------------------------------------------------
# Azure Bastion — Standard SKU for copy/paste and file transfer support
# -----------------------------------------------------------------------------

resource "azurerm_public_ip" "bastion" {
  name                = "pip-bastion-${var.hub_vnet_name}"
  location            = var.location
  resource_group_name = var.resource_group_name
  allocation_method   = "Static"
  sku                 = "Standard"

  tags = var.common_tags
}

resource "azurerm_bastion_host" "main" {
  name                = "bastion-hub"
  location            = var.location
  resource_group_name = var.resource_group_name
  sku                 = "Standard"

  # Standard SKU enables IP-based connection (connect to spoke VMs by private IP)
  ip_connect_enabled     = true
  tunneling_enabled      = true
  copy_paste_enabled     = true
  file_copy_enabled      = true

  ip_configuration {
    name                 = "bastion-ip-config"
    subnet_id            = azurerm_subnet.bastion.id
    public_ip_address_id = azurerm_public_ip.bastion.id
  }

  tags = var.common_tags
}

# -----------------------------------------------------------------------------
# VPN Gateway — simulates on-premises connectivity
# -----------------------------------------------------------------------------

resource "azurerm_public_ip" "vpn_gateway" {
  name                = "pip-vpngw-${var.hub_vnet_name}"
  location            = var.location
  resource_group_name = var.resource_group_name
  allocation_method   = "Static"
  sku                 = "Standard"

  tags = var.common_tags
}

resource "azurerm_virtual_network_gateway" "main" {
  name                = "vpngw-hub"
  location            = var.location
  resource_group_name = var.resource_group_name
  type                = "Vpn"
  vpn_type            = "RouteBased"

  # VpnGw1 supports up to 650 Mbps and IKEv2 — good for demo and real workloads
  sku                 = "VpnGw1"
  active_active       = false
  enable_bgp          = true   # BGP allows dynamic route exchange with on-prem

  ip_configuration {
    name                          = "vpngw-ip-config"
    public_ip_address_id          = azurerm_public_ip.vpn_gateway.id
    private_ip_address_allocation = "Dynamic"
    subnet_id                     = azurerm_subnet.gateway.id
  }

  bgp_settings {
    asn = 65515  # Azure reserved ASN range for VPN gateways
  }

  tags = var.common_tags
}

# NOTE: To complete a real VPN tunnel you would also create:
#   azurerm_local_network_gateway  (represents on-prem router)
#   azurerm_virtual_network_gateway_connection (the tunnel itself)
# These are omitted here because they require real on-prem public IPs.
# See the README for how to extend this for a real site-to-site connection.
