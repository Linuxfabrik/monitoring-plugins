# Check disk-smart-attributes


## Overview

Checks ATA attributes and NVMe endurance and spare capacity. Alerts when attributes fail, wear reaches 90% or spare capacity falls below its limit. Requires root or sudo.

**Important Notes:**

For ATA IDs 1 through 254, the check uses the drive's failure indication or compares its normalized current and worst values against its own threshold. Missing thresholds, zero and 255 do not trigger comparisons. Raw-value rules also check the medium, attribute ID and vendor label: SSD ID 181 can indicate program failures or merely count unaligned accesses. For recognized remaining-life attributes, including `SSD_Life_Left` and `Media_Wearout_Indicator`, the check subtracts the normalized value from 100 to report wear.

In Icinga Director, assign the `smartmontools-split` tag to deploy [attributes](../disk-smart-attributes/README.md), [error log](../disk-smart-error-log/README.md), [health](../disk-smart-health/README.md), [self-tests](../disk-smart-self-tests/README.md), [statistics](../disk-smart-stats/README.md) and [temperature](../disk-smart-temperature/README.md), plus Journald Query and Systemd Unit for `smartd.service`. The `smartmontools` tag selects the separate [disk-smart](../disk-smart/README.md) check. Avoid combining both tags unless you want both sets of notifications.

**Data Collection:**

`smartctl --scan-open` discovers devices, including controller slots. Each drive is read with `smartctl --xall --json`, retrying in text mode if the JSON option is unsupported. The six checks share successful scans and drive snapshots for eight hours under the same operating system account. A hot-swapped drive may therefore still show its predecessor's data. The timeout covers all smartctl calls in a run.

`--match` and `--ignore` select the reported drives by path, device type and slot, model family, model or serial number. Filtering is applied after collection. Unsupported fields are omitted.


## Fact Sheet

| Fact | Value |
|----|----|
| Check Plugin Download | <https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/disk-smart-attributes> |
| Nagios/Icinga Check Name | `check_disk_smart_attributes` |
| Check Interval Recommendation | Every 8 hours |
| Can be called without parameters | Yes |
| Runs on | Linux |
| Compiled for Windows | No |
| Requirements | `smartctl` from smartmontools; root or sudo |
| Uses State File | `$TEMP/linuxfabrik-monitoring-plugins-uid<uid>/linuxfabrik-monitoring-plugins-cache.db` |


## Help

```text
usage: disk-smart-attributes [-h] [-V] [--always-ok] [--brief]
                             [--ignore IGNORE] [--match MATCH] [--no-perfdata]
                             [--timeout TIMEOUT]

Checks ATA attributes and NVMe endurance and spare capacity. Alerts when
attributes fail, wear reaches 90% or spare capacity falls below its limit.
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
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/disk-smart-attributes/
```


## Usage Examples

```text
sudo disk-smart-attributes
1 drive checked.
/dev/sda (Example SSD): percentage used: 1%, spare threshold: 10%, available spare: 92%|'sda_percentage_used'=1% 'sda_spare_threshold'=10% 'sda_available_spare'=92%
```


## States

WARN for a past ATA threshold failure, a positive error count in a recognized attribute, at least 90% of life used or a missing NVMe spare threshold. CRIT for a current threshold failure, at least 100% of life used or spare capacity below the drive threshold.

WARN if `smartctl` is missing, fails, times out, returns incomplete data or provides no applicable readings, or the cache cannot be updated. UNKNOWN for invalid parameters. Otherwise OK, including when filters exclude every drive. `--always-ok` forces an OK result for monitoring findings without hiding them.


## Perfdata / Metrics

Labels start with the device and, when present, its controller type and slot, for example `bus_0_d_megaraid_1_`.

| Name | Type | Description |
|----|----|----|
| `attributes_checked` | Number | ATA rows inspected, including unknown IDs. |
| `<id>_<attribute>` | Number | Raw value of an ATA attribute with a finding. |
| `percentage_used` | Percentage | Estimated life consumed, which can exceed 100%. |
| `available_spare`, `spare_threshold` | Percentage | Remaining spare capacity and its manufacturer threshold. |


## Troubleshooting

### `No applicable SMART readings`

Run `sudo smartctl --scan-open`, then `sudo smartctl --xall` with the device and `-d` type reported by the scan. Verify that the drive and controller expose the required data. Exclude unsupported drives from this service with `--ignore`.

### `Permission denied`

Install the matching sudoers rules and run the check itself through sudo. The first part of the command diagnostics is included on failure.


## Credits, License

* Authors: [Linuxfabrik GmbH, Zurich](https://www.linuxfabrik.ch)
* License: The Unlicense, see [LICENSE file](https://unlicense.org/).
