# Check infomaniak-events


## Overview

Monitors the Infomaniak status page for open events and incidents. Alerts when active events are reported.

**Important Notes:**

* Works with the Infomaniak API v2
* The API call may take more than 10 seconds. The default timeout is 28 seconds.
* Known service categories that can be filtered with `--service`:

    * administration_console
    * certificate
    * cloud
    * drive
    * email_hosting
    * hosting
    * housing
    * jelastic
    * public_cloud
    * radio
    * swiss_backup
    * web_hosting
    * webmail

* Links:

    * API Documentation: <https://developer.infomaniak.com/docs/api/get/2/events>
    * API Tokens: <https://manager.infomaniak.com/v3/$ACCOUNT_ID/ng/accounts/token>
    * Infomaniak Status Page: <https://infomaniakstatus.com/>


**Data Collection:**

* Queries the Infomaniak API for current events
* Requires a Bearer Token with scope "event" from Infomaniak
* `--service` selects service categories. `--match` then selects events by English title, falling back to the original title when no English translation exists. `--ignore` and `--ignore-regex` exclude matching titles even if they also match `--match`. Each option can be repeated. Title patterns use case-sensitive Python regular expressions by default. Use `(?i)` for a case-insensitive search.
* Displays event type, title, services, start/end time, and duration in a table


## Fact Sheet

| Fact | Value |
|----|----|
| Check Plugin Download                 | <https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/infomaniak-events> |
| Nagios/Icinga Check Name              | `check_infomaniak_events` |
| Check Interval Recommendation         | Every minute |
| Can be called without parameters      | No (`--token` is required) |
| Runs on                               | Cross-platform |
| Compiled for Windows                  | No (runs with Python interpreter) |


## Help

```text
usage: infomaniak-events [-h] [-V] [--always-ok] [--ignore IGNORE]
                         [--ignore-regex IGNORE_REGEX] [--insecure]
                         [--match MATCH] [--no-perfdata] [--no-proxy]
                         [--proxy PROXY] [--service SERVICE]
                         [--timeout TIMEOUT] --token TOKEN

Monitors the Infomaniak status page for open events and incidents. Alerts when
active events are reported.

options:
  -h, --help            show this help message and exit
  -V, --version         show program's version number and exit
  --always-ok           Always returns OK.
  --ignore IGNORE       Exclude events whose English title matches this Python
                        regular expression. Case-sensitive by default. Can be
                        specified multiple times. Exclusions override matches.
                        Examples: `--ignore=Acronis` and
                        `--ignore='(?i)acronis'`.
  --ignore-regex IGNORE_REGEX
                        Any English event title matching this Python regex
                        will be ignored. Can be specified multiple times.
                        Example: `--ignore-regex "(?i)linuxfabrik"`.
  --insecure            This option explicitly allows insecure SSL
                        connections.
  --match MATCH         Select events whose English title matches this Python
                        regular expression. Case-sensitive by default. Can be
                        specified multiple times. Exclusions override matches.
                        Examples: `--match=Mail` and `--match='(?i)mail'`.
  --no-perfdata         Suppress the performance data section from the output.
                        The status message and the exit code are unaffected,
                        so alerting keeps working while trending data is
                        dropped.
  --no-proxy            Do not use a proxy, not even one the environment
                        names. Overrides `--proxy`.
  --proxy PROXY         Proxy to reach the target through. The scheme defaults
                        to `http` when omitted. Overrides the proxy the
                        environment names (`http_proxy`, `https_proxy`,
                        `all_proxy`) together with the exceptions it lists in
                        `no_proxy`, and is itself overridden by `--no-proxy`.
                        Without either parameter the environment applies.
                        Credentials belong into the environment variable
                        rather than here, because a command-line argument is
                        visible to every user on the host. Example:
                        `--proxy=http://proxy.example.com:3128`.
  --service SERVICE     Only report events for this service category. Can be
                        specified multiple times. If not specified, all
                        categories are reported. Example: `--service
                        swiss_backup --service public_cloud`.
  --timeout TIMEOUT     Network timeout in seconds. Default: 28 (seconds)
  --token TOKEN         Infomaniak API token.

Documentation:
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/infomaniak-events/
```


## Usage Examples

Select Swiss Backup incidents and exclude titles containing Acronis in any letter case.

```bash
./infomaniak-events --token=linuxfabrik --service=swiss_backup --match='^Swiss Backup' --ignore='(?i)acronis'
```

If the only matching event concerns Acronis, the result is OK.

```text
Everything is ok.|'event'=0;;;0
```

To include events with titles beginning with Mail or containing webmail in any letter case, repeat `--match`.

```bash
./infomaniak-events --token=linuxfabrik --match='^Mail' --match='(?i)webmail'
```


Both patterns apply to the same event list. An event that matches both appears once.


## States

* OK if no selected event is active.
* WARN for an active non-critical event.
* CRIT for an active critical event.
* UNKNOWN for an invalid regular expression or missing required arguments.
* `--always-ok` suppresses event alerts. Invalid filters still return UNKNOWN.


## Perfdata / Metrics

| Name | Type | Description |
|----|----|----|
| event | Number | 1 if any selected event is active, otherwise 0. |


## Credits, License

* Authors: [Linuxfabrik GmbH, Zurich](https://www.linuxfabrik.ch)
* License: The Unlicense, see [LICENSE file](https://unlicense.org/).
