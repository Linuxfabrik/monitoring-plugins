# Check regula-version


## Overview

Checks if a newer version of a Regula web service, such as the Document Reader or the Face SDK, is available by comparing the installed version, queried from the health endpoint of the service, against the releases in the vendor's package repository. Alerts when the installed version is outdated. A newer major, minor or patch release can each be tolerated for a configurable time after it was published, so a host that follows the vendor's monthly releases at its own pace stays quiet in between.

**Important Notes:**

* Regula publishes a minor release of its services about every month. Without a grace period the check therefore warns most of the time. Called without `--grace-*` parameters, it warns as soon as any newer release exists; the Icinga Director service template tolerates a newer major release for 12 months and a newer minor release for 6 months, and reports a newer patch release at once.
* A version is read as `major.minor.patch.build`. A newer release of the installed `major.minor` is a patch release, a newer `minor` of the installed `major` a minor release.
* A grace period starts when the first release of that kind was published, not when the check first saw it. With `--grace-minor=6M` and 9.5 installed, the check warns six months after 9.6 came out, however many minor releases followed.
* The release list is the vendor's RPM repository for RHEL 9. It serves as the list of releases whatever the service runs on, so a container deployment is compared against it as well.
* One call covers one service. A host running both the Document Reader and the Face SDK needs two services, each with its own `--url`.
* The check needs to reach `downloads.regulaforensics.com`. `--proxy` also applies to the request to `--url`: where only the way to the vendor leads through a proxy and the service is on localhost, set the proxy in the environment and list `localhost` in `no_proxy`.
* Whether the service runs and is licensed is the job of [regula-health](https://linuxfabrik.github.io/monitoring-plugins/check-plugins/regula-health/).

**Data Collection:**

* Fetches `/api/healthz` below `--url` and reads the product name and its version; the endpoint needs no authentication
* Fetches the package list of the vendor's RPM repository and takes the version and the build time of every release of the product
* Caches the list of releases locally to reduce requests (default: 24 hours)


## Fact Sheet

| Fact | Value |
|----|----|
| Check Plugin Download                 | <https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/regula-version> |
| Nagios/Icinga Check Name              | `check_regula_version` |
| Check Interval Recommendation         | Every day |
| Can be called without parameters      | Yes |
| Runs on                               | Cross-platform |
| Compiled for Windows                  | No (runs with Python interpreter) |
| Uses State File                       | `$TEMP/linuxfabrik-monitoring-plugins-cache.db` |


## Help

```text
usage: regula-version [-h] [-V] [--always-ok] [--cache-expire CACHE_EXPIRE]
                      [--grace-major GRACE_MAJOR] [--grace-minor GRACE_MINOR]
                      [--grace-patch GRACE_PATCH] [--insecure] [--no-perfdata]
                      [--no-proxy] [--proxy PROXY] [--timeout TIMEOUT]
                      [-u URL]

Checks if a newer version of a Regula web service, such as the Document Reader
or the Face SDK, is available by comparing the installed version, queried from
the health endpoint of the service, against the releases in the vendor's
package repository. Alerts when the installed version is outdated. A newer
major, minor or patch release can each be tolerated for a configurable time
after it was published, so a host that follows the vendor's monthly releases
at its own pace stays quiet in between.

options:
  -h, --help            show this help message and exit
  -V, --version         show program's version number and exit
  --always-ok           Always returns OK.
  --cache-expire CACHE_EXPIRE
                        The amount of time after which the cached list of
                        releases expires, in hours. Default: 24
  --grace-major GRACE_MAJOR
                        How long a newer major release is tolerated before it
                        counts towards the state. Starts when the first
                        release of a newer major version was published. A
                        duration such as `8D`, `6M` or `1Y`; `0D` disables the
                        grace period. Example: `--grace-major=12M`. Default:
                        0D
  --grace-minor GRACE_MINOR
                        How long a newer minor release of the installed major
                        version is tolerated before it counts towards the
                        state. Starts when the first release of a newer minor
                        version was published. A duration such as `8D`, `6M`
                        or `1Y`; `0D` disables the grace period. Example:
                        `--grace-minor=6M`. Default: 0D
  --grace-patch GRACE_PATCH
                        How long a newer patch release of the installed minor
                        version is tolerated before it counts towards the
                        state. Starts when the first newer patch release was
                        published. A duration such as `8D`, `6M` or `1Y`; `0D`
                        disables the grace period. Example: `--grace-
                        patch=2W`. Default: 0D
  --insecure            This option explicitly allows insecure SSL
                        connections. Applies to the monitored product only,
                        the certificate of the vendor repository is always
                        verified.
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
  -u, --url URL         Base URL of the Regula web service, without the
                        `/api/...` path. The Document Reader listens on port
                        8080 by default, the Face SDK on 41101. Example:
                        `--url=http://localhost:41101`. Default:
                        http://localhost:8080

Documentation:
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/regula-version/
```


## Usage Examples

The Document Reader on its default port, with the grace periods of the Icinga Director service template:

```bash
./regula-version --grace-major=12M --grace-minor=6M --grace-patch=0D
```

Output:

```text
Regula Document Reader Web API v9.5.320525.2224 installed, v9.11.324220.2422 available, within the grace period

* Newer minor release since 2026-07-02 (5M 2W ago), latest is v9.11.324220.2422, tolerated for 6M
```

The same host a patch release behind:

```text
Regula Document Reader Web API v9.9.323109.2350 installed, v9.11.324220.2422 available [WARNING]

* Newer minor release since 2026-11-11 (1M 1W ago), latest is v9.11.324220.2422, tolerated for 6M
* Newer patch release since 2026-10-20 (1M 4W ago), latest is v9.9.323286.2357 [WARNING]
```

The Face SDK, without any grace period:

```bash
./regula-version --url=http://localhost:41101
```

Output:

```text
Regula Face Recognition Web API v8.5.863.2091 is up to date
```


## States

* OK if no newer release exists, or every newer release is within its grace period.
* WARN if a newer patch release has been out for longer than `--grace-patch`.
* WARN if a newer minor release of the installed major version has been out for longer than `--grace-minor`.
* WARN if a newer major release has been out for longer than `--grace-major`.
* UNKNOWN if the service does not answer on `--url`, answers with something other than a Regula health document, or is a Regula product this check knows no releases of.
* UNKNOWN if the list of releases cannot be fetched from the vendor repository.
* `--always-ok` suppresses all alerts and always returns OK.


## Perfdata / Metrics

| Name | Type | Description |
|----|----|----|
| regula-version | Number | Installed version as float. For example, "9.5.320525.2224" becomes "9.005999999". |


## Troubleshooting

### No Regula health document

`/api/healthz at ... did not return a Regula health document. Does --url point to a Regula web service?`

`--url` points to something that answers, but is not a Regula web service. Give the base URL only, without `/api/healthz`, and check the port: 8080 for the Document Reader, 41101 for the Face SDK, unless `service.webServer.port` in the service's `config.yaml` says otherwise.

### The vendor repository cannot be reached

`URL error "..." for https://downloads.regulaforensics.com/repo/rhel/9/x86_64/stable/repodata/repomd.xml`

The host has no way to `downloads.regulaforensics.com`. Allow outbound HTTPS to it, or name the proxy in the environment of the monitoring agent. `curl --head https://downloads.regulaforensics.com/repo/rhel/9/x86_64/stable/repodata/repomd.xml` on the host shows whether the way is open.

### The check warns although the update is planned

1. Read from the message which kind of release is overdue and since when: the clock started the day the first newer release of that kind was published.
2. Raise the grace period of that kind on the service, for example `--grace-minor=9M`.
3. Keep `--grace-patch` short. A patch release of the installed version is the one update that should not wait.


## Credits, License

* Authors: [Linuxfabrik GmbH, Zurich](https://www.linuxfabrik.ch)
* License: The Unlicense, see [LICENSE file](https://unlicense.org/).
