# Check collabora-stats

## Overview

Monitors a Collabora Online server (also CODE) through its metrics endpoint. Reports the open documents and their active views, and the memory all Collabora processes use against the limit Collabora sets for itself. Alerts when the memory usage exceeds the warning or critical threshold, when document processes crashed or were killed by the kernel's out-of-memory killer, or documents could not be loaded from the storage (WOPI host) or because of low local disk space, within the last `--lookback` seconds, and when Collabora cannot terminate a resource-consuming document. Requires the admin console credentials.

**Important Notes:**

* The metrics endpoint `/cool/getMetrics` requires the credentials of the admin console. Set them in `/etc/coolwsd/coolwsd.xml` (`admin_console.username` and `admin_console.password`), or store a hashed password with `sudo coolconfig set-admin-password --user=admin`, and restart Collabora. Write the password into the first line of `/var/spool/icinga2/.collabora`, owned by the monitoring user and readable only by it; the plugin reads it from there, which keeps it out of the process list. The username defaults to `admin`. Where the monitoring user has another home, for example `/var/lib/nagios` on Debian and Ubuntu, point `--password-file` there.
* Without the password file, the plugin sends no credentials, and Collabora answers with "Failed to authenticate." (UNKNOWN). This also applies to the check in the Collabora Online Service Set.
* Older Collabora releases serve the metrics only with `admin_console.enable` set to `true`, current ones regardless of this setting.
* Collabora logs every authenticated access to the metrics endpoint ("Metrics endpoint has been accessed by source IPAddress"), so a check every minute writes a log line every minute. Set `admin_console.logging.metrics_fetch` to `false` to silence it.
* Do not switch to `security.enable_metrics_unauthenticated` to save the credentials: the metrics list the file name and WOPI host of every open document, and a reverse proxy that forwards `/cool/` to Collabora publishes them to anyone.
* The memory limit is the one Collabora uses for itself: `memproportion` (default 80%) of the RAM, or of the cgroup memory limit where one is set. Once the processes use more than that, Collabora closes idle documents that are saved. Collabora counts the shared memory of the `forkit` process in full, so in a container with a tight cgroup limit the usage can exceed 100% while the server runs fine.
* Crashes, out-of-memory kills and failed document loads are counted within `--lookback` (default: 10 minutes), so that a single one keeps the check in WARN long enough for the retries of the monitoring server to reach a hard state. The perfdata count them within the same window.
* On the first run and after every restart of Collabora, which resets its counters, the check reports "Waiting for more data on crashes and errors". Memory, documents and stuck documents are evaluated on every run.
* The output never contains file names, users or WOPI hosts of the open documents.

**Data Collection:**

* Reads the metrics from `--url` (Prometheus text format).
* Keeps the counters of the runs within `--lookback` in a local SQLite database per `--url`.


## Fact Sheet

| Fact | Value |
|----|----|
| Check Plugin Download                 | <https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/collabora-stats> |
| Nagios/Icinga Check Name              | `check_collabora_stats` |
| Check Interval Recommendation         | Every minute |
| Can be called without parameters      | Yes (with the password in `/var/spool/icinga2/.collabora`) |
| Runs on                               | Cross-platform |
| Compiled for Windows                  | No (runs with Python interpreter) |
| Requirements                          | Collabora Online or CODE with admin console credentials |
| Uses State File                       | `$TEMP/linuxfabrik-monitoring-plugins-collabora-stats-<url>.db` |


## Help

```text
usage: collabora-stats [-h] [-V] [--always-ok] [-c CRIT] [--insecure]
                       [--lookback LOOKBACK] [--no-perfdata] [--no-proxy]
                       [-p PASSWORD] [--password-file PASSWORD_FILE]
                       [--proxy PROXY] [--timeout TIMEOUT] [-u URL]
                       [--username USERNAME] [-w WARN]

Monitors a Collabora Online server (also CODE) through its metrics endpoint.
Reports the open documents and their active views, and the memory all
Collabora processes use against the limit Collabora sets for itself. Alerts
when the memory usage exceeds the warning or critical threshold, when document
processes crashed or were killed by the kernel's out-of-memory killer, or
documents could not be loaded from the storage (WOPI host) or because of low
local disk space, within the last `--lookback` seconds, and when Collabora
cannot terminate a resource-consuming document. Requires the admin console
credentials.

options:
  -h, --help            show this help message and exit
  -V, --version         show program's version number and exit
  --always-ok           Always returns OK.
  -c, --critical CRIT   CRIT threshold for the memory all Collabora processes
                        use, in percent of the memory Collabora allows itself
                        (`memproportion` of the RAM or of the cgroup limit).
                        Supports Nagios ranges. Default: None
  --insecure            This option explicitly allows insecure SSL
                        connections.
  --lookback LOOKBACK   Crashes, out-of-memory kills and failed document loads
                        are counted within this window, so that a single one
                        keeps the check in WARN long enough for the retries to
                        reach a hard state. Time window in seconds to look
                        back over, ending at the moment of the run. Only what
                        falls within it is counted, so what is reported is how
                        often something happened lately rather than a total
                        that keeps growing for as long as the source is kept.
                        Example: `--lookback=3600`. Default: 600 (seconds)
  --no-perfdata         Suppress the performance data section from the output.
                        The status message and the exit code are unaffected,
                        so alerting keeps working while trending data is
                        dropped.
  --no-proxy            Do not use a proxy, not even one the environment
                        names. Overrides `--proxy`.
  -p, --password PASSWORD
                        Password of the Collabora admin console. Prefer
                        `--password-file`, which keeps the password out of the
                        process list.
  --password-file PASSWORD_FILE
                        Path to a file holding the admin console password,
                        read from its first line. Keeps the password out of
                        the process list, where a command-line argument is
                        visible to every user on the host. Takes precedence
                        over `--password`. Without this parameter, the plugin
                        reads the default file if it exists, and sends no
                        credentials otherwise. Keep the file readable only by
                        the monitoring user. Default:
                        /var/spool/icinga2/.collabora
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
  -u, --url URL         Collabora Online metrics endpoint. Example: `--
                        url=https://collabora.example.com:9980/cool/getMetrics
                        `. Default: http://localhost:9980/cool/getMetrics
  --username USERNAME   Username of the Collabora admin console
                        (`admin_console.username` in coolwsd.xml, or the user
                        given to `coolconfig set-admin-password`). Default:
                        admin
  -w, --warning WARN    WARN threshold for the memory all Collabora processes
                        use, in percent of the memory Collabora allows itself
                        (`memproportion` of the RAM or of the cgroup limit).
                        Supports Nagios ranges. Default: 90

Documentation:
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/collabora-stats/
```


## Usage Examples

```bash
./collabora-stats
```

Output:

```text
1 open document, 1 active view, 575.5MiB of 24.3GiB memory used (2.3%)

Memory: coolwsd 62.1MiB, forkit 478.6MiB, document processes 34.8MiB
4 spare document processes, 2 of 200K TCP connections
```

After a document process crashed:

```text
1 document process crashed or was aborted within the last 10m [WARNING]. 0 open documents, 0 active views, 544.0MiB of 24.3GiB memory used (2.2%)

Memory: coolwsd 62.6MiB, forkit 481.5MiB, document processes 0.0B
4 spare document processes, 1 of 200K TCP connections
```


## States

* OK if the memory usage is below the thresholds, and no crash, out-of-memory kill or failed document load happened within `--lookback`.
* OK with "Waiting for more data on crashes and errors" on the first run and after a restart of Collabora.
* WARN if the memory all Collabora processes use is >= `--warning` (default: 90%) of the limit Collabora sets for itself.
* CRIT if the memory usage is >= `--critical` (default: none).
* WARN if within `--lookback` (default: 10 minutes) a document process crashed or was aborted (SIGSEGV, SIGBUS, SIGABRT), or was killed by the kernel's out-of-memory killer.
* WARN if within `--lookback` a document could not be loaded from the storage (WOPI host), or because the local file system had 5 GB or less and 5% or less left.
* WARN if Collabora sent a resource-consuming document the signal to terminate, but the document process is still there. Collabora usually finishes it within seconds, so this only reaches a hard state when the process does not go away.
* WARN if the endpoint does not answer within `--timeout`.
* UNKNOWN on "Failed to authenticate.", if the endpoint refuses the connection or answers with an error or does not serve Collabora Online metrics, and on invalid command-line arguments.
* `--always-ok` suppresses all alerts and always returns OK.


## Perfdata / Metrics

| Name | Type | Description |
|----|----|----|
| connections_closed_bloated | Number | Connections Collabora closed within `--lookback` because they kept too much data buffered. Not reported by older Collabora releases. |
| documents | Number | Open documents (document processes assigned to a document). |
| documents_resource_consuming | Number | Idle documents above the memory or CPU limit of `per_document.cleanup`, which Collabora is about to terminate. |
| documents_unterminated | Number | Resource-consuming documents whose process did not end after the signal to terminate. |
| kit_crashes | Number | Document processes that ended with SIGSEGV, SIGBUS or SIGABRT within `--lookback`. Collabora sends SIGABRT itself as the first step of terminating a resource-consuming document. |
| kit_kills | Number | Document processes killed with SIGKILL within `--lookback`, other than by the out-of-memory killer, for example by an admin or by Collabora after a failed load. |
| kit_oom_kills | Number | Document processes killed by the kernel's out-of-memory killer within `--lookback`. |
| kits_lost | Number | Document processes Collabora lost track of and cleaned up within `--lookback`. |
| kits_spare | Number | Document processes started in advance and waiting for a document (`num_prespawn_children`). |
| memory_available | Bytes | The memory Collabora allows itself: `memproportion` of the RAM or of the cgroup limit. |
| memory_coolwsd | Bytes | Memory of the coolwsd process (PSS). |
| memory_forkit | Bytes | Memory of the forkit process (RSS), which includes what all document processes share. |
| memory_kits | Bytes | Memory the document processes changed (private dirty). |
| memory_usage | Percentage | `memory_used` in percent of `memory_available`. |
| memory_used | Bytes | Memory of all Collabora processes, as Collabora counts it: `memory_coolwsd` + `memory_forkit` + `memory_kits`. |
| storage_connection_errors | Number | Document downloads from the storage (WOPI GetFile) that failed within `--lookback`. |
| storage_space_low_errors | Number | Document downloads refused because of low local disk space within `--lookback`. |
| tcp_connections | Number | Open external TCP connections. |
| view_load_time | Seconds | Average load time of the views of the open documents. Missing when no document is open. |
| views_active | Number | Active views on all open documents. |


## Troubleshooting

### `Failed to authenticate.`

The endpoint wants the admin console credentials. Set `admin_console.username` and `admin_console.password` in `/etc/coolwsd/coolwsd.xml`, or run `sudo coolconfig set-admin-password --user=admin`, restart Collabora with `sudo systemctl restart coolwsd.service`, and write the password into the first line of `/var/spool/icinga2/.collabora` (or the file given in `--password-file`), readable by the monitoring user. Pass the username with `--username` if it is not `admin`. Collabora refuses every login while username or password are empty.

### `HTTP error "400 Bad Request" while fetching http://localhost:9980/cool/getMetrics`

Older Collabora releases answer the metrics endpoint with an empty 400 when the admin console is disabled. Set `admin_console.enable` to `true` in `/etc/coolwsd/coolwsd.xml` and restart Collabora.

### `TLS certificate verification failed for https://localhost:9980/cool/getMetrics`

Collabora serves TLS with a certificate the monitoring host does not trust, for example the self-signed one of CODE. Use `--insecure`, or, where a reverse proxy terminates TLS (`ssl.enable` false, `ssl.termination` true), query Collabora directly with `http://localhost:9980`.

### `URL error "[Errno 104] Connection reset by peer"`

Collabora speaks TLS on this port (`ssl.enable` true). Use `https://` in `--url`.

### `URL error "[Errno 111] Connection refused"`

Collabora is not running or listens on another port or address. Check `systemctl status coolwsd.service` and `net.listen` and `port` in `/etc/coolwsd/coolwsd.xml`.

### `Timeout after 3s while fetching http://localhost:9980/cool/getMetrics.`

Collabora accepts the connection, but does not answer. A Collabora with too little memory hangs in its start while it waits for its document processes. Check `systemctl status coolwsd.service` and the log, `/var/log/coolwsd.log` or `journalctl --unit=coolwsd.service`.

### `http://localhost:9980/cool/getMetrics does not serve Collabora Online metrics.`

Something else answers on that URL, or the answer is empty. Check host, port and path in `--url`.

### High memory usage

1. Compare `memory_used` and `memory_available` in the perfdata. `memory_available` is `memproportion` (default 80%) of the RAM, or of the cgroup limit of `coolwsd.service` or the container.
2. Once the usage exceeds the limit, Collabora closes idle documents that are saved, and users of these documents have to reopen them. Add memory, or lower the number of documents per server.
3. In a container with a tight cgroup limit, the usage can exceed 100% without any harm, because Collabora counts the memory all document processes share with `forkit` in full. Raise `--warning` there.

### Document processes crashed or were killed

1. Find the processes in the log: `grep --extended-regexp 'Child [0-9]+ was killed|segfaultcount' /var/log/coolwsd.log`, or the same in `journalctl --unit=coolwsd.service`.
2. Out-of-memory kills: `journalctl --dmesg --grep='Out of memory'`, and see "High memory usage".
3. Crashes that repeat with the same document point to a defect in Collabora; update Collabora and report the document to the vendor.

### Documents could not be loaded from the storage

Collabora could not download a document from the WOPI host, usually Nextcloud: the host answered with an error, redirected too often, or the file exceeded `storage.wopi.max_file_size`. The document does not open for the user. Look for `WOPI::GetFile` in the log and check whether the Collabora host reaches the Nextcloud host.

### Documents could not be loaded because of low local disk space

Collabora refuses to load documents when the file system of its jails (`child_root_path`, `/opt/cool/child-roots` on the packages) has 5 GB or less and 5% or less left, and the document does not open for the user. Check with `df --human-readable /opt/cool/child-roots` and free space.


## Credits, License

* Authors: [Linuxfabrik GmbH, Zurich](https://www.linuxfabrik.ch)
* License: The Unlicense, see [LICENSE file](https://unlicense.org/).
