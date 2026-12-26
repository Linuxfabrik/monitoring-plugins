# Check huawei-dorado-storagepool


## Overview

Checks the health, running status and capacity usage of all storage pools on a Huawei OceanStor Dorado storage system via the REST API (`/storagepool` endpoint). Alerts when a pool reports a non-normal state, when its used capacity reaches the warning or critical threshold, and when it reaches the threshold the storage administrator configured on the appliance itself. Reports used, free and total capacity, the disk domain each pool belongs to, and the data reduction ratio the pool achieves. Supports extended reporting via `--lengthy`, and reporting the I/O counters via `--performance`.

**Important Notes:**

* Tested on Huawei OceanStor Dorado 8000 V6 6.1.0
* The usage percentage is the one the appliance itself computes, so the check alerts on the same number DeviceManager shows
* The API counts every capacity in 512-byte sectors; performance data is reported in bytes
* Create a read-only API user that can perform queries only
* The default session timeout period on the storage system is 20 minutes; `--cache-expire` defaults to 15 minutes to stay within that window

**Data Collection:**

* Queries the Huawei OceanStor Dorado REST API at `https://<ip>:<port>/deviceManager/rest/<deviceId>/storagepool`
* Walks the pool list page by page, so an array with more pools than fit in one response is still covered completely
* Authenticates via session tokens (iBaseToken + cookie), cached in a SQLite database to avoid repeated logins
* If the appliance rejects a request, the check logs in again and retries, up to three attempts one second apart


## Fact Sheet

| Fact | Value |
|----|----|
| Check Plugin Download                 | <https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/huawei-dorado-storagepool> |
| Nagios/Icinga Check Name              | `check_huawei_dorado_storagepool` |
| Check Interval Recommendation         | Every 5 minutes |
| Can be called without parameters      | No (`--device-id`, `--password`, `--url` and `--username` are required) |
| Runs on                               | Cross-platform |
| Compiled for Windows                  | No (runs with Python interpreter) |
| Uses State File                       | `$TEMP/linuxfabrik-monitoring-plugins-huawei-dorado.db` |


## Help

```text
usage: huawei-dorado-storagepool [-h] [-V] [--always-ok] [--brief]
                                 [--cache-expire CACHE_EXPIRE] [-c CRIT]
                                 [--critical-overprovisioning CRIT_OVERPROVISIONING]
                                 [--device-id DEVICE_ID]
                                 [--device-threshold-severity {ok,warn,crit,unknown}]
                                 [--ignore IGNORE] [--insecure] [--lengthy]
                                 [--match MATCH] [--no-insecure]
                                 [--no-match-severity {ok,warn,crit,unknown}]
                                 [--no-perfdata] [--no-proxy]
                                 [--password PASSWORD]
                                 [--password-file PASSWORD_FILE]
                                 [--performance] [--proxy PROXY]
                                 [--scope SCOPE] [--timeout TIMEOUT] -u URL
                                 --username USERNAME [-v] [-w WARN]
                                 [--warning-overprovisioning WARN_OVERPROVISIONING]

Checks the health, running status and capacity usage of all storage pools on a
Huawei OceanStor Dorado storage system via the REST API (/storagepool
endpoint). Alerts when a pool reports a non-normal state, when its used
capacity reaches the warning or critical threshold, and when it reaches the
threshold the storage administrator configured on the appliance itself.
Supports extended reporting via --lengthy, and reporting the I/O counters via
--performance.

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
  -c, --critical CRIT   CRIT threshold for the used capacity of a pool, as a
                        Nagios range in percent. Default: 95
  --critical-overprovisioning CRIT_OVERPROVISIONING
                        CRIT threshold for the overprovisioning of a pool, as
                        a Nagios range in percent of its total capacity that
                        is handed out to LUNs. Above 100 percent the pool is
                        thin provisioned, which is what thin provisioning is
                        for; what matters is how far the promise exceeds the
                        disks behind it. Off by default. Example: `--critical-
                        overprovisioning=300`
  --device-id DEVICE_ID
                        Huawei OceanStor Dorado API device ID. Optional: the
                        appliance reports its own at login, so this is only
                        needed to override that answer.
  --device-threshold-severity {ok,warn,crit,unknown}
                        State to report for a pool that reached the capacity
                        threshold configured on the appliance itself. That
                        threshold is what the storage administrator set in the
                        management GUI, so the check and the appliance agree
                        on when a pool is full instead of each having their
                        own opinion. A pool that carries no threshold is not
                        affected. Default: warn
  --ignore IGNORE       Skip storage pools. Any item matching this Python
                        regex will be ignored. Can be specified multiple
                        times. Example: `(?i)linuxfabrik` for a case-
                        insensitive match. The regex is anchored at the start
                        of the string (Python `re.match`) and is matched
                        against the pool identifier, the pool name and the
                        name of its disk domain, so prefix with `.*` to match
                        anywhere. Default: None
  --insecure            This option explicitly allows insecure SSL
                        connections.
  --lengthy             Extended reporting.
  --match MATCH         Limit to storage pools. Filter by this Python regular
                        expression. Case-sensitive by default; use `(?i)` for
                        case-insensitive matching. Can be specified multiple
                        times. If both `--match` and `--ignore` are given, an
                        item must match `--match` AND not match `--ignore` to
                        be reported (include first, exclude second). Examples:
                        `(?i)example` to match "example" regardless of case.
                        `^(?!.*example).*$` to match any string except
                        "example" (negative lookahead). The regex is anchored
                        at the start of the string (Python `re.match`) and is
                        matched against the pool identifier, the pool name and
                        the name of its disk domain, so prefix with `.*` to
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
  --performance         Additionally report the I/O counters of every storage
                        pool. Costs one API request per object, so a large
                        appliance may need a higher --timeout.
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
  -w, --warning WARN    WARN threshold for the used capacity of a pool, as a
                        Nagios range in percent. Default: 92
  --warning-overprovisioning WARN_OVERPROVISIONING
                        WARN threshold for the overprovisioning of a pool, as
                        a Nagios range in percent of its total capacity that
                        is handed out to LUNs. Above 100 percent the pool is
                        thin provisioned, which is what thin provisioning is
                        for; what matters is how far the promise exceeds the
                        disks behind it. Off by default. Example: `--warning-
                        overprovisioning=200`

Documentation:
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/huawei-dorado-storagepool/
```


## Usage Examples

```bash
./huawei-dorado-storagepool --url=https://oceanstor:8088 --device-id=123456789 --username=monitoring --password=linuxfabrik
```

Output:

```text
Everything is ok.

UUID  ! Name           ! Used     ! Total    ! Usage ! Overprov ! Health     ! Running     ! State
------+----------------+----------+----------+-------+----------+------------+-------------+------
216:0 ! StoragePool001 ! 303.3GiB ! 1.5TiB   ! 20%   ! 100%     ! Normal (1) ! Online (27) ! [OK]
216:1 ! StoragePool002 ! 37.9GiB  ! 758.3GiB ! 5%    ! 200%     ! Normal (1) ! Online (27) ! [OK]
```

`--lengthy` adds the disk domain, the fill threshold configured on the appliance and the data reduction ratio:

```bash
./huawei-dorado-storagepool --url=https://oceanstor:8088 --device-id=123456789 --username=monitoring --password=linuxfabrik --lengthy
```

Output:

```text
Everything is ok.

UUID  ! Name           ! Disk Domain   ! Used     ! Total    ! Usage ! Device Limit ! Overprov ! Reduction ! Health     ! Running     ! State
------+----------------+---------------+----------+----------+-------+--------------+----------+-----------+------------+-------------+------
216:0 ! StoragePool001 ! DiskDomain000 ! 303.3GiB ! 1.5TiB   ! 20%   ! 80%          ! 100%     ! 3.2:1     ! Normal (1) ! Online (27) ! [OK]
216:1 ! StoragePool002 ! DiskDomain000 ! 37.9GiB  ! 758.3GiB ! 5%    ! 80%          ! 200%     ! 3.2:1     ! Normal (1) ! Online (27) ! [OK]
```

Alert earlier than the defaults, and only on the pools of one disk domain:

```bash
./huawei-dorado-storagepool --url=https://oceanstor:8088 --device-id=123456789 --username=monitoring --password=linuxfabrik --warning=70 --critical=85 --match='.*DiskDomain000'
```


## States

* OK if all storage pools report normal health, are online, and their used capacity is below the thresholds.
* WARN if a pool reports a degraded health status, or one this check does not know.
* WARN if a pool is busy rather than online (pre-copy, rebuilding, balancing, initializing or deleting).
* `--device-threshold-severity` decides what a pool that reached the capacity threshold configured on the appliance itself reports (default: WARNING). That threshold is what the storage administrator set in the management GUI, so the check and the appliance agree on when a pool is full. A pool that carries no threshold is not affected.
* WARN or CRIT if a pool's overprovisioning reaches `--warning-overprovisioning` or `--critical-overprovisioning`, that is how much capacity it handed out to LUNs relative to the disks behind it. Both are off by default; above 100 percent a pool is thin provisioned, which is what thin provisioning is for.
* WARN if a pool's used capacity reaches `--warning` (default: 92%).
* CRIT if a pool reports health status "Faulty", "No Input", "Invalid" or "Offline".
* CRIT if a pool's running status is "Offline".
* CRIT if a pool's used capacity reaches `--critical` (default: 95%).
* WARN if the appliance reports more storage pools than the check reads in one run, because the list is then incomplete.
* UNKNOWN if the appliance lists no storage pools at all, which points at the query rather than at the array.
* UNKNOWN on invalid API responses or responses with error codes.
* `--match` limits the check to the pools whose identifier, name or disk domain matches the regex; `--no-match-severity` sets what to report when nothing matches (default: OK).
* `--always-ok` suppresses all alerts and always returns OK.


## Perfdata / Metrics

| Name | Type | Description |
|----|----|----|
| \<UUID\>\_data_reduction_ratio | Number | Space reduction the pool achieves, for example 3.2 for 3.2:1. |
| \<UUID\>\_free_capacity | Bytes | Free capacity of the pool. |
| \<UUID\>\_total_capacity | Bytes | Total capacity of the pool. |
| \<UUID\>\_lun_configured_capacity | Bytes | Capacity handed out to LUNs. Routinely exceeds the capacity the pool actually has. |
| \<UUID\>\_overprovisioning_percent | Percentage | Capacity handed out to LUNs, relative to the pool total. |
| \<UUID\>\_usage_percent | Percentage | Used capacity, as the appliance reports it. |
| \<UUID\>\_used_capacity | Bytes | Used capacity of the pool. |

A capacity the appliance does not track is reported as `-1` and left out of the performance data.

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
