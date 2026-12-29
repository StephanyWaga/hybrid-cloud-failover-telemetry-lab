# Hybrid Cloud Failover & Reachability Telemetry Lab

A segmented Azure Hub-and-Spoke network topology paired with a lightweight Python reachability telemetry probe. Built to demonstrate zero-trust subnet boundaries, automated fault detection (BCDR), and repeatable FinOps-aligned Infrastructure-as-Code (IaC).

## Architecture Overview
- **Hub VNet (`10.0.0.0/16`):** Hosts the monitoring node (`vm-hub-probe`, `Standard_B1s`) inside `snet-monitor` (`10.0.1.0/24`).
- **Spoke VNet (`10.1.0.0/16`):** Hosts the target web workload (`vm-spoke-web`, `Standard_B1s`, Nginx) inside `snet-workload` (`10.1.1.0/24`).
- **Connectivity:** Bidirectional VNet peering between Hub and Spoke.
- **Security Boundary (Zero-Trust):** Network Security Group (NSG) on `snet-workload` restricts inbound TCP/80 exclusively to `10.0.1.0/24`.
## Execution Results & Cloud Governance Findings

### 1. Azure Policy Constraint (`locationineligible`)
When deploying the Hub-and-Spoke topology (`10.0.0.0/16` Hub, `10.1.0.0/16` Spoke) via Azure CLI on an Azure for Students subscription, resource creation for `vnet-hub-monitor` was blocked across all policy-listed allowed regions (`southafricanorth`, `switzerlandnorth`, `austriaeast`, `spaincentral`, `indiasouthcentral`) with:

- **Error Code:** `RequestDisallowedByAzure` (`aka.ms/locationineligible`)
- **Cause:** Subscription-level regional capacity/eligibility policy restricting new deployments in the selected regions.
- **Evidence:** [`docs/azure-policy-blocker.json`](docs/azure-policy-blocker.json)

### 2. Local Telemetry Validation (Healthy vs. Failover)
To validate the Python TCP reachability probe (`telemetry/probe.py`) despite the subscription policy restriction, the probe was executed against a local loopback listener (`127.0.0.1:8080`) simulating the `vm-spoke-web` target:

- **Healthy Baseline:** [`docs/healthy.jsonl`](docs/healthy.jsonl) — 5 probes against an active listener (`UP` status).
- **Failover Simulation:** [`docs/failover.jsonl`](docs/failover.jsonl) — 5 probes after stopping the listener to simulate an NSG deny / unreachable target (`DOWN` / refused status).

## Repository Structure
- `scripts/deploy.sh` — Provisions the Azure resource group, VNets, peering, NSGs, and B1s VMs via Azure CLI.
- `scripts/teardown.sh` — Deletes the resource group cleanly after testing to eliminate idle compute spend.
- `telemetry/probe.py` — Python probe that measures TCP/80 reachability and latency, logging structured JSON alerts.
- `diagrams/` — Network topology diagrams.
- `docs/` — Test outputs, failover logs, and validation screenshots.

## Key Engineering Focus Areas
- **BCDR & Observability:** Measuring time-to-detect when an NSG rule blocks inter-VNet reachability.
- **Zero-Trust Segmentation:** Isolating monitoring control planes from workload subnets.
- **FinOps:** Scripted spin-up/teardown lifecycle to minimize cloud spend on lightweight B1s instances.

## Roadmap
- [x] Initialize repository structure and architecture spec
- [ ] Deploy Hub-and-Spoke VNets, peering, and NSG rules in Azure
- [ ] Implement and test `telemetry/probe.py` against normal and denied NSG states
- [ ] Document failover telemetry logs and topology diagram
