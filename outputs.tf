###############################################################################
# ROOT OUTPUTS.TF
# Key values surfaced after a successful terraform apply
###############################################################################

output "resource_group_name" {
  description = "Name of the resource group containing all resources."
  value       = azurerm_resource_group.main.name
}

output "hub_vnet_id" {
  description = "Resource ID of the Hub VNet."
  value       = module.hub.hub_vnet_id
}

output "firewall_public_ip" {
  description = "Public IP address of the Azure Firewall."
  value       = module.hub.firewall_public_ip
}

output "firewall_private_ip" {
  description = "Private IP of Azure Firewall — used as the default route for spokes."
  value       = module.hub.firewall_private_ip
}

output "bastion_public_ip" {
  description = "Public IP of the Azure Bastion host."
  value       = module.hub.bastion_public_ip
}

output "vpn_gateway_public_ip" {
  description = "Public IP of the VPN Gateway (share with on-premises team for tunnel config)."
  value       = module.hub.vpn_gateway_public_ip
}

output "spoke_a_vnet_id" {
  description = "Resource ID of Spoke A VNet."
  value       = module.spoke_workload_a.spoke_vnet_id
}

output "spoke_b_vnet_id" {
  description = "Resource ID of Spoke B VNet."
  value       = module.spoke_workload_b.spoke_vnet_id
}
