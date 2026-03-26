###############################################################################
# MODULE: HUB — outputs.tf
# Exposes values the root module and other modules need
###############################################################################

output "hub_vnet_id" {
  description = "Resource ID of the Hub VNet — used for VNet peering."
  value       = azurerm_virtual_network.hub.id
}

output "hub_vnet_name" {
  description = "Name of the Hub VNet — used for peering resource naming."
  value       = azurerm_virtual_network.hub.name
}

output "firewall_private_ip" {
  description = "Private IP of the Firewall — spokes use this as their default route next-hop."
  value       = azurerm_firewall.main.ip_configuration[0].private_ip_address
}

output "firewall_public_ip" {
  description = "Public IP of the Azure Firewall."
  value       = azurerm_public_ip.firewall.ip_address
}

output "firewall_policy_id" {
  description = "ID of the Firewall Policy — security module attaches rule collections to it."
  value       = azurerm_firewall_policy.main.id
}

output "bastion_public_ip" {
  description = "Public IP of the Bastion host."
  value       = azurerm_public_ip.bastion.ip_address
}

output "vpn_gateway_public_ip" {
  description = "Public IP of the VPN Gateway — share with on-prem team to configure tunnel."
  value       = azurerm_public_ip.vpn_gateway.ip_address
}

output "mgmt_subnet_id" {
  description = "Subnet ID for management VMs."
  value       = azurerm_subnet.mgmt.id
}
