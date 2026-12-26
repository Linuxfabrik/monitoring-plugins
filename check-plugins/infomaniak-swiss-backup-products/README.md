# Check infomaniak-swiss-backup-products


## Overview

Checks Infomaniak Swiss Backup product details via the Infomaniak API. Alerts when products are locked, maintenance window is active, or storage quota is exceeded. Products can be filtered by customer or tag. API answers are kept in a local cache for `--cache-expire` minutes, so several checks against the same account, for example one per customer, share one set of API requests and stay below the API rate limit.

**Important Notes:**

* Works with the Infomaniak Swiss Backup API v1
* Links:

    * Swiss Backup: <https://www.infomaniak.com/en/swiss-backup>
    * API Documentation: <https://developer.infomaniak.com/docs/api/get/1/swiss_backups>
    * API Tokens: <https://manager.infomaniak.com/v3/$ACCOUNT_ID/ng/accounts/token>


**Data Collection:**

* Queries the Infomaniak API for all Swiss Backup product details
* Caches every successful API answer in a local SQLite database for `--cache-expire` minutes (default: 10). The cache is shared by `infomaniak-swiss-backup-devices` and `infomaniak-swiss-backup-products` and by all checks that use the same token
* `--match='^tag03$'` selects products whose customer name or any individual tag matches, even if other tags differ. `--ignore`, `--ignore-customer` and `--ignore-tag` take precedence. In an Icinga custom variable, write `$` as `$$`
* Requires a Bearer Token from Infomaniak
* Output table is sorted by the "Tags" column
* In the table output, the column header "Dev" means the number of devices created, "Maint." stands for "Maintenance", and "Busy" corresponds to the API field `has_operation_in_progress`


## Fact Sheet

| Fact | Value |
|----|----|
| Check Plugin Download                 | <https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/infomaniak-swiss-backup-products> |
| Nagios/Icinga Check Name              | `check_infomaniak_swiss_backup_products` |
| Check Interval Recommendation         | Every hour |
| Can be called without parameters      | No (`--account-id` and `--token` are required) |
| Runs on                               | Cross-platform |
| Compiled for Windows                  | No (runs with Python interpreter) |


## Help

```text
usage: infomaniak-swiss-backup-products [-h] [-V] --account-id ACCOUNT_ID
                                        [--always-ok]
                                        [--cache-expire CACHE_EXPIRE]
                                        [-c CRIT] [--ignore IGNORE]
                                        [--ignore-customer IGNORE_CUSTOMER]
                                        [--ignore-tag IGNORE_TAG] [--insecure]
                                        [--match MATCH] [--no-perfdata]
                                        [--no-proxy] [--proxy PROXY]
                                        [--severity {warn,crit}]
                                        [--timeout TIMEOUT] --token TOKEN
                                        [-w WARN]

Checks Infomaniak Swiss Backup product details via the Infomaniak API. Alerts
when products are locked, maintenance window is active, or storage quota is
exceeded. Products can be filtered by customer or tag. API answers are kept in
a local cache for `--cache-expire` minutes, so several checks against the same
account, for example one per customer, share one set of API requests and stay
below the API rate limit.

optional arguments:
  -h, --help            show this help message and exit
  -V, --version         show program's version number and exit
  --account-id ACCOUNT_ID
                        Infomaniak Account-ID.
  --always-ok           Always returns OK.
  --cache-expire CACHE_EXPIRE
                        The amount of time after which the credential/data
                        cache expires, in minutes. `0` disables the cache.
                        Default: 10
  -c CRIT, --critical CRIT
                        CRIT threshold for the expiration date, in days.
                        Default: 3
  --ignore IGNORE       Exclude products by customer or tag. Uses Python
                        regular expressions. Case-sensitive by default. Can be
                        specified multiple times. Examples: `--ignore=^test`
                        or `--ignore=(?i)^test`.
  --ignore-customer IGNORE_CUSTOMER
                        Any product whose customer name matches this Python
                        regex will be ignored. Can be specified multiple
                        times. Example: `--ignore-customer='(?i)test'`.
  --ignore-tag IGNORE_TAG
                        Any product whose tag matches this Python regex will
                        be ignored. Can be specified multiple times. Example:
                        `--ignore-tag='(?i)deprecated'`.
  --insecure            This option explicitly allows insecure SSL
                        connections.
  --match MATCH         Select products by customer or tag. Filter by this
                        Python regular expression. Case-sensitive by default;
                        use `(?i)` for case-insensitive matching. Can be
                        specified multiple times. If both `--match` and
                        `--ignore` are given, an item must match `--match` AND
                        not match `--ignore` to be reported (include first,
                        exclude second). Examples: `(?i)example` to match
                        "example" regardless of case. `^(?!.*example).*$` to
                        match any string except "example" (negative
                        lookahead).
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
  --severity {warn,crit}
                        Severity for alerting on locked, maintenance, or busy
                        products. Default: warn
  --timeout TIMEOUT     Network timeout in seconds. Default: 8 (seconds)
  --token TOKEN         Infomaniak API token.
  -w WARN, --warning WARN
                        WARN threshold for the expiration date, in days.
                        Default: 5

Documentation:
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/infomaniak-swiss-backup-products/
```


## Usage Examples

```bash
./infomaniak-swiss-backup-products --token=TOKEN --account-id=200999 --warning=21 --severity=crit
```

Output:

```text
Everything is ok.

ID    ! Customer     ! Tag  ! Size (alloc/avail)  ! Dev ! Maint. ! Locked ! Busy  ! Expires in
------+--------------+------+---------------------+-----+--------+--------+-------+------------
55577 ! BK-200999-1  ! prod ! 9.1TiB / 9.1TiB     ! 1   ! False  ! False  ! False ! 11M 2W
55556 ! BK-200999-2  ! test ! 186.3GiB / 186.3GiB ! 2   ! False  ! False  ! False ! 10M 5D
55558 ! BK-200999-3  ! prod ! 4.5TiB / 4.5TiB     ! 2   ! False  ! False  ! False ! 9M 4D
55560 ! BK-200999-4  ! test ! 1.8TiB / 1.8TiB     ! 1   ! False  ! False  ! False ! 8M 3D
```


## States

* OK if all products are within their expiration thresholds and none are locked, in maintenance, or busy.
* WARN if `--severity=warn` (default) and a product is locked, in maintenance, or has an operation in progress.
* WARN if a product expires within `--warning` (default: 5) days.
* CRIT if `--severity=crit` and a product is locked, in maintenance, or has an operation in progress.
* CRIT if a product expires within `--critical` (default: 3) days.
* UNKNOWN on invalid command-line arguments.
* `--always-ok` suppresses all alerts and always returns OK.


## Perfdata / Metrics

| Name | Type | Description |
|----|----|----|
| \<ID\>-busy | Number | 0 = not busy, 1 = operation in progress. |
| \<ID\>-locked | Number | 0 = unlocked, 1 = locked. |
| \<ID\>-maintenance | Number | 0 = not in maintenance, 1 = in maintenance. |
| \<ID\>-size | Bytes | Available storage space. |
| \<ID\>-storage_reserved | Bytes | Allocated storage space. |


## Credits, License

* Authors: [Linuxfabrik GmbH, Zurich](https://www.linuxfabrik.ch)
* License: The Unlicense, see [LICENSE file](https://unlicense.org/).
