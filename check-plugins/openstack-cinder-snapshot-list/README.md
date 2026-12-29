# Check openstack-cinder-snapshot-list


## Overview

Lists the OpenStack Cinder block storage snapshots of a project and reports the status of every one of them. Alerts when a snapshot has been lying around for longer than a grace period, which is the snapshot taken before a change and then forgotten, when a snapshot sits in an error status, when one is stuck in a transitional status such as creating or deleting, or when the Block Storage API cannot be reached in time. The state reported per snapshot status is configurable, so a project that keeps snapshots on purpose can say so. Supports extended reporting via `--lengthy`.

**Important Notes:**

* You have to provide a path to an rc file to authenticate. The rc file should contain the standard OpenStack environment variables such as `OS_AUTH_URL`, `OS_USERNAME`, `OS_PASSWORD`, `OS_PROJECT_NAME` and `OS_PROJECT_DOMAIN_NAME`. A domain is taken from the id variable if the rc file sets one, otherwise from the name variable, and falls back to the `default` domain if it sets neither.
* A cloud whose certificate a private CA signed is covered by `OS_CACERT` in the rc file, naming either a PEM file or a directory of hashed certificates. That bundle replaces the trust store of the host for this check, the same way `curl --cacert` does, so a public CA no longer verifies while it is set.
* The check reuses the Keystone token of the previous run. A run that has a valid token makes a single API request, a run that has to authenticate first makes one more. `--cache-expire` bounds the reuse, and a token is never reused past its own lifetime. A password that changed therefore takes until the cached token expires to show up as a failed authentication.
* The check reports the snapshots of the project the rc file scopes to, not of the whole cloud. Point it at one service per project.
* A healthy snapshot sits in `available`, and so does a forgotten one. A snapshot is usually taken before a change and deleted once the change has proven itself; one that stays occupies storage, counts against the snapshot quota and keeps its volume from being deleted. `--grace-available` (default 7 days) therefore decides how old a snapshot may get before it is reported as a warning, measured from its creation. `--grace-available=0D` reports every snapshot there is.
* A project that keeps snapshots on purpose either excludes them by name with `--ignore`, or rates the status as fine altogether with `--severity=available,ok`.
* A snapshot passes through transitional statuses such as `creating`, `deleting` or `backing-up` on its way to another one, usually in seconds to minutes. One that is still there after `--grace-transitional` (default 12 hours) is stuck and reported as a warning. A backup taken from a snapshot and a volume reverted to one copy data in proportion to the size of the volume, so a cloud with volumes of many terabytes may need a longer grace period.
* The size the Block Storage API reports for a snapshot is the size of its volume at that moment, not the space the snapshot occupies on the storage backend. The backend alone knows the latter.
* A snapshot names its volume by id only. [openstack-cinder-list](https://linuxfabrik.github.io/monitoring-plugins/check-plugins/openstack-cinder-list/) reports that id with `--lengthy`, which is where the name behind it can be looked up. How full the snapshot quota is, is what [openstack-quota](https://linuxfabrik.github.io/monitoring-plugins/check-plugins/openstack-quota/) reports.

**Data Collection:**

* Authenticates against the Keystone Identity v3 API with the credentials from the rc file, and reuses the resulting token on the following runs
* Lists every snapshot of the project, following the pagination of the Block Storage API so that projects with more than a thousand snapshots are covered too
* Maps every Cinder snapshot status to a state, counts the snapshots per status, sums up the size of the volumes they captured and reports when the oldest one was taken
* `--match` and `--ignore` filter by snapshot name; a snapshot without a name is matched by its id
* `--brief` hides the snapshots that are fine, `--lengthy` adds the id, the id of the volume and the last change


## Fact Sheet

| Fact | Value |
|----|----|
| Check Plugin Download                 | <https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/openstack-cinder-snapshot-list> |
| Nagios/Icinga Check Name              | `check_openstack_cinder_snapshot_list` |
| Check Interval Recommendation         | Every 5 minutes |
| Can be called without parameters      | Yes |
| Runs on                               | Cross-platform |
| Compiled for Windows                  | No (runs with Python interpreter) |
| Requirements                          | An rc file with OpenStack credentials, readable by the user running the check |
| Uses State File                       | `$TEMP/linuxfabrik-monitoring-plugins-cache.db` |


## Help

```text
usage: openstack-cinder-snapshot-list [-h] [-V] [--always-ok] [--brief]
                                      [--cache-expire CACHE_EXPIRE]
                                      [--grace-available GRACE_AVAILABLE]
                                      [--grace-transitional GRACE_TRANSITIONAL]
                                      [--ignore IGNORE] [--insecure]
                                      [--lengthy] [--match MATCH]
                                      [--no-match-severity {ok,warn,crit,unknown}]
                                      [--no-perfdata] [--no-proxy]
                                      [--proxy PROXY] [--rc-file RC_FILE]
                                      [--severity SEVERITY]
                                      [--timeout TIMEOUT]

Lists the OpenStack Cinder block storage snapshots of a project and reports
the status of every one of them. Alerts when a snapshot has been lying around
for longer than a grace period, which is the snapshot taken before a change
and then forgotten, when a snapshot sits in an error status, when one is stuck
in a transitional status such as creating or deleting, or when the Block
Storage API cannot be reached in time. The state reported per snapshot status
is configurable, so a project that keeps snapshots on purpose can say so.
Supports extended reporting via --lengthy.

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
  --grace-available GRACE_AVAILABLE
                        How long a snapshot is tolerated in the `available`
                        status before it counts towards the state. A snapshot
                        is usually taken before a change and deleted once the
                        change has proven itself; one that is still there
                        after this long was forgotten. Measured from the
                        creation of the snapshot. A duration such as `12h`,
                        `8D` or `2W`; `0D` disables the grace period. Only
                        applies while `available` is rated as something other
                        than ok. Default: 7D
  --grace-transitional GRACE_TRANSITIONAL
                        How long a snapshot is tolerated in a transitional
                        status such as `creating`, `deleting` or `backing-up`
                        before it counts towards the state. A snapshot passes
                        through these on its way to another status; one that
                        is still in such a status after this long is stuck.
                        Backing up a large snapshot takes hours, so the grace
                        period has to cover the largest one the cloud runs.
                        Measured from the last change the API reports. A
                        duration such as `12h`, `8D` or `2W`; `0D` disables
                        the grace period. Only applies while the status is
                        rated as something other than ok. Default: 12h
  --ignore IGNORE       Any item matching this Python regex will be ignored.
                        Can be specified multiple times. Example:
                        `(?i)linuxfabrik` for a case-insensitive match.
                        Matched against the snapshot name.
  --insecure            This option explicitly allows insecure SSL
                        connections.
  --lengthy             Extended reporting.
  --match MATCH         Filter by this Python regular expression. Case-
                        sensitive by default; use `(?i)` for case-insensitive
                        matching. Can be specified multiple times. If both
                        `--match` and `--ignore` are given, an item must match
                        `--match` AND not match `--ignore` to be reported
                        (include first, exclude second). Examples:
                        `(?i)example` to match "example" regardless of case.
                        `^(?!.*example).*$` to match any string except
                        "example" (negative lookahead). Matched against the
                        snapshot name.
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
                        them on the command line). Example: `--rc-
                        file=/var/spool/icinga2/.openstack.cnf`. Default:
                        /var/spool/icinga2/.openstack.cnf
  --severity SEVERITY   State to report for snapshots in a given status, as
                        `STATUS,STATE`. STATUS is a Cinder snapshot status
                        such as `available`, case-insensitive. STATE is one of
                        `ok`, `warn`, `crit` or `unknown`. Overrides the
                        built-in state for that status only, every other
                        status keeps its default. Can be specified multiple
                        times. Example: `--severity=available,ok
                        --severity=deleting,crit`
  --timeout TIMEOUT     Network timeout in seconds. Applies to the whole run,
                        not to a single request. Default: 8 (seconds)

Documentation:
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/openstack-cinder-snapshot-list/
```


## Usage Examples

```bash
./openstack-cinder-snapshot-list --rc-file=/var/spool/icinga2/.openstack.cnf
```

Output:

```text
1 snapshot checked: 1 available. 20.0GiB of volumes captured. Oldest snapshot taken 2026-08-01 09:12:44 UTC (5M 2h ago).

Name                  ! Volume size ! Created (UTC)                   ! Status
----------------------+-------------+---------------------------------+--------------------
web01--before-upgrade ! 20.0GiB     ! 2026-08-01 09:12:44 (5M 2h ago) ! available [WARNING]
```

Show only what needs attention, with everything a snapshot carries:

```bash
./openstack-cinder-snapshot-list --rc-file=/var/spool/icinga2/.openstack.cnf --brief --lengthy
```

Output:

```text
6 snapshots checked: 1 error, 1 error_deleting, 1 available, 1 backing-up, 1 creating, 1 deleting. 145.0GiB of volumes captured. Oldest snapshot taken 2026-06-01 08:00:00 UTC (7M 1D ago).

Name                                 ! ID                                   ! Volume ID                            ! Volume size ! Created (UTC)                   ! Updated (UTC)                   ! Status
-------------------------------------+--------------------------------------+--------------------------------------+-------------+---------------------------------+---------------------------------+--------------------------
66666666-6666-4666-8666-666666666666 ! 66666666-6666-4666-8666-666666666666 ! aaaaaaaa-aaaa-4aaa-8aaa-666666666666 ! 5.0GiB      ! 2026-08-04 01:00:00 (4M 3W ago) ! 2026-08-04 01:00:05 (4M 3W ago) ! backing-up [WARNING]
app01--new                           ! 44444444-4444-4444-8444-444444444444 ! aaaaaaaa-aaaa-4aaa-8aaa-444444444444 ! 10.0GiB     ! 2026-08-04 08:00:00 (4M 3W ago) !                                 ! creating [WARNING]
app01--old                           ! 55555555-5555-4555-8555-555555555555 ! aaaaaaaa-aaaa-4aaa-8aaa-555555555555 ! 10.0GiB     ! 2026-06-01 08:00:00 (7M 1D ago) ! 2026-08-04 08:05:00 (4M 3W ago) ! deleting [WARNING]
db01--broken                         ! 22222222-2222-4222-8222-222222222222 ! aaaaaaaa-aaaa-4aaa-8aaa-222222222222 ! 50.0GiB     ! 2026-08-02 04:00:10 (4M 4W ago) ! 2026-08-02 04:00:11 (4M 4W ago) ! error [CRITICAL]
db01--cannot-remove                  ! 33333333-3333-4333-8333-333333333333 ! aaaaaaaa-aaaa-4aaa-8aaa-333333333333 ! 50.0GiB     ! 2026-07-15 10:00:00 (5M 2W ago) ! 2026-08-03 11:30:00 (4M 4W ago) ! error_deleting [CRITICAL]
web01--before-upgrade                ! 11111111-1111-4111-8111-111111111111 ! aaaaaaaa-aaaa-4aaa-8aaa-111111111111 ! 20.0GiB     ! 2026-08-01 09:12:44 (5M 2h ago) ! 2026-08-01 09:12:46 (5M 2h ago) ! available [WARNING]
```

A project that keeps its snapshots on purpose and only wants to hear about broken and stuck ones:

```bash
./openstack-cinder-snapshot-list --rc-file=/var/spool/icinga2/.openstack.cnf --severity=available,ok
```

Output:

```text
1 snapshot checked: 1 available. 20.0GiB of volumes captured. Oldest snapshot taken 2026-08-01 09:12:44 UTC (5M 2h ago).

Name                  ! Volume size ! Created (UTC)                   ! Status
----------------------+-------------+---------------------------------+----------
web01--before-upgrade ! 20.0GiB     ! 2026-08-01 09:12:44 (5M 2h ago) ! available
```


## States

The state per snapshot status is what `--severity` overrides. The defaults are:

| State | Snapshot status |
|----|----|
| OK | `deleted` |
| WARN | `available` (after `--grace-available`) |
| WARN | `backing-up`, `creating`, `deleting`, `restoring`, `unmanaging`, `updating` (each after `--grace-transitional`) |
| CRIT | `error`, `error_deleting` |

`error` is a snapshot that could not be created and `error_deleting` one that could not be removed; both stay until somebody acts on them. `available` is the snapshot that is ready to be used, and the grace period tells the one taken for a change under way from the one that was forgotten. `deleted` is not expected in a listing at all, and there is nothing left to act on if it shows up.

Everything else is a step on the way to another status, so a snapshot that is still there after `--grace-transitional` is stuck. `--grace-available` is measured from the creation of the snapshot, `--grace-transitional` from the last change the API reports for it. Both only apply while `--severity` rates the status as something other than OK. `--severity=deleting,ok` therefore never alerts on a stuck delete, and `--severity=deleting,crit` makes it critical once the grace period is over.

* UNKNOWN if a snapshot reports a status this check does not rate. A later Cinder release may add one, and guessing its severity would be worse than saying so. Rate it with `--severity=<status>,<state>`.
* UNKNOWN if the rc file cannot be read or if a `--match` / `--ignore` pattern is not a valid regular expression.
* WARN if the Block Storage API cannot be reached inside `--timeout` or refuses the account.
* If every snapshot is filtered out by `--match` or `--ignore`, the state is the one `--no-match-severity` names.
* `--always-ok` reports OK regardless.


## Perfdata / Metrics

| Name | Type | Description |
|------|------|-------------|
| total | Number | Snapshots checked, after the filters |
| size | Bytes | Size of the volumes the checked snapshots captured, added up |
| available | Number | Snapshots in this status |
| backing-up | Number | Snapshots in this status |
| creating | Number | Snapshots in this status |
| deleted | Number | Snapshots in this status |
| deleting | Number | Snapshots in this status |
| error | Number | Snapshots in this status |
| error_deleting | Number | Snapshots in this status |
| restoring | Number | Snapshots in this status |
| unmanaging | Number | Snapshots in this status |
| updating | Number | Snapshots in this status |

A status a later Cinder release adds is reported as a metric of its own as soon as a snapshot sits in it.


## Troubleshooting

### `Failed to authenticate.`

Keystone rejected the credentials. Verify `OS_USERNAME`, `OS_PASSWORD` and the project in the rc file by sourcing it and running `openstack volume snapshot list` by hand. A password that was changed recently takes until the cached token expires to surface here, because the check reuses the token of the previous run; `--cache-expire=0` skips the cache for a single run.

An rc file that sets `OS_PROJECT_DOMAIN_NAME` or `OS_USER_DOMAIN_NAME` for a domain other than the default is worth a second look: a domain is addressed either by its id or by its name, and if the rc file sets both, the id wins and the name is dropped.

### A snapshot is reported as forgotten

1. `openstack volume snapshot show <id>` names the volume it belongs to and its description, which usually says what it was taken for.
2. If it is no longer needed, delete it with `openstack volume snapshot delete <id>`.
3. If it is kept on purpose, exclude it by name, for example `--ignore='^keep-'`, or raise `--grace-available` to the time snapshots are meant to live in this project.

### A snapshot is stuck in a transitional status

1. Check with `openstack volume snapshot show <id>` how long the snapshot has been in that status (`updated_at`) and whether the operation is still running. A backup taken from the snapshot can take hours, and `openstack volume backup list` shows its status.
2. If the cloud regularly runs operations that take longer than `--grace-transitional`, raise it, for example `--grace-transitional=1D`.
3. If nothing is running any more, the request was most likely lost between the Block Storage services, for example after a restart of `cinder-volume` or of the message queue. The volume log of the storage node names the last step it got to.
4. An administrator resets the snapshot with `openstack volume snapshot set --state available <id>`, then repeats the operation. A snapshot stuck in `deleting` is reset and deleted again.

### A snapshot sits in `error` and nothing says why

The status is all the Block Storage API reports to a project account, and the volume log of the storage node has the rest. A snapshot in `error` holds no usable data and can be deleted. One in `error_deleting` needs an administrator to reset its state before it can be deleted again.

### A snapshot shows a status the table describes as unrated

A later Cinder release added a snapshot status that this check does not rate yet, and the check reports UNKNOWN rather than guessing. Rate it with `--severity=<status>,<state>` and open an issue so the default follows.

### The certificate cannot be verified

`TLS certificate verification failed for https://...: self-signed certificate in certificate chain`

The cloud presents a certificate that no authority the host trusts has signed. Point `OS_CACERT` in the rc file at the CA bundle of the cloud, put that CA into the trust store of the host (`/etc/pki/ca-trust/source/anchors/` plus `update-ca-trust` on RHEL family, `/usr/local/share/ca-certificates/` plus `update-ca-certificates` on Debian family), or accept an unverified connection with `--insecure`. A bundle named in `OS_CACERT` that cannot be read is reported as such rather than silently falling back to the trust store.


## Credits, License

* Authors: [Linuxfabrik GmbH, Zurich](https://www.linuxfabrik.ch)
* License: The Unlicense, see [LICENSE file](https://unlicense.org/)
