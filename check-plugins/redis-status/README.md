# Check redis-status


## Overview

Monitors a Redis server via the `INFO` command, reporting memory usage, fragmentation ratio, keyspace hit rate, connected clients, replication status, and persistence state. Alerts on memory consumption, on memory the server holds beyond its data (fragmentation, client and replica buffers, Lua scripts) once it takes a relevant share of the memory, on replicas falling back to a full sync, and on OS-level misconfigurations such as overcommit and transparent huge pages.

**Important Notes:**

* Supports Redis 5.0.3 and newer
* Memory the server holds beyond its data counts once it reaches 100 MiB and 20% of `maxmemory` (of the system memory without `maxmemory`). Each finding names its most likely cause and what to do, see [Troubleshooting](#memory-the-server-holds-beyond-its-data).
* Requires the `redis-cli` command-line tool
* The `*_per_second` and `cpu_*` metrics are rates between two check runs, kept per server, so they appear from the second run on and are missing for one run after a restart of Redis
* `--verbose` appends the `INFO` answer below the result, one field per line

**Data Collection:**

* Executes `redis-cli info default` against the target Redis instance
* Connects via hostname/port (default: 127.0.0.1:6379) or Unix socket
* Supports authentication (username/password) and TLS connections, verified against the CA certificates of the system or the one given with `--cacert`
* Reads OS-level settings from `/proc/sys/vm/overcommit_memory`, `/sys/kernel/mm/transparent_hugepage/enabled`, `/proc/sys/net/core/somaxconn`, and `/proc/sys/net/ipv4/tcp_max_syn_backlog`


## Fact Sheet

| Fact | Value |
|----|----|
| Check Plugin Download                 | <https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/redis-status> |
| Nagios/Icinga Check Name              | `check_redis_status` |
| Check Interval Recommendation         | Every minute |
| Can be called without parameters      | Yes |
| Runs on                               | Linux |
| Compiled for Windows                  | No |
| Requirements                          | command-line tool `redis-cli` |
| Uses State File                       | `$TEMP/linuxfabrik-monitoring-plugins-redis-status.db` |


## Help

```text
usage: redis-status [-h] [-V] [--always-ok] [--cacert CACERT] [-c CRIT]
                    [-H HOSTNAME] [--ignore-maxmemory0] [--ignore-overcommit]
                    [--ignore-somaxconn] [--ignore-sync-partial-err]
                    [--ignore-thp] [--no-perfdata] [-p PASSWORD] [--port PORT]
                    [--socket SOCKET] [--timeout TIMEOUT] [--tls]
                    [--username USERNAME] [--verbose] [-w WARN]

Monitors a Redis server via the INFO command. Reports memory usage,
fragmentation ratio, keyspace hit rate, connected clients, replication status,
and persistence state. Alerts on memory consumption, on memory the server
holds beyond its data (fragmentation, client and replica buffers, Lua scripts)
once it takes a relevant share of the memory, on replicas falling back to a
full sync, and on OS-level misconfigurations such as overcommit and
transparent huge pages.

options:
  -h, --help            show this help message and exit
  -V, --version         show program's version number and exit
  --always-ok           Always returns OK.
  --cacert CACERT       CA certificate file to verify the server certificate
                        against, instead of the CA certificates the system
                        trusts. Requires `--tls`.
  -c, --critical CRIT   CRIT threshold for memory usage as a percentage.
                        Default: >= None
  -H, --hostname HOSTNAME
                        Redis server hostname. Default: 127.0.0.1
  --ignore-maxmemory0   Suppress the warning when Redis maxmemory is set to 0
                        (unlimited).
  --ignore-overcommit   Suppress the warning when vm.overcommit_memory is not
                        set to 1.
  --ignore-somaxconn    Suppress the warning when net.core.somaxconn is lower
                        than net.ipv4.tcp_max_syn_backlog.
  --ignore-sync-partial-err
                        Suppress the warning when replicas were denied a
                        partial resync since the last check and fell back to a
                        full sync.
  --ignore-thp          Suppress the warning about transparent huge pages
                        being set to "always".
  --no-perfdata         Suppress the performance data section from the output.
                        The status message and the exit code are unaffected,
                        so alerting keeps working while trending data is
                        dropped.
  -p, --password PASSWORD
                        Password for Redis server authentication.
  --port PORT           Redis server port. Default: 6379
  --socket SOCKET       Redis server Unix socket path. Overrides --hostname
                        and --port.
  --timeout TIMEOUT     Network timeout in seconds. Default: 8 (seconds)
  --tls                 Establish a secure TLS connection to Redis.
  --username USERNAME   Username for Redis server authentication.
  --verbose             Makes this plugin verbose during the operation. Useful
                        for debugging and seeing what is going on under the
                        hood.
  -w, --warning WARN    WARN threshold for memory usage as a percentage.
                        Default: >= 90

Documentation:
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/redis-status/
```


## Usage Examples

```bash
./redis-status \
    --ignore-maxmemory0 \
    --ignore-overcommit \
    --ignore-somaxconn \
    --ignore-sync-partial-err \
    --ignore-thp \
    --username=linus \
    --password=linuxfabrik
```

Output:

```text
Redis v8.2.12, standalone mode on 127.0.0.1:6379, up 18s, 21.2% memory usage (108.4MiB/512.0MiB,
354.6MiB peak, 364.8MiB RSS), maxmemory-policy=noeviction, 1 DB (db0) with 600000 keys, 0 evicted
keys, 0 expired keys, hit rate 0% (0 hits, 0 misses), vm.overcommit_memory is not set to 1, 256.4MiB
RSS beyond the data (mostly fragmentation, `CONFIG SET activedefrag yes` compacts it, builds against
the system jemalloc (Debian, Ubuntu) refuse that and need a restart) [WARNING]
```


## States

* OK if memory usage is below the warning threshold and no OS-level misconfigurations or memory findings are detected.
* WARN or CRIT if memory usage exceeds the configured thresholds (default: WARN >= 90%).
* WARN when `maxmemory` is set to 0 (unlimited), unless suppressed via `--ignore-maxmemory0`.
* WARN if the server holds memory beyond its data (RSS the data does not explain, client buffers, replica buffers, Lua scripts) of at least 100 MiB and 20% of `maxmemory`, or of the system memory without `maxmemory`.
* WARN if replicas were denied a partial resync since the previous check and had to fall back to a full sync, unless suppressed via `--ignore-sync-partial-err`. A denial before the previous check, still counted by the server until its restart, does not warn again.
* WARN on OS-level misconfigurations (`vm.overcommit_memory`, transparent huge pages, `somaxconn`), each individually suppressible.
* WARN if `redis-cli` cannot reach the server, or gets no answer within `--timeout`.
* UNKNOWN if the login fails, because `--password` is missing or Redis rejects the username or password.
* `--always-ok` suppresses all alerts and always returns OK.


## Perfdata / Metrics

Latest info can be found [here](https://redis.io/commands/INFO).

| Name | Type | Description |
|----|----|----|
| clients_blocked_clients | Number | Number of clients pending on a blocking call. |
| clients_connected_clients | Number | Number of client connections (excluding connections from replicas). |
| cpu_used_cpu_sys_children_percent | Percentage | System CPU consumed by child processes, in percent. |
| cpu_used_cpu_sys_percent | Percentage | System (kernel) CPU consumed by the server, in percent. |
| cpu_used_cpu_user_children_percent | Percentage | User CPU consumed by child processes, in percent. |
| cpu_used_cpu_user_percent | Percentage | User CPU consumed by the server, in percent. |
| db_count | Number | Number of Redis databases holding keys. |
| key_count | Number | Sum of all keys across all databases. |
| keyspace_DBNAME_avg_ttl | Seconds | Average TTL for keys in this database. |
| keyspace_DBNAME_expires | Number | Number of keys with an expiration in this database. |
| keyspace_DBNAME_keys | Number | Number of keys in this database. |
| keyspace_hit_rate | Percentage | Percentage of key lookups successfully returned since the server start. |
| mem_usage | Percentage | Memory usage relative to `maxmemory` (or total system memory if `maxmemory` is 0). |
| memory_maxmemory | Bytes | Configured maximum memory limit, 0 if unlimited. |
| memory_mem_fragmentation_ratio | Number | Ratio between `used_memory_rss` and `used_memory`. |
| memory_used_memory | Bytes | Total bytes allocated by Redis using its allocator. |
| memory_used_memory_lua | Bytes | Bytes used by the Lua engine. |
| memory_used_memory_rss | Bytes | Bytes allocated as seen by the OS (resident set size). |
| persistence_aof_current_rewrite_time_sec | Seconds | Duration of the on-going AOF rewrite, 0 if none is running. |
| persistence_rdb_changes_since_last_save | Number | Number of changes since the last dump. |
| persistence_rdb_current_bgsave_time_sec | Seconds | Duration of the on-going RDB save, 0 if none is running. |
| replication_connected_slaves | Number | Number of connected replicas. |
| replication_repl_backlog_histlen | Bytes | Size of the data in the replication backlog buffer. |
| replication_repl_backlog_size | Bytes | Total size of the replication backlog buffer. |
| server_uptime_in_seconds | Seconds | Number of seconds since Redis server start. |
| stats_evicted_keys_per_second | Number | Keys evicted per second because of the `maxmemory` limit. |
| stats_expired_keys_per_second | Number | Key expiration events per second. |
| stats_keyspace_hits_per_second | Number | Successful key lookups per second. |
| stats_keyspace_misses_per_second | Number | Failed key lookups per second. |
| stats_latest_fork_usec | Microseconds | Duration of the latest fork operation. |
| stats_rejected_connections_per_second | Number | Connections rejected per second because of the `maxclients` limit. |
| stats_sync_full_per_second | Number | Full resyncs with replicas per second. |
| stats_sync_partial_err_per_second | Number | Denied partial resync requests per second. |
| stats_sync_partial_ok_per_second | Number | Accepted partial resync requests per second. |
| stats_total_commands_processed_per_second | Number | Commands processed per second. |
| stats_total_connections_received_per_second | Number | Connections accepted per second. |
| stats_total_net_input_bytes_per_second | Bytes | Bytes read from the network per second. |
| stats_total_net_output_bytes_per_second | Bytes | Bytes written to the network per second. |


## Troubleshooting

### `Failed to authenticate`

`redis-cli` reports a refused login with exit code 0, so the plugin reads the answer. Redis requires a password (`requirepass` or an ACL user) and none was given: pass it with `--password`, and the account with `--username` if it is an ACL user. Redis rejected the credentials: check `--username` and `--password` against the `requirepass` or `user` line of the Redis configuration. The state is UNKNOWN, because the check cannot say anything about the server without logging in.

### `Invalid CA Certificate File/Directory`

`redis-cli` cannot read the file given with `--cacert`. Point `--cacert` at the CA certificate that signed the server certificate, readable by the user running the plugin, or leave it out if the server certificate comes from a CA the system trusts.

### `certificate verify failed`

The server certificate is not signed by a CA the system trusts, or not by the one given with `--cacert`. For a private CA, pass its certificate with `--cacert` or add it to the trust store of the system.

### `vm.overcommit_memory is not set to 1`

Run `sysctl -w vm.overcommit_memory=1`.

### `kernel transparent_hugepage is not set to "madvise"`

Run `echo madvise > /sys/kernel/mm/transparent_hugepage/enabled`.

### `net.core.somaxconn is lower than net.ipv4.tcp_max_syn_backlog`

`tcp_max_syn_backlog` represents the maximal number of connections in `SYN_RECV` queue. `somaxconn` represents the maximal size of `ESTABLISHED` queue and should be greater than `tcp_max_syn_backlog`, so do something like this: `sysctl -w net.core.somaxconn=1024; sysctl -w net.ipv4.tcp_max_syn_backlog=512`


### Replicas were denied a partial resync

`replicas were denied a partial resync since the last check and fell back to a full sync`

A replica lost its connection to this primary, asked to continue where it left off, and was refused. It then fetched a complete copy, which makes the primary fork and transfer a full dump. A single event after a network outage or a restart is harmless, the replication has recovered by the time the check reports it, and the next check is OK again. If it keeps coming back:

1. Look for the reason in the Redis log of the primary: `for lack of backlog` or `Replication ID mismatch`.
2. On `for lack of backlog`, the replication backlog is too small to cover the time a replica is away. Raise `repl-backlog-size` in `redis.conf` (the default is 1 MB), or at runtime with `redis-cli config set repl-backlog-size 64mb`.
3. On `Replication ID mismatch`, the primary changed its replication history, for example after a restart without persistence. Check why the primary restarted or lost its data.

### Memory the server holds beyond its data

`RSS beyond the data`, `client buffers use`, `replica buffers use`, `Lua scripts use`

The server holds memory that is not its data, and it takes at least 100 MiB and 20% of `maxmemory`. The finding names the most likely cause:

1. `mostly fragmentation`: deleted or shrunk keys left the allocator's pages half empty. `redis-cli config set activedefrag yes` compacts them at runtime, and `activedefrag yes` in the configuration keeps it that way. A server built against the system jemalloc (the Debian and Ubuntu packages) refuses this; there only a restart returns the memory.
2. `mostly pages the allocator keeps`: free pages and the allocator's own metadata, typically after a peak. `redis-cli memory purge` returns the free pages (Redis 6.0 and newer do this on their own after 10 seconds). The metadata only goes away with a restart.
3. `mostly memory outside the allocator`: memory of Lua scripts before Redis 7.4 or of modules. `redis-cli module list` shows the loaded modules.
4. `client buffers use`: normal clients hold large output or query buffers, typically a Pub/Sub subscriber that does not read fast enough or a client sending large pipelines. `redis-cli client list` shows them with a large `omem` or `qbuf`. These buffers count towards `maxmemory` and push out keys.
5. `replica buffers use`: a replica does not keep up and the primary buffers what it has not received yet. Compare `master_repl_offset` with the `offset` of each replica in `redis-cli info replication`, then check the network and the load of that replica.
6. `Lua scripts use`: the application generates a new script per call instead of passing the variable parts as `KEYS` and `ARGV`. Fix the application, `redis-cli script flush` empties the cache in the meantime.

## Credits, License

* Authors: [Linuxfabrik GmbH, Zurich](https://www.linuxfabrik.ch)
* License: The Unlicense, see [LICENSE file](https://unlicense.org/).
