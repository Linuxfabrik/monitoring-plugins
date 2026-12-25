# Check rpm-updates


## Overview

Checks for available RPM package updates on RHEL, CentOS, Fedora, and compatible systems. Reports the number and type of available advisories (bugfix, enhancement, security). An update counts as a security update if it carries a security advisory, or, where it is enabled, if it comes from the optional Rocky Linux `security` repository, which carries no advisories. Alerts when the number of pending updates reaches the warning threshold, and when the number of security updates reaches the critical threshold. This check only lists updates and never actually installs anything. Requires root or sudo.

**Important Notes:**

* Requires root or sudo: yum and dnf skip a repo file the user cannot read, and a repo file that carries credentials is readable by root only. The updates from such a repository would be missing from the check without any hint. The Service Sets of the Icinga Director basket run the check with sudo
* The `--query` parameter accepts an SQL WHERE clause to filter the list of available updates. The following database columns can be used:
    * `arch` (TEXT)
    * `package` (TEXT)
    * `repo_installed` (TEXT)
    * `repo_upgrade` (TEXT)
    * `version_installed` (TEXT)
    * `version_upgrade` (TEXT)
* The "State" column says whether a package is `overdue` or still counting down (`due in 1W 23h`), and marks the ones a WARNING or CRITICAL hangs on, so an alert can be traced back to the packages responsible for it
* The "Type" column in the output lists the type of update for each intermediate version. Abbreviation meanings:
    * B: Bugfix
    * E: Enhancement
    * S: Security (a security advisory, or an update from the Rocky Linux `security` repository if enabled)
    * U: Unspecified
    * no character: unknown

**Data Collection:**

* Executes `yum list --upgrades`, `yum list --installed`, and `yum updateinfo list --available`
* Stores all package and advisory information in a local SQLite database that lives only for the duration of the run, for SQL-based filtering via `--query`
* Counts an update as security-critical (`S` in the "Type" column) in two cases. It carries a security advisory, as the errata in BaseOS and AppStream on RHEL and Rocky Linux and the security updates on Fedora do. Or, on Rocky Linux only, its newest version comes from the `security` repository (repo id `security`), which publishes urgent hot-fixes, mostly for the kernel, ahead of the regular errata and without any advisory metadata. That repository is optional and disabled by default (Rocky Linux 9 and 10 ship it with `enabled=0`, Rocky Linux 8 does not ship it at all); without it, only advisories count. Both kinds count towards `--critical`, `--grace-security` and `--only-critical`. Optionally narrows the report down to those updates (`--only-critical`); the security count is reported either way
* Records when an update for a package first showed up, so `--grace-updates` and `--grace-security` can hold the alert back until the host has had a patch window. An update inside its grace period is still listed and still counted in the performance data, it just does not drive the check state yet. The clock keys on the package name, so a newer candidate version does not restart it, and it starts over if the package drops off the list and comes back. A security update is governed by `--grace-security` alone, which by default is `0D`, so security never waits. Both are `0D` out of the box; the shipped Icinga Director service template sets `--grace-updates=8D` to cover a weekly patch window, and `--grace-security=30h`, so a host that installs its security updates once a day only alerts when a run has been missed
* Plugin execution may take more than 10 seconds due to yum operations (default timeout: 180 seconds per `yum` call)


## Fact Sheet

| Fact | Value |
|----|----|
| Check Plugin Download                 | <https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/rpm-updates> |
| Nagios/Icinga Check Name              | `check_rpm_updates` |
| Check Interval Recommendation         | Every 8 hours |
| Can be called without parameters      | Yes |
| Runs on                               | Linux |
| Compiled for Windows                  | No |
| Requirements                          | command-line tool `yum`; User with higher permissions |
| Uses State File                       | `$TEMP/linuxfabrik-monitoring-plugins-rpm-updates.db` |


## Help

```text
usage: rpm-updates [-h] [-V] [--always-ok] [-c CRIT]
                   [--grace-security GRACE_SECURITY]
                   [--grace-updates GRACE_UPDATES] [--no-perfdata]
                   [--only-critical] [--query QUERY] [--timeout TIMEOUT]
                   [-w WARN]

Checks for available RPM package updates on RHEL, CentOS, Fedora, and
compatible systems. Reports the number and type of available advisories
(bugfix, enhancement, security). An update counts as a security update if it
carries a security advisory, or, where it is enabled, if it comes from the
optional Rocky Linux `security` repository, which carries no advisories.
Alerts when the number of pending updates reaches the warning threshold, and
when the number of security updates reaches the critical threshold. This check
only lists updates and never actually installs anything. Requires root or
sudo.

options:
  -h, --help            show this help message and exit
  -V, --version         show program's version number and exit
  --always-ok           Always returns OK.
  -c CRIT, --critical CRIT
                        CRIT threshold for pending security updates. Counts
                        the updates carrying a security advisory or coming
                        from the Rocky Linux `security` repository (if
                        enabled), within the scope of `--query`. Unset by
                        default, so security updates raise a WARNING like any
                        other update until a threshold is given. Supports
                        Nagios ranges. A plain integer alerts at or above that
                        value. Example: `--critical=1`. Default: None
  --grace-security GRACE_SECURITY
                        How long a pending security update is tolerated before
                        it counts towards the thresholds. Starts when the
                        update is first seen, and starts over if the package
                        drops off the list and comes back. A duration such as
                        `12h`, `8D` or `2W`; `0D` disables the grace period.
                        Default: 0D
  --grace-updates GRACE_UPDATES
                        How long a pending update is tolerated before it
                        counts towards the thresholds. Set this to cover the
                        interval between two patch windows, so a host stays
                        quiet about updates it has had no chance to install
                        yet. Starts when the update is first seen, and starts
                        over if the package drops off the list and comes back.
                        A duration such as `12h`, `8D` or `2W`; `0D` disables
                        the grace period. Default: 0D
  --no-perfdata         Suppress the performance data section from the output.
                        The status message and the exit code are unaffected,
                        so alerting keeps working while trending data is
                        dropped.
  --only-critical       Only report security updates and upgrades.
  --query QUERY         SQL WHERE clause to filter the list of available
                        updates. Supports regular expressions via a REGEXP
                        statement. See the README for a list of available
                        columns. If specified, a list of matching updates is
                        printed. Example: `--query='package like "bind9-%"'`.
                        Default: 1
  --timeout TIMEOUT     Network timeout in seconds. Default: 180 (seconds)
  -w WARN, --warning WARN
                        WARN threshold for pending updates. Supports Nagios
                        ranges. A plain integer alerts at or above that value.
                        Default: 1

Documentation:
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/rpm-updates/
```


## Usage Examples

```bash
./rpm-updates --only-critical --query='package in ("audit", "bind-utils", "gcc-c++")'
```

Output:

```text
30 updates available. [WARNING]

Package    ! Installed          ! Upgrade to           ! Type ! State
-----------+--------------------+----------------------+------+------------------
audit      ! 3.0.7-5.el8        ! 3.1.2-1.el8          ! B    ! overdue [WARNING]
bind-utils ! 32:9.11.36-11.el8  ! 32:9.11.36-16.el8_10 !      ! overdue [WARNING]
gcc-c++    ! 8.5.0-20.el8       ! 8.5.0-26.el8_10      ! BSB  ! overdue [WARNING]
```

Wake somebody up as soon as an update carrying a security advisory is pending:

```bash
./rpm-updates --critical=1
```

Output:

```text
2 updates available, 2 of them critical. [CRITICAL]

Package     ! Installed        ! Upgrade to       ! Type ! State
------------+------------------+------------------+------+-------------------
vim-data    ! 2:9.2.240-1.fc42 ! 2:9.2.280-1.fc42 ! S    ! overdue [CRITICAL]
vim-minimal ! 2:9.2.240-1.fc42 ! 2:9.2.280-1.fc42 ! S    ! overdue [CRITICAL]
```

Hold ordinary updates back until the host has had its weekly patch window, while security updates keep alerting right away. The "State" column says which packages the alert hangs on, and when the rest follow:

```bash
./rpm-updates --grace-updates=8D
```

Output:

```text
5 updates available, 2 of them critical. 3 of them within the grace period (updates: 8D, security: 0D). [WARNING]

Package       ! Installed         ! Upgrade to        ! Type ! State
--------------+-------------------+-------------------+------+------------------
glib2         ! 2.56.4-170.el8_10 ! 2.56.4-177.el8_10 ! S    ! overdue [WARNING]
libssh        ! 0.9.6-16.el8_10   ! 0.9.6-17.el8_10   !      ! due in 1W 18h
libssh-config ! 0.9.6-16.el8_10   ! 0.9.6-17.el8_10   !      ! due in 1W 18h
libxml2       ! 2.9.7-21.el8_10.6 ! 2.9.7-21.el8_10.7 ! S    ! overdue [WARNING]
wget          ! 1.19.5-12.el8_10  ! 1.19.5-16.el8_10  !      ! due in 1W 18h
```


## States

Both thresholds accept [Nagios ranges](../../THRESHOLDS.md). A plain integer keeps the existing inclusive comparison. For example, `--critical=1` alerts on the first due security update, while `--critical=0:1` allows one. Use `--warning=@1:5` to warn on one through five due updates. The warning and critical counts are evaluated independently. Invalid ranges return UNKNOWN.

* OK if neither count triggers its threshold.
* WARN if the number of pending updates triggers `--warning` (default: 1).
* CRIT if the number of security updates (with a security advisory, or from the Rocky Linux `security` repository if enabled) triggers `--critical`. Unset by default, so security updates raise a WARNING like any other update until a threshold is given.
* Only updates whose grace period (`--grace-updates`, `--grace-security`) has run out count towards `--warning` and `--critical`. The others are listed as `due in ...` and do not change the state.
* WARN if one of the `yum` calls does not finish within `--timeout`.
* UNKNOWN if `yum` is not installed, or if one of the `yum` calls fails.
* `--always-ok` suppresses all alerts and always returns OK.


## Perfdata / Metrics

| Name | Type | Description |
|----|----|----|
| critical_updates | Number | Number of updates carrying a security advisory or coming from the Rocky Linux `security` repository if enabled, matching the current `--query`. |
| updates | Number | Number of updatable packages matching the current `--query`. With `--only-critical` this is the security count. |


## Credits, License

* Authors: [Linuxfabrik GmbH, Zurich](https://www.linuxfabrik.ch)
* License: The Unlicense, see [LICENSE file](https://unlicense.org/).
