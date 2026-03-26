###############################################################################
# MODULE: SECURITY — outputs.tf
###############################################################################

output "firewall_rule_collection_group_id" {
  description = "ID of the Firewall Policy Rule Collection Group."
  value       = azurerm_firewall_policy_rule_collection_group.main.id
}
