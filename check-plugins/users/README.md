# Check users


## Overview

Counts the sessions that `w` (Linux) or `query user` (Windows) lists, by type: tty (console) and pts (SSH on Linux, RDP on Windows). On Windows, also counts disconnected sessions (closed connections without logging out); those idle for `--grace-disconnected` or longer count towards the thresholds. Alerts when the number of sessions of a type reaches its threshold; by default, every console session warns.

**Important Notes:**

* The defaults are `--warning=1,20,1` and no `--critical`: any console session (tty) warns, 20 or more pts sessions warn, and on Windows any disconnected session that has been idle for 24 hours or longer warns
* A disconnected session keeps the credentials of its user in memory until that user logs off. `--grace-disconnected` (default: `24h`) leaves room for a lost connection or a break; the Group Policy setting "Set time limit for disconnected sessions" logs such sessions off on the server itself
* The plugin counts sessions, not users: a user logged in twice counts twice. On RHEL 10, `w` also lists the per-user service manager (`systemd --user`) as a session without a terminal; the plugin leaves that line out of the count
* `--warning` and `--critical` need both values, `tty,pts`. `None` leaves a threshold out (`--critical=None,50`), an empty value is not accepted
* If running on physical hardware, consider using `--critical 1,20` (Linux) or `--critical 1,50,3` (Windows) as a starting point

**Data Collection:**

* On Linux: executes `/usr/bin/w` and parses its output, using the header line to determine column positions
* On Windows: executes `query user` and parses its output
* A *tty* is a native terminal device (on Windows: Console); a *pts* is a pseudo terminal slave, typically from SSH (on Windows: RDP)


## Fact Sheet

| Fact | Value |
|----|----|
| Check Plugin Download                 | <https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/users> |
| Nagios/Icinga Check Name              | `check_users` |
| Check Interval Recommendation         | Every minute |
| Can be called without parameters      | Yes |
| Runs on                               | Cross-platform |
| Compiled for Windows                  | Yes |
| Requirements                          | `/usr/bin/w` on Linux, `query user` on Windows |


## Help

```text
usage: users [-h] [-V] [--always-ok] [-c CRIT]
             [--grace-disconnected GRACE_DISCONNECTED] [--no-perfdata]
             [-w WARN]

Counts the sessions that `w` (Linux) or `query user` (Windows) lists, by type:
tty (console) and pts (SSH on Linux, RDP on Windows). On Windows, also counts
disconnected sessions (closed connections without logging out); those idle for
--grace-disconnected or longer count towards the thresholds. Alerts when the
number of sessions of a type reaches its threshold; by default, every console
session warns.

optional arguments:
  -h, --help            show this help message and exit
  -V, --version         show program's version number and exit
  --always-ok           Always returns OK.
  -c CRIT, --critical CRIT
                        Threshold for the number of tty and pts sessions, in
                        the format "tty,pts". Both values are required, `None`
                        leaves a threshold out. On Windows, you can
                        additionally specify a threshold for disconnected
                        sessions in the format "tty,pts,disc". Supports Nagios
                        ranges in each position. A number alerts at or above
                        that count. Example: `--critical=3,10`. Default:
                        [None, None, None]
  --grace-disconnected GRACE_DISCONNECTED
                        Windows only: how long a disconnected session may sit
                        idle before it counts towards the thresholds. A
                        session that was just disconnected is somebody coming
                        back, one left behind for days is not. A duration such
                        as `12h`, `8D` or `2W`; `0D` disables the grace
                        period. Default: 24h
  --no-perfdata         Suppress the performance data section from the output.
                        The status message and the exit code are unaffected,
                        so alerting keeps working while trending data is
                        dropped.
  -w WARN, --warning WARN
                        Threshold for the number of tty and pts sessions, in
                        the format "tty,pts". Both values are required, `None`
                        leaves a threshold out. On Windows, you can
                        additionally specify a threshold for disconnected
                        sessions in the format "tty,pts,disc". Supports Nagios
                        ranges in each position. A number alerts at or above
                        that count. Example: `--warning=1,5`. Default: [1, 20,
                        1]

Documentation:
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/users/
```


## Usage Examples

On Linux, if one user is connected to the console:

```bash
./users --warning=1,20 --critical=1,20
```

Output:

```text
TTY: 1 [WARNING], PTS: 0

USER     TTY        LOGIN@   IDLE   JCPU   PCPU WHAT
markus.f :0         Mon06   ?xdm?  6:02m  0.03s /usr/libexec/gdm-x-session --run-script /usr/bin/gnome-session
```

On Linux, if one user is connected via SSH using IPv6 (no TTY allocated):

```bash
./users
```

Output:

```text
TTY: 0, PTS: 1

USER     TTY      FROM             LOGIN@   IDLE   JCPU   PCPU  WHAT
clox              2001:db8::ff30   16:05   15:44m  0.00s   ?    sshd: clox [priv]
```

On Windows, if one user is connected via RDP:

```bash
./users --warning=1,20,1 --critical=None,50,5
```

Output:

```text
TTY: 0, PTS: 1, Disconnected: 0

USERNAME              SESSIONNAME        ID  STATE   IDLE TIME  LOGON TIME
administrator         rdp-tcp#11          1  Active          .  24.08.2022 17:42
```


On Windows with a German display language, if a session was disconnected and left behind:

```bash
./users
```

Output:

```text
TTY: 0, PTS: 0, Disconnected: 1 (1 idle for 24h or longer) [WARNING]

BENUTZERNAME          SITZUNGSNAME       ID  STATUS  LEERLAUF   ANMELDEZEIT
sysadmin                                  4  Getr.     4+02:36  14.12.2026 08:59
```


## States

Each position of `--warning` and `--critical` accepts [Nagios ranges](../../THRESHOLDS.md). A plain number alerts at or above the specified value. For example, `@10:20` alerts from 10 through 20 inclusive. An invalid range returns UNKNOWN. The comparisons below describe plain values.

* OK if no threshold alerts. When nobody is logged in, only explicit ranges are evaluated against zero.
* WARN if the number of tty, pts, or disconnected sessions is >= `--warning` (default: `1,20,1`, so any console session warns).
* CRIT if the number of tty, pts, or disconnected sessions is >= `--critical` (default: none).
* A disconnected session counts towards the thresholds once it has been idle for `--grace-disconnected` (default: `24h`) or longer, or if its idle time cannot be read. `--grace-disconnected=0D` counts every disconnected session at once. The `disc` perfdata always holds all of them.
* UNKNOWN if `--warning` or `--critical` does not have the format `tty,pts` (Windows: `tty,pts,disc`), or `w` fails.
* `--always-ok` suppresses all alerts and always returns OK.


## Perfdata / Metrics

| Name | Type | Description |
|----|----|----|
| disc | Number | Number of disconnected sessions (Windows only) |
| pts | Number | Number of pts sessions (SSH on Linux, RDP on Windows) |
| tty | Number | Number of tty sessions (console on Linux, console on Windows) |


## Credits, License

* Authors: [Linuxfabrik GmbH, Zurich](https://www.linuxfabrik.ch)
* License: The Unlicense, see [LICENSE file](https://unlicense.org/).
