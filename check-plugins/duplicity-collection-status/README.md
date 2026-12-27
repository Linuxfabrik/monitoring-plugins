# Check duplicity-collection-status


## Overview

Checks the age of the last complete duplicity backup of every backup found in a storage location, by reading the names of the files duplicity left there. Works without duplicity, without the GnuPG key and without access to the backed up host, so it can run on a monitoring server. Supports an OpenStack Swift account or container and a local directory. Alerts when the last complete backup of a location is older than the warning or critical age, or when a location holds backup files but not a single complete backup. A backup that was interrupted after uploading its volumes is not counted as a backup. Backups can be filtered by regular expression.

**Important Notes:**

* The check looks at the storage, not at the backup job. It therefore also notices a backup that fails every night on a host whose failed service state is lost with the next reboot, and one on a host that is switched off. It cannot notice a backup that was never set up: a location without duplicity files is not a backup it knows about.
* A backup counts once its manifest is in the storage, because duplicity uploads the manifest last and treats a set without one as incomplete itself. An increment counts only if it continues a chain that starts with a complete full backup, since nothing can be restored from one whose full backup is gone.
* The check does not download or decrypt anything, so it cannot tell whether the volumes a manifest lists are all there, or whether they can be read. `duplicity verify` on a host that holds the key remains the only test of that.
* A backup that is running looks like one that was interrupted: volumes without a manifest. The `Not Usable` column shows them without rating them, and the age of the last complete backup raises the alert once a run is overdue.
* Every directory that holds duplicity files is one backup: in Swift the container plus the path of the object names, locally the directory. With `swift://` the check finds every backup of the account on its own, so backups that are added later are covered without touching the service.
* A host that was taken out of service leaves its last backup behind, which then gets too old. Remove the backup or exclude it with `--ignore`.
* Only the file names duplicity writes by default are recognised. Backups written with `--file-prefix` or with the short file names of old duplicity versions are reported like a location without any backup.
* For a `swift://` URL you have to provide a path to an rc file to authenticate. The rc file should contain the standard OpenStack environment variables such as `OS_AUTH_URL`, `OS_USERNAME`, `OS_PASSWORD`, `OS_PROJECT_NAME` and `OS_PROJECT_DOMAIN_NAME`. The account only needs to list containers and objects; a read-only account is enough.
* For a `file://` URL the user running the check has to be able to enter the directories and list them. The plugin is not shipped in the sudoers allowlist.

**Data Collection:**

* `swift://`: authenticates to the OpenStack Swift API using the credentials from an rc file and reuses the Keystone token of the previous run. One request lists the containers of the account, and every container takes one request per 10,000 objects plus one
* `file://`: walks the directory and everything below it, without following symlinks to directories
* Sorts the files into backup sets by the times in their names, which duplicity writes in UTC, and follows each chain from its full backup to its last increment
* `--match` and `--ignore` filter by the name of the backup as shown in the first column, and `--brief` hides the backups that are within the thresholds
* `--timeout` bounds the whole run. What it did not get to is reported as not read rather than left out silently


## Fact Sheet

| Fact | Value |
|----|----|
| Check Plugin Download                 | <https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/duplicity-collection-status> |
| Nagios/Icinga Check Name              | `check_duplicity_collection_status` |
| Check Interval Recommendation         | Every hour |
| Can be called without parameters      | Yes |
| Runs on                               | Cross-platform |
| Compiled for Windows                  | No (runs with Python interpreter) |
| Requirements                          | For `swift://`: an rc file with OpenStack credentials, readable by the user running the check |
| Uses State File                       | `$TEMP/linuxfabrik-monitoring-plugins-cache.db` (for `swift://`) |


## Help

```text
usage: duplicity-collection-status [-h] [-V] [--always-ok] [--brief]
                                   [--cache-expire CACHE_EXPIRE] [-c CRIT]
                                   [--ignore IGNORE] [--insecure]
                                   [--match MATCH]
                                   [--no-match-severity {ok,warn,crit,unknown}]
                                   [--no-perfdata] [--no-proxy]
                                   [--proxy PROXY] [--rc-file RC_FILE]
                                   [--timeout TIMEOUT] [-u URL] [-w WARN]

Checks the age of the last complete duplicity backup of every backup found in
a storage location, by reading the names of the files duplicity left there.
Works without duplicity, without the GnuPG key and without access to the
backed up host, so it can run on a monitoring server. Supports an OpenStack
Swift account or container and a local directory. Alerts when the last
complete backup of a location is older than the warning or critical age, or
when a location holds backup files but not a single complete backup. A backup
that was interrupted after uploading its volumes is not counted as a backup.
Backups can be filtered by regular expression.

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
                        cache expires, in minutes. Default: 50
  -c, --critical CRIT   CRIT threshold for the age of the last complete
                        backup, in hours. Supports Nagios ranges. Default: 84
  --ignore IGNORE       Any item matching this Python regex will be ignored.
                        Can be specified multiple times. Example:
                        `(?i)linuxfabrik` for a case-insensitive match.
                        Matched against the name of the backup as the output
                        shows it, for example `backup01.example.com/etc`.
  --insecure            This option explicitly allows insecure SSL
                        connections.
  --match MATCH         Filter by this Python regular expression. Case-
                        sensitive by default; use `(?i)` for case-insensitive
                        matching. Can be specified multiple times. If both
                        `--match` and `--ignore` are given, an item must match
                        `--match` AND not match `--ignore` to be reported
                        (include first, exclude second). Examples:
                        `(?i)example` to match "example" regardless of case.
                        `^(?!.*example).*$` to match any string except
                        "example" (negative lookahead). Matched against the
                        name of the backup as the output shows it, for example
                        `backup01.example.com/etc`.
  --no-match-severity {ok,warn,crit,unknown}
                        State to report when no item matches the filters and
                        nothing is checked. Default: ok
  --no-perfdata         Suppress the performance data section from the output.
                        The status message and the exit code are unaffected,
                        so alerting keeps working while trending data is
                        dropped.
  --no-proxy            Do not use a proxy, not even one the environment
                        names. Overrides `--proxy`.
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
  --rc-file RC_FILE     Path to a rc file containing OpenStack connection
                        parameters like OS_USERNAME (instead of specifying
                        them on the command line). Only read for a `swift://`
                        URL. Example: `--rc-
                        file=/var/spool/icinga2/.openstack.cnf`. Default:
                        /var/spool/icinga2/.openstack.cnf
  --timeout TIMEOUT     Network timeout in seconds. Applies to the whole run,
                        not to a single request. Default: 50 (seconds)
  -u, --url URL         Where the backups are, written like the target URL of
                        duplicity. `swift://` checks every container of the
                        account, `swift://container` every backup in one
                        container, `swift://container/path` the backups at and
                        below this path, `file:///path` those in and below a
                        local directory. Example:
                        `--url=swift://backup01.example.com`. Default:
                        swift://
  -w, --warning WARN    WARN threshold for the age of the last complete
                        backup, in hours. Supports Nagios ranges. Default: 36

Documentation:
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/duplicity-collection-status/
```


## Usage Examples

Every backup in every container of a Swift account:

```bash
./duplicity-collection-status --rc-file=/var/spool/icinga2/rc/.openstack-myproject.rc
```

Output:

```text
1 of 4 backups is too old or incomplete [CRITICAL] (thresholds 36h/84h).

Backup                            ! Last Complete       ! Age   ! Type   ! Last Full           ! Size    ! Not Usable                                     ! State
----------------------------------+---------------------+-------+--------+---------------------+---------+------------------------------------------------+-----------
backup01.example.com/data         ! 2026-12-14 02:11:27 ! 6D 8h ! inc #6 ! 2026-12-08 01:57:03 ! 1.1TiB  ! 2026-12-15 01:57:03, no manifest, 2059 volumes ! [CRITICAL]
backup01.example.com/etc          ! 2026-12-20 01:58:12 ! 8h    ! inc #5 ! 2026-12-15 01:57:44 ! 38.2MiB !                                                !
backup02.example.com/etc          ! 2026-12-20 02:03:51 ! 8h    ! full   ! 2026-12-20 02:03:51 ! 12.7MiB !                                                !
backup02.example.com/var-www/blog ! 2026-12-20 02:04:10 ! 8h    ! inc #2 ! 2026-12-18 02:03:59 ! 4.4GiB  !                                                !
```

One container, only the backups that need attention, alerting after one and two days:

```bash
./duplicity-collection-status --rc-file=/var/spool/icinga2/rc/.openstack-myproject.rc --url=swift://backup02.example.com --warning=24 --critical=48 --brief
```

Output:

```text
Everything is ok. 2 backups, the oldest is from 8h ago (thresholds 24h/48h).
```

The backups below a local directory, without the one of a host that is gone:

```bash
./duplicity-collection-status --url=file:///backup --ignore=/old-host/
```

Output:

```text
Everything is ok. 2 backups, the oldest is from 8h ago (thresholds 36h/84h).

Backup                            ! Last Complete       ! Age ! Type ! Last Full           ! Size
----------------------------------+---------------------+-----+------+---------------------+---------
/backup/web01.example.com/etc     ! 2026-12-20 02:03:51 ! 8h  ! full ! 2026-12-20 02:03:51 ! 12.7MiB
/backup/web01.example.com/var-www ! 2026-12-20 02:04:10 ! 8h  ! full ! 2026-12-20 02:04:10 ! 4.4GiB
```


## States

The overall state is the worst state of all backups that survived `--match` and `--ignore`.

* OK if the last complete backup of every location is younger than the thresholds.
* WARN if the last complete backup of a location is older than `--warning` (default: 36 hours).
* CRIT if the last complete backup of a location is older than `--critical` (default: 84 hours, which carries a backup that fails on Friday night over the weekend).
* WARN if a location holds duplicity files but no complete backup, shown as `never`. A first backup of a large source may run for days, so this is not rated higher.
* Files uploaded after the last complete backup that a restore cannot use, shown in the `Not Usable` column, do not change the state.
* WARN if the Swift API cannot be reached within `--timeout`, refuses the credentials, or answers with an error, and if the local directory is not there. A store that does not answer says nothing about the backups in it, so this does not silently pass as OK.
* WARN if a container or a directory that survived `--match` and `--ignore` cannot be read, shown as `not readable`, and if `--timeout` runs out before everything was read. What was not read cannot raise an alert of its own.
* UNKNOWN if no duplicity backup is found at all: the URL is wrong, the backup never ran, or it writes file names this check does not recognise.
* UNKNOWN if `--url` names a backend other than `file://` and `swift://`, if the rc file cannot be read, or if `--match` or `--ignore` is not a valid regular expression.
* `--no-match-severity` decides the state when `--match` or `--ignore` leaves nothing to check. Default: OK.
* `--warning` and `--critical` take Nagios ranges, in hours.
* `--always-ok` suppresses all alerts and always returns OK.


## Perfdata / Metrics

| Name | Type | Description |
|----|----|----|
| backups | Number | Number of backups found that passed the filters. |
| backups_not_ok | Number | Number of those that are too old or have no complete backup. |
| max_age | Seconds | Age of the oldest last complete backup. |
| size | Bytes | Size of all duplicity files of these backups. |


## Troubleshooting

### `N of M backups are too old or incomplete`

1. Look at the row with the state marker. `Last Complete` is the last run a restore can use.
2. If `Not Usable` names volumes without a manifest from a later time, the backup started and did not finish. Check the backup job on that host, typically for a full disk, a full cache directory of duplicity or an upload error.
3. If `Not Usable` is empty, the backup did not even start. Check whether its timer or cron job still exists and whether the host is running.
4. If `Not Usable` says `no chain to a full backup`, the full backup an increment builds on is gone. Run a full backup.
5. If the host no longer exists, remove its backup or exclude it with `--ignore`.

### `No duplicity backup found in ...`

Nothing in this location carries a file name duplicity writes by default. Compare `--url` with the target URL of the backup job; for Swift, `swift list` with the same rc file shows the containers the account sees. Backups written with `--file-prefix` or with short file names are not recognised.

### The check is killed by its own timeout

`<Timeout exceeded.><Terminated by signal 15 (Terminated).><Terminated with exit code 128 (0x80).>`

The monitoring server stopped the check before it had an answer, so this is the server's timeout and not the plugin's. The check lists every object of every container, so an account that grew is the usual reason. Split it into one service per container or group of containers with `--url`, or raise `--timeout` and the timeout of the check command together.

### `Not everything was read within Ns`

`--timeout` ran out before every container or directory was listed. What was not listed is not covered by this run. Split the check across several services with `--url`, or raise `--timeout` and the timeout of the check command together.

### `Cannot read the account: ...`

The endpoint did not answer within `--timeout`, or it refused the request. Verify `OS_AUTH_URL` in the rc file, and that the monitoring host reaches the endpoint and its port. If the endpoint presents a certificate the host does not trust, either point `OS_CACERT` in the rc file at its CA, add that CA to the system trust store, or use `--insecure`.

### `Failed to authenticate.`

The credentials in the rc file were refused. Verify them with `openstack token issue` using the same file. A password that was changed recently takes until the cached token expires to surface here, because the check reuses the token of the previous run; `--cache-expire=0` skips the cache for a single run.

### `N containers could not be read`, `N directories could not be read`

The store did not list those containers while answering for the others, or the user running the check may not enter those directories. A container named in `--url` that does not exist is reported the same way. The reason follows each name in brackets, and each of them has a row in the table, shown as `not readable`. A container that holds no backups and keeps failing is taken out with `--ignore`.


## Credits, License

* Authors: [Linuxfabrik GmbH, Zurich](https://www.linuxfabrik.ch)
* License: The Unlicense, see [LICENSE file](https://unlicense.org/).
