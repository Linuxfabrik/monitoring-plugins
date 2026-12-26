# Check load


## Overview

Reports the average system load per CPU over the last 1, 5, and 15 minutes. Load represents the average number of processes waiting in the run queue plus those currently executing. The values are normalized by dividing by the number of CPUs, making machines with different CPU counts comparable and simplifying Grafana panel design.

**Data Collection:**

* Uses `psutil.getloadavg()` (psutil >= 5.6.2) for cross-platform support, falls back to `os.getloadavg()` on older psutil versions (Linux only)
* Divides raw load averages by `psutil.cpu_count()` to normalize per CPU


## Fact Sheet

| Fact | Value |
|----|----|
| Check Plugin Download                 | <https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/load> |
| Nagios/Icinga Check Name              | `check_load` |
| Check Interval Recommendation         | Every minute |
| Can be called without parameters      | Yes |
| Runs on                               | Cross-platform |
| Compiled for Windows                  | No (runs with Python interpreter) |
| 3rd Party Python modules              | `psutil` |


## Help

```text
usage: load [-h] [-V] [--always-ok] [-c CRIT] [--no-perfdata] [-w WARN]

Reports the average system load per CPU over the last 1, 5, and 15 minutes.
Load represents the average number of processes waiting in the run queue plus
those currently executing. The values are normalized by dividing by the number
of CPUs. Alerts when the load average exceeds the configured thresholds.

optional arguments:
  -h, --help            show this help message and exit
  -V, --version         show program's version number and exit
  --always-ok           Always returns OK.
  -c CRIT, --critical CRIT
                        CRIT threshold for load15 per CPU. Supports Nagios
                        ranges. A plain number alerts at or above that value.
                        Default: 5.0
  --no-perfdata         Suppress the performance data section from the output.
                        The status message and the exit code are unaffected,
                        so alerting keeps working while trending data is
                        dropped.
  -w WARN, --warning WARN
                        WARN threshold for load15 per CPU. Supports Nagios
                        ranges. A plain number alerts at or above that value.
                        Default: 1.15

Documentation:
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/load/
```


## Usage Examples

```bash
./load --warning=1.15 --critical=5.0
```

Output:

```text
Avg per CPU: 0.11 0.12 0.09
```


## States

`--warning` and `--critical` accept [Nagios ranges](../../THRESHOLDS.md). A plain number alerts at or above the specified value. For example, `@10:20` alerts from 10 through 20 inclusive. An invalid range returns UNKNOWN. The comparisons below describe plain values.

* OK if load15 per CPU is below `--warning` (default: 1.15).
* WARN if load15 per CPU is >= `--warning` (default: 1.15).
* CRIT if load15 per CPU is >= `--critical` (default: 5.0).
* `--always-ok` suppresses all alerts and always returns OK.


## Perfdata / Metrics

| Name | Type | Description |
|----|----|----|
| load1 | Number | 1-minute load average, normalized per CPU. |
| load15 | Number | 15-minute load average, normalized per CPU. |
| load5 | Number | 5-minute load average, normalized per CPU. |


## Troubleshooting

### `Python module "psutil" is not installed.`

Install `psutil`: `pip install psutil` or `dnf install python3-psutil`.


## Credits, License

* Authors: [Linuxfabrik GmbH, Zurich](https://www.linuxfabrik.ch)
* License: The Unlicense, see [LICENSE file](https://unlicense.org/).
