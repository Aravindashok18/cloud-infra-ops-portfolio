# Runbook: Investigating a Recurring Service-Restart Failure

## When to use

A ticket comes in saying a service keeps crashing/restarting, and this is the
second (or later) time it's happened — the point where "just restart it" stops
being an acceptable resolution and it needs a real RCA.

## Investigation checklist

1. **Confirm the pattern first.** Pull prior tickets/incidents for the same
   host/service. Note timestamps — is there a cadence (same time of day, same
   day of week, tied to a deploy or cron job)?
2. **Pull the service's own logs around the crash window:**
   ```bash
   journalctl -u <service> --since "<crash-time> -10min" --until "<crash-time> +2min"
   ```
3. **Check system-level signals for the same window:** OOM killer activity,
   disk pressure, CPU throttling.
   ```bash
   dmesg -T | grep -i "killed process"
   journalctl -k --since "<crash-time> -10min"
   ```
4. **Check what else runs on the host around that time** — competing cron jobs,
   log rotation, backup jobs, other services restarting. Recurring failures are
   often two independent things colliding on a schedule, not a bug in the
   service itself.
5. **Reproduce if possible** in a non-prod environment before writing the RCA —
   a hypothesis that isn't reproduced is a guess, not a root cause.

## RCA write-up template

```
Incident: <service> restart loop on <host>
First observed: <date>, recurrence count: <n>
Impact: <what was down, for how long, who was affected>

Root cause:
<one or two sentences, stated as a fact, not a list of things that were ruled out>

Contributing factors:
<anything that made it worse or harder to detect>

Fix applied:
<the actual change — config, code, schedule>

Prevention:
<what stops this class of failure from recurring, e.g. added memory limit,
moved cron job off the collision window, added a specific alert>

Runbook:
<link to the resulting runbook so L1 can self-serve next time>
```

## Why this closes tickets faster next time

The RCA alone doesn't help the next on-call person at 2am — the runbook derived
from it does. Each of the 8 runbooks from this internship followed this same
shape: confirm the pattern, check the same three log sources, apply the known
fix, and only escalate if the signature doesn't match a documented incident.
