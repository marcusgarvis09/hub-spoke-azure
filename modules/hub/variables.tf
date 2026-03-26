###############################################################################
# MODULE: HUB — variables.tf
###############################################################################

variable "resource_group_name" { type = string }
variable "location"            { type = string }
variable "common_tags"         { type = map(string) }
variable "hub_vnet_name"       { type = string }

variable "hub_vnet_address_space" {
  type    = list(string)
}

variable "gateway_subnet_cidr"  { type = string }
variable "firewall_subnet_cidr" { type = string }
variable "bastion_subnet_cidr"  { type = string }
variable "mgmt_subnet_cidr"     { type = string }
