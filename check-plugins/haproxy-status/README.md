# Check haproxy-status


## Overview

Monitors HAProxy performance and health via the stats endpoint. Reports frontend and backend session usage, request rates, response times, error rates, and server states. Alerts when session usage exceeds the configured thresholds or when backends/servers are in an unhealthy state. Supports extended reporting via `--lengthy`.

**Important Notes:**

* `--brief` keeps a row if its status, queue, session usage or rate raises an alert. Combine it with `--lengthy` to see the queue and rate limits on those rows.
* HAProxy with `stats enable` directive or Unix socket configured
* To use Unix socket access (the default), HAProxy must be configured with a `stats socket` directive in its `global` section:

    ```text
    global
        stats socket /run/haproxy.sock mode 600 level admin
    ```

* To use TCP/HTTP access, configure HAProxy with a `listen stats` section:

    ```text
    listen stats
        bind :9000
        mode http
        stats auth haproxy-stats:password
        stats enable
        stats hide-version
        stats realm HAProxy\ Statistics
        stats uri /server-status
    ```

* No authentication is needed for Unix socket access.

**Data Collection:**

* Connects to the HAProxy stats interface via a Unix domain socket (`unix:///run/haproxy.sock` by default) or HTTP(S) endpoint
* Parses the HAProxy CSV stats output for all frontends, backends, and servers
* Checks session usage against `--warning`/`--critical` thresholds (percentage of session limit)
* Checks queue usage and session rate against the same thresholds
* For HTTP access, supports Basic authentication: the user name goes into `--url` (`https://stats@webserver:8443/server-status`), the password into `/var/spool/icinga2/.haproxy` or the file given by `--password-file`, readable only by the monitoring user. A password in the URL works as well, but shows up in the monitoring configuration and in the process list.


## Fact Sheet

| Fact | Value |
|----|----|
| Check Plugin Download                 | <https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/haproxy-status> |
| Nagios/Icinga Check Name              | `check_haproxy_status` |
| Check Interval Recommendation         | Every minute |
| Can be called without parameters      | Yes |
| Runs on                               | Cross-platform |
| Compiled for Windows                  | No (runs with Python interpreter) |
| Requirements                          | HAProxy stats directive enabled (socket or HTTP) |


## Help

```text
usage: haproxy-status [-h] [-V] [--always-ok] [--brief] [-c CRIT]
                      [--ignore IGNORE] [--insecure] [--lengthy]
                      [--no-perfdata] [--no-proxy]
                      [--password-file PASSWORD_FILE] [--proxy PROXY]
                      [--timeout TIMEOUT] [-u URL] [-w WARN]

Monitors HAProxy performance and health via the stats endpoint. Reports
frontend and backend session usage, request rates, response times, error
rates, and server states. Alerts when session usage exceeds the configured
thresholds. Proxies, frontends, backends or individual servers can be filtered
out with --ignore (e.g. an on-demand certbot backend that is only UP during
cert renewal). For HTTP basic auth, the user name goes into the URL
(`https://stats@host/server-status`) and the password into the file given by
--password-file, which keeps it out of the configuration and the process list.
A password in the URL is used as well. The credentials are stripped from the
URL before the request is sent and carried in an `Authorization: Basic`
header, so they never reach the request line or any proxy access log. Supports
extended reporting via --lengthy.

options:
  -h, --help            show this help message and exit
  -V, --version         show program's version number and exit
  --always-ok           Always returns OK.
  --brief               Hide the rows that are within the thresholds and show
                        only those in a WARN or CRIT state. Perfdata and
                        alerting are unaffected: every item still emits
                        performance data and still drives the overall check
                        state, so this is safe to leave on.
  -c, --critical CRIT   CRIT threshold in percent. Default: >= 95
  --ignore IGNORE       Ignore proxies, frontends, backends or servers
                        matching this Python regular expression on the
                        combined `<proxy>/<svname>` identifier (where `svname`
                        is `FRONTEND`, `BACKEND` or an individual server
                        name). Case-sensitive by default; use `(?i)` for case-
                        insensitive matching. Can be specified multiple times.
                        Example: `--ignore="^certbot/"` to ignore everything
                        under the certbot proxy. Example:
                        `--ignore="(?i)^certbot/"` for a case-insensitive
                        match. Default: None
  --insecure            This option explicitly allows insecure SSL
                        connections.
  --lengthy             Extended reporting.
  --no-perfdata         Suppress the performance data section from the output.
                        The status message and the exit code are unaffected,
                        so alerting keeps working while trending data is
                        dropped.
  --no-proxy            Do not use a proxy, not even one the environment
                        names. Overrides `--proxy`.
  --password-file PASSWORD_FILE
                        Path to a file holding the HTTP basic auth password,
                        read from its first line, for a `--url` that names the
                        user but no password. Keeps the password out of the
                        process list, where a command-line argument is visible
                        to every user on the host. Without this parameter, the
                        plugin reads the default file if it exists. Keep the
                        file readable only by the monitoring user. Default:
                        /var/spool/icinga2/.haproxy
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
  --timeout TIMEOUT     Network timeout in seconds. Default: 3 (seconds)
  -u, --url URL         HAProxy stats URI. Accepts
                        `unix:///path/to/haproxy.sock` or an HTTP(S) URL. For
                        HTTP basic auth, put the user name into the URL and
                        the password into `--password-file`, or both into the
                        URL; the plugin strips them from the netloc before the
                        request is sent and carries them in an `Authorization:
                        Basic` header. Example:
                        `--url=https://webserver:8443/server-status`. Example:
                        `--url=https://stats@webserver:8443/server-status`.
                        Example: `--
                        url=https://stats:linuxfabrik@webserver:8443/server-
                        status`. Default: unix:///run/haproxy.sock
  -w, --warning WARN    WARN threshold in percent. Default: >= 80

Documentation:
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/haproxy-status/
```


## Usage Examples

```bash
./haproxy-status --url=http://haproxy-stats:linuxfabrik@webserver/server-status
```

Output:

```text
static static: DOWN, static BACKEND: DOWN, app app1: DOWN, app app2: DOWN, app app3: DOWN, app app4: DOWN, app BACKEND: DOWN

Proxy name ! Server name ! Sessions ! RqBytes  ! RspBytes ! Rsp5xx ! Rq/s ! Status
-----------+-------------+----------+----------+----------+--------+------+---------------
main       ! FRONTEND    ! 0/3000   ! 0.0B     ! 0.0B     ! 0      ! 0    ! OPEN
static     ! static      ! 0        ! 0.0B     ! 0.0B     ! 0      !      ! DOWN [WARNING]
static     ! BACKEND     ! 0/300    ! 0.0B     ! 0.0B     ! 0      !      ! DOWN [WARNING]
app        ! app1        ! 0        ! 0.0B     ! 0.0B     ! 0      !      ! DOWN [WARNING]
app        ! app2        ! 0        ! 0.0B     ! 0.0B     ! 0      !      ! DOWN [WARNING]
app        ! app3        ! 0        ! 0.0B     ! 0.0B     ! 0      !      ! DOWN [WARNING]
app        ! app4        ! 0        ! 0.0B     ! 0.0B     ! 0      !      ! DOWN [WARNING]
app        ! BACKEND     ! 0/300    ! 0.0B     ! 0.0B     ! 0      !      ! DOWN [WARNING]
stats      ! FRONTEND    ! 0/3000   ! 443.2KiB ! 8.6MiB   ! 733    ! 0    ! OPEN
stats      ! BACKEND     ! 0/300    ! 443.2KiB ! 8.6MiB   ! 733    !      ! UP
```

With `--lengthy`:

```text
static static: DOWN, static BACKEND: DOWN, app app1: DOWN, app app2: DOWN, app app3: DOWN, app app4: DOWN, app BACKEND: DOWN

Proxy name ! Server name ! Queued ! Sessions ! RqBytes  ! RspBytes ! RqLB ! Rate ! Rsp2xx ! Rsp4xx ! Rsp5xx ! Rq/s ! LastReq ! RqRspTime ! Status
-----------+-------------+--------+----------+----------+----------+------+------+--------+--------+--------+------+---------+-----------+---------------
main       ! FRONTEND    !        ! 0/3000   ! 0.0B     ! 0.0B     !      ! 0/0  ! 0      ! 0      ! 0      ! 0    !         !           ! OPEN
static     ! static      ! 0      ! 0        ! 0.0B     ! 0.0B     ! 0    ! 0    ! 0      ! 0      ! 0      !      !         ! 0         ! DOWN [WARNING]
static     ! BACKEND     ! 0      ! 0/300    ! 0.0B     ! 0.0B     ! 0    ! 0    ! 0      ! 0      ! 0      !      !         ! 0         ! DOWN [WARNING]
app        ! app1        ! 0      ! 0        ! 0.0B     ! 0.0B     ! 0    ! 0    ! 0      ! 0      ! 0      !      !         ! 0         ! DOWN [WARNING]
app        ! app2        ! 0      ! 0        ! 0.0B     ! 0.0B     ! 0    ! 0    ! 0      ! 0      ! 0      !      !         ! 0         ! DOWN [WARNING]
app        ! app3        ! 0      ! 0        ! 0.0B     ! 0.0B     ! 0    ! 0    ! 0      ! 0      ! 0      !      !         ! 0         ! DOWN [WARNING]
app        ! app4        ! 0      ! 0        ! 0.0B     ! 0.0B     ! 0    ! 0    ! 0      ! 0      ! 0      !      !         ! 0         ! DOWN [WARNING]
app        ! BACKEND     ! 0      ! 0/300    ! 0.0B     ! 0.0B     ! 0    ! 0    ! 0      ! 0      ! 0      !      !         ! 0         ! DOWN [WARNING]
stats      ! FRONTEND    !        ! 0/3000   ! 443.2KiB ! 8.6MiB   !      ! 0/0  ! 2397   ! 0      ! 733    ! 0    !         !           ! OPEN
stats      ! BACKEND     ! 0      ! 0/300    ! 443.2KiB ! 8.6MiB   ! 0    ! 0    ! 0      ! 0      ! 733    !      ! 3m 22s  ! 0         ! UP
```


## States

* OK if all backends/servers are UP or OPEN and all utilization metrics are below thresholds.
* WARN if any backend or server status is not in "OPEN", "UP", or "no check".
* WARN if queue, session, or rate utilization is >= `--warning` (default: 80%).
* CRIT if queue, session, or rate utilization is >= `--critical` (default: 95%).
* UNKNOWN if `--url` does not start with `http://`, `https://`, or `unix://`, or on malformed HAProxy stats output.
* `--always-ok` suppresses all alerts and always returns OK.


## Perfdata / Metrics

For each proxy+server combination, the following metrics are emitted (where applicable). See also the [HAProxy Management Guide](https://cbonte.github.io/haproxy-dconv/1.7/management.html) for details.

| Name | Type | Description |
|----|----|----|
| proxyname_servername_act | Number | Total number of active UP servers with a non-zero weight. |
| proxyname_servername_bck | Number | Total number of backup UP servers with a non-zero weight. |
| proxyname_servername_bin | Bytes | Total number of request bytes since process started. |
| proxyname_servername_bout | Bytes | Total number of response bytes since process started. |
| proxyname_servername_chkdown | Number | Total number of failed checks causing UP to DOWN transitions. |
| proxyname_servername_chkfail | Number | Total number of failed individual health checks. |
| proxyname_servername_cli_abrt | Number | Total number of requests/connections aborted by the client. |
| proxyname_servername_comp_byp | Bytes | Total bytes that bypassed HTTP compression. |
| proxyname_servername_comp_in | Bytes | Total bytes submitted to the HTTP compressor. |
| proxyname_servername_comp_out | Bytes | Total bytes emitted by the HTTP compressor. |
| proxyname_servername_comp_rsp | Number | Total HTTP responses that were compressed. |
| proxyname_servername_ctime | Number | Connection time in ms, averaged over 1024 last requests. |
| proxyname_servername_downtime | Seconds | Total time spent in DOWN state. |
| proxyname_servername_dreq | Number | Total number of denied requests. |
| proxyname_servername_dresp | Number | Total number of denied responses. |
| proxyname_servername_econ | Number | Total number of failed connections to server. |
| proxyname_servername_ereq | Number | Total number of invalid requests. |
| proxyname_servername_eresp | Number | Total number of invalid responses. |
| proxyname_servername_hanafail | Number | Total failed checks caused by an "on-error" directive. |
| proxyname_servername_hrsp_1xx | Number | Total HTTP responses with status 100-199. |
| proxyname_servername_hrsp_2xx | Number | Total HTTP responses with status 200-299. |
| proxyname_servername_hrsp_3xx | Number | Total HTTP responses with status 300-399. |
| proxyname_servername_hrsp_4xx | Number | Total HTTP responses with status 400-499. |
| proxyname_servername_hrsp_5xx | Number | Total HTTP responses with status 500-599. |
| proxyname_servername_hrsp_other | Number | Total HTTP responses with status <100 or >599. |
| proxyname_servername_last_chk | Seconds | Last health check contents or textual error. |
| proxyname_servername_lastchg | Seconds | Seconds since the last UP/DOWN transition. |
| proxyname_servername_lastsess | Seconds | How long ago traffic was last seen on this object. |
| proxyname_servername_lbtot | Number | Total requests routed by load balancing. |
| proxyname_servername_qcur | Number | Number of current queued connections. |
| proxyname_servername_qlimit | Number | Limit on the number of connections in queue. |
| proxyname_servername_qtime | Number | Queue time in ms, averaged over 1024 last requests. |
| proxyname_servername_rate | Number | Sessions processed over the last second. |
| proxyname_servername_rate_lim | Number | Session rate limit (frontend only). |
| proxyname_servername_req_rate | Number | HTTP requests processed over the last second. |
| proxyname_servername_req_tot | Number | Total HTTP requests processed. |
| proxyname_servername_rtime | Number | Server response time in ms, averaged over 1024 last requests. |
| proxyname_servername_scur | Number | Number of current sessions. |
| proxyname_servername_slim | Number | Session limit (maxconn/fullconn). |
| proxyname_servername_srv_abrt | Number | Total requests/connections aborted by the server. |
| proxyname_servername_stot | Number | Total number of sessions since process started. |
| proxyname_servername_tracked | Number | ID of the tracked server (for tracking). |
| proxyname_servername_ttime | Number | Total request+response time in ms, averaged over 1024 last requests. |
| proxyname_servername_weight | Number | Server's effective weight. |
| proxyname_servername_wredis | Number | Total server redispatches due to connection failures. |
| proxyname_servername_wretr | Number | Total server connection retries. |


## Credits, License

* Authors: [Linuxfabrik GmbH, Zurich](https://www.linuxfabrik.ch)
* License: The Unlicense, see [LICENSE file](https://unlicense.org/).
