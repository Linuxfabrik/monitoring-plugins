# Check supervisor-status

## Overview

Checks the programs that Supervisor runs on this host, for example the queue workers of a web application. Alerts when a program could not be started, keeps exiting right after its start, has exited without being restarted or was stopped by hand, and when supervisord itself does not answer. Programs can be excluded by name using regular expressions. Requires root or sudo.

**Important Notes:**

* supervisord only answers root on its socket, so the check runs with sudo. A host that has not deployed the sudoers file makes the service report UNKNOWN until it has.
* A running `supervisord` service says nothing about its programs: the unit stays active while a worker is in `FATAL`. Monitor the service with [systemd-unit](https://linuxfabrik.github.io/monitoring-plugins/check-plugins/systemd-unit/) and the programs with this check, as the Supervisor Service Set does.
* A program that ends on its own and is not restarted (`autorestart=false`, or `autorestart=unexpected` with an expected exit code) is reported as `EXITED` and alerts, because for a worker this means it is gone. Exclude a program that is meant to run once with `--ignore`.
* A program that Supervisor restarts is `EXITED` for a moment before it is started again, for example a worker that ends itself every hour. A check run that hits this moment warns once; the retries of the monitoring system absorb it.
* A program with `autostart=false` that was never started is fine. Once it has been started and stopped again, it alerts like every other stopped program.
* A program that crashes only after its `startsecs` are over and is restarted by Supervisor shows as `RUNNING` in between. The check sees such a loop only while the program is down. Its own log, or the log of supervisord, shows the restarts.
* Supervisor answers from its own bookkeeping. A program that hangs but still exists is `RUNNING`.

**Data Collection:**

* Runs `supervisorctl status` and evaluates every program it prints. Programs of a group appear as `group:name`.
* Programs can be excluded with `--ignore`, a case-sensitive Python regular expression matched against the name as printed; use `(?i)` for case-insensitive matching. Example: `--ignore=^migrate$`
* Every kind of finding comes with the `supervisorctl` command to look into it.


## Fact Sheet

| Fact | Value |
|----|----|
| Check Plugin Download                 | <https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/supervisor-status> |
| Nagios/Icinga Check Name              | `check_supervisor_status` |
| Check Interval Recommendation         | Every minute |
| Can be called without parameters      | Yes |
| Runs on                               | Linux |
| Compiled for Windows                  | No |
| Requirements                          | command-line tool `supervisorctl` (Supervisor); User with higher permissions |


## Help

```text
usage: supervisor-status [-h] [-V] [--always-ok] [--brief] [--ignore IGNORE]
                         [--timeout TIMEOUT]

Checks the programs that Supervisor runs on this host, for example the queue
workers of a web application. Alerts when a program could not be started,
keeps exiting right after its start, has exited without being restarted or was
stopped by hand, and when supervisord itself does not answer. Programs can be
excluded by name using regular expressions. Requires root or sudo.

options:
  -h, --help         show this help message and exit
  -V, --version      show program's version number and exit
  --always-ok        Always returns OK.
  --brief            Hide the rows that are within the thresholds and show
                     only those in a WARN or CRIT state. Perfdata and alerting
                     are unaffected: every item still emits performance data
                     and still drives the overall check state, so this is safe
                     to leave on.
  --ignore IGNORE    Ignore programs by their name as `supervisorctl status`
                     prints it, `group:name` for a program in a group. Case-
                     sensitive. Any item matching this Python regex will be
                     ignored. Can be specified multiple times. Example:
                     `(?i)linuxfabrik` for a case-insensitive match.
  --timeout TIMEOUT  Network timeout in seconds. Default: 8 (seconds)

Documentation:
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/supervisor-status/
```


## Usage Examples

```bash
./supervisor-status
```

Output:

```text
Everything is ok. 4 programs, 4 running.

Program                ! State   ! Details
-----------------------+---------+-----------------------
app-horizon            ! RUNNING ! pid 83, uptime 0:00:04
app-queue:app-queue_00 ! RUNNING ! pid 84, uptime 0:00:04
app-queue:app-queue_01 ! RUNNING ! pid 85, uptime 0:00:04
app-scheduler          ! RUNNING ! pid 86, uptime 0:00:04
```

Only the programs in trouble, on a host with many programs:

```bash
./supervisor-status --brief
```

Output:

```text
4 of 9 programs in trouble: crashing FATAL, missing-binary FATAL, ...

Program        ! State             ! Details
---------------+-------------------+--------------------------------------------------
crashing       ! FATAL [WARNING]   ! Exited too quickly (process log may have details)
missing-binary ! FATAL [WARNING]   ! can't find command '/usr/bin/does-not-exist'
oneshot        ! EXITED [WARNING]  ! Dec 18 07:50 PM
worker         ! STOPPED [WARNING] ! Dec 18 07:50 PM

* FATAL: the program could not be started. See `sudo supervisorctl tail crashing stderr`
* EXITED: the program has exited and is not restarted. See `sudo supervisorctl tail oneshot stderr`
* STOPPED: the program was stopped by hand. See `sudo supervisorctl start worker`
```

Without a program that runs once and exits:

```bash
./supervisor-status --ignore=^migrate$
```

Output:

```text
Everything is ok. 4 programs, 4 running. (1 ignored)

Program                ! State   ! Details
-----------------------+---------+-----------------------
app-horizon            ! RUNNING ! pid 83, uptime 0:00:03
app-queue:app-queue_00 ! RUNNING ! pid 84, uptime 0:00:03
app-queue:app-queue_01 ! RUNNING ! pid 85, uptime 0:00:03
app-scheduler          ! RUNNING ! pid 86, uptime 0:00:03
```


## States

* OK if every program is `RUNNING`, `STARTING` or `STOPPING`.
* OK for a program with `autostart=false` that was never started.
* OK if Supervisor runs no programs, or if `--ignore` filters out all of them.
* WARN if a program is `BACKOFF` (it exited right after its start and Supervisor retries), `FATAL` (Supervisor gave up starting it), `EXITED` (it ended and is not restarted), `STOPPED` (somebody stopped it) or `UNKNOWN`.
* WARN if supervisord does not answer, because its socket is missing or refuses the connection.
* WARN if the `supervisorctl` command is not installed, because a host this check was deployed to is expected to run Supervisor.
* WARN if supervisord does not answer within `--timeout`.
* UNKNOWN if the check does not run as root, if `supervisorctl` prints something else than the status of the programs, on an invalid `--ignore` pattern, or on invalid command-line arguments.
* The check never returns CRIT.
* `--always-ok` suppresses all alerts and always returns OK.


## Perfdata / Metrics

| Name | Type | Description |
|----|----|----|
| backoff | Number | Programs that exited right after their start and are being retried. |
| exited | Number | Programs that ended on their own and are not restarted. |
| fatal | Number | Programs Supervisor gave up starting. |
| running | Number | Programs that are running. |
| starting | Number | Programs that were started and have not yet run for their `startsecs`. |
| stopped | Number | Programs that were stopped by hand or never started. |
| stopping | Number | Programs that are being stopped. |
| unknown | Number | Programs in a state Supervisor cannot tell. |

Programs excluded with `--ignore` are not counted.


## Troubleshooting

### `supervisord only answers root. Run this check with sudo`

Deploy the sudoers file of the Linuxfabrik Monitoring Plugins and use the service template with sudo, or call the check as `sudo /usr/lib64/nagios/plugins/supervisor-status`. The socket of supervisord belongs to root with mode 0700 unless `chmod` or `chown` in the `[unix_http_server]` section of `supervisord.conf` open it.

### supervisord does not answer

`supervisord does not answer: unix:///run/supervisor/supervisor.sock no such file. Is its service running?`

supervisord is not running, or it was killed and left its socket behind ("refused connection"). Check its service, which is `supervisord.service` on the Red Hat family and `supervisor.service` on Debian and Ubuntu, and its log.

### A program is FATAL or BACKOFF

1. Read the "Details" column: `can't find command` names a wrong path in `command=`, `Exited too quickly` means the program started and ended before its `startsecs` were over.
2. Look at what the program printed: `sudo supervisorctl tail <program> stderr`, or its `stdout_logfile`.
3. Run the `command=` of the program by hand as its `user=` from its `directory=`.
4. After the fix, `sudo supervisorctl start <program>`; a changed configuration file needs `sudo supervisorctl reread` and `sudo supervisorctl update` first.

### A program is EXITED although that is intended

Exclude it with `--ignore`, for example `--ignore=^migrate$`. For a program in a group, the name is `group:name`.


## Credits, License

* Authors: [Linuxfabrik GmbH, Zurich](https://www.linuxfabrik.ch)
* License: The Unlicense, see [LICENSE file](https://unlicense.org/).
