#!/usr/bin/env bash
set -euo pipefail

RG="rg-cern-telemetry-lab"

echo "Deleting resource group $RG and all lab resources..."
az group delete --name "$RG" --yes --no-wait
echo "Teardown initiated."