###############################################################################
# ROOT VARIABLES.TF
# All inputs for the root module — values supplied via terraform.tfvars
###############################################################################

# -----------------------------------------------------------------------------
# General
# -----------------------------------------------------------------------------
variable "resource_group_name" {
  description = "Name of the Azure Resource Group for all resources."
  type        = string
  default     = "rg-hub-spoke-demo"
}

variable "location" {
  description = "Azure region to deploy resources into."
  type        = string
  default     = "eastus"
}

variable "environment" {
  description = "Environment label applied to resource names and tags (dev | staging | prod)."
  type        = string
  default     = "dev"
}

variable "common_tags" {
  description = "Tags applied to every resource for cost tracking and governance."
  type        = map(string)
  default = {
    project     = "hub-spoke-demo"
    owner       = "garvis-efezokhae"
    managed_by  = "terraform"
    environment = "dev"
  }
}

# -----------------------------------------------------------------------------
# Hub VNet addressing
# -----------------------------------------------------------------------------
variable "hub_vnet_address_space" {
  description = "Address space for the Hub VNet."
  type        = list(string)
  default     = ["10.0.0.0/16"]
}

variable "gateway_subnet_cidr" {
  description = "CIDR for GatewaySubnet (required name for VPN Gateway)."
  type        = string
  default     = "10.0.0.0/27"
}

variable "firewall_subnet_cidr" {
  description = "CIDR for AzureFirewallSubnet (required name for Azure Firewall)."
  type        = string
  default     = "10.0.1.0/26"
}

variable "bastion_subnet_cidr" {
  description = "CIDR for AzureBastionSubnet (required name for Azure Bastion)."
  type        = string
  default     = "10.0.2.0/27"
}

variable "mgmt_subnet_cidr" {
  description = "CIDR for the management/jump subnet in the hub."
  type        = string
  default     = "10.0.3.0/28"
}

# -----------------------------------------------------------------------------
# Spoke A — Workload A (Web Tier)
# -----------------------------------------------------------------------------
variable "spoke_a_address_space" {
  description = "Address space for Spoke A VNet."
  type        = list(string)
  default     = ["10.1.0.0/16"]
}

variable "spoke_a_subnet_cidr" {
  description = "CIDR for the workload subnet inside Spoke A."
  type        = string
  default     = "10.1.1.0/24"
}

# -----------------------------------------------------------------------------
# Spoke B — Workload B (App Tier)
# -----------------------------------------------------------------------------
variable "spoke_b_address_space" {
  description = "Address space for Spoke B VNet."
  type        = list(string)
  default     = ["10.2.0.0/16"]
}

variable "spoke_b_subnet_cidr" {
  description = "CIDR for the workload subnet inside Spoke B."
  type        = string
  default     = "10.2.1.0/24"
}
