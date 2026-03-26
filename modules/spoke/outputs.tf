###############################################################################
# MODULE: SPOKE — outputs.tf
###############################################################################

output "spoke_vnet_id" {
  description = "Resource ID of this spoke VNet."
  value       = azurerm_virtual_network.spoke.id
}

output "workload_subnet_id" {
  description = "Resource ID of the workload subnet."
  value       = azurerm_subnet.workload.id
}

output "nsg_id" {
  description = "Resource ID of the NSG — security module attaches additional rules."
  value       = azurerm_network_security_group.workload.id
}

output "vm_private_ip" {
  description = "Private IP of the demo VM — connect via Bastion using this IP."
  value       = azurerm_network_interface.vm.private_ip_address
}
