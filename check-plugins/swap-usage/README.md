# Check swap-usage


## Overview

Monitors swap space usage as a percentage of total swap. On Linux, optionally lists the top processes consuming the most swap to help identify the source of high usage. With root or sudo, swap that several processes share is split among them; without, it counts in full for each of them.

**Important Notes:**

* How full swap is says little about whether the host suffers from it. A host can sit at 80 percent swap usage for weeks without anyone noticing, while another one thrashes at 20 percent. The traffic to and from swap is what hurts, and the `memory-paging` check reports it as a rate.
* Run the check with root or sudo for an accurate list of top processes. Processes share swapped-out pages, for example the copy-on-write memory of forked workers (php-fpm, Apache httpd, Collabora Online). With root, such a page is split among the processes that share it, so all processes together add up to the swap they hold (swapped-out shared memory and tmpfs pages belong to no process). Without root, the kernel only reveals the unsplit value, the list counts a shared page in full for every process, and the check says so below the list. The Service Sets of the Icinga Director basket run the check with sudo.

**Data Collection:**

* Uses `psutil.swap_memory()` to retrieve swap statistics (total, used, free, percent)
* On Linux, scans `/proc` for the top `--top` processes consuming the most swap. With root, each process is ranked by its proportional share of swap (`SwapPss` from `/proc/<pid>/smaps_rollup`), otherwise by `VmSwap` from `/proc/<pid>/status`. If `SwapPss` cannot be read for one of the processes with swapped-out pages, all of them are ranked by `VmSwap`, so the list never mixes both kinds of value
* Processes with the same name are listed as one entry with their values added up
* The top-processes feature is not available on Windows


## Fact Sheet

| Fact | Value |
|----|----|
| Check Plugin Download                 | <https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/swap-usage> |
| Nagios/Icinga Check Name              | `check_swap_usage` |
| Check Interval Recommendation         | Every minute |
| Can be called without parameters      | Yes |
| Runs on                               | Cross-platform |
| Compiled for Windows                  | Yes |
| Requirements                          | User with higher permissions (root or sudo) for an accurate list of top processes on Linux |
| 3rd Party Python modules              | `psutil` |


## Help

```text
usage: swap-usage [-h] [-V] [--always-ok] [-c CRIT] [--no-perfdata]
                  [--severity-no-swap {ok,warn,crit,unknown}] [--top TOP]
                  [-w WARN]

Monitors swap space usage as a percentage of total swap. Optionally lists the
top processes consuming the most swap to help identify the source of high
usage. With root or sudo, swap that several processes share is split among
them; without, it counts in full for each of them. Alerts when usage exceeds
the configured thresholds. A host without any swap is reported as OK; raise
--severity-no-swap to warn or crit to flag a missing swap partition where one
is expected.

options:
  -h, --help            show this help message and exit
  -V, --version         show program's version number and exit
  --always-ok           Always returns OK.
  -c, --critical CRIT   CRIT threshold for swap usage in percent. Supports
                        Nagios ranges. Default: 90
  --no-perfdata         Suppress the performance data section from the output.
                        The status message and the exit code are unaffected,
                        so alerting keeps working while trending data is
                        dropped.
  --severity-no-swap {ok,warn,crit,unknown}
                        Severity for alerting if no swap is configured.
                        Default: ok
  --top TOP             Number of top processes consuming the most swap space
                        to list (not available on Windows). Default: 5
  -w, --warning WARN    WARN threshold for swap usage in percent. Supports
                        Nagios ranges. Default: 70

Documentation:
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/swap-usage/
```


## Usage Examples

```bash
sudo ./swap-usage --warning=70 --critical=90 --top=3
```

Output:

```text
50.2% - total: 2.0GiB, used: 1.0GiB, free: 1019.6MiB

Top 3 processes that use the most swap space:
1. mariadbd: 407.7MiB
2. coolwsd: 60.4MiB
3. kit_spare_012: 40.0MiB
```

Without root, on the same host:

```bash
./swap-usage --warning=70 --critical=90 --top=3
```

Output:

```text
50.2% - total: 2.0GiB, used: 1.0GiB, free: 1019.6MiB

Top 3 processes that use the most swap space:
1. mariadbd: 407.7MiB
2. kit_spare_008: 308.9MiB
3. kit_spare_00b: 308.9MiB

The values above count swap that processes share, for example forked workers, in full for each of them, so they can add up to more than the used swap. Run the check with sudo to get the proportional share of each process.
```


## States

* OK if swap usage is below the warning threshold.
* WARN if swap usage is outside the `--warning` range (default: `70`, a plain number alerts above it).
* CRIT if swap usage is outside the `--critical` range (default: `90`, a plain number alerts above it).
* If no swap is configured at all (total swap is 0 bytes), reports `No swap configured.` and returns the state given by `--severity-no-swap` (default: OK, since a swapless host is a valid, fully-checked state). Set `--severity-no-swap=warn` or `=crit` to flag a missing swap partition on a host that is expected to have swap.
* `--always-ok` suppresses all alerts and always returns OK.


## Perfdata / Metrics

| Name | Type | Description |
|----|----|----|
| free | Bytes | Free swap memory |
| total | Bytes | Total swap memory |
| usage_percent | Percentage | Swap usage calculated as (total - available) / total \* 100 |
| used | Bytes | Used swap memory |


## Troubleshooting

### The top processes add up to more than the used swap

`The values above count swap that processes share, for example forked workers, in full for each of them, ...`

The check could not read the proportional share of swap for every process, which only root (more precisely, a caller with `CAP_SYS_PTRACE`) may read for other users' processes. Deploy the sudoers file from `assets/sudoers/` and run the check through `sudo`, as the Service Sets of the Icinga Director basket do. Inside a container, root additionally needs the `SYS_PTRACE` capability, which Podman and Docker drop by default.

### `Python module "psutil" is not installed.`

Install `psutil`: `pip install psutil` or `dnf install python3-psutil`.

### Unable to read the paging file usage

`Unable to read the paging file usage from the performance counters.`

Windows reads the paging file usage from a performance counter, and lets administrators, interactive sessions, NetworkService and members of the local group "Performance Monitor Users" read those. Where the Icinga 2 agent runs as an account of its own instead of NetworkService, add that account to "Performance Monitor Users" (`Add-LocalGroupMember -SID S-1-5-32-558 -Member <account>`, the SID names the group in every display language) and restart the agent.

If the account is allowed to read the counters, they are corrupt or disabled. [Rebuild them](https://learn.microsoft.com/en-us/troubleshoot/windows-server/performance/rebuild-performance-counter-library-values), or make sure the registry key `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Perflib` has no value "Disable" (or set it to 0).


## Credits, License

* Authors: [Linuxfabrik GmbH, Zurich](https://www.linuxfabrik.ch)
* License: The Unlicense, see [LICENSE file](https://unlicense.org/).
