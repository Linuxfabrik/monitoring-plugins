# Check nextcloud-apps


## Overview

Inventories enabled Nextcloud apps and warns when apps are enabled or disabled. With the Icinga callback, acknowledging a reported change accepts the new inventory. App version changes are ignored. Requires root or sudo.

**Data Collection**

Run this check on the Nextcloud server. It calls `occ app:list --output=json` with PHP as the owner of `config/config.php`. Install sudo when the check runs as a different user. The [sudoers examples](../../assets/sudoers) allow the monitoring account to start the plugin.

The first successful run records the enabled app IDs for the installation path. Later runs report newly enabled apps and apps that are no longer enabled, including apps removed or disabled during an upgrade. Restoring the original set clears the warning. Version changes alone do not trigger it. Use [nextcloud-app-updates](../nextcloud-app-updates) to monitor pending app updates.

**Accepting an intentional change**

Enable `--icinga-callback` and configure the Icinga API URL, username, password and full service name (`host!service`). Use a restricted account with permission to query this service. Supply the password through the protected service configuration. The plugin reads the acknowledgement and never changes the Icinga service or the Nextcloud installation.

Review the app IDs in the warning before acknowledging it. On the next check, an acknowledgement accepts the previously reported set only if it still matches. If the set changes while an older acknowledgement is active, clear it and review the new warning before acknowledging again. If the API is unreachable, the warning remains. Without the callback, changes continue to warn until the original set is restored or the callback is configured.

The baseline is stored per resolved installation path in a private SQLite database. Run successive checks under the same account with the same temporary directory. Removing the database resets all inventories stored there.


## Fact Sheet

| Fact | Value |
|----|----|
| Check Plugin Download | <https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/nextcloud-apps> |
| Nagios/Icinga Check Name | `check_nextcloud_apps` |
| Check Interval Recommendation | Every 5 minutes |
| Can be called without parameters | Yes |
| Runs on | Linux |
| Compiled for Windows | No |
| Requirements | PHP CLI, local Nextcloud installation and permission to run `occ` as the configuration owner |
| 3rd Party Python modules | `httpx` for the optional Icinga callback |
| Uses State File | `linuxfabrik-monitoring-plugins-nextcloud-apps.db` in the private temporary directory |


## Help

```text
usage: nextcloud-apps [-h] [-V] [--always-ok] [--icinga-callback]
                      [--icinga-password ICINGA_PASSWORD]
                      [--icinga-service-name ICINGA_SERVICE_NAME]
                      [--icinga-url ICINGA_URL]
                      [--icinga-username ICINGA_USERNAME] [--insecure]
                      [--no-perfdata] [--no-proxy] [--path PATH]
                      [--proxy PROXY] [--timeout TIMEOUT]

Inventories enabled Nextcloud apps and warns when apps are enabled or
disabled. With the Icinga callback, acknowledging a reported change accepts
the new inventory. App version changes are ignored. Requires root or sudo.

options:
  -h, --help            show this help message and exit
  -V, --version         show program's version number and exit
  --always-ok           Always returns OK.
  --icinga-callback     Ask the monitoring server whether the service running
                        this check is acknowledged. Where it is, what this run
                        reports is remembered as already handled, so it no
                        longer raises an alert on the following runs. Requires
                        `--icinga-url`, `--icinga-username`, `--icinga-
                        password` and `--icinga-service-name`.
  --icinga-password ICINGA_PASSWORD
                        Monitoring server API password.
  --icinga-service-name ICINGA_SERVICE_NAME
                        Unique name of the service running this check, as the
                        monitoring server knows it. Take it from the `__name`
                        service attribute. Example: `monitoring-server!my-
                        service-name`.
  --icinga-url ICINGA_URL
                        Monitoring server API URL. Example:
                        `https://monitoring.example.com:5665`.
  --icinga-username ICINGA_USERNAME
                        Monitoring server API username.
  --insecure            This option explicitly allows insecure SSL
                        connections.
  --no-perfdata         Suppress the performance data section from the output.
                        The status message and the exit code are unaffected,
                        so alerting keeps working while trending data is
                        dropped.
  --no-proxy            Do not use a proxy, not even one the environment
                        names. Overrides `--proxy`.
  --path PATH           Local Nextcloud installation directory. Default:
                        /var/www/html/nextcloud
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
  --timeout TIMEOUT     Network timeout in seconds. Default: 25 (seconds per
                        call)

Documentation:
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/nextcloud-apps/
```


## Usage Examples

```bash
./nextcloud-apps --path=/var/www/html/nextcloud
```

```text
3 enabled apps.|'enabled_apps'=3;;;0
```

If an upgrade disables Calendar, the same command returns WARN on the next run.

```text
2 enabled apps. No longer enabled: calendar.|'enabled_apps'=2;;;0
```


## States

OK on the first inventory, on an unchanged set or after accepting a change. WARN if apps were enabled, disabled or removed. UNKNOWN if the check cannot read the app list, access its inventory or use the supplied callback configuration.

`--always-ok` suppresses change alerts without accepting a new inventory. A failed Icinga lookup leaves the change pending.


## Perfdata / Metrics

| Name | Type | Description |
|----|----|----|
| enabled_apps | Number | Current number of enabled apps. |


## Credits, License

* License: The Unlicense, see [LICENSE file](https://unlicense.org/).
