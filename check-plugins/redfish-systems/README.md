# Check redfish-systems


## Overview

Checks the overall system health reported by a Redfish-compatible server via the Redfish API. Reports every system member with its identification (manufacturer, model, hostname, SKU, serial number), compute summary (processors, BIOS version, power state, indicator LED) and rolled-up health status, and alerts whenever any system's status leaves `OK`. Use `redfish-storage` for drive- and storage-controller-specific monitoring.

**Important Notes:**

* Tested on DELL iDRAC, HPE iLO 5 to 7 and DMTF Simulator
* A check usually completes within a few seconds, but a slow or retried request can exceed the short check timeout monitoring systems use by default (often 10 seconds). Give the check up to 60 seconds.
* This check runs with both HTTP and HTTPS. It uses GET requests only.
* No additional Python Redfish modules need to be installed.
* This check reports system-level (rolled-up) health only. For dedicated component monitoring use `redfish-storage`, `redfish-memory`, `redfish-processors`, `redfish-ethernetinterfaces`, `redfish-sensors`, `redfish-managers` or `redfish-firmwareinventory`.

**Data Collection:**

* Queries `/redfish/v1/Systems` to enumerate system members
* For each member, reads the identification, compute summary and rolled-up health status, and the causes the system gives for its health in `Status.Conditions`
* On HPE iLO, also reads the health per subsystem that the iLO web interface lists under "Subsystems and Devices" (BIOS/Hardware Health, Fans, Fan Redundancy, Liquid Cooling, Memory, Network, Power Supplies, Power Supply Redundancy, Processors, Smart Storage Energy Pack, Storage, Temperatures)
* On Dell iDRAC, also reads the rollup status per subsystem (Batteries, CMC, Cooling, CPUs, Current, Fans, IDSDM, IDSDM Redundancy, Intrusion, Licensing, Memory, Power Supplies, SD Card, Storage, System Event Log, Temperatures, Temperature Statistics, Voltages); "Error" counts as CRIT, "Degraded" as WARN
* Lists the subsystems that are not OK below a system health that is not OK
* `--ignore` takes a regular expression that is matched against the subsystem names and the condition messages
* Reads each collection in a single request via the Redfish `$expand` query where the controller supports it, otherwise falls back to one request per member
* Uses HTTP Basic authentication if `--username` and `--password` are provided
* Skips systems in "Absent" or "Disabled" state. Every other state is evaluated, including standby and offline ones and a missing state


## Fact Sheet

| Fact | Value |
|----|----|
| Check Plugin Download                 | <https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/redfish-systems> |
| Nagios/Icinga Check Name              | `check_redfish_systems` |
| Check Interval Recommendation         | Every 5 minutes |
| Can be called without parameters      | No (`--url` is required) |
| Runs on                               | Cross-platform |
| Compiled for Windows                  | No (runs with Python interpreter) |
| Uses State File                       | `$TEMP/linuxfabrik-monitoring-plugins-redfish.db` |


## Help

```text
usage: redfish-systems [-h] [-V] [--always-ok] [--brief]
                       [--cache-expire CACHE_EXPIRE] [--ignore IGNORE]
                       [--insecure] [--inventory] [--no-insecure]
                       [--no-perfdata] [--no-proxy] [--password PASSWORD]
                       [--proxy PROXY] [--retries RETRIES] [--timeout TIMEOUT]
                       --url URL [--username USERNAME] [--verbose]

Checks the overall system health reported by a Redfish-compatible server via
the Redfish API. Reports every system member with its identification
(manufacturer, model, hostname, SKU, serial number), compute summary
(processors, BIOS version, power state, indicator LED) and rolled-up health
status, and alerts whenever any system's status leaves `OK`. Lists the reasons
the controller gives for a health that is not OK: its status conditions and,
on HPE iLO and Dell iDRAC, the health per subsystem ("BIOS/Hardware Health",
"Network", "Power Supplies", ...), each of which can be ignored. Use
`redfish-storage` for drive- and storage-controller-specific monitoring.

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
                        cache expires, in minutes. Default: 5
  --ignore IGNORE       Ignore a reason for a system health that is not OK: a
                        subsystem (HPE iLO, Dell iDRAC) whose name, or a
                        status condition whose message, matches this Python
                        regular expression. Case-sensitive by default; use
                        `(?i)` for case-insensitive matching. Can be specified
                        multiple times. Example: `--ignore="^Network$"`.
  --insecure            This option explicitly allows insecure SSL
                        connections.
  --inventory           Output the parsed components as JSON on stdout and
                        exit OK, instead of running a health check. Use this
                        to collect a hardware inventory: the JSON is a single
                        object keyed by component type, so the output of
                        several Redfish checks can be merged into one
                        inventory document with `jq --slurp`.
  --no-insecure         Verify the TLS certificate against the system trust
                        store, overriding the insecure default of this check.
                        Use it once the endpoint presents a publicly trusted
                        certificate, or once its CA has been added to the
                        system trust store.
  --no-perfdata         Suppress the performance data section from the output.
                        The status message and the exit code are unaffected,
                        so alerting keeps working while trending data is
                        dropped.
  --no-proxy            Do not use a proxy, not even one the environment
                        names. Overrides `--proxy`.
  --password PASSWORD   Redfish API password.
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
  --retries RETRIES     Number of extra attempts if a request to the Redfish
                        API fails, before the check gives up. Helps against an
                        occasionally slow or flaky management controller.
                        Default: 3
  --timeout TIMEOUT     Network timeout in seconds. Default: 8 (seconds)
  --url URL             Redfish API URL.
  --username USERNAME   Redfish API username.
  --verbose             Makes this plugin verbose during the operation. Useful
                        for debugging and seeing what is going on under the
                        hood. For this check that also appends every Redfish
                        response it evaluated to its output, ready to be
                        attached to a bug report, and writes a trace of every
                        Redfish request, with timings, to linuxfabrik-
                        monitoring-plugins-redfish-trace.log below the
                        temporary directory. Unlike this check's output, the
                        trace survives a check that the monitoring server
                        terminates for exceeding its timeout, which is what
                        makes it useful against a slow management controller.
                        Passwords and session tokens are kept out of both. The
                        output grows with the responses, so keep this switched
                        on in a service definition only while chasing a
                        problem.

Documentation:
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/redfish-systems/
```


## Usage Examples

```bash
./redfish-systems --url=https://bmc --username=redfish-monitoring --password='linuxfabrik'
```

Output:

```text
Everything is ok. Checked system health on 1 member.

Member: Contoso 3500, HostName: web483, Processors: 2x Multi-Core Intel(R) Xeon(R) processor 7xxx Series (16 logical), BIOS: P79 v1.45 (12/06/2017), Power: On, LED: Off, SKU: 8675309, SerNo: 437XR1138R2
```

HPE iLO 5, with two subsystems not OK, one of them ignored:

```bash
./redfish-systems --url=https://bmc --username=redfish-monitoring --password='linuxfabrik' --ignore='^Network$'
```

Output:

```text
Checked system health on 1 member. There are warnings.

Member: HPE ProLiant DL360 Gen10, Processors: 1x Intel(R) Xeon(R) Gold 6244 CPU @ 3.60GHz, BIOS: U32 v2.32 (03/09/2020), Power: On, LED: Off, SKU: 867959-B21, SerNo: CZ00000000, Health: Warning [WARNING]
* BIOS/Hardware Health: Warning [WARNING]
* Network: Warning (ignored)
```


## States

* OK if every system reports a healthy rolled-up state.
* WARN if a system health or health rollup state is "Warning".
* CRIT if a system health or health rollup state is "Critical".
* A system whose health is explained by subsystems or conditions takes the state of the ones not matched by `--ignore`, never a worse one than its health. If all are ignored, the system is OK. A health worse than every subsystem and condition keeps its state.
* A subsystem that is not OK below a healthy system does not alert. iLO 5, for example, rates Network "Warning" for unconnected ports while the system is "OK".
* `--always-ok` suppresses all alerts and always returns OK.


## Perfdata / Metrics

There is no perfdata.


## Troubleshooting

### A subsystem is WARNING, but the server works as intended

The controller rates a subsystem "Degraded" for conditions an administrator may accept, such as unconnected network ports (HPE: Network), a POST message (HPE: BIOS/Hardware Health) or the licensing state (Dell: Licensing).

1. Check the subsystem in the web interface (HPE: Information > Overview > Subsystems and Devices and the Integrated Management Log, Dell: Dashboard and the Lifecycle Log).
2. If the condition is accepted, ignore the subsystem by its name, for example `--ignore='^Network$'`. A different subsystem that degrades later still alerts.

### System is WARNING or CRITICAL without a cause

`No cause given, see the BMC event log.`

The controller rates the system as a whole and reports no reason with it. The health rolls up storage, memory, processors, network, fans, power and temperatures.

1. Look at the health summary and the event log of the BMC (HPE: iLO Overview and Integrated Management Log, Dell: iDRAC Lifecycle Log).
2. Or run the matching check: [redfish-storage](https://linuxfabrik.github.io/monitoring-plugins/check-plugins/redfish-storage/), [redfish-memory](https://linuxfabrik.github.io/monitoring-plugins/check-plugins/redfish-memory/), [redfish-processors](https://linuxfabrik.github.io/monitoring-plugins/check-plugins/redfish-processors/), [redfish-ethernetinterfaces](https://linuxfabrik.github.io/monitoring-plugins/check-plugins/redfish-ethernetinterfaces/), [redfish-sensors](https://linuxfabrik.github.io/monitoring-plugins/check-plugins/redfish-sensors/), [redfish-logservices](https://linuxfabrik.github.io/monitoring-plugins/check-plugins/redfish-logservices/).


## For Maintainers

You don't need a physical server with a real BMC (the management controller that serves the Redfish API, e.g. HPE iLO or Dell iDRAC) to develop or test this plugin. The official DMTF Redfish mockup server serves a static, read-only Redfish tree (including a `Systems` collection) over plain HTTP, which is exactly what this GET-only plugin needs.

Run the mockup server and point the plugin at it, from the repository root:

```bash
podman run \
    --detach --rm \
    --name lfmp-redfish-mock \
    --publish 5000:8000 \
    docker.io/dmtf/redfish-mockup-server:latest
sleep 3
check-plugins/redfish-systems/redfish-systems --url=http://127.0.0.1:5000 --no-proxy
podman stop lfmp-redfish-mock
```

Use `http://127.0.0.1:5000` rather than `http://localhost:5000`, because `localhost` may resolve to IPv6 (`::1`) while the published container port is bound to IPv4.

The fixtures under [`unit-test/stdout/`](https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/redfish-systems/unit-test/stdout) are the output of `--verbose` runs, one file per scenario, with a `### GET <path>` block for every Redfish response the plugin evaluated. The test suite replays them instead of calling a controller, so the output a user attaches to a bug report becomes a new scenario as it is, whatever the number of members. To simulate a fault, copy a healthy scenario and edit the system's `Status.Health` to `Critical` or `Warning`. The offline test suite is run with `./run` from the `unit-test` directory.


## Credits, License

* Authors: [Linuxfabrik GmbH, Zurich](https://www.linuxfabrik.ch)
* License: The Unlicense, see [LICENSE file](https://unlicense.org/).
