# Check deb-lastactivity


## Overview

Checks how long ago the last APT package manager activity occurred (install, update, or remove). Alerts if no package management activity has happened within the configured thresholds (default: WARN after 90 days, CRIT after 365 days). Useful for detecting servers that have not been patched in a long time.

**Important Notes:**

* Debian, Ubuntu, and other dpkg-based distributions
* If one or more packages have a missing "Last-Modified" timestamp (for example due to deleted files), the check returns WARN with a hint to reinstall the affected packages
* If `dpkg-query` lists no package with a "Last-Modified" timestamp at all, the host does not install its packages with APT, and the check returns UNKNOWN
* If `dpkg-query` itself fails, for example on a damaged `/var/lib/dpkg/status`, the check returns WARN with the error `dpkg-query` reports
* The check only tells how long ago packages were last changed, not whether updates are pending. For that, use [deb-updates](https://linuxfabrik.github.io/monitoring-plugins/check-plugins/deb-updates/)

**Data Collection:**

* Runs `dpkg-query --show --showformat='${db-fsys:Last-Modified} ${Package}\n'` to retrieve the last modification timestamp for each installed package
* Uses the most recent timestamp across all packages as the "last activity" time


## Fact Sheet

| Fact | Value |
|----|----|
| Check Plugin Download                 | <https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/deb-lastactivity> |
| Nagios/Icinga Check Name              | `check_deb_lastactivity` |
| Check Interval Recommendation         | Every day |
| Can be called without parameters      | Yes |
| Runs on                               | Linux |
| Compiled for Windows                  | No |


## Help

```text
usage: deb-lastactivity [-h] [-V] [--always-ok] [-c CRIT] [-w WARN]

Checks how long ago the last APT package manager activity occurred (install,
update, or remove). Alerts if no package management activity has happened
within the configured thresholds (default: WARN after 90 days, CRIT after 365
days). Useful for detecting servers that have not been patched in a long time.

options:
  -h, --help            show this help message and exit
  -V, --version         show program's version number and exit
  --always-ok           Always returns OK.
  -c CRIT, --critical CRIT
                        CRIT threshold for time since last package manager
                        activity, in days. Supports Nagios ranges. A plain
                        integer alerts at or above that value. Default: 365
  -w WARN, --warning WARN
                        WARN threshold for time since last package manager
                        activity, in days. Supports Nagios ranges. A plain
                        integer alerts at or above that value. Default: 90

Documentation:
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/deb-lastactivity/
```


## Usage Examples

```bash
./deb-lastactivity --warning=90 --critical=365
```

Output:

```text
Last package manager activity is 5M 2W ago [WARNING] (thresholds 90D/365D).
```


## States

Both thresholds accept [Nagios ranges](../../THRESHOLDS.md). A plain integer keeps the existing inclusive comparison. For example, `--warning=90` warns at 90 days, while `--warning=0:90` allows exactly 90 days. The check compares elapsed time in fractional days. Invalid ranges return UNKNOWN.

* OK if the age triggers neither threshold.
* WARN if the age triggers `--warning` (default: 90 days).
* WARN if "Last-Modified" timestamp for one or more packages is not found.
* WARN if `dpkg-query` fails, for example on a damaged dpkg database.
* CRIT if the age triggers `--critical` (default: 365 days).
* UNKNOWN if `dpkg-query` is not installed, or lists no package with a "Last-Modified" timestamp.
* `--always-ok` suppresses all alerts and always returns OK.


## Perfdata / Metrics

There is no perfdata.


## Credits, License

* Authors: [Linuxfabrik GmbH, Zurich](https://www.linuxfabrik.ch)
* License: The Unlicense, see [LICENSE file](https://unlicense.org/).
