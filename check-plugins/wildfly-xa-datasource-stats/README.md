# Check wildfly-xa-datasource-stats


## Overview

Monitors XA datasource connection pool metrics on a WildFly/JBoss AS server via its HTTP-JSON based management API (JBossAS REST Management API). This approach requires no additional agents or WAR deployments like Jolokia. The plugin supports both standalone mode and domain mode. Reports active, available, and idle connections per datasource, including XA transaction counters.

**Important Notes:**

* Tested with WildFly 11 and WildFly 23+
* To enable database statistics:

    * Open the WildFly Admin Console
    * Go to Configuration > Subsystems > Datasources & Drivers > Datasources
    * Select your datasource
    * Click on View > Tab Attributes > Edit "Statistics Enabled"

**Data Collection:**

* Queries the WildFly management API at `/subsystem/datasources/xa-data-source/*/statistics/pool/` using the `read-resource` operation with runtime data
* Authenticates via HTTP Digest Auth (`--username`, `--password`)
* Specific datasources can be checked using `--datasource` (repeatable); if omitted, all XA datasources are checked
* The check detects if statistics are not enabled for a datasource and reports this accordingly


## Fact Sheet

| Fact | Value |
|----|----|
| Check Plugin Download                 | <https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/wildfly-xa-datasource-stats> |
| Nagios/Icinga Check Name              | `check_wildfly_xa_datasource_stats` |
| Check Interval Recommendation         | Every minute |
| Can be called without parameters      | No (`--username` and `--password` are required) |
| Runs on                               | Cross-platform |
| Compiled for Windows                  | No (runs with Python interpreter) |


## Help

```text
usage: wildfly-xa-datasource-stats [-h] [-V] [--always-ok] [--critical CRIT]
                                   [--datasource DATASOURCE] [--insecure]
                                   [--instance INSTANCE]
                                   [--mode {standalone,domain}]
                                   [--no-match-severity {ok,warn,crit,unknown}]
                                   [--no-perfdata] [--no-proxy] [--node NODE]
                                   -p PASSWORD [--proxy PROXY]
                                   [--timeout TIMEOUT] [--url URL] --username
                                   USERNAME [--warning WARN]

Monitors XA datasource connection pool metrics on a WildFly/JBoss AS server
via its HTTP management API. Reports active, available, and idle connections.
Alerts when pool usage exceeds the configured thresholds.

optional arguments:
  -h, --help            show this help message and exit
  -V, --version         show program's version number and exit
  --always-ok           Always returns OK.
  --critical CRIT       CRIT threshold in percent. Supports Nagios ranges. A
                        plain number alerts at or above that value. Default:
                        90
  --datasource DATASOURCE
                        XA datasource name to check. Can be specified multiple
                        times. If not specified, all XA datasources are
                        checked.
  --insecure            This option explicitly allows insecure SSL
                        connections.
  --instance INSTANCE   WildFly instance (server-config) to check when running
                        in domain mode.
  --mode {standalone,domain}
                        WildFly server mode. Default: standalone
  --no-match-severity {ok,warn,crit,unknown}
                        State to report when no item matches the filters and
                        nothing is checked. Default: ok
  --no-perfdata         Suppress the performance data section from the output.
                        The status message and the exit code are unaffected,
                        so alerting keeps working while trending data is
                        dropped.
  --no-proxy            Do not use a proxy, not even one the environment
                        names. Overrides `--proxy`.
  --node NODE           WildFly node (host) when running in domain mode.
  -p PASSWORD, --password PASSWORD
                        WildFly management API password.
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
  --url URL             WildFly management API URL. Default:
                        http://localhost:9990
  --username USERNAME   WildFly management API username. Default: wildfly-
                        monitoring
  --warning WARN        WARN threshold in percent. Supports Nagios ranges. A
                        plain number alerts at or above that value. Default:
                        80

Documentation:
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/wildfly-xa-datasource-stats/
```


## Usage Examples

Check all datasources:

```bash
./wildfly-xa-datasource-stats --username=wildfly-monitoring --password=password --url=http://wildfly:9990 --warning=80 --critical=90
```

Check specific datasources:

```bash
./wildfly-xa-datasource-stats --username=wildfly-monitoring --password=password --url=http://wildfly:9990 --warning=80 --critical=90 --datasource=MyFirstDS --datasource=MySecondDS
```

Output:

```text
MyFirstDS: 0.0% active used (0/20), 0.0% max used (0/20); Statistics are not enabled for data source MySecondDS
```


## States

`--warning` and `--critical` accept [Nagios ranges](../../THRESHOLDS.md). A plain number alerts at or above the specified value. For example, `@10:20` alerts from 10 through 20 inclusive. An invalid range returns UNKNOWN. The comparisons below describe plain values.

* OK if all connection pool usage percentages are below the warning threshold.
* WARN or CRIT if active or max-used connection pool percentage is >= `--warning` (default: 80) or >= `--critical` (default: 90).
* `--no-match-severity` sets the state reported when the filters match no datasource and nothing is checked (default: `ok`); set it to `warn`, `crit`, or `unknown` to alert on an empty selection (for example a filter typo or a missing datasource) instead of silently returning OK.
* `--always-ok` suppresses all alerts and always returns OK.


## Perfdata / Metrics

| Name | Type | Description |
|----|----|----|
| xa-ds-NAME-active | Number | Number of active connections (in use or available in the pool). |
| xa-ds-NAME-active-pct | Percentage | Active connections as percentage of available. |
| xa-ds-NAME-available | Number | Number of available connections in the pool. |
| xa-ds-NAME-blockingfailurecount | Number | Number of blocking failures. |
| xa-ds-NAME-createdcount | Number | Number of connections created. |
| xa-ds-NAME-destroyedcount | Number | Number of connections destroyed. |
| xa-ds-NAME-idlecount | Number | Number of idle connections. |
| xa-ds-NAME-inusecount | Number | Number of connections currently in use. |
| xa-ds-NAME-maxused | Number | Maximum number of connections used. |
| xa-ds-NAME-maxused-pct | Percentage | Max used connections as percentage of available. |
| xa-ds-NAME-maxwaitcount | Number | Maximum number of requests waiting for a connection simultaneously. |
| xa-ds-NAME-waitcount | Number | Number of requests that had to wait for a connection. |
| xa-ds-NAME-xacommitcount | Number | Number of XA commit operations. |
| xa-ds-NAME-xaendcount | Number | Number of XA end operations. |
| xa-ds-NAME-xaforgetcount | Number | Number of XA forget operations. |
| xa-ds-NAME-xapreparecount | Number | Number of XA prepare operations. |
| xa-ds-NAME-xarecovercount | Number | Number of XA recover operations. |
| xa-ds-NAME-xarollbackcount | Number | Number of XA rollback operations. |
| xa-ds-NAME-xastartcount | Number | Number of XA start operations. |

Also have a look at <https://access.redhat.com/documentation/en-us/jboss_enterprise_application_platform/6.2/html/administration_and_configuration_guide/datasource_statistics>.


## Credits, License

* Authors: [Linuxfabrik GmbH, Zurich](https://www.linuxfabrik.ch)
* License: The Unlicense, see [LICENSE file](https://unlicense.org/).
