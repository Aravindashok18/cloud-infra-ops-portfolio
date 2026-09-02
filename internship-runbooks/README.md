# Internship Runbooks

Cloud Operations Intern — Aspire Infotech Solutions, Chennai (Jun 2025 – Dec 2025)

Sanitized examples of the runbook and change-management work from a cloud
operations internship: provisioning/decommissioning VMs against approved change
requests, and closing recurring service-restart incidents without escalation.

All company names, hostnames, ticket IDs, and IPs below are placeholders —
these are templates reconstructed from the internship work, not verbatim
exports from the ticketing system.

## Contents

- [`runbook-vm-provisioning.md`](runbook-vm-provisioning.md) — the change-request
  checklist used to provision or decommission AWS EC2 / Azure VM instances while
  keeping the asset inventory accurate.
- [`runbook-service-restart-rca.md`](runbook-service-restart-rca.md) — the
  investigation template used to turn a recurring "service keeps crashing" ticket
  into a written RCA and a repeatable fix, so L1 can close the next occurrence
  without escalating.

## Context

Ticket volume: 180+ tickets closed (VM access, password resets, VPN
connectivity, application errors), 96% within SLA. Asset inventory covered 45+
EC2/Azure VM resources kept in sync with approved change requests. Recurring
service-restart investigations produced 8 runbooks that let L1 close repeat
issues directly.
