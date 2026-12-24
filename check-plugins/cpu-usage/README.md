# Check cpu-usage


## Overview

Reports CPU utilization percentages for all available time categories (user, system, idle, nice, iowait, irq, softirq, steal, guest, guest_nice) plus the overall cpu-usage, which is the total busy share of all CPUs (100 - idle - iowait) and therefore includes nice.

Thresholds (WARN/CRIT) are checked against user, system, and the busy share without nice. Work that runs at a lowered priority yields to everything else, so a host busy with nothing but niced batch work stays OK while its cpu-usage graph shows the machine at full load. An alert is raised only if the threshold is exceeded for COUNT consecutive runs, suppressing short spikes and focusing on sustained load. iowait is reported and graphed but never triggers an alert, because Linux iowait is relabelled idle time and unreliable on multi-core systems.

Steal time carries its own threshold, because a virtual machine can sit at a harmless overall utilization while an oversubscribed hypervisor takes a quarter of its CPU time away.

`--per-cpu` adds one utilization metric per core and names the busiest one, which is what a single-threaded bottleneck looks like on a machine that otherwise appears mostly idle.

The percentages are averaged over the time since the previous run, and the output names that window ("over 60s"). Run once a minute, the check reports the last minute. A delayed or skipped run covers a longer window, a run started by hand in between leaves the next one a shorter window, and a run without a previous snapshot to compare against takes a 0.25s sample instead.

Perfdata is emitted for every field to enable full graphing. Extended stats (context switches, interrupts, etc.) are included if supported on this platform.

This check is cross-platform and works on Linux, Windows, and all psutil-supported systems. The check stores its short trend state locally in an SQLite DB to evaluate sustained load across runs.

**Important Notes:**

* The reported `cpu-usage` and the value the thresholds are checked against are not the same number. `cpu-usage` is the plain total of everything the CPUs did except idle, niced work included, because that is what a utilization graph should show. The thresholds leave niced work out, because a process that was asked to stand back is not a reason to alert. A host running nothing but `nice`d batch jobs therefore graphs at 100% and stays OK. `iowait` counts as idle, so a host that mostly waits for its disks does not graph as busy.
* Steal alerts at 10% by default. On a virtual machine whose hypervisor has always been oversubscribed, this raises a WARN although nothing on the machine changed. Set `--warning-steal=""` to switch it off, or raise it to the level the platform is expected to deliver.
* `--per-cpu` reports no per-core metrics until a second run with `--per-cpu` has a snapshot to measure against. That is the case on the first run, after a reboot, after a core was added to the machine, and after the check ran without `--per-cpu` in between. Only a run given the option records the per-core snapshot, and an older one would cover a different period than the overall percentages printed next to it.

**Data Collection:**

* System-wide aggregate CPU statistics via `psutil.cpu_times()`, and per-core statistics via `psutil.cpu_times(percpu=True)` when `--per-cpu` is given
* Non-blocking measurement using SQLite state persistence between runs: stores a raw CPU time snapshot and computes the delta against the previous run
* On the first run, falls back to a short 0.25s blocking sample to produce sane output
* Guest time is counted once, not twice. The Linux kernel books it into `user` (and niced guest time into `nice`) on top of reporting it separately, so a hypervisor's percentages come out wrong wherever the two are simply added up
* Platform-specific extended metrics where available: context switches, interrupts, soft interrupts (requires psutil >= 4.1.0)
* Detects and skips all-zero CPU samples (can occur on Windows systems with many cores) to avoid false 100% usage reports


## Fact Sheet

| Fact | Value |
|----|----|
| Check Plugin Download                 | <https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/cpu-usage> |
| Nagios/Icinga Check Name              | `check_cpu_usage` |
| Check Interval Recommendation         | Every minute |
| Can be called without parameters      | Yes |
| Runs on                               | Cross-platform |
| Compiled for Windows                  | Yes |
| 3rd Party Python modules              | `psutil` |
| Handles Periods                       | Yes (alerts only after `--count` consecutive threshold violations) |
| Uses State File                       | `$TEMP/linuxfabrik-monitoring-plugins-cpu-usage.db` |


## Help

```text
usage: cpu-usage [-h] [-V] [--always-ok] [--count COUNT] [-c CRIT]
                 [--critical-steal CRIT_STEAL] [--no-perfdata] [--per-cpu]
                 [-w WARN] [--warning-steal WARN_STEAL]

Reports CPU utilization percentages for all available time categories (user,
system, idle, nice, iowait, irq, softirq, steal, guest, guest_nice) plus the
overall cpu-usage, which is the total busy share of all CPUs (100 - idle -
iowait) and therefore includes nice. Thresholds (WARN/CRIT) are checked
against user, system, and the busy share without nice. Work that runs at a
lowered priority yields to everything else, so a host busy with nothing but
niced batch work stays OK while its cpu-usage graph shows the machine at full
load. An alert is raised only if the threshold is exceeded for COUNT
consecutive runs, suppressing short spikes and focusing on sustained load.
iowait is reported and graphed but never triggers an alert, because Linux
iowait is relabelled idle time and unreliable on multi-core systems. Steal
time carries its own threshold, because a virtual machine can sit at a
harmless overall utilization while an oversubscribed hypervisor takes a
quarter of its CPU time away. --per-cpu adds one utilization metric per core
and names the busiest one, which is what a single-threaded bottleneck looks
like on a machine that otherwise appears mostly idle. The percentages are
averaged over the time since the previous run, and the output names that
window ("over 60s"). Run once a minute, the check reports the last minute. A
delayed or skipped run covers a longer window, a run started by hand in
between leaves the next one a shorter window, and a run without a previous
snapshot to compare against takes a 0.25s sample instead. Perfdata is emitted
for every field to enable full graphing. Extended stats (context switches,
interrupts, etc.) are included if supported on this platform. This check is
cross-platform and works on Linux, Windows, and all psutil-supported systems.
The check stores its short trend state locally in an SQLite DB to evaluate
sustained load across runs.

options:
  -h, --help            show this help message and exit
  -V, --version         show program's version number and exit
  --always-ok           Always returns OK.
  --count COUNT         Number of consecutive checks the threshold must be
                        exceeded before alerting. Default: 5
  -c, --critical CRIT   CRIT threshold in percent. Default: >= 90
  --critical-steal CRIT_STEAL
                        CRIT threshold for the share of CPU time an
                        oversubscribed hypervisor takes away from this
                        machine, in percent. Supports Nagios ranges. Alerts
                        only after `--count` consecutive runs above the
                        threshold. Always 0 on a physical machine and on
                        platforms that do not account for it. Default: None
  --no-perfdata         Suppress the performance data section from the output.
                        The status message and the exit code are unaffected,
                        so alerting keeps working while trending data is
                        dropped.
  --per-cpu             Report the utilization of every single core as its own
                        metric, and name the busiest one in the output. Finds
                        the single saturated core that the overall utilization
                        hides on a machine with many cores. Adds one metric
                        per core and does not alert on its own.
  -w, --warning WARN    WARN threshold in percent. Default: >= 80
  --warning-steal WARN_STEAL
                        WARN threshold for the share of CPU time an
                        oversubscribed hypervisor takes away from this
                        machine, in percent. Supports Nagios ranges. Alerts
                        only after `--count` consecutive runs above the
                        threshold. Always 0 on a physical machine and on
                        platforms that do not account for it. Default: 10

Documentation:
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/cpu-usage/
```


## Usage Examples

On Linux, the first line shows the exit status, total utilization and sampling window. The examples use `--no-perfdata` to show only the message. Extended statistics need two samples, and the hottest core needs two runs with `--per-cpu`. Other platforms use the compact output.

```bash
./cpu-usage --no-perfdata --count=15 --warning=50 --critical=70
```

Output:

```text
[OK] CPU Utilization: 2.6% over 60s
 \_ CPU Usage: User 1.6%, System 0.7%, Nice 0.0%
 \_ CPU Wait: I/O Wait 0.0%, Steal 0.0%
 \_ Interrupts: IRQ 0.2%, Soft IRQ 0.1%
 \_ Guest: Guest 0.0%, Guest Nice 0.0%
 \_ Extended Statistics:
     \_ Context Switches: 26.8K/s
     \_ Interrupts: 9.8K/s
     \_ Soft Interrupts: 2.6K/s
```

With `--per-cpu`, after a previous per-core sample:

```bash
./cpu-usage --no-perfdata --per-cpu
```

Output:

```text
[OK] CPU Utilization: 0.6% over 180s
 \_ Hottest Core: cpu4 (1.7%)
 \_ CPU Usage: User 0.1%, System 0.2%, Nice 0.2%
 \_ CPU Wait: I/O Wait 0.0%, Steal 0.0%
 \_ Interrupts: IRQ 0.0%, Soft IRQ 0.0%
 \_ Guest: Guest 0.0%, Guest Nice 0.0%
 \_ Extended Statistics:
     \_ Context Switches: 1.2K/s
     \_ Interrupts: 978.1/s
     \_ Soft Interrupts: 265.7/s
```

On a virtual machine whose hypervisor is oversubscribed:

```bash
./cpu-usage --no-perfdata
```

Output:

```text
[WARNING] CPU Utilization: 74.1% over 60s
 \_ CPU Usage: User 0.3%, System 0.1%, Nice 0.0%
 \_ CPU Wait: I/O Wait 0.0%, Steal 73.7% [WARNING]
 \_ Interrupts: IRQ 0.0%, Soft IRQ 0.0%
 \_ Guest: Guest 0.0%, Guest Nice 0.0%
 \_ Extended Statistics:
     \_ Context Switches: 5.3K/s
     \_ Interrupts: 8.2K/s
     \_ Soft Interrupts: 3.8K/s
```


## States

On Linux, a failed check reports the reason in place of CPU readings. For example, if the state database cannot be opened, the output can look like this:

```text
[UNKNOWN] CPU Utilization: unavailable
 \_ Reason: unable to open database file
```

* OK if `user`, `system`, and the busy share without `nice` are all below the thresholds within the last `--count` checks (default: 5). `iowait` is reported and graphed but is not part of the thresholds.
* UNKNOWN if arguments are invalid, the state database cannot be accessed or CPU sampling fails.
* OK with "Waiting for more data (got an all-zero CPU sample, skipping)." if an all-zero sample is detected.
* WARN if any of the checked fields exceeds `--warning` (default: 80) for `--count` consecutive runs.
* CRIT if any of the checked fields exceeds `--critical` (default: 90) for `--count` consecutive runs.
* WARN if `steal` is outside `--warning-steal` (default: 10) for `--count` consecutive runs, CRIT if it is outside `--critical-steal` (default: unset) for that long. Both are evaluated independently of the overall thresholds, so a machine that is barely busy still alerts when its CPU time is taken away. Pass an empty value (`--warning-steal=""`) to switch the alert off.
* `--per-cpu` never changes the state. The per-core metrics are reported and graphed, because a single core at 100% is the normal picture for a single-threaded job and not by itself a fault.
* `--always-ok` suppresses all alerts and always returns OK.


## Perfdata / Metrics

| Name | Type | Description |
|----|----|----|
| cpu-usage | Percentage | The overall CPU usage, the total busy share of all CPUs (100 - `idle` - `iowait`). Includes `nice`, unlike the value the thresholds are checked against, which leaves out `nice`. |
| `cpu<N>`\_usage | Percentage | The busy share of a single core (100 - its own `idle` - `iowait`), one metric per core, numbered as the operating system numbers its CPUs. Only with `--per-cpu`. |
| ctx_switches_per_second | Number | Context switches (voluntary + involuntary) per second, calculated in the plugin from two consecutive runs. |
| guest | Percentage | Time spent running a virtual CPU (Linux 2.6.24+). |
| guest_nice | Percentage | Time spent running a niced guest (Linux 3.2.0+). |
| interrupts_per_second | Number | Interrupts per second, calculated in the plugin from two consecutive runs. |
| iowait | Percentage | Time spent waiting for I/O to complete. |
| irq | Percentage | Time spent servicing hardware interrupts. |
| nice | Percentage | Time spent by niced (prioritized) processes executing in user mode. |
| soft_interrupts_per_second | Number | Software interrupts per second, calculated in the plugin from two consecutive runs. |
| steal | Percentage | Time a virtual CPU waits for a real CPU while the hypervisor is servicing another virtual processor (Linux 2.6.11+). Carries its own thresholds, `--warning-steal` and `--critical-steal`. |
| system | Percentage | Time spent in kernel space. |
| user | Percentage | Time spent in user space. |


## Troubleshooting

### `Python module "psutil" is not installed.`

Install `psutil`: `pip install psutil` or `dnf install python3-psutil`.

### Sustained steal time

The check reports `steal: NN% [WARNING]` and the machine is a guest on a hypervisor that has more virtual CPUs handed out than it has physical ones. Nothing inside the guest causes this and nothing inside the guest fixes it: the time is spent waiting for a physical CPU that another guest is using.

1. Confirm it is sustained rather than a burst. The alert only fires after `--count` consecutive runs, so the graph should show a plateau, not a spike.
2. Compare it against the other guests on the same host. If several of them alert at once, the host is oversubscribed; if only one does, it is more likely to be pinned to a busy set of cores.
3. Take it to whoever runs the platform, with the graph. On a cloud instance, a smaller steal figure is usually what the next instance size buys.
4. Where the platform is knowingly oversubscribed and the guest is meant to live with it, raise `--warning-steal` to the level the platform is expected to deliver, or pass an empty value to switch the alert off. Do not raise the overall `--warning`; steal is a separate signal for a reason.

### A host graphs at full load but never alerts

Expected where the load is niced. `cpu-usage` is the plain total including `nice`, the thresholds leave `nice` out, and a process that was asked to stand back is not a reason to wake anybody. Check whether the `nice` metric carries the load; if it does, there is nothing to fix.

### `--per-cpu` reports no per-core metrics

The check needs a per-core snapshot from the immediately preceding run to measure against, and it has none: this is the first run with `--per-cpu`, the host rebooted, the machine gained a core, or the check ran without `--per-cpu` in between. Wait for the next check interval. If it keeps happening, `--per-cpu` is not set on every run of this service.


## Credits, License

* Authors: [Linuxfabrik GmbH, Zurich](https://www.linuxfabrik.ch)
* License: The Unlicense, see [LICENSE file](https://unlicense.org/).
* Credits: [psutil Documentation](https://psutil.readthedocs.io/en/latest/)
