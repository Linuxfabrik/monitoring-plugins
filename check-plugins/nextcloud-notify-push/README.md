# Check nextcloud-notify-push


## Overview

Checks the push server of the Nextcloud app notify_push (Client Push) from end to end by running the self-test of the app. The self-test asks the push server through the URL the clients use, so it also covers the reverse proxy in front of it. Alerts when no push server is configured, when it cannot be reached or does not answer, when it gets no messages from Redis, cannot read the database or cannot reach Nextcloud, when it is not a trusted proxy, or when its version differs from the one of the app. Requires root or sudo.

**Important Notes:**

* Must run on the Nextcloud server itself to access the installation directory
* The push server can run without listening: it tests its connection to Nextcloud before it opens its port and waits without limit for the answer. Its systemd unit stays active then, and only a request to the push server shows the fault. This check sends such requests, as does [network-port-tcp](https://linuxfabrik.github.io/monitoring-plugins/check-plugins/network-port-tcp/) on port 7867
* The self-test passes with remarks on a push server URL that uses plain HTTP or points to localhost. The check lists them as remarks and stays OK
* Every run writes a test value to Redis and to the configuration of the app, which the push server then reads back
* The check is UNKNOWN while Nextcloud is in maintenance mode or waits for an upgrade, because Nextcloud loads no apps then and the self-test cannot run

**Data Collection:**

* Runs Nextcloud `occ notify_push:self-test`, which sends its requests to the push server URL set with `occ notify_push:setup`
* Runs `occ` with PHP as the account that owns `config/config.php`. When the check runs as root through its [sudoers entry](https://github.com/Linuxfabrik/monitoring-plugins/tree/main/assets/sudoers), it switches to that account with `sudo`, which therefore has to be installed. When it already runs as that account, for example as root with a `config.php` that belongs to root, it does without `sudo`


## Fact Sheet

| Fact | Value |
|----|----|
| Check Plugin Download                 | <https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/nextcloud-notify-push> |
| Nagios/Icinga Check Name              | `check_nextcloud_notify_push` |
| Check Interval Recommendation         | Every 5 minutes |
| Can be called without parameters      | Yes |
| Runs on                               | Cross-platform |
| Compiled for Windows                  | No (runs with Python interpreter) |
| Requirements                          | Nextcloud with the app notify_push; User with higher permissions |


## Help

```text
usage: nextcloud-notify-push [-h] [-V] [--always-ok] [--path PATH]
                             [--timeout TIMEOUT]

Checks the push server of the Nextcloud app notify_push (Client Push) from end
to end by running the self-test of the app. The self-test asks the push server
through the URL the clients use, so it also covers the reverse proxy in front
of it. Alerts when no push server is configured, when it cannot be reached or
does not answer, when it gets no messages from Redis, cannot read the database
or cannot reach Nextcloud, when it is not a trusted proxy, or when its version
differs from the one of the app. Requires root or sudo.

options:
  -h, --help         show this help message and exit
  -V, --version      show program's version number and exit
  --always-ok        Always returns OK.
  --path PATH        Local path to the Nextcloud installation, typically the
                     web server document root. Default:
                     /var/www/html/nextcloud
  --timeout TIMEOUT  Network timeout in seconds. Default: 8 (seconds)

Documentation:
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/nextcloud-notify-push/
```


## Usage Examples

```bash
./nextcloud-notify-push --path=/var/www/html/nextcloud
```

Output:

```text
The notify_push self-test passed (6 tests).

* redis is configured
* push server is receiving redis messages
* push server can load mount info from database
* push server can connect to the Nextcloud server
* push server is a trusted proxy
* push server is running the same version as the app
```

With a push server that does not listen behind its reverse proxy:

```text
The notify_push self-test failed: can't connect to push server: Server error: `GET https://cloud.example.com/push/test/cookie` resulted in a `503 Service Unavailable` response

* redis is configured
* can't connect to push server: Server error: `GET https://cloud.example.com/push/test/cookie` resulted in a `503 Service Unavailable` response [WARNING]

Make sure the push server runs and listens, for example with `sudo systemctl status notify_push.service`, and that the reverse proxy forwards the push path to it.
```


## States

* OK if the self-test passes, also if it adds remarks.
* WARN if the self-test fails, whatever the test.
* WARN if the self-test does not finish within `--timeout`.
* WARN if the app `notify_push` is not enabled. The check is deployed where the push server belongs, so a missing app is a finding and not a missing requirement of the check.
* UNKNOWN if Nextcloud is in maintenance mode or waits for an upgrade.
* UNKNOWN if the Nextcloud `occ` command cannot be run.
* `--always-ok` suppresses all alerts and always returns OK.


## Perfdata / Metrics

There is no perfdata.


## Troubleshooting

### `The notify_push self-test failed: can't connect to push server`

Nextcloud got no usable answer from the push server URL. The rest of the line names the reason: `503 Service Unavailable` from a reverse proxy whose backend does not listen, `cURL error 7` for a refused connection, `401 Unauthorized` from a push server that cannot reach Redis. Check the push server with `sudo systemctl status notify_push.service` and `sudo ss --listening --tcp --numeric --processes | grep 7867`. If the unit is active but nothing listens, the push server waits for Nextcloud during its start; restart it with `sudo systemctl restart notify_push.service` once Nextcloud answers at the address in its `NEXTCLOUD_URL`.


### `The notify_push self-test did not finish within 8 seconds.`

The push server or the reverse proxy accepts the connection but sends no answer, so the self-test would wait 30 seconds per request. Restart the push server with `sudo systemctl restart notify_push.service`. If the self-test passes when run by hand but takes longer than the timeout, raise `--timeout` and the timeout of the check command.


### `The notify_push self-test failed: no push server configured`

Nextcloud does not know the address of the push server, so no client uses it, even if it runs. Set it as the owner of `config/config.php`, with the address the clients reach:

```bash
sudo --user=apache php /var/www/html/nextcloud/occ notify_push:setup https://cloud.example.com/push
```


### The push server is not a trusted proxy

`The notify_push self-test failed: push server is not a trusted proxy by Nextcloud or another proxy in the chain.`

The push server forwards the address of a client to Nextcloud, which only accepts it from a trusted proxy. The lines below the finding name the address Nextcloud saw and the proxy it does not trust. Add that address to `trusted_proxies` in `config/config.php`.


### The push server and the app differ in version

`The notify_push self-test failed: push server (version 1.3.3) is not the same version as the app (version 1.5.1).`

The app was updated while the push server kept running its previous binary. Restart it with `sudo systemctl restart notify_push.service`.


### `The Nextcloud app notify_push is not enabled`

Nextcloud does not load the app, so it sends no events to the push server and no client connects to it. Enable it as the owner of `config/config.php`:

```bash
sudo --user=apache php /var/www/html/nextcloud/occ app:enable notify_push
```

If the host is not meant to run the push server, remove the check from it.


### `sudo` is not installed

`Command "sudo" not found (No such file or directory). Install it, or make sure it is in the PATH of the account running this.`

`config/config.php` belongs to an account other than the one running the check, so the check switches to that account with `sudo`. Install it, for example with `dnf install sudo` or `apt install sudo`.


### Refusing an installation another account can change

`Refusing "/var/www/nextcloud": something below it can be changed by an account other than root and the trusted owners, or cannot be examined.`

`occ` runs as the owner of `config/config.php` and loads code from the whole installation, so every file and directory there has to belong to root or that account, and no other user or group may write to it. [nextcloud-app-updates](https://linuxfabrik.github.io/monitoring-plugins/check-plugins/nextcloud-app-updates/) lists the commands that find the offending objects.


## Credits, License

* Authors: [Linuxfabrik GmbH, Zurich](https://www.linuxfabrik.ch)
* License: The Unlicense, see [LICENSE file](https://unlicense.org/).
