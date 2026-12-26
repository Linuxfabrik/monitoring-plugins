# Check sensors-fans


## Overview

Reports hardware fan speeds in RPM (rounds per minute). Returns OK if no fans are detected.

**Important Notes:**

* Run `sensors-detect --auto` beforehand to scan the system for hardware monitoring chips supported by libsensors / lm_sensors

**Data Collection:**

* Uses `psutil.sensors_fans()` to read fan speed data from hardware sensors


## Fact Sheet

| Fact | Value |
|----|----|
| Check Plugin Download                 | <https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/sensors-fans> |
| Nagios/Icinga Check Name              | `check_sensors_fans` |
| Check Interval Recommendation         | Every minute |
| Can be called without parameters      | Yes |
| Runs on                               | Cross-platform |
| Compiled for Windows                  | No (runs with Python interpreter) |
| 3rd Party Python modules              | `psutil` |


## Help

```text
usage: sensors-fans [-h] [-V] [--always-ok] [-c CRIT] [--no-perfdata]
                    [-w WARN]

Reports hardware fan speeds in RPM (rounds per minute). Alerts when fan speeds
fall outside the thresholds reported by the hardware sensors.

optional arguments:
  -h, --help            show this help message and exit
  -V, --version         show program's version number and exit
  --always-ok           Always returns OK.
  -c CRIT, --critical CRIT
                        CRIT threshold for fan speed, in RPM. Supports Nagios
                        ranges. A plain number alerts at or above that value.
                        Default: 20000
  --no-perfdata         Suppress the performance data section from the output.
                        The status message and the exit code are unaffected,
                        so alerting keeps working while trending data is
                        dropped.
  -w WARN, --warning WARN
                        WARN threshold for fan speed, in RPM. Supports Nagios
                        ranges. A plain number alerts at or above that value.
                        Default: 10000

Documentation:
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/sensors-fans/
```


## Usage Examples

```bash
./sensors-fans --warning=10000 --critical=20000
```

Output:

```text
dell_smm: dell_smm = 4714 RPM, dell_smm = 4428 RPM
```


## States

`--warning` and `--critical` accept [Nagios ranges](../../THRESHOLDS.md). A plain number alerts at or above the specified value. For example, `@10:20` alerts from 10 through 20 inclusive. An invalid range returns UNKNOWN. The comparisons below describe plain values.

* OK if all fan speeds are below the warning threshold or if no fans are detected.
* WARN if any fan speed meets or exceeds `--warning` (default: 10000 RPM).
* CRIT if any fan speed meets or exceeds `--critical` (default: 20000 RPM).
* UNKNOWN if the platform is not supported by psutil.
* `--always-ok` suppresses all alerts and always returns OK.


## Perfdata / Metrics

| Name | Type | Description |
|----|----|----|
| {sensor_name}_{label} | Number | Fan speed in RPM, one metric per fan sensor. |


## Troubleshooting

### `Python module "psutil" is not installed.`

Install `psutil`: `pip install psutil` or `dnf install python3-psutil`.


## Credits, License

* Authors: [Linuxfabrik GmbH, Zurich](https://www.linuxfabrik.ch)
* License: The Unlicense, see [LICENSE file](https://unlicense.org/).
* Credits: <https://github.com/giampaolo/psutil/blob/master/scripts/fans.py>
