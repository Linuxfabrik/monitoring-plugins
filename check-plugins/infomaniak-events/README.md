# Check infomaniak-events


## Overview

Monitors the Infomaniak status page for open events and incidents. Alerts when active events are reported. The events can be narrowed down to the services in use by their title and by the services Infomaniak lists as affected.

**Important Notes:**

* Works with the Infomaniak API v2
* The API call may take more than 10 seconds. The default timeout is 28 seconds.
* `--match` and `--ignore` narrow the events down to the services in use. Both are compared with the English title of an event and with every service Infomaniak lists as affected, as shown in the `Title` and `Services` columns. One hit on either is enough.
* Infomaniak does not always tag an event with the service its title names, and names some services in French (`Serveur Cloud`). A `--match` that covers the title as well, such as `(?i)public cloud|serveur cloud|instances`, misses less than one on the service alone.
* If `--match` and `--ignore` leave none of the events on the status page, the first line says how many there are and that the filters dropped them, so a filter that fits nothing does not read as a quiet status page. `--no-match-severity` turns this into an alert. Run the check once without filters to see the titles and service names in use.
* The table lists the five most recent events, plus every older one that is still open.
* Links:

    * API Documentation: <https://developer.infomaniak.com/docs/api/get/2/events>
    * API Tokens: <https://manager.infomaniak.com/v3/$ACCOUNT_ID/ng/accounts/token>
    * Infomaniak Status Page: <https://infomaniakstatus.com/>


**Data Collection:**

* Queries the Infomaniak API for current events
* Requires a Bearer Token with scope "event" from Infomaniak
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
                         [--insecure] [--match MATCH]
                         [--no-match-severity {ok,warn,crit,unknown}]
                         [--no-perfdata] [--no-proxy] [--proxy PROXY]
                         [--timeout TIMEOUT] --token TOKEN

Monitors the Infomaniak status page for open events and incidents. Alerts when
active events are reported. The events can be narrowed down to the services in
use by their title and by the services Infomaniak lists as affected.

options:
  -h, --help            show this help message and exit
  -V, --version         show program's version number and exit
  --always-ok           Always returns OK.
  --ignore IGNORE       Ignore events by their English title or the services
                        they affect. Any item matching this Python regex will
                        be ignored. Can be specified multiple times. Example:
                        `(?i)linuxfabrik` for a case-insensitive match.
  --insecure            This option explicitly allows insecure SSL
                        connections.
  --match MATCH         Only report events by their English title or the
                        services they affect. Filter by this Python regular
                        expression. Case-sensitive by default; use `(?i)` for
                        case-insensitive matching. Can be specified multiple
                        times. If both `--match` and `--ignore` are given, an
                        item must match `--match` AND not match `--ignore` to
                        be reported (include first, exclude second). Examples:
                        `(?i)example` to match "example" regardless of case.
                        `^(?!.*example).*$` to match any string except
                        "example" (negative lookahead).
  --no-match-severity {ok,warn,crit,unknown}
                        State to report when no item matches the filters and
                        nothing is checked. Default: ok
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
  --timeout TIMEOUT     Network timeout in seconds. Default: 28 (seconds)
  --token TOKEN         Infomaniak API token.

Documentation:
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/infomaniak-events/
```


## Usage Examples

```bash
./infomaniak-events --token=linuxfabrik --match='(?i)public cloud|serveur cloud|instances' --ignore='(?i)acronis'
```

Output:

```text
maintenance: Urgent operation – Public Cloud, Cloud Server & VPS/VPS Lite (Instances, Serveur Cloud) - see https://infomaniakstatus.com/en/

Type        ! Title                                                        ! Services                 ! Start               ! End         ! Duration
------------+--------------------------------------------------------------+--------------------------+---------------------+-------------+---------
maintenance ! Urgent operation – Public Cloud, Cloud Server & VPS/VPS Lite ! Instances, Serveur Cloud ! 2026-12-22 22:00:00 ! in progress !
```

Once the event is closed:

```text
Everything is ok.

Type        ! Title                                                        ! Services                 ! Start               ! End                             ! Duration
------------+--------------------------------------------------------------+--------------------------+---------------------+---------------------------------+---------
maintenance ! Urgent operation – Public Cloud, Cloud Server & VPS/VPS Lite ! Instances, Serveur Cloud ! 2026-12-22 22:00:00 ! 2026-12-30 09:16:41 (2h 5m ago) ! 1W 11h
```


## States

* OK if all events that pass `--match` and `--ignore` are in state "terminated".
* OK if `--match` and `--ignore` leave none of the events, unless `--no-match-severity` says otherwise.
* WARN if an active event is reported (type is not "critical").
* CRIT if an active event of type "critical" is reported.
* UNKNOWN on an invalid `--match` or `--ignore` regular expression or invalid command-line arguments.
* `--always-ok` suppresses all alerts and always returns OK.


## Perfdata / Metrics

| Name | Type | Description |
|----|----|----|
| event | Number | 0 = no active event, 1 = at least one active event in progress. |


## Credits, License

* Authors: [Linuxfabrik GmbH, Zurich](https://www.linuxfabrik.ch)
* License: The Unlicense, see [LICENSE file](https://unlicense.org/).
