#!/usr/bin/env bash
set -euo pipefail

RG="rg-cern-telemetry-lab"
LOCATION="westeurope"
HUB_VNET="vnet-hub-monitor"
SPOKE_VNET="vnet-spoke-workload"
NSG_SPOKE="nsg-spoke-workload"
VM_HUB="vm-hub-probe"
VM_SPOKE="vm-spoke-web"
ADMIN_USER="azureuser"

echo "Creating resource group..."
az group create --name "$RG" --location "$LOCATION"

echo "Creating Hub and Spoke VNets..."
az network vnet create \
  --resource-group "$RG" \
  --name "$HUB_VNET" \
  --address-prefixes 10.0.0.0/16 \
  --subnet-name snet-monitor \
  --subnet-prefix 10.0.1.0/24

az network vnet create \
  --resource-group "$RG" \
  --name "$SPOKE_VNET" \
  --address-prefixes 10.1.0.0/16 \
  --subnet-name snet-workload \
  --subnet-prefix 10.1.1.0/24

HUB_ID=$(az network vnet show -g "$RG" -n "$HUB_VNET" --query id -o tsv)
SPOKE_ID=$(az network vnet show -g "$RG" -n "$SPOKE_VNET" --query id -o tsv)

echo "Peering Hub <-> Spoke..."
az network vnet peering create -g "$RG" -n hub-to-spoke --vnet-name "$HUB_VNET" --remote-vnet "$SPOKE_ID" --allow-vnet-access
az network vnet peering create -g "$RG" -n spoke-to-hub --vnet-name "$SPOKE_VNET" --remote-vnet "$HUB_ID" --allow-vnet-access

echo "Creating Spoke NSG (allow TCP/80 from Hub subnet)..."
az network nsg create --resource-group "$RG" --name "$NSG_SPOKE"
az network nsg rule create \
  --resource-group "$RG" \
  --nsg-name "$NSG_SPOKE" \
  --name Allow-Hub-HTTP \
  --priority 100 \
  --source-address-prefixes 10.0.1.0/24 \
  --destination-port-ranges 80 \
  --access Allow \
  --protocol Tcp

echo "Deploying VMs..."
az vm create \
  --resource-group "$RG" \
  --name "$VM_HUB" \
  --image Ubuntu2204 \
  --size Standard_B1s \
  --vnet-name "$HUB_VNET" \
  --subnet snet-monitor \
  --admin-username "$ADMIN_USER" \
  --generate-ssh-keys

az vm create \
  --resource-group "$RG" \
  --name "$VM_SPOKE" \
  --image Ubuntu2204 \
  --size Standard_B1s \
  --vnet-name "$SPOKE_VNET" \
  --subnet snet-workload \
  --nsg "$NSG_SPOKE" \
  --admin-username "$ADMIN_USER" \
  --generate-ssh-keys \
  --custom-data '#cloud-config
packages:
  - nginx
runcmd:
  - systemctl enable --now nginx'

echo "Deployment complete."