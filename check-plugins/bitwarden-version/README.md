# Check bitwarden-version


## Overview

Checks if a newer version of Bitwarden is available by comparing the installed version, queried from the config API of a self-hosted Bitwarden server, against the latest release on the GitHub releases API. Alerts when the installed version is outdated.

**Important Notes:**

* The check is made for the self-hosted Bitwarden server built from the `ghcr.io/bitwarden/*` images, however it is deployed (`bitwarden.sh`, Compose, Podman Quadlets).
* The latest release is the one of [bitwarden/self-host](https://github.com/bitwarden/self-host/releases). A release tag and the server version it ships can differ, so the check compares against the server version the release names, not against the tag. The web vault and Key Connector have versions of their own, which the check does not compare.
* Only stable releases are considered. GitHub's "latest release" endpoint returns the most recent non-prerelease, non-draft release.
* Third-party servers that speak the Bitwarden API, such as Vaultwarden, report the Bitwarden API version they imitate instead of their own release. The check names them and returns UNKNOWN instead of comparing a version that never matches.
* The check needs to reach `api.github.com` and `raw.githubusercontent.com`. `--proxy` also applies to the request to `--url`: where only the way to GitHub leads through a proxy and the server is on localhost, set the proxy in the environment and list `localhost` in `no_proxy`. Behind a proxy that inspects TLS, add the CA of the proxy to the system trust store: the certificate of GitHub is always verified, also with `--insecure`.

**Data Collection:**

* Fetches `<url>/api/config` from the Bitwarden server and reads its `version`; the endpoint needs no authentication
* Queries the GitHub releases API for the latest release of `bitwarden/self-host` and fetches the `version.json` at that tag
* Caches the latest version information locally to reduce API calls (default: 24 hours)


## Fact Sheet

| Fact | Value |
|----|----|
| Check Plugin Download                 | <https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/bitwarden-version> |
| Nagios/Icinga Check Name              | `check_bitwarden_version` |
| Check Interval Recommendation         | Every day |
| Can be called without parameters      | Yes |
| Runs on                               | Cross-platform |
| Compiled for Windows                  | No (runs with Python interpreter) |
| Uses State File                       | `$TEMP/linuxfabrik-monitoring-plugins-cache.db` |


## Help

```text
usage: bitwarden-version [-h] [-V] [--always-ok] [--cache-expire CACHE_EXPIRE]
                         [--insecure] [--no-perfdata] [--no-proxy]
                         [--proxy PROXY] [--timeout TIMEOUT] [--url URL]

Checks if a newer version of Bitwarden is available by comparing the installed
version, queried from the config API of a self-hosted Bitwarden server,
against the latest release on the GitHub releases API. Alerts when the
installed version is outdated.

options:
  -h, --help            show this help message and exit
  -V, --version         show program's version number and exit
  --always-ok           Always returns OK.
  --cache-expire CACHE_EXPIRE
                        The amount of time after which the cached latest
                        release expires, in hours. Default: 24
  --insecure            This option explicitly allows insecure SSL
                        connections. Applies to the monitored product only,
                        the certificate of GitHub is always verified.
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
  --timeout TIMEOUT     Network timeout in seconds. Default: 3 (seconds)
  --url URL             Bitwarden server URL, the address the clients use,
                        without `/api`. Example:
                        `--url=https://vault.example.com`. Default:
                        http://localhost

Documentation:
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/bitwarden-version/
```


## Usage Examples

On the Bitwarden host, where the installer publishes the server on port 80 by default:

```bash
./bitwarden-version
```

Output:

```text
Bitwarden v2026.11.3 is up to date
```

From anywhere, against the address the clients use:

```bash
./bitwarden-version --url=https://vault.example.com
```

Output:

```text
Bitwarden v2026.10.1 installed, Bitwarden v2026.11.3 available [WARNING]
```


## States

* OK if the installed version is up to date.
* WARN if a newer version is available.
* UNKNOWN if the server does not answer on `--url`, answers with something other than a Bitwarden configuration, or is a third-party server such as Vaultwarden.
* UNKNOWN if the latest release cannot be fetched from GitHub.
* `--always-ok` suppresses all alerts and always returns OK.


## Perfdata / Metrics

| Name | Type | Description |
|----|----|----|
| bitwarden-version | Number | Installed Bitwarden version as float. For example, "2026.10.1" becomes "2026.010001". |


## Troubleshooting

### `Bitwarden not found at ...`

The address answers with JSON, but not with a Bitwarden configuration. Point `--url` at the address the Bitwarden clients use as server URL, without `/api`: the check appends `/api/config` itself.

### The server answers with 404

`HTTP error "404 Not Found" while fetching http://localhost/api/config`

Something other than a Bitwarden server answers on `--url`, or a reverse proxy in front of it does not pass `/api/` on. `curl http://localhost/api/config` on the Bitwarden host shows whether the server itself answers.

### `... is Vaultwarden, not a Bitwarden server.`

The server names itself in its configuration, which only third-party servers do. Their releases have their own numbering, so this check cannot tell whether such a server is outdated. Remove the service from this host.

### GitHub refuses the request

`GitHub refused the request with HTTP 403. Without a token the API allows 60 requests per hour and IP address; supply one or ask less often.`

The anonymous GitHub API allows 60 requests per hour and IP address, shared by everything that leaves through the same address. The check takes no token, so raise `--cache-expire`, or let the hosts reach GitHub through different addresses.


## Credits, License

* Authors: [Linuxfabrik GmbH, Zurich](https://www.linuxfabrik.ch)
* License: The Unlicense, see [LICENSE file](https://unlicense.org/).
