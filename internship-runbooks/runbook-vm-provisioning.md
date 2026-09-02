# Runbook: VM Provisioning / Decommissioning Against a Change Request

## When to use

Any approved change request (CR) asking for a new AWS EC2 or Azure VM instance,
or the decommissioning of an existing one.

## Preconditions

- CR has an approval status of **Approved**, not just "Submitted"
- CR specifies: environment (dev/stage/prod), instance size, OS image, owning
  team, and a cost center / tag set for billing
- For decommission requests: confirm the instance isn't referenced by anything
  still in use (load balancer target group, DNS record, monitoring target) —
  check the asset inventory, not just the ticket

## Provisioning steps

1. Confirm the CR number and re-read the approved scope — don't provision
   anything beyond exactly what was approved (size, region, count).
2. Tag the resource at creation time, not after — `Environment`, `Owner`,
   `CostCenter`, `CRNumber`. Untagged resources are the #1 cause of inventory
   drift.
3. Attach the correct security group / NSG for the requested role. Never reuse
   an over-permissive "temporary" security group from a previous ticket.
4. Provision:
   - AWS: `aws ec2 run-instances ...` with `--tag-specifications` set at launch
   - Azure: `az vm create ...` with `--tags` set at launch
5. Update the asset inventory (spreadsheet / CMDB) with: instance ID, CR number,
   owner, region, creation date, decommission date (blank until decommissioned).
6. Reply on the CR with the instance ID/IP and close it as **Fulfilled** — not
   just "Resolved" — so the audit trail shows what was actually created.

## Decommissioning steps

1. Confirm nothing else depends on the instance (load balancer target group,
   Route53/DNS record, monitoring agent registration, cron jobs pointing at it).
2. Snapshot/backup if the CR or data-retention policy requires it, before
   terminating.
3. Terminate the instance, then remove any orphaned resources tied only to it
   (EBS volumes not set to delete-on-termination, unused Elastic IPs, NSGs with
   no remaining attachments).
4. Update the asset inventory: set the decommission date, keep the row rather
   than deleting it — a decommissioned-but-recorded asset is not the same as
   inventory drift.
5. Close the CR as **Fulfilled**.

## Why the asset inventory step matters

The inventory going stale is what turns a 10-minute provisioning ticket into a
week of "wait, is this instance still needed?" audits later. Recording it at
creation time — not batching it — is what kept the 45+ resource inventory
accurate during this internship.
