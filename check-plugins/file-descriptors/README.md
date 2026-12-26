# Check file-descriptors


## Overview

Checks the system-wide file descriptor usage as a percentage of the kernel maximum. Also lists the top processes consuming the most file descriptors to help identify the source of high usage. Alerts when usage exceeds the configured thresholds.

This plugin is part of the file plugin group, but reads kernel counters rather than a path an operator points it at, so most of [PLUGINS-FILE.md](https://github.com/Linuxfabrik/monitoring-plugins/blob/main/PLUGINS-FILE.md) does not apply to it.

**Data Collection:**

* Depending on the user (e.g. running as `icinga`), sudo may be needed to read all process information
* Reads `/proc/sys/fs/file-nr` to obtain the number of allocated file handles and the system-wide maximum
* Uses `psutil.process_iter()` to aggregate open file descriptors per process name for the top-N list


## Fact Sheet

| Fact | Value |
|----|----|
| Check Plugin Download                 | <https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/file-descriptors> |
| Nagios/Icinga Check Name              | `check_file_descriptors` |
| Check Interval Recommendation         | Every minute |
| Can be called without parameters      | Yes |
| Runs on                               | Linux |
| Compiled for Windows                  | No |
| 3rd Party Python modules              | `psutil` |


## Help

```text
usage: file-descriptors [-h] [-V] [--always-ok] [-c CRIT] [--no-perfdata]
                        [--top TOP] [-w WARN]

Checks the system-wide file descriptor usage as a percentage of the kernel
maximum. Also lists the top processes consuming the most file descriptors to
help identify the source of high usage. Alerts when usage exceeds the
configured thresholds.

optional arguments:
  -h, --help            show this help message and exit
  -V, --version         show program's version number and exit
  --always-ok           Always returns OK.
  -c CRIT, --critical CRIT
                        CRIT threshold for file descriptor usage in percent.
                        Supports Nagios ranges. A plain number alerts at or
                        above that value. Default: 95
  --no-perfdata         Suppress the performance data section from the output.
                        The status message and the exit code are unaffected,
                        so alerting keeps working while trending data is
                        dropped.
  --top TOP             Number of top processes to list by open file
                        descriptors. Default: 5
  -w WARN, --warning WARN
                        WARN threshold for file descriptor usage in percent.
                        Supports Nagios ranges. A plain number alerts at or
                        above that value. Default: 90

Documentation:
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/file-descriptors/
```


## Usage Examples

```bash
./file-descriptors --warning=90 --critical=95
```

Output:

```text
2.2% file descriptors used (2.1K/94.1K)

Top 5 processes opening file descriptors:
1. mongod: 183 FD
2. master: 91 FD
3. mariadbd: 75 FD
4. icinga2: 62 FD
5. php-fpm: 48 FD
```


## States

`--warning` and `--critical` accept [Nagios ranges](../../THRESHOLDS.md). A plain number alerts at or above the specified value. For example, `@10:20` alerts from 10 through 20 inclusive. An invalid range returns UNKNOWN. The comparisons below describe plain values.

* OK if file descriptor usage is below `--warning` (default: 90%).
* WARN if file descriptor usage is >= `--warning` (default: 90%).
* CRIT if file descriptor usage is >= `--critical` (default: 95%).
* `--always-ok` suppresses all alerts and always returns OK.


## Perfdata / Metrics

| Name | Type | Description |
|----|----|----|
| fd | Percentage | Allocated file handles divided by the system-wide maximum, multiplied by 100. |


## Credits, License

* Authors: [Linuxfabrik GmbH, Zurich](https://www.linuxfabrik.ch)
* License: The Unlicense, see [LICENSE file](https://unlicense.org/).
