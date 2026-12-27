# Check laravel-failed-jobs

## Overview

Counts the queued jobs of a Laravel application that failed for good: jobs that threw an exception on their last allowed attempt or ran into their timeout, and that Laravel therefore took off the queue and put aside. Such a job is not retried on its own, so the mail it was to send or the import it was to run did not happen. Alerts when the number of failed jobs is outside `--warning` or `--critical`, by default from the first one on, and lists them grouped by job and queue. The alert stays until the jobs are retried or removed, because that is how long the work is missing. Asks the application itself with `php artisan queue:failed`, run as the user the application runs as, so it works with every place Laravel can keep failed jobs in. Requires a sudo rule for that one command unless the check already runs as that user.

**Important Notes:**

* One check per application: name its directory with `--path`. For a deployment with releases, that is the link to the current release. Because each application needs a path and a sudo rule of its own, the check is added as a service per application and is not part of the Laravel Service Set.
* The check does not run as root, because `artisan` runs the code of the application. The monitoring user needs a sudo rule that permits exactly `/usr/bin/php /var/www/html/artisan queue:failed --no-ansi` as the user the application runs as. `assets/sudoers` ships it for an application in `/var/www/html`; adjust the path there and add a line per further application. `--path` and `--php-path` have to be spelled the way the rule spells them.
* `--user` defaults to `apache` on the Red Hat family and to `www-data` on Debian and Ubuntu, whichever the host knows.
* An application configured to keep no failed jobs (`QUEUE_FAILED_DRIVER=null`) always reports none.
* The times shown are the application's (`APP_TIMEZONE`, UTC by default), as Laravel prints them.
* A job that fails and is released for another attempt is not a failed job yet. Its exception is in the log, see [laravel-logfile](https://linuxfabrik.github.io/monitoring-plugins/check-plugins/laravel-logfile/).
* Whether the queue workers run at all is the job of [supervisor-status](https://linuxfabrik.github.io/monitoring-plugins/check-plugins/supervisor-status/) or [systemd-unit](https://linuxfabrik.github.io/monitoring-plugins/check-plugins/systemd-unit/).
* Requires Laravel 10 or newer.

**Data Collection:**

* Runs `php artisan queue:failed --no-ansi` in the application, through `sudo --user=<user>` unless the check runs as that user already.
* Groups the jobs by class and by `connection@queue`. `--ignore` is matched against `connection@queue class`.
* Keeps no state between runs.


## Fact Sheet

| Fact | Value |
|----|----|
| Check Plugin Download                 | <https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/laravel-failed-jobs> |
| Nagios/Icinga Check Name              | `check_laravel_failed_jobs` |
| Check Interval Recommendation         | Every 5 minutes |
| Can be called without parameters      | Yes |
| Runs on                               | Linux |
| Compiled for Windows                  | No |
| Requirements                          | Laravel application installed locally; the PHP command line interpreter (`/usr/bin/php`, `--php-path` to point elsewhere); `sudo` rule allowing the monitoring user to list the failed jobs as the user the application runs as |


## Help

```text
usage: laravel-failed-jobs [-h] [-V] [--always-ok] [-c CRIT] [--ignore IGNORE]
                           [--path PATH] [--php-path PHP_PATH]
                           [--timeout TIMEOUT] [--user USER] [-w WARN]

Counts the queued jobs of a Laravel application that failed for good: jobs
that threw an exception on their last allowed attempt or ran into their
timeout, and that Laravel therefore took off the queue and put aside. Such a
job is not retried on its own, so the mail it was to send or the import it was
to run did not happen. Alerts when the number of failed jobs is outside
`--warning` or `--critical`, by default from the first one on, and lists them
grouped by job and queue. The alert stays until the jobs are retried or
removed, because that is how long the work is missing. Asks the application
itself with `php artisan queue:failed`, run as the user the application runs
as, so it works with every place Laravel can keep failed jobs in. Requires a
sudo rule for that one command unless the check already runs as that user.

options:
  -h, --help           show this help message and exit
  -V, --version        show program's version number and exit
  --always-ok          Always returns OK.
  -c, --critical CRIT  CRIT threshold for the number of failed jobs. Supports
                       Nagios ranges. Example: `--critical=100`. Default: None
  --ignore IGNORE      Ignore a failed job whose queue and class match this
                       Python regular expression. Matched against
                       `connection@queue class`, for example `redis@mail
                       App\Jobs\SendInvoice`. Any item matching this Python
                       regex will be ignored. Can be specified multiple times.
                       Example: `(?i)linuxfabrik` for a case-insensitive
                       match. Example: `--ignore='@low '`
  --path PATH          Directory of the Laravel application, the one that
                       holds `artisan`. For a deployment with releases, the
                       link to the current one. Has to be spelled the way the
                       sudo rule spells it. Example:
                       `--path=/var/www/html/shop/current`. Default:
                       /var/www/html
  --php-path PHP_PATH  PHP command line interpreter to run `artisan` with. Has
                       to be the binary the sudo rule names. Example: `--php-
                       path=/usr/bin/php8.3`. Default: /usr/bin/php
  --timeout TIMEOUT    Network timeout in seconds. Default: 8 (seconds)
  --user USER          User the application runs as, and `artisan` is run as.
                       Requires the right to `sudo -u <user>` unless the check
                       runs as that user already. Example: `--user=nginx`.
                       Default: the first of apache, www-data this host knows
  -w, --warning WARN   WARN threshold for the number of failed jobs. Supports
                       Nagios ranges. Example: `--warning=10`. Default: 0

Documentation:
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/laravel-failed-jobs/
```


## Usage Examples

```bash
./laravel-failed-jobs
```

```text
Everything is ok. No failed jobs.
```

```bash
./laravel-failed-jobs --path=/var/www/html/shop/current
```

```text
3 failed jobs [WARNING], the last at 2026-12-18 20:44:26 (application time).

Job                  ! Queue            ! Failed ! Last
---------------------+------------------+--------+--------------------
App\Jobs\SendInvoice ! database@default ! 2      ! 2026-12-18 20:44:26
App\Jobs\ImportFeed  ! database@low     ! 1      ! 2026-12-18 20:44:26

Recommendations:
* See why a job failed with `sudo --user=apache /usr/bin/php /var/www/html/shop/current/artisan queue:failed` for its id and the application log for its exception
* Once the cause is fixed, run them again with `sudo --user=apache /usr/bin/php /var/www/html/shop/current/artisan queue:retry all`
* Jobs that are not worth running any more are removed with `sudo --user=apache /usr/bin/php /var/www/html/shop/current/artisan queue:flush`, or only those older than 48 hours with `sudo --user=apache /usr/bin/php /var/www/html/shop/current/artisan queue:flush --hours=48`
```

```bash
# An application that tolerates a handful of failed jobs and cleans up by itself.
./laravel-failed-jobs --warning=10 --critical=100

# Leave the jobs of one queue out.
./laravel-failed-jobs --ignore='@low '
```


## States

* OK if the application lists no failed job, or only jobs `--ignore` drops.
* WARN if the number of failed jobs is outside `--warning` (default: 0, so from the first one on).
* CRIT if the number of failed jobs is outside `--critical` (default: none).
* WARN if `artisan` does not answer within `--timeout` (default: 8 seconds).
* UNKNOWN if sudo refuses the command, if `--path` holds no `artisan`, if the application answers with an error instead of a list (for example because it cannot reach its database), if no user to run as is found, and on invalid command-line arguments.
* `--always-ok` suppresses all alerts and always returns OK.


## Perfdata / Metrics

| Name | Type | Description |
|----|----|----|
| laravel_failed_jobs | Number | Number of failed jobs, not counting those `--ignore` drops. |


## Troubleshooting

### Not allowed to run artisan

``Not allowed to run `/usr/bin/php /var/www/html/artisan queue:failed --no-ansi` as "apache"``

sudo matches the command of a rule character by character. Add the rule for exactly the command the message names, for the user it names, to `/etc/sudoers.d/` (see `assets/sudoers`; the colon is written `queue\:failed` there), or make `--path`, `--php-path` and `--user` match the rule that exists. Test it with `sudo --user=icinga sudo --non-interactive --user=apache /usr/bin/php /var/www/html/artisan queue:failed --no-ansi`.

### No Laravel application found

`No Laravel application found at "/var/www/html": there is no artisan in it`

Name the directory that holds `artisan` with `--path`, and allow the command with that path in the sudo rule.

### The application answers with an error

``did not list the failed jobs (exit code 1): Illuminate\Database\QueryException: ...``

The application could not list its failed jobs; the message carries the class and the text of its exception. A `QueryException` means it cannot reach its database or the `failed_jobs` table is missing (`php artisan migrate`). Run the command the message names by hand as the user the application runs as to see all of it.

### No user to run as

`Found none of the users apache, www-data on this host`

The application runs as another user, for example `nginx` or a user of its own. Name it with `--user` and in the sudo rule.

### Failed jobs keep the check in WARNING

1. List the jobs with their ids: `sudo --user=apache /usr/bin/php /var/www/html/artisan queue:failed`.
2. Find the exception of a job in the application log, or with [laravel-logfile](https://linuxfabrik.github.io/monitoring-plugins/check-plugins/laravel-logfile/).
3. Fix the cause, then run the jobs again with `queue:retry all`, or remove them with `queue:flush`.
4. Where failed jobs are expected and nobody retries them, let the application prune them (`queue:prune-failed` in its scheduler) and raise `--warning`.


## Credits, License

* Authors: [Linuxfabrik GmbH, Zurich](https://www.linuxfabrik.ch)
* License: The Unlicense, see [LICENSE file](https://unlicense.org/).
