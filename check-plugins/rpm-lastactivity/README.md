# Check rpm-lastactivity


## Overview

Checks how long ago the last RPM package manager activity occurred (install, update, or remove via yum/dnf). Useful for detecting servers that have not been patched in a long time.

**Important Notes:**

* The check only tells how long ago packages were last changed, not whether updates are pending. For that, use [rpm-updates](https://linuxfabrik.github.io/monitoring-plugins/check-plugins/rpm-updates/)

**Data Collection:**

* Executes `rpm --query --all --queryformat "%{INSTALLTIME} %{NAME}\n"` to determine the timestamp of the most recently installed or updated package


## Fact Sheet

| Fact | Value |
|----|----|
| Check Plugin Download                 | <https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/rpm-lastactivity> |
| Nagios/Icinga Check Name              | `check_rpm_lastactivity` |
| Check Interval Recommendation         | Every day |
| Can be called without parameters      | Yes |
| Runs on                               | Linux |
| Compiled for Windows                  | No |


## Help

```text
usage: rpm-lastactivity [-h] [-V] [--always-ok] [-c CRIT] [-w WARN]

Checks how long ago the last RPM package manager activity occurred (install,
update, or remove via yum/dnf). Alerts if no package management activity has
happened within the configured thresholds. Useful for detecting servers that
have not been patched in a long time.

options:
  -h, --help            show this help message and exit
  -V, --version         show program's version number and exit
  --always-ok           Always returns OK.
  -c CRIT, --critical CRIT
                        CRIT threshold for the time since the last RPM
                        activity, in days. Supports Nagios ranges. A plain
                        integer alerts at or above that value. Default: 365
  -w WARN, --warning WARN
                        WARN threshold for the time since the last RPM
                        activity, in days. Supports Nagios ranges. A plain
                        integer alerts at or above that value. Default: 90

Documentation:
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/rpm-lastactivity/
```


## Usage Examples

```bash
./rpm-lastactivity --warning=90 --critical=365
```

Output:

```text
Last package manager activity is 5M 2W ago [WARNING] (thresholds 90D/365D).
```


## States

Both thresholds accept [Nagios ranges](../../THRESHOLDS.md). A plain integer keeps the existing inclusive comparison. For example, `--warning=90` warns at 90 days, while `--warning=0:90` allows exactly 90 days. The check compares elapsed time in fractional days. Invalid ranges return UNKNOWN.

* OK if the age triggers neither threshold.
* WARN if the age triggers `--warning` (default: 90 days).
* WARN if `rpm --query` fails, for example on a damaged RPM database.
* CRIT if the age triggers `--critical` (default: 365 days).
* `--always-ok` suppresses all alerts and always returns OK.


## Perfdata / Metrics

There is no perfdata.


## Credits, License

* Authors: [Linuxfabrik GmbH, Zurich](https://www.linuxfabrik.ch)
* License: The Unlicense, see [LICENSE file](https://unlicense.org/).
