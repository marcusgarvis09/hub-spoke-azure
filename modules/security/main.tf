###############################################################################
# MODULE: SECURITY — main.tf
# Defines Azure Firewall Policy rule collections and cross-spoke NSG rules
# Kept separate so security rules are easy to audit in one place
###############################################################################

# -----------------------------------------------------------------------------
# Firewall Policy Rule Collection Group
# Contains network rules and application rules
# -----------------------------------------------------------------------------
resource "azurerm_firewall_policy_rule_collection_group" "main" {
  name               = "fwpol-rcg-main"
  firewall_policy_id = var.firewall_policy_id
  priority           = 200

  # ── NETWORK RULE COLLECTION ───────────────────────────────────────────────
  # Network rules evaluate first — allow/deny based on IP/port/protocol
  network_rule_collection {
    name     = "nrc-spoke-to-spoke"
    priority = 200
    action   = "Allow"

    # Allow Spoke A → Spoke B on app port (e.g. web tier calling app tier on 8080)
    rule {
      name                  = "Allow-SpokeA-to-SpokeB-App"
      protocols             = ["TCP"]
      source_addresses      = [var.spoke_a_subnet_cidr]
      destination_addresses = [var.spoke_b_subnet_cidr]
      destination_ports     = ["8080", "443"]
    }

    # Allow Spoke B → Spoke A response traffic
    rule {
      name                  = "Allow-SpokeB-to-SpokeA-Response"
      protocols             = ["TCP"]
      source_addresses      = [var.spoke_b_subnet_cidr]
      destination_addresses = [var.spoke_a_subnet_cidr]
      destination_ports     = ["1024-65535"]  # ephemeral response ports
    }
  }

  network_rule_collection {
    name     = "nrc-internet-egress"
    priority = 300
    action   = "Allow"

    # Allow spokes to reach Azure platform services (NTP, DNS, IMDS)
    rule {
      name                  = "Allow-Azure-Platform"
      protocols             = ["TCP", "UDP"]
      source_addresses      = ["10.1.0.0/16", "10.2.0.0/16"]
      destination_addresses = ["AzurePlatformDNS", "AzurePlatformIMDS", "AzureUpdateDelivery"]
      destination_ports     = ["53", "80", "443", "123"]
    }
  }

  network_rule_collection {
    name     = "nrc-deny-all"
    priority = 4000
    action   = "Deny"

    # Explicit deny for any traffic not matched above
    rule {
      name                  = "Deny-All-Other"
      protocols             = ["Any"]
      source_addresses      = ["*"]
      destination_addresses = ["*"]
      destination_ports     = ["*"]
    }
  }

  # ── APPLICATION RULE COLLECTION ───────────────────────────────────────────
  # Application rules evaluate FQDN — used for controlling internet egress
  application_rule_collection {
    name     = "arc-internet-egress"
    priority = 500
    action   = "Allow"

    # Allow Ubuntu package manager to reach apt repos
    rule {
      name             = "Allow-Ubuntu-Updates"
      source_addresses = ["10.1.0.0/16", "10.2.0.0/16"]
      destination_fqdns = [
        "*.ubuntu.com",
        "security.ubuntu.com",
        "archive.ubuntu.com",
      ]
      protocols {
        type = "Http"
        port = 80
      }
      protocols {
        type = "Https"
        port = 443
      }
    }

    # Allow Azure Monitor / Log Analytics agent communication
    rule {
      name             = "Allow-Azure-Monitor"
      source_addresses = ["10.1.0.0/16", "10.2.0.0/16"]
      destination_fqdns = [
        "*.ods.opinsights.azure.com",
        "*.oms.opinsights.azure.com",
        "*.monitoring.azure.com",
      ]
      protocols {
        type = "Https"
        port = 443
      }
    }
  }
}
