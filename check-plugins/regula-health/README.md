# Check regula-health


## Overview

Checks a Regula web service, such as the Document Reader or the Face SDK, through its health and readiness endpoints. Reports the product version, the state of the license and, for the Document Reader, the documents database in use. Alerts when the service does not answer, when it runs without a valid license, or when the license is about to expire.

**Important Notes:**

* A Regula web service starts and answers requests to its health endpoint even without a valid license, so a running systemd unit or an HTTP 200 from `/api/healthz` alone says nothing about whether it is usable. This check therefore also asks the readiness endpoint, which is what Regula provides to validate the license.
* One call covers one service. A host running both the Document Reader and the Face SDK needs two services, each with its own `--url`.
* A service that does not answer ends in WARN, not UNKNOWN, since telling whether the service answers is what this check is for.
* Regula documentation: [Document Reader monitoring](https://docs.regulaforensics.com/develop/doc-reader-sdk/web-service/administration/monitoring/), [Face SDK monitoring](https://docs.regulaforensics.com/develop/face-sdk/web-service/administration/monitoring/)

**Data Collection:**

* Requests `/api/healthz` below `--url` for the product name, version, license details and documents database, then `/api/readyz` for the verdict on the license (HTTP 200 for a valid license, HTTP 400 otherwise)
* Both endpoints are unauthenticated
* The days the license has left are calculated from the end date in the health document. A license without an end date is reported as such and is not subject to the thresholds


## Fact Sheet

| Fact | Value |
|----|----|
| Check Plugin Download                 | <https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/regula-health> |
| Nagios/Icinga Check Name              | `check_regula_health` |
| Check Interval Recommendation         | Every minute |
| Can be called without parameters      | Yes |
| Runs on                               | Cross-platform |
| Compiled for Windows                  | No (runs with Python interpreter) |


## Help

```text
usage: regula-health [-h] [-V] [--always-ok] [-c CRIT] [--insecure]
                     [--no-perfdata] [--no-proxy] [--proxy PROXY]
                     [--timeout TIMEOUT] [-u URL] [-w WARN]

Checks a Regula web service, such as the Document Reader or the Face SDK,
through its health and readiness endpoints. Reports the product version, the
state of the license and, for the Document Reader, the documents database in
use. Alerts when the service does not answer, when it runs without a valid
license, or when the license is about to expire.

options:
  -h, --help           show this help message and exit
  -V, --version        show program's version number and exit
  --always-ok          Always returns OK.
  -c, --critical CRIT  CRIT threshold for the number of days the license has
                       left. Not set by default, so the check never returns
                       CRIT on its own. Supports Nagios ranges. Example:
                       `--critical=7:`
  --insecure           This option explicitly allows insecure SSL connections.
  --no-perfdata        Suppress the performance data section from the output.
                       The status message and the exit code are unaffected, so
                       alerting keeps working while trending data is dropped.
  --no-proxy           Do not use a proxy, not even one the environment names.
                       Overrides `--proxy`.
  --proxy PROXY        Proxy to reach the target through. The scheme defaults
                       to `http` when omitted. Overrides the proxy the
                       environment names (`http_proxy`, `https_proxy`,
                       `all_proxy`) together with the exceptions it lists in
                       `no_proxy`, and is itself overridden by `--no-proxy`.
                       Without either parameter the environment applies.
                       Credentials belong into the environment variable rather
                       than here, because a command-line argument is visible
                       to every user on the host. Example:
                       `--proxy=http://proxy.example.com:3128`.
  --timeout TIMEOUT    Network timeout in seconds. Default: 3 (seconds)
  -u, --url URL        Base URL of the Regula web service, without the
                       `/api/...` path. The Document Reader listens on port
                       8080 by default, the Face SDK on 41101. Example:
                       `--url=http://localhost:41101`. Default:
                       http://localhost:8080
  -w, --warning WARN   WARN threshold for the number of days the license has
                       left. Supports Nagios ranges. Default: 30:

Documentation:
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/regula-health/
```


## Usage Examples

The Document Reader on its default port:

```bash
./regula-health
```

Output:

```text
Regula Document Reader Web API 9.5.320525.2224, license valid until 2027-01-31 (44d left)

Documents database: FullAuth 320525 from 2026-05-27
```

The Face SDK, with a license that has no end date:

```bash
./regula-health --url=http://localhost:41101
```

Output:

```text
Regula Face Recognition Web API 8.2.694.1636, license valid without an end date
```

A service running without a valid license:

```text
Regula Document Reader Web API 9.5.320525.2224, no valid license [WARNING]

The service answers, but reports that its license is not valid. Its log names the reason at startup, for example `ONLINE_LICENSE_INACTIVE` if Regula's license server refuses the license.

Documents database: FullAuth 320525 from 2026-05-27
```


## States

* OK if the service answers and its license is valid, with more days left than `--warning` asks for, or without an end date.
* WARN if the days the license has left are outside the `--warning` range (default: `30:`, fewer than 30 days).
* WARN if `/api/healthz` cannot be fetched: connection refused, timeout, TLS error or an HTTP error status.
* WARN if `/api/readyz` reports that the license is not valid.
* CRIT only if `--critical` is given and the days the license has left are outside its range, for example `--critical=7:` for fewer than 7 days. Without it, the check never returns CRIT.
* UNKNOWN if `/api/healthz` answers with something other than a Regula health document, or `/api/readyz` with an HTTP status other than 200 or 400.
* `--always-ok` suppresses all alerts and always returns OK.


## Perfdata / Metrics

| Name | Type | Description |
|----|----|----|
| license_days_left | Number | Days until the license ends. Missing while the license is not valid or has no end date. |


## Troubleshooting

### `no valid license`

The service runs, but its license check failed. The service logs the reason when it starts. For a package installation, search the journal of the unit:

```bash
sudo journalctl --boot --unit=regula-document-reader-webapi.service | grep --ignore-case licen
sudo journalctl --boot --unit=face-rec-service.service | grep --ignore-case licen
```

`ONLINE_LICENSE_INACTIVE` means Regula's license server refused the license, so the next step is the vendor. The log also shows where the service looked for a license: the `REGULA_LICENSE` environment variable and the file `extBin/unix/regula.license` below the installation directory, which has to be readable by the user the service runs as. With an online license, the service contacts Regula's license server when it starts, so it needs outbound HTTPS access.

### No Regula health document

`/api/healthz did not return a Regula health document. Does --url point to a Regula web service?`

`--url` points to something that answers, but is not a Regula web service. Give the base URL only, without `/api/healthz`, and check the port: 8080 for the Document Reader, 41101 for the Face SDK, unless `service.webServer.port` in the service's `config.yaml` says otherwise.

### `Connection refused`

Nothing listens on the address and port in `--url`. Check that the service is running (`systemctl status regula-document-reader-webapi.service` or `systemctl status face-rec-service.service`) and compare the port with `service.webServer.port` in its `config.yaml`. With `service.webServer.ssl.enabled: true`, use `https://` in `--url`, plus `--insecure` for a self-signed certificate.


## Credits, License

* Authors: [Linuxfabrik GmbH, Zurich](https://www.linuxfabrik.ch)
* License: The Unlicense, see [LICENSE file](https://unlicense.org/).
