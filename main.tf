###############################################################################
# ROOT MAIN.TF
# Entry point — calls hub, spoke, and security modules
###############################################################################

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.90"
    }
  }
}

provider "azurerm" {
  features {
    resource_group {
      prevent_deletion_if_contains_resources = false
    }
  }
}

# -----------------------------------------------------------------------------
# Resource Group
# -----------------------------------------------------------------------------
resource "azurerm_resource_group" "main" {
  name     = var.resource_group_name
  location = var.location

  tags = var.common_tags
}

# -----------------------------------------------------------------------------
# Module: Hub VNet (Firewall, Bastion, VPN Gateway, shared subnets)
# -----------------------------------------------------------------------------
module "hub" {
  source = "./modules/hub"

  resource_group_name = azurerm_resource_group.main.name
  location            = var.location
  common_tags         = var.common_tags

  hub_vnet_name          = "vnet-hub-${var.environment}"
  hub_vnet_address_space = var.hub_vnet_address_space

  # Subnet CIDRs
  gateway_subnet_cidr  = var.gateway_subnet_cidr
  firewall_subnet_cidr = var.firewall_subnet_cidr
  bastion_subnet_cidr  = var.bastion_subnet_cidr
  mgmt_subnet_cidr     = var.mgmt_subnet_cidr
}

# -----------------------------------------------------------------------------
# Module: Spoke 1 — Workload A (e.g. Web Tier)
# -----------------------------------------------------------------------------
module "spoke_workload_a" {
  source = "./modules/spoke"

  resource_group_name = azurerm_resource_group.main.name
  location            = var.location
  common_tags         = var.common_tags

  spoke_vnet_name          = "vnet-spoke-workload-a-${var.environment}"
  spoke_vnet_address_space = var.spoke_a_address_space
  workload_subnet_cidr     = var.spoke_a_subnet_cidr
  spoke_label              = "workload-a"
  environment              = var.environment

  hub_vnet_id             = module.hub.hub_vnet_id
  hub_vnet_name           = module.hub.hub_vnet_name
  firewall_private_ip     = module.hub.firewall_private_ip
}

# -----------------------------------------------------------------------------
# Module: Spoke 2 — Workload B (e.g. App Tier)
# -----------------------------------------------------------------------------
module "spoke_workload_b" {
  source = "./modules/spoke"

  resource_group_name = azurerm_resource_group.main.name
  location            = var.location
  common_tags         = var.common_tags

  spoke_vnet_name          = "vnet-spoke-workload-b-${var.environment}"
  spoke_vnet_address_space = var.spoke_b_address_space
  workload_subnet_cidr     = var.spoke_b_subnet_cidr
  spoke_label              = "workload-b"
  environment              = var.environment

  hub_vnet_id             = module.hub.hub_vnet_id
  hub_vnet_name           = module.hub.hub_vnet_name
  firewall_private_ip     = module.hub.firewall_private_ip
}

# -----------------------------------------------------------------------------
# Module: Security (NSG rules, Azure Firewall policy rules)
# -----------------------------------------------------------------------------
module "security" {
  source = "./modules/security"

  resource_group_name = azurerm_resource_group.main.name
  location            = var.location
  common_tags         = var.common_tags

  firewall_policy_id      = module.hub.firewall_policy_id
  spoke_a_subnet_cidr     = var.spoke_a_subnet_cidr
  spoke_b_subnet_cidr     = var.spoke_b_subnet_cidr
  spoke_a_nsg_id          = module.spoke_workload_a.nsg_id
  spoke_b_nsg_id          = module.spoke_workload_b.nsg_id
}
