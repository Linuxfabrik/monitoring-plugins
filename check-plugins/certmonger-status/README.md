# Check certmonger-status

## Overview

Checks the certificates that certmonger tracks and renews on this host, for example those issued by a FreeIPA CA. Alerts when a certificate is about to expire, when a request is stuck and needs an administrator, or when certmonger cannot reach its CA, so a renewal that does not go through is noticed while the certificate is still valid. Requests can be filtered by their ID using regular expressions. Supports extended reporting via `--lengthy`. Requires root or sudo.

**Important Notes:**

* certmonger only answers root, so the check runs with sudo. A host that has not deployed the sudoers file makes the service report UNKNOWN until it has.
* certmonger starts renewing 28 days before a certificate expires. The default thresholds of 21 and 7 days therefore stay quiet during a regular renewal and alert only once it has been failing for a week. Thresholds of 28 days or more warn before every renewal.
* `MONITORING` is the resting state of a request: certmonger holds a certificate, watches its expiry and has nothing to do. It does not mean that all is well, as the next two notes show. The table therefore has two columns: "Status" is what certmonger says, "State" is the verdict of the check after it also judged the time left, the stuck flag and the error message of the CA.
* certmonger does not say that a certificate has run out. An expired certificate is still listed as `MONITORING` and not stuck, with or without automatic renewal, which is why the check judges the time left itself.
* A renewal that fails for a certificate that still exists puts the request back to `MONITORING`. The error message of the CA is all that is left of the attempt, and the check alerts on it for as long as certmonger keeps it, which is until the next successful submission.
* A request that was told not to renew (`auto-renew: no`) is only watched by certmonger, so its certificate expires unless somebody renews it. The check reports it by the time left like every other request.
* On a FreeIPA server certmonger also tracks the certificates of the IPA services themselves, most of them stored in NSS databases. They are checked like every other request, because an IPA server whose own certificates expire stops working. certmonger tracks them under the time they were added instead of a name, so the check prints the NSS nickname or the file of the certificate next to such an ID, for example `20261213140628 (ocspSigningCert cert-pki-ca)`.
* Asking certmonger starts its service if it is stopped, so this check does not notice a stopped certmonger. Monitor `certmonger.service` with [systemd-unit](https://linuxfabrik.github.io/monitoring-plugins/check-plugins/systemd-unit/), as the certmonger Service Set does.
* The check reports the certificates a host holds, not the ones a service delivers. A renewed certificate that the service never loaded stays unnoticed here. Pair it with [cert](https://linuxfabrik.github.io/monitoring-plugins/check-plugins/cert/) against the served endpoint.

**Data Collection:**

* Runs `getcert list --utc` and evaluates every request it prints, whatever CA it belongs to. Nothing is fetched over the network and no certificate file is opened.
* Requests can be limited with `--match` and excluded with `--ignore`, both case-sensitive Python regular expressions matched against the request ID; use `(?i)` for case-insensitive matching. An item hit by `--ignore` is dropped even if it also matches `--match`.
* Every finding comes with the `getcert` command that retries the request.


## Fact Sheet

| Fact | Value |
|----|----|
| Check Plugin Download                 | <https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/certmonger-status> |
| Nagios/Icinga Check Name              | `check_certmonger_status` |
| Check Interval Recommendation         | Every 4 hours |
| Can be called without parameters      | Yes |
| Runs on                               | Linux |
| Compiled for Windows                  | No |
| Requirements                          | command-line tool `getcert` (certmonger); User with higher permissions |


## Help

```text
usage: certmonger-status [-h] [-V] [--always-ok] [--brief] [-c CRIT]
                         [--ignore IGNORE] [--lengthy] [--match MATCH]
                         [--no-match-severity {ok,warn,crit,unknown}]
                         [--no-perfdata] [--timeout TIMEOUT] [-w WARN]

Checks the certificates that certmonger tracks and renews on this host, for
example those issued by a FreeIPA CA. Alerts when a certificate is about to
expire, when a request is stuck and needs an administrator, or when certmonger
cannot reach its CA, so a renewal that does not go through is noticed while
the certificate is still valid. Requests can be filtered by their ID using
regular expressions. Supports extended reporting via --lengthy. Requires root
or sudo.

options:
  -h, --help            show this help message and exit
  -V, --version         show program's version number and exit
  --always-ok           Always returns OK.
  --brief               Hide the rows that are within the thresholds and show
                        only those in a WARN or CRIT state. Perfdata and
                        alerting are unaffected: every item still emits
                        performance data and still drives the overall check
                        state, so this is safe to leave on.
  -c, --critical CRIT   CRIT threshold for the number of days a certificate
                        has left. Supports Nagios ranges. Default: 7:
  --ignore IGNORE       Any item matching this Python regex will be ignored.
                        Can be specified multiple times. Example:
                        `(?i)linuxfabrik` for a case-insensitive match.
  --lengthy             Extended reporting.
  --match MATCH         Filter by this Python regular expression. Case-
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
  --timeout TIMEOUT     Network timeout in seconds. Default: 8 (seconds)
  -w, --warning WARN    WARN threshold for the number of days a certificate
                        has left. Supports Nagios ranges. Default: 21:

Documentation:
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/certmonger-status/
```


## Usage Examples

```bash
./certmonger-status
```

Output:

```text
Everything is ok. 2 requests tracked by certmonger, the next certificate expires in 11M 34D (web1).

Request ! CA    ! Status     ! Validity           ! State
--------+-------+------------+--------------------+------
web1    ! local ! MONITORING ! expires in 11M 34D ! [OK]
db1     ! local ! MONITORING ! expires in 11M 34D ! [OK]
```

A FreeIPA client on which the CA refused three requests. Two of them are retried by certmonger, the third is stuck until somebody corrects it:

```bash
./certmonger-status
```

Output:

```text
3 of 6 requests need attention. The next certificate expires in 2Y 23h (www.example.com).

* db-ec: CA_UNREACHABLE - Server at https://ipa.example.com/ipa/json failed request, will retry: 4301 (Certificate operation cannot be completed: Key Type RSA Not Matched). [WARNING]
* db-alias: CA_UNREACHABLE - Server at https://ipa.example.com/ipa/json failed request, will retry: 4001 (The service principal for subject alt name unknown.example.com in certificate request does not exist). [WARNING]
* app: CA_REJECTED, stuck - Server at https://ipa.example.com/ipa/json denied our request, giving up: 3009 (invalid 'csr': hostname in subject of request 'app.example.com' does not match name or aliases of principal 'host/www.example.com@EXAMPLE.COM'). [WARNING]

Recommendations:
* db-ec: certmonger tries again on its own schedule. Fix the cause, then retry right away with `sudo getcert resubmit --id=db-ec`
* db-alias: certmonger tries again on its own schedule. Fix the cause, then retry right away with `sudo getcert resubmit --id=db-alias`
* app: certmonger does not retry this request on its own. Fix the cause, then run `sudo getcert resubmit --id=app`

Request         ! CA  ! Status             ! Validity           ! State
----------------+-----+--------------------+--------------------+----------
www.example.com ! IPA ! MONITORING         ! expires in 2Y 23h  ! [OK]
db.example.com  ! IPA ! MONITORING         ! expires in 2Y 23h  ! [OK]
git.example.com ! IPA ! MONITORING         ! expires in 2Y 23h  ! [OK]
db-ec           ! IPA ! CA_UNREACHABLE     ! no certificate yet ! [WARNING]
db-alias        ! IPA ! CA_UNREACHABLE     ! no certificate yet ! [WARNING]
app             ! IPA ! CA_REJECTED, stuck ! no certificate yet ! [WARNING]
```

A request that never got a certificate because the CA cannot be reached, next to a healthy one:

```bash
./certmonger-status
```

Output:

```text
1 of 2 requests needs attention. The next certificate expires in 11M 34D (web1).

* new-ipa: CA_UNREACHABLE - Error setting up ccache for "host" service on client using default keytab: Cannot resolve network address for KDC in requested realm. [WARNING]

Recommendations:
* new-ipa: certmonger tries again on its own schedule. Fix the cause, then retry right away with `sudo getcert resubmit --id=new-ipa`

Request ! CA    ! Status         ! Validity           ! State
--------+-------+----------------+--------------------+----------
new-ipa ! IPA   ! CA_UNREACHABLE ! no certificate yet ! [WARNING]
web1    ! local ! MONITORING     ! expires in 11M 34D ! [OK]
```

`--lengthy` adds the subject, where the certificate is stored, the expiry date and whether certmonger renews it:

```bash
./certmonger-status --lengthy
```

Output:

```text
Everything is ok. 1 request tracked by certmonger, the next certificate expires in 11M 34D (web1).

Request ID ! CA    ! Subject             ! Certificate                 ! Status     ! Expires (UTC)           ! Auto-renew ! Validity           ! State
-----------+-------+---------------------+-----------------------------+------------+-------------------------+------------+--------------------+------
web1       ! local ! CN=web1.example.com ! /etc/pki/tls/certs/web1.crt ! MONITORING ! 2027-12-13 13:51:19 UTC ! yes        ! expires in 11M 34D ! [OK]
```


## States

* OK if no request is in trouble and every certificate has more days left than `--warning` allows.
* OK if certmonger tracks nothing.
* WARN if the days left are below `--warning` (default: 21 days).
* WARN if certmonger marks a request as stuck, which means it will not continue without an administrator, for example after the CA rejected the request (`CA_REJECTED`).
* WARN if a request is in the state `CA_UNREACHABLE`.
* WARN if a request carries an error message of the CA from a failed submission, whatever state it is in.
* CRIT if the days left are below `--critical` (default: 7 days).
* CRIT if a certificate has expired, regardless of the thresholds.
* The state of a request is the worst of everything found for it.
* WARN if the `getcert` command is not installed, because a host this check was deployed to is expected to run certmonger.
* WARN if certmonger does not answer within `--timeout`.
* UNKNOWN if the check does not run as root, if certmonger does not answer, on an invalid `--match` or `--ignore` pattern, or on invalid command-line arguments.
* `--no-match-severity` sets the state reported when the filters match no request (default: `ok`); set it to `warn`, `crit`, or `unknown` to alert on an empty selection instead of silently returning OK.
* `--always-ok` suppresses all alerts and always returns OK.


## Perfdata / Metrics

| Name | Type | Description |
|----|----|----|
| certmonger_days_left | Number | Days until the certificate that expires first runs out. Negative once it has expired. Missing as long as no request has a certificate. |
| certmonger_needing_attention | Number | Requests in a WARN or CRIT state. |
| certmonger_requests | Number | Requests certmonger tracks, after `--match` and `--ignore`. |


## Troubleshooting

### `certmonger only answers root.`

Deploy the sudoers file from `assets/sudoers/` and use the `-sudo` variant of the Icinga Director service template, or call the check with `sudo`.

### A request reports an error of the CA

The text after the status is what the CA or the certmonger helper answered. Fix what it names, for example a missing service principal or a host name that does not match the principal, then run the `getcert resubmit` command from the recommendation. `sudo getcert list --id=<request>` shows the request in full, and `journalctl --unit=certmonger` what certmonger did.

### `The getcert command is not installed on this host.`

Install certmonger, or stop running this check on this host. On a host managed with the certmonger Service Set, the service disappears once certmonger tracks nothing any more.


## Credits, License

* Authors: [Linuxfabrik GmbH, Zurich](https://www.linuxfabrik.ch)
* License: The Unlicense, see [LICENSE file](https://unlicense.org/).
