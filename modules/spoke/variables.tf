###############################################################################
# MODULE: SPOKE — variables.tf
###############################################################################

variable "resource_group_name"      { type = string }
variable "location"                 { type = string }
variable "common_tags"              { type = map(string) }
variable "spoke_vnet_name"          { type = string }
variable "spoke_vnet_address_space" { type = list(string) }
variable "workload_subnet_cidr"     { type = string }
variable "spoke_label"              { type = string }  # "workload-a" or "workload-b"
variable "environment"              { type = string }
variable "hub_vnet_id"              { type = string }
variable "hub_vnet_name"            { type = string }
variable "firewall_private_ip"      { type = string }
