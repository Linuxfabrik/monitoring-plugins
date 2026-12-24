# Check nginx-security


## Overview

Checks the local security posture of an NGINX installation: which dynamic modules it loads, which account its worker processes run under, whether that account can be logged into, the ownership and permissions of the configuration directory and the process ID file, how large a request body the server accepts, how long it waits for a slow client, whether it lists directories, and whether it logs requests and errors. Every path is taken from the values the binary itself reports, so a setting left at its compiled-in default is checked just like one written into the configuration. Each finding maps to a copy-pasteable recommendation. Alerts when a dynamic module widens the attack surface without being needed, when the worker account is privileged or can be logged into, when a file the server relies on is readable or writable beyond root, when the request body size is left unlimited or at the built-in default, when a client timeout is longer than recommended, when a block lists directory content, or when requests or errors go unlogged. Individual checks can be excluded with --ignore. Requires root or sudo.

The checks follow the "Minimize NGINX Modules", "Permissions and Ownership" and "Request Limits" controls of the CIS NGINX Benchmark, plus its timeouts for keep-alive connections, for sending a response and for reading the request header and body, and its access and error logging recommendations.

**Important Notes:**

* The check is part of the Nginx Service Set, where it runs through the `-sudo` check command. A host that has not deployed the sudoers file makes the service report UNKNOWN until it has.
* Requires root or sudo. `nginx -T` creates the runtime directory while parsing, which an unprivileged account may not do, and the shadow database is unreadable without it.
* The check re-parses the configuration from disk. A change that has been written but not reloaded is therefore reported as if it were already in force. The worker account is the exception: it is additionally compared against the accounts the running processes actually use.
* **The configuration tree check fails on a stock installation by design.** The distributions ship `0644` for files and `0755` for directories, and the benchmark's hardening target is `0640` and `0750`, so world-readable is a finding. World-writable and world-readable are reported apart, because only the first is a defect on any system. Exclude the check with `--ignore='Config tree access'` if the site accepts the distribution default.
* A web server running in a container shows up in the host's process list under a mapped user id. Only processes sharing this host's mount namespace are counted, so a containerised NGINX does not make the host's check report a stray account.
* Whether a loaded dynamic module is really needed is a judgement only the operator can make. The check lists what is loaded and leaves the decision; `--ignore='Dynamic modules'` records that it has been made. `--match` and `--ignore` take the name from the `Check Name` column of the table, not a module or a file name, and match anywhere in it, so no anchors are needed. A filter that matches no check is reported rather than silently doing nothing. An excluded check keeps its row and reads `overridden [OK]` in the `State` column: it no longer drives the state or the recommendations, but the decision to live with it stays on the report. `--match` selects what to look at and drops the rest silently, because it is a selection and not an override.
* **The request body check fails on a stock installation by design.** A configuration that never mentions `client_max_body_size` does not leave the body unlimited, it caps it at 1 MiB, which is small enough to reject an ordinary file upload with a `413` that names no cause. The benchmark asks for the limit to be written out, at a value the site has decided on. Such a value carries `(default)` in the result column.
* Every `client_max_body_size` the configuration sets is reported, whatever block it sits in, so a permissive `location` is visible even when the `http` block is restrictive. Which block a value belongs to is not resolved. The benchmark names no upper bound, because how large a request an application has to accept is an application question; only a `0`, which removes the limit entirely, is reported as a finding.

* **The timeout checks fail on a stock installation by design.** NGINX waits 60 seconds for a client header, a client body and between two writes of a response when nothing says otherwise, and the distributions ship `keepalive_timeout 65`. The benchmark asks for at most 10 seconds for `keepalive_timeout` and `send_timeout`, neither of them 0, and gives 10 to 20 seconds as the example for `client_header_timeout` and `client_body_timeout`, of which the check takes the upper end. Every value the configuration sets is judged, as with `client_max_body_size`.
* `autoindex` is compiled into every NGINX package, so the check looks at what the configuration does with it: `autoindex on` anywhere is a finding.
* `access_log off` is a finding outside a `location` only. The benchmark accepts it for a `location` that serves something nobody needs a record of, such as `/favicon.ico`. `nginx -T` prints every included file on its own, so a `server` block in `conf.d` is reported as `server` rather than `http > server`.
* An error log that goes to `/dev/null` or is limited to `crit`, `alert` or `emerg` is a finding, as the benchmark asks. `debug` is one only on a binary built with `--with-debug`, because only such a binary writes the debug messages, every request header with its cookies among them. The Rocky 9 package is such a build.
* TRACE needs no check: NGINX answers it with `405 Not Allowed` itself, whatever the configuration says.

### Data Collection

Two invocations of the NGINX binary per run, both of which only read: `-V` for the compile-time paths and accounts (prefix, configuration path, process ID path, user, group, modules path), which is what every setting the configuration leaves out falls back to, and `-T` for the fully parsed configuration including every included file behind its own marker. The configuration directory is then walked and inspected with `stat`, as is the process ID file. `UID_MIN` comes from `/etc/login.defs`, the account's shell and groups from the local user database, its lock state from `/etc/shadow`, the running worker processes from `psutil`, and whether the account can use `sudo` from `sudo -l -U`. Nothing is stored between runs.

Symbolic links are followed, the way the benchmark's own audit does. A configuration directory that links to a modules directory elsewhere is therefore reported with the permissions of the target, which is what actually applies.


## Fact Sheet

| Fact | Value |
|----|----|
| Check Plugin Download                 | <https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/nginx-security> |
| Nagios/Icinga Check Name              | `check_nginx_security` |
| Check Interval Recommendation         | Every day |
| Can be called without parameters      | Yes |
| Runs on                               | Linux |
| Compiled for Windows                  | No |
| Requirements                          | command-line tool `nginx`; root or sudo |
| 3rd Party Python modules              | `psutil` |


## Help

```text
usage: nginx-security [-h] [-V] [--always-ok] [--brief] [--command COMMAND]
                      [--ignore IGNORE] [--match MATCH]
                      [--nginx-account NGINX_ACCOUNT]
                      [--no-match-severity {ok,warn,crit,unknown}]
                      [--no-perfdata] [--severity {warn,crit}]
                      [--timeout TIMEOUT]

Checks the local security posture of an NGINX installation: which dynamic
modules it loads, which account its worker processes run under, whether that
account can be logged into, the ownership and permissions of the configuration
directory and the process ID file, how large a request body the server
accepts, how long it waits for a slow client, whether it lists directories,
and whether it logs requests and errors. Every path is taken from the values
the binary itself reports, so a setting left at its compiled-in default is
checked just like one written into the configuration. Each finding maps to a
copy-pasteable recommendation. Alerts when a dynamic module widens the attack
surface without being needed, when the worker account is privileged or can be
logged into, when a file the server relies on is readable or writable beyond
root, when the request body size is left unlimited or at the built-in default,
when a client timeout is longer than recommended, when a block lists directory
content, or when requests or errors go unlogged. Individual checks can be
excluded with --ignore. Requires root or sudo.

options:
  -h, --help            show this help message and exit
  -V, --version         show program's version number and exit
  --always-ok           Always returns OK.
  --brief               Hide the rows that are within the thresholds and show
                        only those in a WARN or CRIT state. Perfdata and
                        alerting are unaffected: every item still emits
                        performance data and still drives the overall check
                        state, so this is safe to leave on.
  --command COMMAND     Path to the NGINX binary. Probed automatically in the
                        PATH if not given. Must resolve within a standard
                        binary directory (/bin, /opt, /sbin, /usr), and nobody
                        but root may be able to change it or a directory above
                        it. Example: `--command=/usr/local/nginx/sbin/nginx`
  --ignore IGNORE       Any check whose name matches this Python regex will be
                        dropped from the report. The name is the one in the
                        `Check Name` column of the table, not a module or a
                        file name, and it is matched anywhere in that name, so
                        the name as it stands is enough and needs no anchors.
                        A filter that matches no check is reported rather than
                        silently doing nothing. Use it for a finding the site
                        knowingly accepts, for example a dynamic module the
                        service needs. Case-sensitive by default; use `(?i)`
                        for case-insensitive matching. Can be specified
                        multiple times. Example: `--ignore='Dynamic modules'`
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
  --nginx-account NGINX_ACCOUNT
                        Check this worker account instead of the NGINX user
                        directive or compiled default. It must match a running
                        NGINX process. Example: `--nginx-account=www-data`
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
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/nginx-security/
```


## Usage Examples

When systemd starts NGINX with `User=www-data`, the configuration may have no `user` directive. Use the service account for the worker, shell, password lock and sudo checks. This overrides both the directive and the compiled account without changing NGINX.

```bash
sudo ./nginx-security --nginx-account=www-data
```

A stock installation. The account side is clean out of the box, the configuration tree carries the distribution defaults, and neither the request body limit nor the client timeouts are written out:

```bash
sudo ./nginx-security
```

```text
6 of 16 checks failed.

Recommendations:
* Config tree access: `chmod o= /etc/nginx /etc/nginx/conf.d /etc/nginx/conf.d/default.conf /etc/nginx/fastcgi_params /etc/nginx/mime.types /etc/nginx/modules /etc/nginx/nginx.conf /etc/nginx/scgi_params /etc/nginx/uwsgi_params` (currently /etc/nginx (0755), /etc/nginx/conf.d (0755), /etc/nginx/conf.d/default.conf (0644), /etc/nginx/fastcgi_params (0644), /etc/nginx/mime.types (0644), /etc/nginx/modules (0755), /etc/nginx/nginx.conf (0644), /etc/nginx/scgi_params (0644), /etc/nginx/uwsgi_params (0644)) Accepted here? Exclude it with --ignore='Config tree access'.
* Request body limit: Set `client_max_body_size` in the `http` block to the largest request the site has to accept, and raise it in the `location` blocks that take uploads. Accepted here? Exclude it with --ignore='Request body limit'.
* Client header timeout: Set `client_header_timeout 20s;` in the `http` block and lower any block that overrides it with a larger value. Accepted here? Exclude it with --ignore='Client header timeout'.
* Client body timeout: Set `client_body_timeout 20s;` in the `http` block and lower any block that overrides it with a larger value. Accepted here? Exclude it with --ignore='Client body timeout'.
* Keepalive timeout: Set `keepalive_timeout 10s;` in the `http` block and lower any block that overrides it with a larger value. Accepted here? Exclude it with --ignore='Keepalive timeout'.
* Send timeout: Set `send_timeout 10s;` in the `http` block and lower any block that overrides it with a larger value. Accepted here? Exclude it with --ignore='Send timeout'.

Check Name            ! Result                          ! Detail                                                                        ! State
----------------------+---------------------------------+-------------------------------------------------------------------------------+----------
Dynamic modules       ! none loaded                     ! No dynamic module adds to the attack surface.                                 ! [OK]
Worker account        ! nginx (uid 101)                 ! Not root, uid below UID_MIN, no privileged group, not a known shared account. ! [OK]
Account shell         ! nginx: `/bin/false`             ! A shell that exits instead of opening a session.                              ! [OK]
Account locked        ! nginx: locked                   ! The password is locked.                                                       ! [OK]
Account sudo          ! nginx: no sudo rules            ! Cannot take privileges back through sudo.                                     ! [OK]
Config tree owner     ! 9 paths                         ! Everything belongs to `root:root`.                                            ! [OK]
Config tree access    ! 9 of 9 paths                    ! 9 paths readable by other.                                                    ! [WARNING]
Pid file              ! /run/nginx.pid (0644)           ! Owned by `root:root` and not writable by others.                              ! [OK]
Request body limit    ! 1m (default)                    ! Not configured, so the built-in default applies everywhere.                   ! [WARNING]
Client header timeout ! 60s (default)                   ! Above the recommended maximum of 20 seconds.                                  ! [WARNING]
Client body timeout   ! 60s (default)                   ! Above the recommended maximum of 20 seconds.                                  ! [WARNING]
Keepalive timeout     ! 65s                             ! Above the recommended maximum of 10 seconds.                                  ! [WARNING]
Send timeout          ! 60s (default)                   ! Above the recommended maximum of 10 seconds.                                  ! [WARNING]
Autoindex             ! off                             ! No block lists directory content.                                             ! [OK]
Access log            ! on                              ! Requests are logged.                                                          ! [OK]
Error log             ! /var/log/nginx/error.log notice ! Errors are logged.                                                            ! [OK]
```

The same host with the distribution default for the configuration tree accepted:

```bash
sudo ./nginx-security --ignore='Config tree'
```

```text
5 of 14 checks failed, 2 overridden.
```

A host whose worker runs as root, whose account can be logged into, whose configuration anybody may rewrite, and which lists a directory without logging the requests to it:

```bash
sudo ./nginx-security --brief
```

```text
12 of 16 checks failed.

...

Check Name            ! Result            ! Detail                                                                   ! State
----------------------+-------------------+--------------------------------------------------------------------------+----------
Worker account        ! root (uid 0)      ! runs as root; member of root; processes run as nginx.                    ! [WARNING]
Account shell         ! root: `/bin/bash` ! Not one of the shells that exit instead of opening a session.            ! [WARNING]
Account sudo          ! root: 1 sudo rule ! Can take privileges back through sudo.                                   ! [WARNING]
Config tree access    ! 9 of 9 paths      ! 1 path writable by other, 8 paths readable by other.                     ! [WARNING]
Request body limit    ! 0                 ! 0 removes the limit, so a request body may be any size.                  ! [WARNING]
Client header timeout ! 60s (default)     ! Above the recommended maximum of 20 seconds.                             ! [WARNING]
Client body timeout   ! 90s               ! Above the recommended maximum of 20 seconds.                             ! [WARNING]
Keepalive timeout     ! 65s               ! Above the recommended maximum of 10 seconds.                             ! [WARNING]
Send timeout          ! 0s                ! 0 is not a value the benchmark accepts.                                  ! [WARNING]
Autoindex             ! on in 1 block     ! A directory without an index file lists its content.                     ! [WARNING]
Access log            ! off in server     ! Requests to this block leave no record.                                  ! [WARNING]
Error log             ! /dev/null crit    ! /dev/null discards every message; `crit` leaves out errors and warnings. ! [WARNING]
```


## States

* Returns OK if every check that could be carried out passed.
* Returns WARN (or CRIT with `--severity=crit`) if at least one check failed:
    * a dynamic module is loaded, which the operator has to confirm is needed,
    * no worker account is specified or detected, or the worker account runs as root, is an account shared with other daemons (`daemon`, `nfsnobody`, `nobody`, `nogroup`), has a uid at or above `UID_MIN`, is a member of a privileged group (`adm`, `root`, `sudo`, `wheel`), or a running process uses an account other than the configured one,
    * the worker account has a shell the system lists in `/etc/shells`,
    * the worker account carries a password that can be used, or none at all,
    * something below the configuration directory is not owned by `root:root`, or is readable or writable by other,
    * the process ID file is not owned by `root:root`, or its mode is wider than `0644`,
    * `client_max_body_size` is not configured anywhere, or is set to `0`, which removes the limit,
    * `keepalive_timeout` or `send_timeout` is above 10 seconds or 0, or `client_header_timeout` or `client_body_timeout` is above 20 seconds,
    * `autoindex on` is set anywhere, `access_log off` is set outside a `location`, or the error log goes to `/dev/null`, is limited to `crit` or above, or is at `debug` on a debug build.
* Returns UNKNOWN if `--nginx-account` is empty, starts with `-` or does not match a visible NGINX process in the same mount namespace as the check. This prevents using the privileged check to inspect unrelated accounts.
* Returns UNKNOWN if `nginx` is not found, if the binary given via `--command` does not exist, resolves outside a standard binary directory (`/bin`, `/opt`, `/sbin`, `/usr`) or could be changed by anybody but root, or if the configuration does not parse, in which case `nginx -T` produces no dump at all.
* A check that cannot be carried out is reported as not evaluated and neither counts nor drives the state. That covers an account served by a directory service rather than by local files, a shadow database the check may not read, and a process ID file that does not exist because the server is not running.
* A check `--ignore` excludes is reported as `overridden [OK]` and counted in the summary. It drives neither the state nor the recommendations.
* If `--match` and `--ignore` between them exclude every check, the plugin prints "Nothing checked." and returns the state given by `--no-match-severity` (OK by default).
* `--always-ok` masks a WARN or CRIT as OK.


## Perfdata / Metrics

| Name | Type | Description |
|------|------|-------------|
| nginx_checks_evaluated | Number | Number of checks that could be carried out on this run. |
| nginx_checks_failed | Number | Number of checks that failed. |
| nginx_checks_overridden | Number | Number of checks `--ignore` excluded from the verdict. |
| nginx_dynamic_modules_loaded | Number | Number of dynamic modules the configuration loads. |


## Troubleshooting

### `returned nothing ... The server configuration does not parse.`

`nginx -T` prints no dump when the configuration test fails. Run `nginx -t` by hand to see the syntax error. The server keeps running on its last good configuration while this is the case, so the check failing here says nothing about availability.

### `NGINX does not seem to be installed`

`nginx` was not found in the `PATH` of the account running the check. On a host where the binary lives outside the usual locations, for example a source build under `/usr/local/nginx`, point at it with `--command=/usr/local/nginx/sbin/nginx`.

### The configuration tree check fails on a fresh installation

Expected. Every distribution ships `0644` for files and `0755` for directories, while the benchmark wants `0640` and `0750`. Tighten the tree, or exclude the check with `--ignore='Config tree access'`. Look at the `Detail` column first: world-**writable** is a defect worth fixing on any system, world-**readable** is the hardening target.

### The modules directory keeps being reported after `chmod -R o= /etc/nginx`

`/etc/nginx/modules` is usually a symlink to a directory elsewhere, and `chmod -R` does not follow it. Tighten the target instead, or accept it: the module files themselves are shipped by the package and readable anyway.

### `Request body limit` fires on a fresh installation

Expected, and the reason is worth knowing before the value is changed: a request body above `client_max_body_size` is answered with `413 Request Entity Too Large` by NGINX itself, so the request never reaches the application behind it, and the application's own upload settings (`upload_max_filesize` and `post_max_size` in PHP, for example) never come into play. An unconfigured directive caps every request at 1 MiB.

Set `client_max_body_size` in the `http` block to the largest request the site has to accept, raise it in the `location` blocks that take uploads, and reload.

### `Cannot verify --nginx-account`

Check that NGINX is running under the specified account and that the plugin can read the process's `/proc/<pid>/ns/mnt` link. A service running in a private mount namespace can be invisible to the check even on the same host.

### `Account locked` is not evaluated

Either the check is not running as root, in which case `/etc/shadow` cannot be read, or the worker account is served by a directory service and has no local shadow entry. The message says which of the two it is.


### The timeout checks fire on a fresh installation

Expected, see the Important Notes. Write the timeouts out in the `http` block:

```text
client_header_timeout 10s;
client_body_timeout 20s;
keepalive_timeout 10s;
send_timeout 10s;
```

`client_body_timeout` and `send_timeout` limit the time between two reads or writes, not the whole transfer, so a large upload or download over a slow line keeps going as long as data keeps flowing. A `location` that has to wait longer for a client raises the value there.


### `Error log` fires with `debug`

The binary was built with `--with-debug`, as the Rocky 9 package is, so `debug` writes every request header to the error log, `Cookie` and `Authorization` included. Use `notice` or `info` for everyday logging, and turn `debug` on for a single client with `debug_connection` when something has to be traced.


## Credits, License

* Authors: [Linuxfabrik GmbH, Zurich](https://www.linuxfabrik.ch)
* License: The Unlicense, see [LICENSE file](https://unlicense.org/).
