# Check disk-smart-health


## Overview

Checks the overall SMART health assessment and NVMe critical warning flags. Alerts when a drive fails its assessment or sets a critical warning bit. Requires root or sudo.

**Important Notes:**

A passing health assessment does not rule out historical errors. Use the other services to check attributes, logs and temperatures separately.

In Icinga Director, assign the `smartmontools-split` tag to deploy [attributes](../disk-smart-attributes/README.md), [error log](../disk-smart-error-log/README.md), [health](../disk-smart-health/README.md), [self-tests](../disk-smart-self-tests/README.md), [statistics](../disk-smart-stats/README.md) and [temperature](../disk-smart-temperature/README.md), plus Journald Query and Systemd Unit for `smartd.service`. The `smartmontools` tag selects the separate [disk-smart](../disk-smart/README.md) check. Avoid combining both tags unless you want both sets of notifications.

**Data Collection:**

`smartctl --scan-open` discovers devices, including controller slots. Each drive is read with `smartctl --xall --json`, retrying in text mode if the JSON option is unsupported. The six checks share successful scans and drive snapshots for eight hours under the same operating system account. A hot-swapped drive may therefore still show its predecessor's data. The timeout covers all smartctl calls in a run.

`--match` and `--ignore` select the reported drives by path, device type and slot, model family, model or serial number. Filtering is applied after collection. Unsupported fields are omitted.


## Fact Sheet

| Fact | Value |
|----|----|
| Check Plugin Download | <https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/disk-smart-health> |
| Nagios/Icinga Check Name | `check_disk_smart_health` |
| Check Interval Recommendation | Every 8 hours |
| Can be called without parameters | Yes |
| Runs on | Linux |
| Compiled for Windows | No |
| Requirements | `smartctl` from smartmontools; root or sudo |
| Uses State File | `$TEMP/linuxfabrik-monitoring-plugins-uid<uid>/linuxfabrik-monitoring-plugins-cache.db` |


## Help

```text
usage: disk-smart-health [-h] [-V] [--always-ok] [--brief] [--ignore IGNORE]
                         [--match MATCH] [--no-perfdata] [--timeout TIMEOUT]

Checks the overall SMART health assessment and NVMe critical warning flags.
Alerts when a drive fails its assessment or sets a critical warning bit.
Requires root or sudo.

optional arguments:
  -h, --help         show this help message and exit
  -V, --version      show program's version number and exit
  --always-ok        Always returns OK.
  --brief            Hide the rows that are within the thresholds and show
                     only those in a WARN or CRIT state. Perfdata and alerting
                     are unaffected: every item still emits performance data
                     and still drives the overall check state, so this is safe
                     to leave on.
  --ignore IGNORE    Any item matching this Python regex will be ignored. Can
                     be specified multiple times. Example: `(?i)linuxfabrik`
                     for a case-insensitive match.
  --match MATCH      Filter by this Python regular expression. Case-sensitive
                     by default; use `(?i)` for case-insensitive matching. Can
                     be specified multiple times. If both `--match` and
                     `--ignore` are given, an item must match `--match` AND
                     not match `--ignore` to be reported (include first,
                     exclude second). Examples: `(?i)example` to match
                     "example" regardless of case. `^(?!.*example).*$` to
                     match any string except "example" (negative lookahead).
  --no-perfdata      Suppress the performance data section from the output.
                     The status message and the exit code are unaffected, so
                     alerting keeps working while trending data is dropped.
  --timeout TIMEOUT  Total smartctl timeout in seconds (1-3600). Default: 8

Documentation:
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/disk-smart-health/
```


## Usage Examples

```text
sudo disk-smart-health
1 drive checked.
/dev/sda (Example SSD): health failed: 0, critical warning: 0|'sda_health_failed'=0 'sda_critical_warning'=0
```


## States

CRIT if the overall assessment fails or any NVMe critical warning bit is set, including low spare capacity, abnormal temperature, reliability loss, read-only media or loss of memory protection.

WARN if `smartctl` is missing, fails, times out, returns incomplete data or provides no applicable readings, or the cache cannot be updated. UNKNOWN for invalid parameters. Otherwise OK, including when filters exclude every drive. `--always-ok` forces an OK result for monitoring findings without hiding them.


## Perfdata / Metrics

Labels start with the device and, when present, its controller type and slot, for example `bus_0_d_megaraid_1_`.

| Name | Type | Description |
|----|----|----|
| `health_failed` | Number | 1 for failed health, otherwise 0. |
| `critical_warning` | Number | NVMe critical warning bit mask. |


## Troubleshooting

### `No applicable SMART readings`

Run `sudo smartctl --scan-open`, then `sudo smartctl --xall` with the device and `-d` type reported by the scan. Verify that the drive and controller expose the required data. Exclude unsupported drives from this service with `--ignore`.

### `Permission denied`

Install the matching sudoers rules and run the check itself through sudo. The first part of the command diagnostics is included on failure.


## Credits, License

* Authors: [Linuxfabrik GmbH, Zurich](https://www.linuxfabrik.ch)
* License: The Unlicense, see [LICENSE file](https://unlicense.org/).
