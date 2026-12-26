# Check fortios-network-io


## Overview

Monitors network I/O and link states on all interfaces of FortiGate appliances running FortiOS via the REST API. Alerts only if bandwidth thresholds have been exceeded for a configurable number of consecutive check runs (default: 5), suppressing short spikes. Reports per-interface traffic counters and link status. Authentication uses a single API token (token-based authentication).

**Important Notes:**

* FortiGate appliances running FortiOS with REST API enabled

**Data Collection:**

* Queries the FortiOS REST API endpoint `/api/v2/monitor/system/interface/select` to fetch per-interface traffic counters, link state, speed, and duplex mode
* Uses SQLite state persistence between runs to calculate bandwidth deltas and to track link state changes
* On the first run, returns "Waiting for more data." until at least two measurements are available
* `--count=5` (the default) while checking every minute means the check uses a 5-minute sliding window for threshold evaluation


## Fact Sheet

| Fact | Value |
|----|----|
| Check Plugin Download                 | <https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/fortios-network-io> |
| Nagios/Icinga Check Name              | `check_fortios_network_io` |
| Check Interval Recommendation         | Every minute |
| Can be called without parameters      | No (`--hostname` and `--password` are required) |
| Runs on                               | Cross-platform |
| Compiled for Windows                  | No (runs with Python interpreter) |
| Handles Periods                       | Yes (values are averaged over `--count` measurements, default 5) |
| Uses State File                       | `$TEMP/linuxfabrik-monitoring-plugins-fortios-network-io.db` |


## Help

```text
usage: fortios-network-io [-h] [-V] [--always-ok] [--count COUNT] [-c CRIT] -H
                          HOSTNAME [--insecure] [--no-perfdata] [--no-proxy]
                          --password PASSWORD [--proxy PROXY]
                          [--timeout TIMEOUT] [-w WARN]

Monitors network I/O and link states on all interfaces of FortiGate appliances
running FortiOS via the REST API. Alerts only if bandwidth thresholds have
been exceeded for a configurable number of consecutive check runs (default:
5), suppressing short spikes. Reports per-interface traffic counters, error
rates, and link status.

optional arguments:
  -h, --help            show this help message and exit
  -V, --version         show program's version number and exit
  --always-ok           Always returns OK.
  --count COUNT         Number of consecutive checks the threshold must be
                        exceeded before alerting. Default: 5
  -c CRIT, --critical CRIT
                        CRIT threshold for link bandwidth saturation in bits
                        per second. Applied over the last `--count`
                        measurements. Supports Nagios ranges. A plain number
                        alerts at or above that value. Default: 900000000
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
                        WARN threshold for link bandwidth saturation in bits
                        per second. Applied over the last `--count`
                        measurements. Supports Nagios ranges. A plain number
                        alerts at or above that value. Default: 800000000

Documentation:
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/fortios-network-io/
```


## Usage Examples

```bash
./fortios-network-io --hostname=fortigate-cluster.linuxfabrik.io --password=mypass --count=5 --warning=800000000 --critical=900000000
```

Output (first run):

```text
Waiting for more data.
```

Output (subsequent runs):

```text
port8: 338.9KiB/33.4KiB bps (rx/tx, current).

interface   ! rx1bps   ! tx1bps  ! rx5bps   ! tx5bps
------------+----------+---------+----------+---------
mgmt1       ! 2.6KiB   ! 2.5KiB  ! 2.6KiB   ! 2.5KiB
modem       ! 0.0B     ! 0.0B    ! 0.0B     ! 0.0B
npu0_vlink0 ! 0.0B     ! 0.0B    ! 0.0B     ! 0.0B
npu1_vlink0 ! 0.0B     ! 0.0B    ! 0.0B     ! 0.0B
npu1_vlink1 ! 0.0B     ! 0.0B    ! 0.0B     ! 0.0B
port8       ! 338.9KiB ! 33.4KiB ! 334.0KiB ! 33.3KiB
```


## States

`--warning` and `--critical` accept [Nagios ranges](../../THRESHOLDS.md). A plain number alerts at or above the specified value. For example, `@10:20` alerts from 10 through 20 inclusive. An invalid range returns UNKNOWN. The comparisons below describe plain values.

* OK if all interfaces are below the warning threshold and no link state changes are detected.
* OK with "Waiting for more data." on the first run or when insufficient measurements are available.
* WARN if link state, speed rate, or duplex mode for an interface changes compared to the inventorized baseline.
* WARN if rx or tx bandwidth saturation (averaged over `--count` measurements) is >= `--warning` (default: 800000000 bps).
* CRIT if rx or tx bandwidth saturation (averaged over `--count` measurements) is >= `--critical` (default: 900000000 bps).
* `--always-ok` suppresses all alerts and always returns OK.


## Perfdata / Metrics

Depends on the interfaces present on your appliance. For each interface (e.g. `port8`):

| Name | Type | Description |
|----|----|----|
| `<interface>_rx1` | Bytes | Received bytes per second since the last check run. |
| `<interface>_rxn` | Bytes | Received bytes per second averaged over the last n check runs. |
| `<interface>_tx1` | Bytes | Sent bytes per second since the last check run. |
| `<interface>_txn` | Bytes | Sent bytes per second averaged over the last n check runs. |


## Troubleshooting

### `Waiting for more data.`

The check needs at least two measurements to calculate a delta. Wait for the next check interval.


## Credits, License

* Authors: [Linuxfabrik GmbH, Zurich](https://www.linuxfabrik.ch)
* License: The Unlicense, see [LICENSE file](https://unlicense.org/).
