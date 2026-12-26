# Check huawei-dorado-alarm


## Overview

Lists the current alarms of a Huawei OceanStor Dorado storage system via the REST API (`/alarm/currentalarm` endpoint). Alerts when alarms are present: critical if any critical alarm exists, warning for a major or a warning alarm. Reports the alarm sequence number, the time it was raised, its severity, its name and the module it occurred on.

This is the check that notices what the per-component checks cannot see, because the array raises an alarm for anything it considers worth reporting, including conditions that have no object of their own.

**Important Notes:**

* Tested on Huawei OceanStor Dorado 8000 V6 6.1.0
* Timestamps are requested in UTC. The appliance otherwise answers in whatever timezone it is configured for, without saying which
* An informational alarm is listed but does not alert, because it is a note rather than a fault
* A major alarm alerts as a warning: it marks a fault that degrades the array without stopping it
* Create a read-only API user that can perform queries only
* The default session timeout period on the storage system is 20 minutes; `--cache-expire` defaults to 15 minutes to stay within that window

**Data Collection:**

* Queries the Huawei OceanStor Dorado REST API at `https://<ip>:<port>/deviceManager/rest/<deviceId>/alarm/currentalarm`
* Walks the alarm list page by page, 250 alarms per request, which is the limit this endpoint sets
* Decodes the HTML entities the appliance embeds in the texts it generates
* Authenticates via session tokens (iBaseToken + cookie), cached in a SQLite database to avoid repeated logins
* If the appliance rejects a request, the check logs in again and retries, up to three attempts one second apart


## Fact Sheet

| Fact | Value |
|----|----|
| Check Plugin Download                 | <https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/huawei-dorado-alarm> |
| Nagios/Icinga Check Name              | `check_huawei_dorado_alarm` |
| Check Interval Recommendation         | Every 5 minutes |
| Can be called without parameters      | No (`--device-id`, `--password`, `--url` and `--username` are required) |
| Runs on                               | Cross-platform |
| Compiled for Windows                  | No (runs with Python interpreter) |
| Uses State File                       | `$TEMP/linuxfabrik-monitoring-plugins-huawei-dorado.db` |


## Help

```text
usage: huawei-dorado-alarm [-h] [-V] [--always-ok] [--brief]
                           [--cache-expire CACHE_EXPIRE]
                           [--device-id DEVICE_ID] [--ignore IGNORE]
                           [--insecure] [--match MATCH] [--no-insecure]
                           [--no-match-severity {ok,warn,crit,unknown}]
                           [--no-perfdata] [--no-proxy] [--password PASSWORD]
                           [--password-file PASSWORD_FILE] [--proxy PROXY]
                           [--scope SCOPE] [--timeout TIMEOUT] -u URL
                           --username USERNAME [-v]

Lists the current alarms of a Huawei OceanStor Dorado storage system via the
REST API (/alarm/currentalarm endpoint). Alerts when alarms are present:
critical if any critical alarm exists, warning for a major or a warning alarm.

options:
  -h, --help            show this help message and exit
  -V, --version         show program's version number and exit
  --always-ok           Always returns OK.
  --brief               Hide the rows that are within the thresholds and show
                        only those in a WARN or CRIT state. Perfdata and
                        alerting are unaffected: every item still emits
                        performance data and still drives the overall check
                        state, so this is safe to leave on.
  --cache-expire CACHE_EXPIRE
                        The amount of time after which the credential/data
                        cache expires, in minutes. Default: 15
  --device-id DEVICE_ID
                        Huawei OceanStor Dorado API device ID. Optional: the
                        appliance reports its own at login, so this is only
                        needed to override that answer.
  --ignore IGNORE       Skip alarms. Any item matching this Python regex will
                        be ignored. Can be specified multiple times. Example:
                        `(?i)linuxfabrik` for a case-insensitive match. The
                        regex is anchored at the start of the string (Python
                        `re.match`) and is matched against the alarm name, its
                        description and the module it occurred on, so prefix
                        with `.*` to match anywhere. Default: None
  --insecure            This option explicitly allows insecure SSL
                        connections.
  --match MATCH         Limit to alarms. Filter by this Python regular
                        expression. Case-sensitive by default; use `(?i)` for
                        case-insensitive matching. Can be specified multiple
                        times. If both `--match` and `--ignore` are given, an
                        item must match `--match` AND not match `--ignore` to
                        be reported (include first, exclude second). Examples:
                        `(?i)example` to match "example" regardless of case.
                        `^(?!.*example).*$` to match any string except
                        "example" (negative lookahead). The regex is anchored
                        at the start of the string (Python `re.match`) and is
                        matched against the alarm name, its description and
                        the module it occurred on, so prefix with `.*` to
                        match anywhere. Default: None
  --no-insecure         Verify the TLS certificate against the system trust
                        store, overriding the insecure default of this check.
                        Use it once the endpoint presents a publicly trusted
                        certificate, or once its CA has been added to the
                        system trust store.
  --no-match-severity {ok,warn,crit,unknown}
                        State to report when no item matches the filters and
                        nothing is checked. Default: ok
  --no-perfdata         Suppress the performance data section from the output.
                        The status message and the exit code are unaffected,
                        so alerting keeps working while trending data is
                        dropped.
  --no-proxy            Do not use a proxy, not even one the environment
                        names. Overrides `--proxy`.
  --password PASSWORD   Huawei OceanStor Dorado API password.
  --password-file PASSWORD_FILE
                        Path to a file holding the password, read from its
                        first line. Keeps the password out of the process
                        list, where a command-line argument is visible to
                        every user on the host. Takes precedence over
                        `--password`. Keep the file readable only by the
                        monitoring user. Example: `--password-
                        file=/etc/icinga2/secrets/storage`.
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
  --scope SCOPE         Huawei OceanStor Dorado API scope.
  --timeout TIMEOUT     Network timeout in seconds. Default: 3 (seconds)
  -u, --url URL         Huawei OceanStor Dorado API URL.
  --username USERNAME   Huawei OceanStor Dorado API username.
  -v, --verbose         Makes this plugin verbose during the operation. Useful
                        for debugging and seeing what is going on under the
                        hood. Appends what every API request returned, so the
                        appliance's own answers can be read while working out
                        how it reports something. Session tokens are redacted.
                        The output is as long as those answers are, so this is
                        a debugging aid rather than something to leave
                        switched on.

Documentation:
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/huawei-dorado-alarm/
```


## Usage Examples

```bash
./huawei-dorado-alarm --url=https://oceanstor:8088 --device-id=123456789 --username=monitoring --password=linuxfabrik
```

Output:

```text
There are critical alarms.

Sequence ! Time                ! Severity     ! Name                           ! Location ! State
---------+---------------------+--------------+--------------------------------+----------+-----------
4711     ! 2023-08-31 16:23:43 ! Critical (6) ! Controller (CTE0.A) Is Offline ! CTE0.A   ! [CRITICAL]
4712     ! 2023-08-31 17:23:43 ! Major (5)    ! Disk Is About To Fail          ! DAE000.7 ! [WARNING]
```

Ignore the alarms of one enclosure, for example while it is being serviced:

```bash
./huawei-dorado-alarm --url=https://oceanstor:8088 --device-id=123456789 --username=monitoring --password=linuxfabrik --match='^(?!.*DAE000).*$'
```


## States

* OK if the appliance reports no alarms, or only informational ones.
* WARN if a warning or a major alarm is present.
* CRIT if a critical alarm is present.
* WARN if the appliance reports more alarms than the check reads in one run, because the list is then incomplete.
* UNKNOWN on invalid API responses or responses with error codes.
* `--match` limits the check to the alarms whose name, description or location matches the regex; `--no-match-severity` sets what to report when nothing matches (default: OK).
* `--always-ok` suppresses all alerts and always returns OK.


## Perfdata / Metrics

| Name | Type | Description |
|----|----|----|
| critical_alarms | Number | Number of current critical alarms. |
| informational_alarms | Number | Number of current informational alarms. |
| major_alarms | Number | Number of current major alarms. |
| warning_alarms | Number | Number of current warning alarms. |

Have a look at the [API documentation](https://support.huawei.com/enterprise/en/doc/EDOC1100144155/387d790e/overview) for details.


## Troubleshooting

### No valuable response from the API

`Got no valuable response from https://...`

Check the `--url`, `--device-id`, `--username` and `--password` parameters. Verify that the API user has query permissions and that the storage system REST API is reachable.

### `This operation fails to be performed because of the unauthorized REST.`

This is a known transient issue with the Huawei REST API. The check makes up to three attempts and forces a fresh login before the second one. If the error persists, verify the API credentials and session timeout settings.


## Credits, License

* Authors: [Linuxfabrik GmbH, Zurich](https://www.linuxfabrik.ch)
* License: The Unlicense, see [LICENSE file](https://unlicense.org/).
