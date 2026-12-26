# Check updates


## Overview

Checks the number of pending Windows updates using the Windows Update COM API.

**Important Notes:**

* The account the monitoring agent runs as has to be allowed to search for updates. `NT AUTHORITY\NetworkService`, which the Icinga 2 MSI package uses by default, is not; the check then reports "Access denied while searching for Windows updates". Run the check through the JEA endpoint described in [Windows Plugins](https://linuxfabrik.github.io/monitoring-plugins/plugins-windows/).

**Data Collection:**

* Uses the `Microsoft.Update.Session` COM object to query for updates where `IsInstalled=0`
* Lists all pending updates with their title and last deployment change time


## Fact Sheet

| Fact | Value |
|----|----|
| Check Plugin Download                 | <https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/updates> |
| Nagios/Icinga Check Name              | `check_updates` |
| Check Interval Recommendation         | Every day |
| Can be called without parameters      | Yes |
| Runs on                               | Windows |
| Compiled for Windows                  | Yes |


## Help

```text
usage: updates [-h] [-V] [--always-ok] [-c CRIT] [--no-perfdata]
               [--timeout TIMEOUT] [-w WARN]

Checks the number of pending Windows updates. Alerts when the update count
exceeds the configured thresholds.

optional arguments:
  -h, --help            show this help message and exit
  -V, --version         show program's version number and exit
  --always-ok           Always returns OK.
  -c CRIT, --critical CRIT
                        Threshold for the number of pending updates. Supports
                        Nagios ranges. A plain number alerts at or above that
                        value. Default: 50
  --no-perfdata         Suppress the performance data section from the output.
                        The status message and the exit code are unaffected,
                        so alerting keeps working while trending data is
                        dropped.
  --timeout TIMEOUT     Network timeout in seconds. Default: 300 (seconds)
  -w WARN, --warning WARN
                        Threshold for the number of pending updates. Supports
                        Nagios ranges. A plain number alerts at or above that
                        value. Default: 2

Documentation:
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/updates/
```


## Usage Examples

```bash
updates.exe --critical=10
```

Output:

```text
There are 3 pending updates:

* Windows Malicious Software Removal Tool x64 - v5.98 (KB890830) [2/8/2022 12:00:00 AM]
* 2022-02 Cumulative Update Preview for .NET Framework 3.5, 4.7.2 and 4.8 for Windows Server 2019 for x64 (KB5011267) [2/15/2022 12:00:00 AM]
* 2022-02 Cumulative Update for Windows Server 2019 (1809) for x64-based Systems (KB5010351) [2/8/2022 12:00:00 AM]
```


## States

`--warning` and `--critical` accept [Nagios ranges](../../THRESHOLDS.md). A plain number alerts at or above the specified value. For example, `@10:20` alerts from 10 through 20 inclusive. An invalid range returns UNKNOWN. The comparisons below describe plain values.

* OK if neither threshold alerts. With no pending updates, only explicit ranges are evaluated against zero.
* WARN if the number of pending updates is >= `--warning` (default: 2).
* CRIT if the number of pending updates is >= `--critical` (default: 50).
* WARN if the Windows Update service (wuauserv) is disabled: the host then neither searches for nor installs updates.
* WARN if the search for updates takes longer than `--timeout` (default: 300 seconds).
* UNKNOWN if the account the check runs as may not search for updates (see Important Notes).
* `--always-ok` suppresses all alerts and always returns OK.


## Perfdata / Metrics

| Name | Type | Description |
|----|----|----|
| pending_updates | Number | Number of pending updates |


## Credits, License

* Authors: [Linuxfabrik GmbH, Zurich](https://www.linuxfabrik.ch)
* License: The Unlicense, see [LICENSE file](https://unlicense.org/).
