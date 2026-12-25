# Check security-headers


## Overview

Checks HTTP response security headers and grades their presence and quality. Reports missing protections and headers that disclose server information.

**Data Collection**

The check sends GET by default and reads only the response headers. Use the final URL because redirects are not followed. Select HTTP/2 with `--http-version=2`. HTTP/1.1 is the default.

Each failing header lowers the grade by one step, regardless of how many findings it has. The scale is A+ (12), A (11), B (9), C (7), D (5), E (3), F (0). This local grading policy does not reproduce an external service's score.

* CSP is checked for unsafe inline code, unsafe evaluation and wildcards in default, script and style sources. A restrictive frame-ancestors directive can replace X-Frame-Options unless that header is explicitly required.
* HSTS needs positive max-age, includeSubDomains and preload. Additional age ranges apply to valid max-age values. This checks the advertised policy only.
* Permissions-Policy must be present. The table shows accepted values for failed cross-origin, referrer, framing and content-type checks.
* Server, X-Powered-By, X-AspNet-Version and X-AspNetMvc-Version disclose server details.

Use `--ignore='^Server$,^X-Powered-By$'` to omit checks and their metrics. Use `--require=Content-Security-Policy,Strict-Transport-Security` to enforce presence. Only enabled header names can be required. Combine `--lengthy` and `--brief` to show only failing rows. Detailed output includes header values.


## Fact Sheet

| Fact | Value |
|----|----|
| Check Plugin Download | <https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/security-headers> |
| Nagios/Icinga Check Name | `check_security_headers` |
| Check Interval Recommendation | Every 5 minutes |
| Can be called without parameters | No |
| Runs on | Cross-platform |
| Compiled for Windows | No (runs with Python interpreter) |
| 3rd Party Python modules | `httpx`, `h2` for HTTP/2 |


## Help

```text
usage: security-headers [-h] [-V] [--always-ok] [--brief] [-c CRIT]
                        [--header HEADER] [--hsts-crit-max-age HSTS_CRIT]
                        [--hsts-warn-max-age HSTS_WARN]
                        [--http-version {1.1,2}] [--ignore IGNORE]
                        [--insecure] [--lengthy] [--method {GET,HEAD}]
                        [--no-proxy] [--require REQUIRE] [--timeout TIMEOUT]
                        --url URL [--user-agent USER_AGENT] [-w WARN]

Checks HTTP response security headers and grades their presence and quality.
Reports missing protections and headers that disclose server information.

options:
  -h, --help            show this help message and exit
  -V, --version         show program's version number and exit
  --always-ok           Always returns OK.
  --brief               Hide passing rows in the detailed table.
  -c CRIT, --critical CRIT
                        Critical Nagios grade range. Default: 5:
  --header HEADER       Request header in `Name: value` format. Can be
                        specified multiple times.
  --hsts-crit-max-age HSTS_CRIT
                        Critical Nagios range for HSTS max-age in seconds or
                        durations, e.g. 30d:
  --hsts-warn-max-age HSTS_WARN
                        Warning Nagios range for HSTS max-age in seconds or
                        durations, e.g. 180d:
  --http-version {1.1,2}
                        Required HTTP version. Default: 1.1
  --ignore IGNORE       Comma-separated case-insensitive regular expressions
                        for header names to skip.
  --insecure            This option explicitly allows insecure SSL
                        connections.
  --lengthy             Show a table with header values and findings.
  --method {GET,HEAD}   HTTP request method. Default: GET
  --no-proxy            Do not use a proxy, not even one the environment
                        names. Overrides `--proxy`.
  --require REQUIRE     Comma-separated header names required even if the
                        grade passes.
  --timeout TIMEOUT     Network timeout in seconds. Default: 3 (seconds)
  --url URL             URL to the endpoint.
  --user-agent USER_AGENT
                        User-Agent sent with the request.
  -w WARN, --warning WARN
                        Warning Nagios grade range. Default: 9:

Documentation:
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/security-headers/
```


## Usage Examples

```bash
./security-headers --url=https://example.com/ --hsts-warn-max-age=180d:
```

```text
Grade A+ (12/12), 0 of 13 checks failed.
```


To inspect failing headers and their values, combine `--lengthy` with `--brief`. The examples omit performance data.

```bash
./security-headers --url=https://example.com/ --lengthy --brief
```

```text
Grade A (11/12), 1 of 13 checks failed.

Header ! Status ! Value ! Issue
-------+--------+-------+-----------------------------
Server ! FAIL   ! nginx ! Server information disclosed
```


## States

WARN below B and CRIT below D by default. Disclosure headers trigger at least WARN. A missing required header triggers CRIT. HSTS ranges can raise the state independently. Request failures and invalid configuration return UNKNOWN.

`--always-ok` reports OK for threshold violations.


## Perfdata / Metrics

Presence metrics are 1 for a non-empty header and 0 otherwise. Ignored headers have no metric.

| Name | Type | Description |
|----|----|----|
| grade | Number | Overall grade from 0 to 12. |
| csp_present | Number | Content-Security-Policy is non-empty. |
| coep_present | Number | Cross-Origin-Embedder-Policy is non-empty. |
| coop_present | Number | Cross-Origin-Opener-Policy is non-empty. |
| corp_present | Number | Cross-Origin-Resource-Policy is non-empty. |
| permissions_policy_present | Number | Permissions-Policy is non-empty. |
| referrer_policy_present | Number | Referrer-Policy is non-empty. |
| hsts_present | Number | Strict-Transport-Security is non-empty. |
| xcto_present | Number | X-Content-Type-Options is non-empty. |
| xfo_present | Number | X-Frame-Options is non-empty. |
| server_present | Number | Server is non-empty. |
| powered_by_present | Number | X-Powered-By is non-empty. |
| aspnet_present | Number | X-AspNet-Version is non-empty. |
| aspnetmvc_present | Number | X-AspNetMvc-Version is non-empty. |


## Credits, License

* License: The Unlicense, see [LICENSE file](https://unlicense.org/).
