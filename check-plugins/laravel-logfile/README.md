# Check laravel-logfile

## Overview

Scans the logs of the Laravel applications on this host for the lines written at a level that says something is wrong: the exceptions nobody caught, which Laravel logs as `ERROR`, and whatever the application itself logs as a warning or worse. Alerts when a line at a level `--critical-level` or `--warning-level` covers arrived within `--lookback`. Older lines are history: the check recovers on its own once the application stops logging problems, and nothing has to be acknowledged or rotated away. The lines behind an alert are listed grouped by what they say, with the class of the exception in front, so one broken backend shows up as one row and not as a wall of stack traces. Finds the applications on its own, below `/var/www` and `/var/www/html`, also where they are deployed with releases, and reads `storage/logs/laravel.log` and the daily `laravel-YYYY-MM-DD.log` files of each, whichever it wrote to last. Requires root or sudo.

**Important Notes:**

* One check covers all Laravel applications of a host: every directory below `/var/www` and `/var/www/html` that holds an `artisan`, and its `current` link where the application is deployed with releases. Applications elsewhere are added with `--extend-path`, a directory or a pattern such as `/srv/www/*/current`; `--path` replaces the places to look and so limits the check to what it names.
* Applications are read below `/opt`, `/srv` and `/var/www` only, because the check runs as root and is told where to look. One installed elsewhere has to be bind-mounted into one of them; a link does not count.
* `--lookback` has to be longer than the time the monitoring system needs to turn a state hard (check interval times attempts), otherwise a single line never leads to a notification.
* Laravel does not log what it considers the visitor's fault: a page that does not exist, a failed validation, a missing login, an expired form token. A flood of those is in the access log of the web server, not here.
* `WARNING` lines do not alert by default, because Laravel writes PHP deprecation notices at that level where the application asks for them. `--warning-level=WARNING` changes that.
* Nothing returns CRITICAL by default. Laravel itself logs an uncaught exception as `ERROR`; `CRITICAL`, `ALERT` and `EMERGENCY` are written by the application's own code. Set `--critical-level` where the application means them.
* Laravel stamps its log in the time zone of the application (`APP_TIMEZONE`, UTC by default) without naming it. The check works out the distance to the host's time zone from the moment the file was last written to, and says so in its output. The times it prints are the host's.
* Only log files named `laravel.log` and `laravel-YYYY-MM-DD.log` are read. An application that logs to standard error, syslog or a file of another name is out of reach; use [journald-query](https://linuxfabrik.github.io/monitoring-plugins/check-plugins/journald-query/) or [logfile](https://linuxfabrik.github.io/monitoring-plugins/check-plugins/logfile/) there.
* `--ignore` and `--match` are matched against the lowercased first line of a message, which carries the level, the message and the class of the exception, not against the stack trace.
* Jobs that failed for good are watched by [laravel-failed-jobs](https://linuxfabrik.github.io/monitoring-plugins/check-plugins/laravel-failed-jobs/).

**Data Collection:**

* Lists `storage/logs` of each application and reads the two most recently written log files, the last 30000 lines of each, plus a predecessor logrotate left next to them.
* Takes a message apart into its time, level, text and the class of its exception. The lines of a stack trace belong to the message above them and are not counted.
* Keeps no state between runs.


## Fact Sheet

| Fact | Value |
|----|----|
| Check Plugin Download                 | <https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/laravel-logfile> |
| Nagios/Icinga Check Name              | `check_laravel_logfile` |
| Check Interval Recommendation         | Every 5 minutes |
| Can be called without parameters      | Yes |
| Runs on                               | Linux |
| Compiled for Windows                  | No |
| Requirements                          | User with higher permissions |


## Help

```text
usage: laravel-logfile [-h] [-V] [--always-ok]
                       [--critical-level {EMERGENCY,ALERT,CRITICAL,ERROR,WARNING,none}]
                       [--extend-path EXTEND_PATH] [--ignore IGNORE]
                       [--lookback LOOKBACK] [--match MATCH]
                       [--no-match-severity {ok,warn,crit,unknown}]
                       [--path PATH] [--timeout TIMEOUT]
                       [--warning-level {EMERGENCY,ALERT,CRITICAL,ERROR,WARNING,none}]

Scans the logs of the Laravel applications on this host for the lines written
at a level that says something is wrong: the exceptions nobody caught, which
Laravel logs as `ERROR`, and whatever the application itself logs as a warning
or worse. Alerts when a line at a level `--critical-level` or
`--warning-level` covers arrived within `--lookback`. Older lines are history:
the check recovers on its own once the application stops logging problems, and
nothing has to be acknowledged or rotated away. The lines behind an alert are
listed grouped by what they say, with the class of the exception in front, so
one broken backend shows up as one row and not as a wall of stack traces.
Finds the applications on its own, below `/var/www` and `/var/www/html`, also
where they are deployed with releases, and reads `storage/logs/laravel.log`
and the daily `laravel-YYYY-MM-DD.log` files of each, whichever it wrote to
last. Requires root or sudo.

options:
  -h, --help            show this help message and exit
  -V, --version         show program's version number and exit
  --always-ok           Always returns OK.
  --critical-level {EMERGENCY,ALERT,CRITICAL,ERROR,WARNING,none}
                        Least severe Laravel log level that returns CRITICAL.
                        Each level includes everything more severe than
                        itself, so `CRITICAL` covers `ALERT` and `EMERGENCY`
                        as well. Case-sensitive. `none` lets no level return
                        CRITICAL. Example: `--critical-level=CRITICAL`.
                        Default: none
  --extend-path EXTEND_PATH
                        Directory of a Laravel application, or a pattern to
                        find some, appended to the default or the `--path`
                        list. Can be specified multiple times. Example:
                        `--extend-path='/srv/www/*/current'`
  --ignore IGNORE       Ignore a log line matching this Python regular
                        expression. Matched against the first line of a
                        message, the one that carries the level and the class
                        of the exception, not against its stack trace. The log
                        line is lowercased before matching, so write the
                        pattern in lowercase (or use the `(?i)` flag). Can be
                        specified multiple times. Example:
                        `--ignore='tokenmismatchexception'`
  --lookback LOOKBACK   Only lines written within this window count. Time
                        window in seconds to look back over, ending at the
                        moment of the run. Only what falls within it is
                        counted, so what is reported is how often something
                        happened lately rather than a total that keeps growing
                        for as long as the source is kept. Example:
                        `--lookback=3600`. Default: 600 (seconds)
  --match MATCH         Only consider a log line matching this Python regular
                        expression. Matched against the first line of a
                        message, the one that carries the level and the class
                        of the exception, not against its stack trace. The log
                        line is lowercased before matching, so write the
                        pattern in lowercase (or use the `(?i)` flag). Can be
                        specified multiple times. If both `--match` and
                        `--ignore` are given, an item must match `--match` AND
                        not match `--ignore` to be reported (include first,
                        exclude second). Example: `--match='queryexception'`
  --no-match-severity {ok,warn,crit,unknown}
                        State to report when no item matches the filters and
                        nothing is checked. Default: ok
  --path PATH           Directory of a Laravel application, the one that holds
                        `artisan` and `storage/`; for a deployment with
                        releases, the link to the current one. With a wildcard
                        it is a place to look for applications: every match
                        that holds an `artisan` is read. Replaces the default
                        list, use `--extend-path` to append to it. Can be
                        specified multiple times. Example:
                        `--path='/srv/www/*/current'`. Default: /var/www/*,
                        /var/www/*/current, /var/www/html/*,
                        /var/www/html/*/current
  --timeout TIMEOUT     Network timeout in seconds. Default: 8 (seconds)
  --warning-level {EMERGENCY,ALERT,CRITICAL,ERROR,WARNING,none}
                        Least severe Laravel log level that returns WARNING.
                        Each level includes everything more severe than
                        itself, and a level that `--critical-level` already
                        covers returns CRITICAL instead. Case-sensitive.
                        `none` lets no level return WARNING. Example:
                        `--warning-level=WARNING`. Default: ERROR

Documentation:
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/laravel-logfile/
```


## Usage Examples

```bash
./laravel-logfile
```

```text
Everything is ok. No errors or warnings in the last 10m in 2 applications.

Read 3.6K lines from 3 files of 2 applications, covering 2026-12-17 00:00 .. 2026-12-18 08:00 (1D 8h):
* `/var/www/html/blog/storage/logs/laravel.log` (size: 78.5KiB)
* `/var/www/html/shop/shared/storage/logs/laravel-2026-12-17.log` (size: 9.0KiB)
* `/var/www/html/shop/shared/storage/logs/laravel-2026-12-18.log` (size: 624.1KiB)
```

A host with two applications, one of them with a cache backend that refuses connections, an hour ahead of the applications' time zone:

```text
14 ERROR lines [WARNING] in the last 10m, in 1 of 2 applications. The applications stamp their logs 1h behind this host's time zone, the times here are the host's.

Error lines in the last 10m in `/var/www/html/shop/current`:
* 13x RedisException: Connection refused (last: 2026-12-18 08:00:02)
* 1x Exception: Scheduled command ['/usr/bin/php' 'artisan' app:reminder] failed with exit code [1]. (last: 2026-12-18 08:00:02)

Read 3.6K lines from 3 files of 2 applications, covering 2026-12-17 00:00 .. 2026-12-18 08:00 (1D 8h):
* `/var/www/html/blog/storage/logs/laravel.log` (size: 78.5KiB)
* `/var/www/html/shop/shared/storage/logs/laravel-2026-12-17.log` (size: 9.0KiB)
* `/var/www/html/shop/shared/storage/logs/laravel-2026-12-18.log` (size: 624.1KiB)
```

```bash
# An application that logs CRITICAL when it cannot take payments.
./laravel-logfile --path=/var/www/html/shop --critical-level=CRITICAL

# A known, harmless exception, and an hour instead of ten minutes.
./laravel-logfile --ignore='sendasdenied' --lookback=3600
```


## States

* OK if no line at the levels `--critical-level` and `--warning-level` cover was written within `--lookback` (default: 600 seconds).
* OK if `storage/logs` holds no Laravel log file yet. The output says so.
* WARN if a line at `--warning-level` (default: `ERROR`) or worse was written within `--lookback`, CRIT at `--critical-level` (default: `none`) or worse.
* WARN if one of the log files could not be read.
* If the most recent 30000 lines read per file reach back less far than `--lookback`, the output says so and recommends a shorter `--lookback`, without changing the state.
* UNKNOWN if no Laravel application is found, if a directory named with `--path` holds no `storage/logs`, if no line read starts with a time and a Laravel log level, and on invalid command-line arguments.
* `--no-match-severity` sets the state when `--match` drops every message (default: `ok`).
* `--always-ok` suppresses all alerts and always returns OK.


## Perfdata / Metrics

| Name | Type | Description |
|----|----|----|
| laravel_alert_lines | Number | Number of `ALERT` lines within the lookback window. |
| laravel_critical_lines | Number | Number of `CRITICAL` lines within the lookback window. |
| laravel_emergency_lines | Number | Number of `EMERGENCY` lines within the lookback window. |
| laravel_error_lines | Number | Number of `ERROR` lines within the lookback window. |
| laravel_logfile_size | Bytes | Size of the log files read. |
| laravel_warning_lines | Number | Number of `WARNING` lines within the lookback window. |


## Troubleshooting

### No Laravel application found

`No Laravel application found in /var/www/*, /var/www/*/current, /var/www/html/*, /var/www/html/*/current: nothing there holds an artisan, or it is not below /opt, /srv, /var/www, where this check reads`

The applications live elsewhere below `/opt`, `/srv` or `/var/www`: name the directory that holds `artisan` and `storage/` with `--extend-path`, or a pattern that matches it. Without sudo, the monitoring user usually cannot enter it: run the check with sudo (see `assets/sudoers`).

### No log file yet

``No `laravel.log` in ...: the application has not logged anything there yet``

Laravel creates the file with the first line it writes. If the application has been running for a while and logs elsewhere, check `LOG_CHANNEL` and `LOG_STACK` in its `.env`: this check reads the `single` and the `daily` channel.

### The log does not look like the log of a Laravel application

`None of the <n> lines read from <file> starts with a time and a Laravel log level`

The application writes its log in a format of its own, for example JSON. Use [logfile](https://linuxfabrik.github.io/monitoring-plugins/check-plugins/logfile/) with a pattern for that format.

### The same exception keeps the check in WARNING

1. Read the row: the class of the exception and the message usually name the backend (database, cache, mail relay) or the command that failed.
2. For the full stack trace, search the log for the time shown: `sudo grep --after-context=30 '2026-12-18 07:00:02' /var/www/html/shop/storage/logs/laravel.log`, with the time moved by the distance the check reports where the application runs in another time zone.
3. If the application team accepts the exception, drop it with `--ignore` and a lowercase part of the row.


## Credits, License

* Authors: [Linuxfabrik GmbH, Zurich](https://www.linuxfabrik.ch)
* License: The Unlicense, see [LICENSE file](https://unlicense.org/).
