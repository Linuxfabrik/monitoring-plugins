# Check borgbackup


## Overview

Checks the status of the last borgbackup run by parsing the borg logfile. Alerts on return codes of 2 or higher from the create or prune steps, and if the last backup started longer ago than a configurable threshold (default: 24 hours), also while it is still running. Also detects active borg mounts in /proc/mounts. Requires root or sudo.

**Important Notes:**

* The logfile must contain lines in the format `start: YYYY-MM-DD HH:MM:SS`, `end: YYYY-MM-DD HH:MM:SS`, `create_retc: N`, `prune_retc: N`
* Borg return code 1 (warning) is treated as OK by the check; return codes >= 2 trigger alerts
* If the logfile is missing or incomplete (any of the four fields not found), the check exits with UNKNOWN
* Active `borgfs` mounts are reported as WARN immediately, before evaluating the logfile

**Data Collection:**

* Parses `/var/log/borg/borg.log` for four fields: `start`, `end`, `create_retc`, and `prune_retc`
* Checks `/proc/mounts` for active `borgfs` mounts
* Calculates the time since the last backup started and the backup duration


## Fact Sheet

| Fact | Value |
|----|----|
| Check Plugin Download                 | <https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/borgbackup> |
| Nagios/Icinga Check Name              | `check_borgbackup` |
| Check Interval Recommendation         | Every day |
| Can be called without parameters      | Yes |
| Runs on                               | Linux |
| Compiled for Windows                  | No |


## Help

```text
usage: borgbackup [-h] [-V] [--always-ok] [-c CRIT] [--no-perfdata] [-w WARN]

Checks the status of the last borgbackup run by parsing the borg logfile.
Alerts on return codes of 2 or higher from the create or prune steps, and if
the last backup started longer ago than a configurable threshold (default: 24
hours), also while it is still running. Also detects active borg mounts in
/proc/mounts. Requires root or sudo.

optional arguments:
  -h, --help            show this help message and exit
  -V, --version         show program's version number and exit
  --always-ok           Always returns OK.
  -c CRIT, --critical CRIT
                        CRIT threshold for the time since the last backup
                        started, in hours. Supports Nagios ranges. A plain
                        number alerts at or above that value. Default: None
  --no-perfdata         Suppress the performance data section from the output.
                        The status message and the exit code are unaffected,
                        so alerting keeps working while trending data is
                        dropped.
  -w WARN, --warning WARN
                        WARN threshold for the time since the last backup
                        started, in hours. Supports Nagios ranges. A plain
                        number alerts at or above that value. Default: 24

Documentation:
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/borgbackup/
```


## Usage Examples

```bash
./borgbackup
```

Output:

```text
Last Backup started 2021-06-02 23:05:07, ended 2021-06-02 23:05:43, took 36s.
* Create retc: 0, State: [OK]
* Prune retc: 0, State: [OK]
```


## States

`--warning` and `--critical` accept [Nagios ranges](../../THRESHOLDS.md). A plain number alerts at or above the specified value. For example, `@10:20` alerts from 10 through 20 inclusive. An invalid range returns UNKNOWN. Both forms use the age in fractional hours.

* OK if the last backup completed successfully (return codes < 2) and is within the time threshold.
* OK with "Backup running since ..." while a backup is running; WARN or CRIT if it has been running for at least `--warning` or `--critical` hours.
* WARN if active `borgfs` mounts are detected.
* WARN if `create_retc` or `prune_retc` is >= 2.
* WARN if the last backup started at least `--warning` hours ago (default: 24).
* CRIT if the last backup started at least `--critical` hours ago (default: None).
* UNKNOWN if the logfile `/var/log/borg/borg.log` is not found, empty, or missing expected fields.


## Perfdata / Metrics

| Name | Type | Description |
|----|----|----|
| create_retc | Number | Return code of the borg create step (0 = success, 1 = warning, >= 2 = error). |
| duration | Seconds | Duration of the backup run (end - start). |
| prune_retc | Number | Return code of the borg prune step (0 = success, 1 = warning, >= 2 = error). |


## Troubleshooting

### `Could not find all expected values in the logfile.`

If either `starttime`, `endtime`, `create_retc` or `prune_retc` is missing from the logfile, the backup has failed in some way. Check the borg logs for details.


## Credits, License

* Authors: [Linuxfabrik GmbH, Zurich](https://www.linuxfabrik.ch)
* License: The Unlicense, see [LICENSE file](https://unlicense.org/).
