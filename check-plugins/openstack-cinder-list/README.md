# Check openstack-cinder-list


## Overview

Lists the OpenStack Cinder block storage volumes of a project and reports the status of every one of them. Alerts when a volume sits in a status that needs attention, for example error or maintenance, when a volume is stuck in a transitional status such as deleting or detaching for longer than a grace period, or when the Block Storage API cannot be reached in time. The state reported per volume status is configurable, so a cloud on which unattached volumes are a problem can say so. Supports extended reporting via `--lengthy`.

**Important Notes:**

* You have to provide a path to an rc file to authenticate. The rc file should contain the standard OpenStack environment variables such as `OS_AUTH_URL`, `OS_USERNAME`, `OS_PASSWORD`, `OS_PROJECT_NAME` and `OS_PROJECT_DOMAIN_NAME`. A domain is taken from the id variable if the rc file sets one, otherwise from the name variable, and falls back to the `default` domain if it sets neither.
* A cloud whose certificate a private CA signed is covered by `OS_CACERT` in the rc file, naming either a PEM file or a directory of hashed certificates. That bundle replaces the trust store of the host for this check, the same way `curl --cacert` does, so a public CA no longer verifies while it is set.
* The check reuses the Keystone token of the previous run. A run that has a valid token makes a single API request, a run that has to authenticate first makes one more. `--cache-expire` bounds the reuse, and a token is never reused past its own lifetime. A password that changed therefore takes until the cached token expires to show up as a failed authentication.
* The check reports the volumes of the project the rc file scopes to, not of the whole cloud. Point it at one service per project.
* A volume that nobody attached sits in `available`. It occupies storage and serves nothing, so it is reported as a warning. A volume is also available for a moment right after it was created and right after it was detached, which is what `--grace-available` covers: it holds the warning back until the volume has been available for that long, measured from the last status change the API reports. On a cloud that keeps a pool of volumes ready, `--severity=available,ok` turns the whole thing off.
* A volume passes through transitional statuses such as `creating`, `detaching` or `deleting` on its way to another one, usually in seconds to minutes. One that is still there after `--grace-transitional` (default 12 hours) is stuck and reported as a warning. Backing up, restoring, uploading to or downloading from an image, retyping with a migration and deleting a thick LVM volume copy or zero out data in proportion to the size of the volume, so a cloud with volumes of many terabytes may need a longer grace period. `reserved` is not held to it: a volume of a shelved and offloaded instance stays reserved until the instance is unshelved.
* The migration status of a volume and the storage host it lives on are reported by Cinder only to a project with administrative rights, so neither appears in the output of an ordinary project account and neither can be filtered on.
* A volume is listed as attached to `<server id>:<device>`. That server id is the same one [openstack-nova-list](https://linuxfabrik.github.io/monitoring-plugins/check-plugins/openstack-nova-list/) reports with `--lengthy`, which is where the name behind it can be looked up.

**Data Collection:**

* Authenticates against the Keystone Identity v3 API with the credentials from the rc file, and reuses the resulting token on the following runs
* Lists every volume of the project, following the pagination of the Block Storage API so that projects with more than a thousand volumes are covered too
* Maps every Cinder volume status to a state, counts the volumes per status, sums up their size and reports the most recent status change across all of them
* `--match` and `--ignore` filter by volume name, `--match-type` and `--match-zone` (each with an `--ignore-` counterpart) by volume type and availability zone
* `--brief` hides the volumes that are fine, `--lengthy` adds the id, the availability zone, what it is attached to and the creation date
* A column that no volume filled in is left out of the table, so a project whose volumes are all unattached does not carry an empty attachment column


## Fact Sheet

| Fact | Value |
|----|----|
| Check Plugin Download                 | <https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/openstack-cinder-list> |
| Nagios/Icinga Check Name              | `check_openstack_cinder_list` |
| Check Interval Recommendation         | Every 5 minutes |
| Can be called without parameters      | Yes |
| Runs on                               | Cross-platform |
| Compiled for Windows                  | No (runs with Python interpreter) |
| Requirements                          | An rc file with OpenStack credentials, readable by the user running the check |
| Uses State File                       | `$TEMP/linuxfabrik-monitoring-plugins-cache.db` |


## Help

```text
usage: openstack-cinder-list [-h] [-V] [--always-ok] [--brief]
                             [--cache-expire CACHE_EXPIRE]
                             [--grace-available GRACE_AVAILABLE]
                             [--grace-transitional GRACE_TRANSITIONAL]
                             [--ignore IGNORE] [--ignore-type IGNORE_TYPE]
                             [--ignore-zone IGNORE_ZONE] [--insecure]
                             [--lengthy] [--match MATCH]
                             [--match-type MATCH_TYPE]
                             [--match-zone MATCH_ZONE]
                             [--no-match-severity {ok,warn,crit,unknown}]
                             [--no-perfdata] [--no-proxy] [--proxy PROXY]
                             [--rc-file RC_FILE] [--severity SEVERITY]
                             [--timeout TIMEOUT]

Lists the OpenStack Cinder block storage volumes of a project and reports the
status of every one of them. Alerts when a volume sits in a status that needs
attention, for example error or maintenance, when a volume is stuck in a
transitional status such as deleting or detaching for longer than a grace
period, or when the Block Storage API cannot be reached in time. The state
reported per volume status is configurable, so a cloud on which unattached
volumes are a problem can say so. Supports extended reporting via --lengthy.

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
                        How long a volume is tolerated in the `available`
                        status before it counts towards the state. A volume is
                        available for a moment after it was created and after
                        it was detached; one that has been available for weeks
                        is a forgotten volume that keeps costing money.
                        Measured from the last status change the API reports.
                        A duration such as `12h`, `8D` or `2W`; `0D` disables
                        the grace period. Only applies while `available` is
                        rated as something other than ok. Default: 0D
  --grace-transitional GRACE_TRANSITIONAL
                        How long a volume is tolerated in a transitional
                        status such as `creating`, `deleting`, `detaching` or
                        `backing-up` before it counts towards the state. A
                        volume passes through these on its way to another
                        status; one that is still in such a status after this
                        long is stuck. Copying a large volume takes hours, so
                        the grace period has to cover the largest backup,
                        image upload or retype the cloud runs. Measured from
                        the last change the API reports. A duration such as
                        `12h`, `8D` or `2W`; `0D` disables the grace period.
                        Only applies while the status is rated as something
                        other than ok. Default: 12h
  --ignore IGNORE       Any item matching this Python regex will be ignored.
                        Can be specified multiple times. Example:
                        `(?i)linuxfabrik` for a case-insensitive match.
                        Matched against the volume name.
  --ignore-type IGNORE_TYPE
                        Any item matching this Python regex will be ignored.
                        Can be specified multiple times. Example:
                        `(?i)linuxfabrik` for a case-insensitive match.
                        Matched against the volume type, for example `ssd`.
  --ignore-zone IGNORE_ZONE
                        Any item matching this Python regex will be ignored.
                        Can be specified multiple times. Example:
                        `(?i)linuxfabrik` for a case-insensitive match.
                        Matched against the availability zone of the volume.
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
                        volume name.
  --match-type MATCH_TYPE
                        Filter by this Python regular expression. Case-
                        sensitive by default; use `(?i)` for case-insensitive
                        matching. Can be specified multiple times. If both
                        `--match` and `--ignore` are given, an item must match
                        `--match` AND not match `--ignore` to be reported
                        (include first, exclude second). Examples:
                        `(?i)example` to match "example" regardless of case.
                        `^(?!.*example).*$` to match any string except
                        "example" (negative lookahead). Matched against the
                        volume type, for example `ssd`.
  --match-zone MATCH_ZONE
                        Filter by this Python regular expression. Case-
                        sensitive by default; use `(?i)` for case-insensitive
                        matching. Can be specified multiple times. If both
                        `--match` and `--ignore` are given, an item must match
                        `--match` AND not match `--ignore` to be reported
                        (include first, exclude second). Examples:
                        `(?i)example` to match "example" regardless of case.
                        `^(?!.*example).*$` to match any string except
                        "example" (negative lookahead). Matched against the
                        availability zone of the volume.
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
  --severity SEVERITY   State to report for volumes in a given status, as
                        `STATUS,STATE`. STATUS is a Cinder volume status such
                        as `available`, case-insensitive. STATE is one of
                        `ok`, `warn`, `crit` or `unknown`. Overrides the
                        built-in state for that status only, every other
                        status keeps its default. Can be specified multiple
                        times. Example: `--severity=available,warn
                        --severity=maintenance,crit`
  --timeout TIMEOUT     Network timeout in seconds. Applies to the whole run,
                        not to a single request. Default: 8 (seconds)

Documentation:
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/openstack-cinder-list/
```


## Usage Examples

```bash
./openstack-cinder-list --rc-file=/var/spool/icinga2/.openstack.cnf
```

Output:

```text
3 volumes checked: 3 in-use. 140.0GiB in total. Last status change 2026-07-13 14:28:28 UTC (1M 1W ago).

Name          ! Type ! Size     ! Bootable ! Updated (UTC)                   ! Status
--------------+------+----------+----------+---------------------------------+-------
web01--boot   ! ssd  ! 20.0GiB  ! true     ! 2026-06-02 08:59:55 (2M 3W ago) ! in-use
db01--data    ! hdd  ! 100.0GiB ! false    ! 2026-07-13 14:28:28 (1M 1W ago) ! in-use
proxy01--boot ! ssd  ! 20.0GiB  ! true     ! 2026-05-08 06:47:56 (3M 2W ago) ! in-use
```

Everything a volume carries, for the ones of a single type:

```bash
./openstack-cinder-list --rc-file=/var/spool/icinga2/.openstack.cnf --match-type=^ssd$ --lengthy
```

Output:

```text
2 volumes checked: 2 in-use. 40.0GiB in total. Last status change 2026-06-02 08:59:55 UTC (2M 3W ago).

Name          ! ID                                   ! Type ! Zone   ! Size    ! Bootable ! Attached to                                   ! Created (UTC)                   ! Updated (UTC)                   ! Status
--------------+--------------------------------------+------+--------+---------+----------+-----------------------------------------------+---------------------------------+---------------------------------+-------
web01--boot   ! 94dff704-5554-4a1d-b5eb-8dd1d0ea8099 ! ssd  ! zone-a ! 20.0GiB ! true     ! a5b52fe9-0bd2-4983-bf9b-fa8ef04c3226:/dev/vda ! 2026-06-02 08:59:22 (2M 3W ago) ! 2026-06-02 08:59:55 (2M 3W ago) ! in-use
proxy01--boot ! e4d3c2b1-a098-4765-8432-1f0e9d8c7b6a ! ssd  ! zone-b ! 20.0GiB ! true     ! d1c2b3a4-5566-4778-9900-aabbccddeeff:/dev/vda ! 2026-05-08 06:47:20 (3M 2W ago) ! 2026-05-08 06:47:56 (3M 2W ago) ! in-use
```

Show only what needs attention, and let a volume be unattached for a week before it counts:

```bash
./openstack-cinder-list --rc-file=/var/spool/icinga2/.openstack.cnf --grace-available=1W --brief
```

Output:

```text
5 volumes checked: 1 error, 1 available, 1 awaiting-transfer, 1 creating, 1 maintenance. 190.0GiB in total. Last status change 2026-08-25 06:00:31 UTC (16h 17m ago).

Name           ! Type ! Size    ! Bootable ! Updated (UTC)                   ! Status
---------------+------+---------+----------+---------------------------------+----------------------------
broken01--data ! hdd  ! 50.0GiB ! false    ! 2026-08-02 04:00:11 (3W 2D ago) ! error [CRITICAL]
handover01     ! ssd  ! 10.0GiB ! false    ! 2026-06-11 15:50:02 (2M 2W ago) ! awaiting-transfer [WARNING]
stuck01--data  ! hdd  ! 30.0GiB ! false    ! 2026-08-03 07:31:52 (3W 1D ago) ! maintenance [WARNING]
```

`spare01` was detached this morning and stays out of the way for the week `--grace-available` allows, and `new01` is being created and has the 12 hours of `--grace-transitional`.


## States

The state per volume status is what `--severity` overrides. The defaults are:

| State | Volume status |
|----|----|
| OK | `in-use`, `reserved` |
| WARN | `available` (after `--grace-available`), `awaiting-transfer`, `maintenance` |
| WARN | `attaching`, `backing-up`, `creating`, `deleting`, `detaching`, `downloading`, `extending`, `managing`, `restoring-backup`, `retyping`, `uploading` (each after `--grace-transitional`) |
| CRIT | `error`, `error_backing-up`, `error_deleting`, `error_extending`, `error_managing`, `error_restoring` |

The six `error*` states are the ones that stay until somebody acts on them. `maintenance` is a volume the cloud has taken out of service, usually after a migration that did not finish, and `awaiting-transfer` is an offer to another project that nobody accepted. `available` is a volume attached to nothing, which costs money for as long as it exists.

`in-use` is the healthy volume, and `reserved` is also where the volume of a shelved and offloaded instance stays. Everything else is a step on the way to another status: a volume normally passes through it in seconds to minutes, so one that is still there after `--grace-transitional` is stuck. The grace periods are measured from the last change the API reports for the volume, and only apply while `--severity` rates the status as something other than OK. `--severity=deleting,ok` therefore never alerts on a stuck delete, and `--severity=deleting,crit` makes it critical once the grace period is over.

* UNKNOWN if a volume reports a status this check does not rate. A later Cinder release may add one, and guessing its severity would be worse than saying so. Rate it with `--severity=<status>,<state>`.
* UNKNOWN if the rc file cannot be read, if a `--match` / `--ignore` pattern is not a valid regular expression, or if a `--match-type` / `--match-zone` filter is given while the API reports that field for no volume at all.
* WARN if the Block Storage API cannot be reached inside `--timeout` or refuses the account.
* If every volume is filtered out by `--match` or `--ignore`, the state is the one `--no-match-severity` names.
* `--always-ok` reports OK regardless.


## Perfdata / Metrics

| Name | Type | Description |
|------|------|-------------|
| total | Number | Volumes checked, after the filters |
| size | Bytes | Size of all checked volumes together |
| attaching | Number | Volumes in this status |
| available | Number | Volumes in this status |
| awaiting-transfer | Number | Volumes in this status |
| backing-up | Number | Volumes in this status |
| creating | Number | Volumes in this status |
| deleting | Number | Volumes in this status |
| detaching | Number | Volumes in this status |
| downloading | Number | Volumes in this status |
| error | Number | Volumes in this status |
| error_backing-up | Number | Volumes in this status |
| error_deleting | Number | Volumes in this status |
| error_extending | Number | Volumes in this status |
| error_managing | Number | Volumes in this status |
| error_restoring | Number | Volumes in this status |
| extending | Number | Volumes in this status |
| in-use | Number | Volumes in this status |
| maintenance | Number | Volumes in this status |
| managing | Number | Volumes in this status |
| reserved | Number | Volumes in this status |
| restoring-backup | Number | Volumes in this status |
| retyping | Number | Volumes in this status |
| uploading | Number | Volumes in this status |

A status a later Cinder release adds is reported as a metric of its own as soon as a volume sits in it.


## Troubleshooting

### `Failed to authenticate.`

Keystone rejected the credentials. Verify `OS_USERNAME`, `OS_PASSWORD` and the project in the rc file by sourcing it and running `openstack volume list` by hand. A password that was changed recently takes until the cached token expires to surface here, because the check reuses the token of the previous run; `--cache-expire=0` skips the cache for a single run.

An rc file that sets `OS_PROJECT_DOMAIN_NAME` or `OS_USER_DOMAIN_NAME` for a domain other than the default is worth a second look: a domain is addressed either by its id or by its name, and if the rc file sets both, the id wins and the name is dropped.

### A volume shows a status the table describes as unrated

A later Cinder release added a volume status that this check does not rate yet, and the check reports UNKNOWN rather than guessing. Rate it with `--severity=<status>,<state>` and open an issue so the default follows.

### A volume is stuck in a transitional status

1. Check with `openstack volume show <id>` how long the volume has been in that status (`updated_at`) and whether the operation is still running. A backup, an image upload or a retype of a large volume can take hours, and `openstack volume backup show` or the image status shows its progress.
2. If the cloud regularly runs operations that take longer than `--grace-transitional`, raise it, for example `--grace-transitional=1D`.
3. If nothing is running any more, the request was most likely lost between the Block Storage services, for example after a restart of `cinder-volume` or of the message queue. The volume log of the storage node names the last step it got to.
4. An administrator resets the volume with `openstack volume set --state <status> <id>` to the status it should be in (`available` or `in-use`), then repeats the operation. A volume stuck in `deleting` is reset to `available` and deleted again.

### A volume sits in `error` and nothing says why

The status is all the Block Storage API reports to a project account. `openstack volume show <id>` adds the fault message where the driver left one, and the volume log of the storage node has the rest. A volume in `error_deleting` usually needs `cinder-manage volume delete` or an administrator resetting its state.

### `The Block Storage API did not report the volume type of any volume`

`--match-type` or `--ignore-type` was given, but no volume in the answer carries a type. That happens on a cloud that defines none. Drop the filter, otherwise it would silently drop every volume and the project would read as empty.

### The certificate cannot be verified

`TLS certificate verification failed for https://...: self-signed certificate in certificate chain`

The cloud presents a certificate that no authority the host trusts has signed. Point `OS_CACERT` in the rc file at the CA bundle of the cloud, put that CA into the trust store of the host (`/etc/pki/ca-trust/source/anchors/` plus `update-ca-trust` on RHEL family, `/usr/local/share/ca-certificates/` plus `update-ca-certificates` on Debian family), or accept an unverified connection with `--insecure`. A bundle named in `OS_CACERT` that cannot be read is reported as such rather than silently falling back to the trust store.


## Credits, License

* Authors: [Linuxfabrik GmbH, Zurich](https://www.linuxfabrik.ch)
* License: The Unlicense, see [LICENSE file](https://unlicense.org/)
