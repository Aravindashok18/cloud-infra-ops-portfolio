# Runbook: Disk Usage Alert (`/var` or `/` > 85%)

## Symptom

Zabbix trigger `Disk usage on /var above 85% on <host>` fires. Often recurs every
few days on the same host even though the application isn't intentionally
growing its data footprint.

## Triage steps

1. **Confirm the alert and identify the growing path:**
   ```bash
   df -h /var /
   du -sh /var/log/* | sort -rh | head -10
   ```
2. **Check for a runaway log file** (the most common cause):
   ```bash
   find /var/log -type f -size +100M -exec ls -lh {} \;
   ```
3. **Check whether logrotate is actually running and configured with a size cap:**
   ```bash
   cat /etc/logrotate.d/app
   logrotate --debug /etc/logrotate.d/app
   ```
   If the config only has a time-based schedule (`weekly`, `daily`) with no
   `size` directive, a burst of log volume between scheduled rotations can fill
   the disk regardless of how often rotation runs.

## Root cause (this incident)

`logrotate` was rotating the app log **weekly** with no size cap and no
compression. An upstream dependency outage caused the app to log retries at a
much higher rate than normal for about two days, which was enough to fill
`/var` before the next scheduled rotation.

## Fix

Run `scripts/fix-logrotate.sh <path-to-log>` to install a corrected policy:
daily rotation **or** a 100MB size cap (whichever comes first), 14 days of
compressed history instead of 4 weeks of uncompressed logs.

## Immediate relief (if disk is already full)

```bash
# Truncate instead of delete — keeps the file handle valid for the running process
truncate -s 0 /var/log/app/app.log
```

Do **not** `rm` a log file that a running process still has open — the space
won't be reclaimed until the process is restarted, and you lose the ability to
inspect what was happening right before the truncation.

## Prevention

- The corrected logrotate config (size cap + compression) is now the standard
  template for any new service log — copy `scripts/fix-logrotate.sh` rather than
  writing a fresh logrotate stanza by hand.
- The Zabbix disk-usage trigger stays at 85% as an early-warning threshold, not
  a last-resort one — it should fire well before `truncate` is ever necessary.
