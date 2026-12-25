# Check http-last-modified


## Overview

Checks the age of an HTTP document using its Last-Modified header. Alerts when the document age falls outside the configured ranges. A missing or unreadable modification date returns UNKNOWN.

**Data Collection**

HEAD avoids downloading the document. Use `--method=GET` if the server only returns `Last-Modified` for GET. Use the final URL. Redirects are not followed, so custom headers stay on the selected endpoint. Use seconds or durations such as `3d7s` and `1d:7d`. Without thresholds the check only reports the age.


## Fact Sheet

| Fact | Value |
|----|----|
| Check Plugin Download | <https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/http-last-modified> |
| Nagios/Icinga Check Name | `check_http_last_modified` |
| Check Interval Recommendation | Every 5 minutes |
| Can be called without parameters | No |
| Runs on | Cross-platform |
| Compiled for Windows | No (runs with Python interpreter) |
| 3rd Party Python modules | `httpx` |


## Help

```text
usage: http-last-modified [-h] [-V] [--always-ok] [-c CRIT] [--header HEADER]
                          [--insecure] [--method {GET,HEAD}] [--no-proxy]
                          [--timeout TIMEOUT] --url URL
                          [--user-agent USER_AGENT] [-w WARN]

Checks the age of an HTTP document using its Last-Modified header. Alerts when
the document age falls outside the configured ranges. A missing or unreadable
modification date returns UNKNOWN.

options:
  -h, --help            show this help message and exit
  -V, --version         show program's version number and exit
  --always-ok           Always returns OK.
  -c CRIT, --critical CRIT
                        Critical age range in seconds or durations. Supports
                        Nagios ranges. Example: `--critical=7d`
  --header HEADER       Request header in `Name: value` format. Can be
                        specified multiple times.
  --insecure            This option explicitly allows insecure SSL
                        connections.
  --method {GET,HEAD}   HTTP request method. Default: HEAD
  --no-proxy            Do not use a proxy, not even one the environment
                        names. Overrides `--proxy`.
  --timeout TIMEOUT     Network timeout in seconds. Default: 3 (seconds)
  --url URL             URL to the endpoint.
  --user-agent USER_AGENT
                        User-Agent sent with the request.
  -w WARN, --warning WARN
                        Warning age range in seconds or durations. Supports
                        Nagios ranges. Example: `--warning=1d:7d`

Documentation:
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/http-last-modified/
```


## Usage Examples

```bash
./http-last-modified --url=https://example.com/report.csv --warning=1d --critical=2d
```

```text
Last-Modified: 2026-01-01 10:00:00 (1h ago).|'age'=3600s;86400;172800;0 'time'=0.039s;;;0
```


## States

OK inside both ranges. WARN or CRIT outside the corresponding range. UNKNOWN on a failed request, a missing or invalid date, or a date in the future.

`--always-ok` reports OK for threshold violations.


## Perfdata / Metrics

| Name | Type | Description |
|----|----|----|
| age | Seconds | Time since the document was last modified. |
| time | Seconds | Time to receive the response headers. |


## Troubleshooting

### `Missing Last-Modified header.`

Some servers omit this header for HEAD requests. Retry with `--method=GET`. If the final response still omits it, configure the origin to send the document modification time.


## Credits, License

* License: The Unlicense, see [LICENSE file](https://unlicense.org/).
