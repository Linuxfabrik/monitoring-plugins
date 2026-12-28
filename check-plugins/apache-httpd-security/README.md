# Check apache-httpd-security


## Overview

Checks the local security posture of an Apache httpd installation: which modules the server has loaded, which account its worker processes run under, the ownership and permissions of the configuration files, the process ID file, the lock file directory and the core dump directory, how large a request the server accepts, how long it waits for a slow client, and whether it answers the TRACE method. Paths and accounts are read back from the running installation rather than from a configuration file, so a value left at a compiled-in default and a directive overridden further down the configuration are both reported as they actually take effect. The request limits are taken from the configuration files the server itself names, and where a directive is absent the value httpd falls back to is reported instead. Each finding maps to a copy-pasteable recommendation. Alerts when a module widens the attack surface without being needed, when the worker account is not a dedicated unprivileged system account, when a file or directory the server relies on can be modified by somebody other than root, when a request limit or a timeout is more permissive than recommended, or when TRACE is enabled. Individual checks can be excluded with --ignore. Requires root or sudo.

The checks follow the "Minimize Apache Modules", "Principles, Permissions, and Ownership", "Request Limits" and "Denial of Service Mitigations" chapters of the CIS Apache HTTP Server 2.4 Benchmark, plus its recommendation to disable the HTTP TRACE method.

**Important Notes:**

* The check is part of the Apache httpd and Apache apache2 Service Sets, where it runs through the `-sudo` check command. A host that has not deployed the sudoers file makes the service report UNKNOWN until it has.
* The shipped service template excludes the proxy and status module checks (`--ignore='Proxy modules' --ignore='Status module'`): the same Service Sets deploy the status check, which reads `mod_status`, and PHP-FPM is reached through `mod_proxy_fcgi`. Drop that default on a host where the modules are not wanted.
* Requires root or sudo. Both `httpd` and `apachectl` refuse to parse the configuration as an unprivileged account, because they create the runtime directory while doing so.
* The check re-parses the configuration from disk. A change that has been written but not reloaded is therefore reported as if it were already in force. The worker account is the exception: it is additionally compared against the accounts the running processes actually use.
* The module checks report what CIS recommends disabling. A module a site knowingly needs is excluded with `--ignore`, for example `--ignore='Status module'` on a host whose monitoring reads `mod_status`. `--match` and `--ignore` take the name from the `Check Name` column of the table, not a module or a file name, and match anywhere in it, so no anchors are needed. A filter that matches no check is reported rather than silently doing nothing. An excluded check keeps its row and reads `overridden [OK]` in the `State` column: it no longer drives the state or the recommendations, but the decision to live with it stays on the report instead of leaving a shorter table nobody revisits. `--match` selects what to look at and drops the rest silently, because it is a selection and not an override.
* A check that finds more than three modules names the first three and counts the rest. The `Detail` column carries the full list.
* The ownership and permission checks cover the configuration files the server itself reports reading, plus the runtime directories it resolves. They do not walk the whole installation tree, which would be both slow and unbounded.
* The benchmark treats the core dump, lock, process ID and scoreboard file checks as ones an auditor confirms rather than as fully automatable. This check does the legwork and reports what it found; the judgement stays with the operator.
* A scoreboard file that is not configured at all is compliant, and reported as such.
* The four request limits are reported whether or not the configuration sets them, because httpd enforces a value either way. An absent `LimitRequestLine`, `LimitRequestFields` or `LimitRequestFieldSize` leaves a compiled-in value the benchmark accepts, so those pass. An absent `LimitRequestBody` caps the request body at 1 GiB, which the benchmark does not accept, so a stock installation fails that one until the directive is written out. Such a value carries `(default)` in the result column.
* `LimitRequestBody` may also be set per virtual host, directory or location. Every value the configuration files carry is reported and judged, so a single permissive block is visible even when the server level is restrictive. Which block a value belongs to is not resolved; the recommendation names the value, and the operator knows where it lives.
* The timeouts are judged like the request limits: every value the configuration files carry counts, and an absent directive is judged by the value httpd falls back to. An absent `Timeout` is 60 seconds, which the benchmark does not accept, so a stock Red Hat installation fails that check until the directive is written out; Debian writes `Timeout 300`. The request header and body timeouts need `mod_reqtimeout`, whose defaults the benchmark accepts. `KeepAlive` and `MaxKeepAliveRequests` from the same chapter are not checked.
* `TraceEnable` is on unless the configuration turns it off, on the Red Hat and the Debian family alike. A virtual host that sets `TraceEnable on` answers TRACE for its own name even when the server level is off, so every value is judged.
* `LimitRequestBody` caps every upload the server accepts, and an upload rejected by it never reaches the application. A host that has to accept larger uploads raises the directive for the vhost or location in question and excludes this check with `--ignore='Request body limit'`, rather than lifting the limit everywhere.

### Data Collection

Three invocations of the Apache control binary per run, all of which only read: `-M` for the loaded modules, `-S` for the resolved runtime settings (server root, document root, process ID file, mutex mechanisms and directories, user and group with their numeric ids), and `-t -D DUMP_INCLUDES` for the list of configuration files. The paths that come out of these are then inspected with `stat`. `UID_MIN` is read from `/etc/login.defs`, and the running worker processes are enumerated via `psutil`. `sudo -l -U` says whether the worker account can take its privileges back. The core dump directory, the scoreboard file and the four request limits are the values the runtime dump does not resolve; they are read from the configuration files the server itself named. Nothing is stored between runs.

The binary is probed automatically: `httpd` first, which covers the Red Hat and SUSE families, then `apachectl`, which is the entry point on Debian and Ubuntu because `apache2` refuses to parse its own configuration without the variables from `/etc/apache2/envvars`. Use `--command` to point at a binary in a non-standard location.


## Fact Sheet

| Fact | Value |
|----|----|
| Check Plugin Download                 | <https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/apache-httpd-security> |
| Nagios/Icinga Check Name              | `check_apache_httpd_security` |
| Check Interval Recommendation         | Every day |
| Can be called without parameters      | Yes |
| Runs on                               | Linux |
| Compiled for Windows                  | No |
| Requirements                          | command-line tool `httpd` or `apachectl`; root or sudo |
| 3rd Party Python modules              | `psutil` |


## Help

```text
usage: apache-httpd-security [-h] [-V] [--always-ok] [--brief]
                             [--command COMMAND] [--ignore IGNORE]
                             [--match MATCH]
                             [--no-match-severity {ok,warn,crit,unknown}]
                             [--no-perfdata] [--severity {warn,crit}]
                             [--timeout TIMEOUT]

Checks the local security posture of an Apache httpd installation: which
modules the server has loaded, which account its worker processes run under,
the ownership and permissions of the configuration files, the process ID file,
the lock file directory and the core dump directory, how large a request the
server accepts, how long it waits for a slow client, and whether it answers
the TRACE method. Paths and accounts are read back from the running
installation rather than from a configuration file, so a value left at a
compiled-in default and a directive overridden further down the configuration
are both reported as they actually take effect. The request limits are taken
from the configuration files the server itself names, and where a directive is
absent the value httpd falls back to is reported instead. Each finding maps to
a copy-pasteable recommendation. Alerts when a module widens the attack
surface without being needed, when the worker account is not a dedicated
unprivileged system account, when a file or directory the server relies on can
be modified by somebody other than root, when a request limit or a timeout is
more permissive than recommended, or when TRACE is enabled. Individual checks
can be excluded with --ignore. Requires root or sudo.

options:
  -h, --help            show this help message and exit
  -V, --version         show program's version number and exit
  --always-ok           Always returns OK.
  --brief               Hide the rows that are within the thresholds and show
                        only those in a WARN or CRIT state. Perfdata and
                        alerting are unaffected: every item still emits
                        performance data and still drives the overall check
                        state, so this is safe to leave on.
  --command COMMAND     Path to the Apache httpd control binary. Probed
                        automatically if not given: `httpd` first, then
                        `apachectl`. Must resolve within a standard binary
                        directory (/bin, /opt, /sbin, /usr), and nobody but
                        root may be able to change it or a directory above it.
                        Example: `--command=/usr/sbin/httpd`
  --ignore IGNORE       Any check whose name matches this Python regex will be
                        dropped from the report. The name is the one in the
                        `Check Name` column of the table, not a module or a
                        file name, and it is matched anywhere in that name, so
                        the name as it stands is enough and needs no anchors.
                        A filter that matches no check is reported rather than
                        silently doing nothing. Use it for a finding the site
                        knowingly accepts, for example the status module on a
                        host whose monitoring reads it. Case-sensitive by
                        default; use `(?i)` for case-insensitive matching. Can
                        be specified multiple times. Example:
                        `--ignore='Status module'`
  --match MATCH         Only report the checks whose name matches this Python
                        regex. Filter by this Python regular expression. Case-
                        sensitive by default; use `(?i)` for case-insensitive
                        matching. Can be specified multiple times. If both
                        `--match` and `--ignore` are given, an item must match
                        `--match` AND not match `--ignore` to be reported
                        (include first, exclude second). Examples:
                        `(?i)example` to match "example" regardless of case.
                        `^(?!.*example).*$` to match any string except
                        "example" (negative lookahead).
  --no-match-severity {ok,warn,crit,unknown}
                        State to report when no item matches the filters and
                        nothing is checked. Default: ok
  --no-perfdata         Suppress the performance data section from the output.
                        The status message and the exit code are unaffected,
                        so alerting keeps working while trending data is
                        dropped.
  --severity {warn,crit}
                        State to report for a failed check. One of `warn` or
                        `crit`. Default: warn
  --timeout TIMEOUT     Network timeout in seconds. Default: 8 (seconds)

Documentation:
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/apache-httpd-security/
```


## Usage Examples

A stock installation, which loads every module the distribution packages:

```bash
sudo ./apache-httpd-security --brief
```

```text
10 of 28 checks failed.

Recommendations:
* WebDAV modules: Deactivate the `LoadModule` lines for `mod_dav`, `mod_dav_fs` and `mod_dav_lock`. Loaded: dav_fs_module, dav_lock_module, dav_module. Accepted here? Exclude it with --ignore='WebDAV modules'.
* Status module: Deactivate the `LoadModule` line for `mod_status` unless the module feeds your monitoring. Loaded: status_module. Accepted here? Exclude it with --ignore='Status module'.
* Autoindex module: Deactivate the `LoadModule` line for `mod_autoindex` so a directory without an index file stops listing its content. Loaded: autoindex_module. Accepted here? Exclude it with --ignore='Autoindex module'.
* Proxy modules: Deactivate the `LoadModule` lines for the `mod_proxy` family unless the host really is a reverse proxy. Loaded: proxy_ajp_module, proxy_balancer_module, proxy_connect_module, proxy_express_module, proxy_fcgi_module, proxy_fdpass_module, proxy_ftp_module, proxy_hcheck_module, proxy_http2_module, proxy_http_module, proxy_module, proxy_scgi_module, proxy_uwsgi_module, proxy_wstunnel_module. Accepted here? Exclude it with --ignore='Proxy modules'.
* User directories module: Deactivate the `LoadModule` line for `mod_userdir` so home directories stop being served. Loaded: userdir_module. Accepted here? Exclude it with --ignore='User directories module'.
* Info module: Deactivate the `LoadModule` line for `mod_info`; it exposes the whole configuration, including credentials of other modules. Loaded: info_module. Accepted here? Exclude it with --ignore='Info module'.
* Basic and digest auth: Deactivate the `LoadModule` lines for `mod_auth_basic` and `mod_auth_digest`. Loaded: auth_basic_module, auth_digest_module. Accepted here? Exclude it with --ignore='Basic and digest auth'.
* Request body limit: Set `LimitRequestBody 102400` in the server configuration and lower any block that overrides it with a larger value. The directive caps every upload the server accepts, so raise it deliberately for the vhost or directory that needs more instead of lifting it everywhere. Accepted here? Exclude it with --ignore='Request body limit'.
* Timeout: Set `Timeout 10` in the server configuration and lower any virtual host that overrides it with a larger value. Accepted here? Exclude it with --ignore='Timeout'.
* TRACE method: Set `TraceEnable off` in the server configuration and in every virtual host that sets it. Accepted here? Exclude it with --ignore='TRACE method'.

Check Name              ! Result                                              ! Detail                                                                                                 ! State
------------------------+-----------------------------------------------------+--------------------------------------------------------------------------------------------------------+----------
WebDAV modules          ! dav_fs_module, dav_lock_module and 1 more           ! Loaded, so part of the attack surface.                                                                 ! [WARNING]
Status module           ! status_module                                       ! Loaded, so part of the attack surface.                                                                 ! [WARNING]
Autoindex module        ! autoindex_module                                    ! Loaded, so part of the attack surface.                                                                 ! [WARNING]
Proxy modules           ! proxy_ajp_module, proxy_balancer_module and 12 more ! Loaded, so part of the attack surface.                                                                 ! [WARNING]
User directories module ! userdir_module                                      ! Loaded, so part of the attack surface.                                                                 ! [WARNING]
Info module             ! info_module                                         ! Loaded, so part of the attack surface.                                                                 ! [WARNING]
Basic and digest auth   ! auth_basic_module, auth_digest_module               ! Loaded, so part of the attack surface.                                                                 ! [WARNING]
Request body limit      ! 1073741824 (default)                                ! Above the recommended maximum of 102400.                                                               ! [WARNING]
Timeout                 ! 60s (default)                                       ! Above the recommended maximum of 10 seconds, which keeps a slow or idle client on a worker for longer. ! [WARNING]
TRACE method            ! on (default)                                        ! TRACE is answered with a copy of the request, cookies and other headers included.                      ! [WARNING]
```

The same host, ignoring the module a site knowingly runs:

```bash
sudo ./apache-httpd-security --brief --ignore='Status module'
```

```text
9 of 27 checks failed, 1 overridden.
```

A host whose worker account and runtime paths are wrong. The `Detail` column carries the reasoning:

```bash
sudo ./apache-httpd-security --brief --match='(Worker|Config|dump|Lock)'
```

```text
4 of 6 checks failed.

Recommendations:
* Worker account: Create a dedicated system account for the web server (`groupadd --system apache; useradd --system --gid=apache --shell=/sbin/nologin apache`) and point the `User` and `Group` directives at it. Accepted here? Exclude it with --ignore='Worker account'.
* Config other write: `chmod o-w /etc/httpd/conf.d/zz-bad.conf` (currently 0646) Accepted here? Exclude it with --ignore='Config other write'.
* Core dump directory: Move the core dump directory to a directory of its own, owned by root and outside the document root. Leave `/var/www/html` as it is, it holds the web content. Accepted here? Exclude it with --ignore='Core dump directory'.
* Lock file: Move the lock file to a directory of its own, owned by root and outside the document root. Leave `/tmp` as it is, other programs share it. Accepted here? Exclude it with --ignore='Lock file'.

Check Name          ! Result                    ! Detail                                                   ! State
--------------------+---------------------------+----------------------------------------------------------+----------
Worker account      ! nobody:nobody (uid 65534) ! `nobody` is a shared account; uid 65534 >= UID_MIN 1000. ! [WARNING]
Config other write  ! 1 of 16 files             ! 1 file writable by other.                                ! [WARNING]
Core dump directory ! /var/www/html             ! inside the document root.                                ! [WARNING]
Lock file           ! default in /tmp           ! writable beyond its owner (1777).                        ! [WARNING]
```

A hardened host:

```bash
sudo ./apache-httpd-security
```

```text
Everything is ok. All 28 checks passed.

Check Name               ! Result                                             ! Detail                                                   ! State
-------------------------+----------------------------------------------------+----------------------------------------------------------+------
Log config module        ! log_config_module loaded                           ! Request logging available.                               ! [OK]
WebDAV modules           ! WebDAV modules not loaded                          ! Not loaded, so not part of the attack surface.           ! [OK]
...
```


## States

* Returns OK if every check that could be carried out passed.
* Returns WARN (or CRIT with `--severity=crit`) if at least one check failed:
    * a module CIS recommends disabling is loaded, or the log config module is missing,
    * the worker account may run commands through `sudo`, which hands back the privileges the account exists to drop,
    * the worker account runs as root, is an account shared with other daemons (`daemon`, `nfsnobody`, `nobody`, `nogroup`), has a uid at or above `UID_MIN`, or a running process uses an account other than the configured one,
    * a configuration file is not owned by `root:root`, or is writable by other,
    * the core dump directory, the lock file directory, the process ID file directory or the scoreboard file directory sits inside the document root, is not owned by root, or is writable beyond its owner,
    * a request limit is above the value the benchmark recommends, or is zero, which lifts the limit for `LimitRequestBody` and `LimitRequestFields` and breaks every request for `LimitRequestLine` and `LimitRequestFieldSize`,
    * `Timeout` is above 10 seconds, `KeepAliveTimeout` above 15 seconds, the request header timeout above 40 seconds or the request body timeout above 20 seconds, a request timeout is 0, or `mod_reqtimeout` is not loaded,
    * `TraceEnable` is not `off`.
* Returns UNKNOWN if neither `httpd` nor `apachectl` is found, if the binary given via `--command` does not exist, resolves outside a standard binary directory (`/bin`, `/opt`, `/sbin`, `/usr`) or could be changed by anybody but root, or if the configuration does not parse, in which case the binary produces no output at all.
* A check that cannot be carried out, because a directory could not be read for example, is reported as not evaluated. It does not count towards the result and does not drive the state.
* A check `--ignore` excludes is reported as `overridden [OK]` and counted in the summary. It drives neither the state nor the recommendations.
* If `--match` and `--ignore` between them exclude every check, the plugin prints "Nothing checked." and returns the state given by `--no-match-severity` (OK by default).
* `--always-ok` masks a WARN or CRIT as OK.


## Perfdata / Metrics

| Name | Type | Description |
|------|------|-------------|
| apache_httpd_checks_evaluated | Number | Number of checks that could be carried out on this run. |
| apache_httpd_checks_failed | Number | Number of checks that failed. |
| apache_httpd_checks_overridden | Number | Number of checks `--ignore` excluded from the verdict. |
| apache_httpd_modules_loaded | Number | Total number of modules the server has loaded. |


## Troubleshooting

### `returned nothing ... The server configuration does not parse.`

The control binary exits without printing anything when the configuration test fails. Run `httpd -t` (or `apachectl -t` on Debian and Ubuntu) by hand to see the syntax error, fix it, and the check reports again. Note that the server keeps running on its last good configuration while this is the case, so the check failing here says nothing about availability.

### `Apache httpd does not seem to be installed`

Neither `httpd` nor `apachectl` was found in the `PATH` of the account running the check. On a host where the binary lives outside the usual locations, point at it with `--command=/path/to/httpd`.

### Every module check fires on a fresh installation

That is expected on the Red Hat family, which ships a `LoadModule` line for every module it packages. Work through the recommendations, or exclude the ones the host knowingly needs with `--ignore`. The Debian family ships a much smaller default set and starts from a better position.

### The status module check fires on a host you monitor

`mod_status` is what the `apache-httpd-status` check reads, so a host running that check will keep failing this one. Exclude it deliberately with `--ignore='Status module'`; the row stays on the report as `overridden [OK]`.

### `Request body limit` fires on a fresh installation

Expected. A configuration that never mentions `LimitRequestBody` does not leave the request body unlimited, it caps it at 1 GiB, which is far above the 102400 bytes the benchmark asks for. Write the directive out, at a value that covers the largest upload the site has to accept, and reload.

Note what the directive does before lowering it on a host that takes uploads: a request body above the limit is answered with `413 Request Entity Too Large` by httpd itself, so the application never sees the upload, and the application's own upload settings (`upload_max_filesize` and `post_max_size` in PHP, for example) never come into play. Raise the limit for the vhost, directory or location that needs it, and exclude this check with `--ignore='Request body limit'` on a host where a larger limit is deliberate.

### `Timeout` or `TRACE method` fires on a fresh installation

Expected on both the Red Hat and the Debian family. Neither ships `TraceEnable off`, and their `Timeout` (60 seconds when absent, 300 on Debian) is above the 10 seconds the benchmark asks for. Write both out at server level:

```text
Timeout 10
TraceEnable off
```

A lower `Timeout` also ends a backend request that takes longer, for an application reached through `mod_proxy` for example. Raise `ProxyTimeout` for that backend rather than the server-wide `Timeout`.

### The worker account check fires although the account is correct

Compare the numeric id with `UID_MIN` from `/etc/login.defs`. An account created as a regular user rather than as a system account gets an id at or above that boundary, which is what the check reports. Recreate it with `useradd --system`, or accept the finding deliberately with `--ignore`.


## Credits, License

* Authors: [Linuxfabrik GmbH, Zurich](https://www.linuxfabrik.ch)
* License: The Unlicense, see [LICENSE file](https://unlicense.org/).
