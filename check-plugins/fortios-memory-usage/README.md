# Check fortios-memory-usage


## Overview

Monitors memory utilization on FortiGate appliances running FortiOS via the REST API. First checks against the globally configured memory-use-threshold on the appliance, then falls back to command-line thresholds if no global configuration exists. Alerts when memory usage exceeds the configured thresholds.

**Important Notes:**

* FortiGate appliances running FortiOS with REST API access
* The globally configured `memory-use-threshold-green` takes precedence over `--warning`, and `memory-use-threshold-red` takes precedence over `--critical`

**Data Collection:**

* Queries the FortiOS REST API endpoint `/api/v2/monitor/system/resource/usage?resource=mem&interval=1-min` for the current memory usage
* Queries `/api/v2/cmdb/system/global` to read the appliance's globally configured `memory-use-threshold-green` (warning) and `memory-use-threshold-red` (critical); if present, these values override `--warning` and `--critical`
* Authentication uses a single API token (Token-based authentication)


## Fact Sheet

| Fact | Value |
|----|----|
| Check Plugin Download                 | <https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/fortios-memory-usage> |
| Nagios/Icinga Check Name              | `check_fortios_memory_usage` |
| Check Interval Recommendation         | Every minute |
| Can be called without parameters      | No (`--hostname` and `--password` are required) |
| Runs on                               | Cross-platform |
| Compiled for Windows                  | No (runs with Python interpreter) |


## Help

```text
usage: fortios-memory-usage [-h] [-V] [--always-ok] [-c CRIT] -H HOSTNAME
                            [--insecure] [--no-perfdata] [--no-proxy]
                            --password PASSWORD [--proxy PROXY]
                            [--timeout TIMEOUT] [-w WARN]

Monitors memory utilization on FortiGate appliances running FortiOS via the
REST API. First checks against the globally configured memory-use-threshold on
the appliance, then falls back to command-line thresholds if no global
configuration exists. Alerts when memory usage exceeds the configured
thresholds.

optional arguments:
  -h, --help            show this help message and exit
  -V, --version         show program's version number and exit
  --always-ok           Always returns OK.
  -c CRIT, --critical CRIT
                        CRIT threshold for memory usage in percent. The plugin
                        first checks against the globally configured `memory-
                        use-threshold-red` on the appliance; this value is
                        only used if no global threshold exists. Supports
                        Nagios ranges. A plain number alerts strictly above
                        that value. Default: 88
  -H HOSTNAME, --hostname HOSTNAME
                        FortiOS-based appliance address, optionally including
                        port. Example: `--hostname 192.168.1.1:443`.
  --insecure            This option explicitly allows insecure SSL
                        connections.
  --no-perfdata         Suppress the performance data section from the output.
                        The status message and the exit code are unaffected,
                        so alerting keeps working while trending data is
                        dropped.
  --no-proxy            Do not use a proxy, not even one the environment
                        names. Overrides `--proxy`.
  --password PASSWORD   FortiOS REST API single-use access token.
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
  -w WARN, --warning WARN
                        WARN threshold for memory usage in percent. The plugin
                        first checks against the globally configured `memory-
                        use-threshold-green` on the appliance; this value is
                        only used if no global threshold exists. Supports
                        Nagios ranges. A plain number alerts strictly above
                        that value. Default: 82

Documentation:
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/fortios-memory-usage/
```


## Usage Examples

```bash
./fortios-memory-usage --hostname=fortigate-cluster.linuxfabrik.io --password=mypass --warning=50 --critical=70
```

Output:

```text
1%
```


## States

`--warning` and `--critical` accept [Nagios ranges](../../THRESHOLDS.md). A plain number alerts strictly above the specified value. For example, `@10:20` alerts from 10 through 20 inclusive. An invalid range returns UNKNOWN. The comparisons below describe plain values.

* OK if memory usage is at or below the warning threshold.
* WARN if memory usage exceeds the warning threshold (appliance's `memory-use-threshold-green` or `--warning`, default: 82%).
* CRIT if memory usage exceeds the critical threshold (appliance's `memory-use-threshold-red` or `--critical`, default: 88%).
* `--always-ok` suppresses all alerts and always returns OK.


## Perfdata / Metrics

| Name | Type | Description |
|----|----|----|
| usage_percent | Percentage | Current memory usage of the FortiGate appliance. |


## Credits, License

* Authors: [Linuxfabrik GmbH, Zurich](https://www.linuxfabrik.ch)
* License: The Unlicense, see [LICENSE file](https://unlicense.org/).
