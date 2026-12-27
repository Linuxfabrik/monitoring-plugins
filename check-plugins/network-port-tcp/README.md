# Check network-port-tcp


## Overview

Checks whether a TCP network port is reachable by establishing a connection to it, and measures how long that takes. Useful for monitoring service availability and latency from the network perspective. With `--connections`, it opens that many connections in a row, each from another source port, and counts the ones taking longer than `--slow-after`. This uncovers a network that delays only some of its connections, which a single connection misses most of the time. Alerts if the port is unreachable, and optionally if the number of slow connections exceeds `--warning` or `--critical`.

**Important Notes:**

* This check works with TCP connections only. UDP port responses depend on the target application (e.g. DNS or OpenVPN) and are not standardized like TCP.
* The plugin opens a connection and closes it again without talking to the service. Some services count that as a failed handshake. MariaDB and MySQL block a client host after `max_connect_errors` of them in a row (100 by default), which locks out the applications on the checking host. With `--connections` above 1, point the check at a port whose service does not mind, such as a web server, Redis or SSH on a host without fail2ban.
* With `--connections` above 1, the port has to accept connections faster than the plugin opens them. A service with a short listen backlog drops the excess, and those connections complete one second later on the retransmit and count as slow.
* A network that delays connections usually does so per flow, that is per combination of addresses and ports. Since every connection of a run uses another source port, 100 connections sample 100 flows. If 4 % of the flows are delayed, one connection per run hits one of them in 1 of 25 runs, while 100 connections hit at least two of them in 9 of 10 runs.

**Data Collection:**

* Resolves the hostname once, then opens the TCP connections one after the other and measures the time each one takes to get established (the TCP handshake, one network round trip)
* Stops at the first connection that fails, and opens no further connection once the run as a whole has taken longer than `--timeout`
* Supports both IPv4 (`tcp`) and IPv6 (`tcp6`) via the `--type` parameter


## Fact Sheet

| Fact | Value |
|----|----|
| Check Plugin Download                 | <https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/network-port-tcp> |
| Nagios/Icinga Check Name              | `check_network_port_tcp` |
| Check Interval Recommendation         | Every minute |
| Can be called without parameters      | Yes |
| Runs on                               | Cross-platform |
| Compiled for Windows                  | Yes |


## Help

```text
usage: network-port-tcp [-h] [-V] [--always-ok] [--connections CONNECTIONS]
                        [-c CRIT] [-H HOSTNAME] [--no-perfdata] [-p PORT]
                        [--portname PORTNAME] [--severity {warn,crit}]
                        [--slow-after SLOW_AFTER] [-t TIMEOUT]
                        [--type {tcp,tcp6}] [-w WARN]

Checks whether a TCP network port is reachable by establishing a connection to
it, and measures how long that takes. Useful for monitoring service
availability and latency from the network perspective. With --connections, it
opens that many connections in a row, each from another source port, and
counts the ones taking longer than --slow-after. This uncovers a network that
delays only some of its connections, which a single connection misses most of
the time. Alerts if the port is unreachable, and optionally if the number of
slow connections exceeds --warning or --critical.

options:
  -h, --help            show this help message and exit
  -V, --version         show program's version number and exit
  --always-ok           Always returns OK.
  --connections CONNECTIONS
                        Number of connections to open in a row, each from
                        another source port. Example: `--connections=100`.
                        Default: 1
  -c, --critical CRIT   CRIT threshold for the number of slow connections.
                        Supports Nagios ranges. Disabled by default.
  -H, --hostname HOSTNAME
                        Host or IP address to check. Default: localhost
  --no-perfdata         Suppress the performance data section from the output.
                        The status message and the exit code are unaffected,
                        so alerting keeps working while trending data is
                        dropped.
  -p, --port PORT       TCP port number to check. Default: 22
  --portname PORTNAME   Human-readable display name for the port in the output
                        message. Example: `--portname https`.
  --severity {warn,crit}
                        Severity for alerting. Default: warn
  --slow-after SLOW_AFTER
                        Time in milliseconds after which a connection counts
                        as slow. Default: 10
  -t, --timeout TIMEOUT
                        Network timeout in seconds. Applies to each
                        connection. With `--connections`, no further
                        connection is opened once the run as a whole has taken
                        this long. Default: 3
  --type {tcp,tcp6}     Connection type, "tcp" for IPv4 or "tcp6" for IPv6.
                        Default: tcp
  -w, --warning WARN    WARN threshold for the number of slow connections.
                        Supports Nagios ranges. Example: `--warning=1`.
                        Disabled by default.

Documentation:
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/network-port-tcp/
```


## Usage Examples

```bash
./network-port-tcp --hostname=www.linuxfabrik.ch --port=443 --portname=https --timeout=1.3 --severity=warn
```

Output:

```text
www.linuxfabrik.ch:https/tcp is reachable, connected in 11.82ms.
```

Sample 100 connections to a host on the same network and warn from two slow ones on:

```bash
./network-port-tcp --hostname=db01.example.com --port=6379 --portname=redis --connections=100 --slow-after=10 --warning=1
```

Output:

```text
db01.example.com:redis/tcp is reachable. 7 of 100 connections took longer than 10ms [WARNING], median 0.63ms, max 105.80ms.
```


## States

* OK if the port is reachable and the number of slow connections is within `--warning` and `--critical`.
* OK if the port is reachable and neither `--warning` nor `--critical` is given, however long the connections take.
* WARN if the number of connections taking longer than `--slow-after` is outside `--warning`. With `--warning=1`, two slow connections alert.
* CRIT if the number of connections taking longer than `--slow-after` is outside `--critical`.
* WARN (default) or CRIT (via `--severity`) if the port is unreachable: a connection is refused or runs into `--timeout`. With `--connections`, the first connection that fails decides.
* UNKNOWN if the connection cannot be initiated (e.g. DNS resolution failure).
* UNKNOWN on invalid parameters, such as `--connections=0` or a port outside 1 to 65535.
* `--always-ok` suppresses all alerts and always returns OK.


## Perfdata / Metrics

There is no perfdata while the port is unreachable from the first connection on.

| Name | Type | Description |
|----|----|----|
| connections | Number | Connections established in this run. Lower than `--connections` if the run was stopped early. |
| slow_connections | Number | Connections that took longer than `--slow-after`. |
| time_max | Milliseconds | Time the slowest connection took to get established. |
| time_median | Milliseconds | Median time the connections took to get established. |
| time_min | Milliseconds | Time the fastest connection took to get established. |


## Troubleshooting

### Slow connections

Some connections taking 10 to 100 times longer than the median, while the others stay fast, point to the network between the two hosts and not to the service behind the port: the plugin measures the TCP handshake, which the kernel of the target answers without the service being involved. Runbook:

1. **Find out which host is affected.** Run the same check between three hosts, in both directions. The host that appears in every slow pair is the one to look at. Two hosts cannot tell which of them it is.
2. **Rule out the listen backlog.** Slow connections that take almost exactly one second, or three, are retransmitted handshakes. On the target, `nstat -az TcpExtListenOverflows TcpExtListenDrops` counts them. Point the check at another port, or lower `--connections`.
3. **Look at the affected host.** Interface errors and drops (`ip -statistics link`), a full connection tracking table, CPU steal time. On a virtual machine with nothing to see inside, the cause is in the hypervisor or its virtual network, and it is a case for whoever runs it.
4. **Expect the application to suffer more than the numbers suggest.** A delayed connection stays delayed for all its packets. A request that sends a few hundred queries over one takes that many times the delay.

### `Stopped after N of M connections, as they took longer than 3s together.`

The run is limited to roughly `--timeout` in total, so that a slow network does not make the check itself time out. The connections made so far are evaluated as usual. Lower `--connections` or raise `--timeout` if that happens on a healthy network.


## Credits, License

* Authors: [Linuxfabrik GmbH, Zurich](https://www.linuxfabrik.ch)
* License: The Unlicense, see [LICENSE file](https://unlicense.org/).
