# Azure Hub-Spoke Network Topology with Terraform

A production-grade Terraform project that deploys a secure Azure hub-spoke network architecture — including Azure Firewall, Azure Bastion, a VPN Gateway, and workload VMs with NSG enforcement across two spoke networks.

Built to demonstrate real-world cloud network security engineering as practised at enterprise scale.

---

## Architecture Overview

```
                          ┌─────────────────────────────────────────┐
                          │              HUB VNET (10.0.0.0/16)      │
                          │                                           │
  [On-Premises]──VPN──►  │  ┌──────────┐  ┌──────────┐             │
                          │  │  VPN GW  │  │ Bastion  │             │
                          │  └──────────┘  └──────────┘             │
                          │       ↕                ↕                 │
                          │  ┌──────────────────────────┐            │
                          │  │     Azure Firewall        │            │
                          │  │  (inspects all traffic)   │            │
                          │  └──────────┬───────────────┘            │
                          └────────────┼────────────────────────────┘
                                       │ VNet Peering (both directions)
                    ┌──────────────────┼──────────────────┐
                    │                                      │
          ┌─────────▼────────────┐            ┌───────────▼─────────────┐
          │  SPOKE A (10.1.0.0)  │            │  SPOKE B (10.2.0.0)     │
          │  Web / Front-end     │            │  App / Back-end         │
          │  ┌────────────────┐  │            │  ┌────────────────┐     │
          │  │  VM + NSG      │  │            │  │  VM + NSG      │     │
          │  │  UDR → FW      │  │            │  │  UDR → FW      │     │
          │  └────────────────┘  │            │  └────────────────┘     │
          └──────────────────────┘            └─────────────────────────┘
```

**Traffic flow:**
- All spoke egress routes through Azure Firewall (UDR `0.0.0.0/0 → Firewall private IP`)
- Spoke-to-spoke traffic is inspected by the Firewall (not direct) — prevents lateral movement
- No public SSH/RDP exposure — VMs are only reachable via Azure Bastion
- On-premises connectivity simulated via VPN Gateway with BGP enabled

---

## Components Deployed

| Component | Resource | Purpose |
|---|---|---|
| Hub VNet | `azurerm_virtual_network` | Central connectivity hub |
| Azure Firewall | `azurerm_firewall` | Inspects all north-south and east-west traffic |
| Firewall Policy | `azurerm_firewall_policy` | Rule collections for network + application rules |
| Azure Bastion | `azurerm_bastion_host` | Secure browser-based VM access, no public IPs on VMs |
| VPN Gateway | `azurerm_virtual_network_gateway` | Site-to-site VPN with BGP for on-prem connectivity |
| Spoke A VNet | `azurerm_virtual_network` | Isolated workload network (web tier) |
| Spoke B VNet | `azurerm_virtual_network` | Isolated workload network (app tier) |
| NSGs (x2) | `azurerm_network_security_group` | Subnet-level traffic enforcement per spoke |
| UDRs (x2) | `azurerm_route_table` | Forces all spoke traffic through Firewall |
| VNet Peering (x4) | `azurerm_virtual_network_peering` | Bi-directional hub-spoke peering |
| Demo VMs (x2) | `azurerm_linux_virtual_machine` | Ubuntu VMs to validate connectivity and NSG rules |

---

## Project Structure

```
hub-spoke-azure/
├── main.tf                    # Root module — calls all child modules
├── variables.tf               # Input variable declarations
├── outputs.tf                 # Key outputs after apply
├── terraform.tfvars.example   # Example variable values (copy to terraform.tfvars)
├── .gitignore
├── README.md
└── modules/
    ├── hub/
    │   ├── main.tf            # Firewall, Bastion, VPN Gateway, subnets
    │   ├── variables.tf
    │   └── outputs.tf
    ├── spoke/
    │   ├── main.tf            # VNet, NSG, UDR, peering, demo VM
    │   ├── variables.tf
    │   └── outputs.tf
    └── security/
        ├── main.tf            # Firewall policy rules, cross-spoke controls
        ├── variables.tf
        └── outputs.tf
```

---

## Prerequisites

- [Terraform](https://developer.hashicorp.com/terraform/downloads) >= 1.5.0
- [Azure CLI](https://learn.microsoft.com/en-us/cli/azure/install-azure-cli) installed and authenticated
- An Azure subscription (free tier works — note: VPN Gateway and Azure Firewall incur cost)
- An SSH key pair (generated below)

---

## Quick Start

### 1. Clone the repository
```bash
git clone https://github.com/YOUR_USERNAME/hub-spoke-azure-terraform.git
cd hub-spoke-azure-terraform
```

### 2. Authenticate to Azure
```bash
az login
az account set --subscription "<your-subscription-id>"
```

### 3. Generate an SSH key pair for the demo VMs
```bash
ssh-keygen -t rsa -b 4096 -f ssh_key -N ""
# This creates ssh_key (private) and ssh_key.pub (public)
# Both are in .gitignore — never commit private keys
```

### 4. Configure your variables
```bash
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars if you want to change region, naming, or CIDRs
```

### 5. Initialise, plan, and apply
```bash
terraform init
terraform plan -out=tfplan
terraform apply tfplan
```

### 6. View outputs
```bash
terraform output
# Shows: firewall IPs, bastion IP, VPN gateway IP, spoke VNet IDs
```

### 7. Connect to a VM via Bastion
1. In the Azure Portal, navigate to the Bastion resource
2. Select **Connect** and enter the VM private IP from `terraform output`
3. Use username `azureadmin` and your private SSH key

---

## NSG Rules Explained

Each spoke subnet has a dedicated NSG enforcing least-privilege:

| Priority | Direction | Rule | Reason |
|---|---|---|---|
| 100 | Inbound | Allow Bastion → VM (22, 3389) | Bastion is the only SSH/RDP entry point |
| 110 | Inbound | Allow Hub Mgmt → VM | Ops team access from management subnet |
| 120 | Inbound | Allow Azure Load Balancer | Health probe traffic |
| 4000 | Inbound | **Deny All** | Explicit default deny |
| 100 | Outbound | Allow → Azure Services (443) | Key Vault, Storage, Monitor |
| 110 | Outbound | Allow → Hub | Route to Firewall for inspection |
| 200 | Outbound | **Deny Spoke-to-Spoke Direct** | Prevents lateral movement bypass |

---

## Firewall Rules Explained

Azure Firewall acts as the enforcement point for inter-spoke traffic:

- **Network rules** (priority 200): Allow Spoke A → Spoke B on ports 443/8080 only
- **Internet egress** (priority 300): Allow Azure platform DNS, NTP, IMDS
- **Application rules** (priority 500): Allow Ubuntu apt repos and Azure Monitor FQDNs
- **Deny all** (priority 4000): Explicit catch-all deny for anything not matched above

---

## Cost Estimate

> ⚠️ Azure Firewall and VPN Gateway are not free tier resources. Approximate costs in East US:

| Resource | Approx. Monthly Cost |
|---|---|
| Azure Firewall (Standard) | ~$900 |
| VPN Gateway (VpnGw1) | ~$140 |
| Azure Bastion (Standard) | ~$135 |
| Demo VMs x2 (B1s) | ~$30 |

**For a zero-cost demo:** Remove the `azurerm_virtual_network_gateway` and `azurerm_firewall` blocks and use NSGs alone to demonstrate segmentation concepts.

---

## Destroy Resources

```bash
terraform destroy
```
Confirm with `yes`. All resources in the resource group will be removed.

---

## Key Design Decisions

**Why UDRs instead of relying on peering alone?**
VNet peering allows traffic to flow between VNets but does not inspect it. UDRs force all egress (including spoke-to-spoke) through the Azure Firewall, which applies both network and application layer rules. This is the standard enterprise pattern for hub-spoke.

**Why BGP on the VPN Gateway?**
BGP allows dynamic route exchange with on-premises routers. Without it, you must statically define every on-prem CIDR in Azure — operationally fragile at scale. BGP also enables automatic failover if multiple tunnels are configured.

**Why Bastion Standard SKU?**
Standard enables IP-based connection (connect to any VM by private IP, not just by resource ID), tunneling, and file copy — essential for managing spoke VMs that have no public IPs.

**Why separate the security module?**
Firewall rules grow quickly. Keeping them in a dedicated module means the security team can review and modify rules in one file without touching network topology code.

---

## Author

**Garvis Efezokhae** — Cloud Engineer | AWS | Azure | NetApp  
[LinkedIn](#) · [GitHub](#)
