###############################################################################
# MODULE: SECURITY — variables.tf
###############################################################################

variable "resource_group_name" { type = string }
variable "location"            { type = string }
variable "common_tags"         { type = map(string) }
variable "firewall_policy_id"  { type = string }
variable "spoke_a_subnet_cidr" { type = string }
variable "spoke_b_subnet_cidr" { type = string }
variable "spoke_a_nsg_id"      { type = string }
variable "spoke_b_nsg_id"      { type = string }
