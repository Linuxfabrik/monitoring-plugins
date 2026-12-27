# Check librenms-health


## Overview

Retrieves hardware sensor information (temperature, humidity, voltage, power, state, etc.) and wireless sensor information (clients, utilization, signal, etc.) for each device from a LibreNMS instance and alerts when sensor values exceed their configured thresholds in LibreNMS.

**Important Notes:**

* Requires access to the LibreNMS MySQL/MariaDB database
* See [additional notes for all monitoring plugins accessing MySQL/MariaDB](https://linuxfabrik.github.io/monitoring-plugins/plugins-mysql/) on how to configure database access.
* When defining device groups in LibreNMS for use with `--device-group`, do not use slashes in the name (see [this topic](https://github.com/laravel/framework/issues/22125)).
* This check does not return per-device or per-sensor performance data because LibreNMS provides direct integration with time series databases (Graphite, InfluxDB, OpenTSDB, Prometheus, RRDTool) under Settings > Global Settings > Poller > Datastore.

**Data Collection:**

* Queries the LibreNMS MySQL/MariaDB database directly (the API is too resource-intensive for large-scale environments)
* Joins `devices`, `sensors`, `sensors_to_state_indexes`, `state_translations`, `device_groups`, and `locations` tables, and reads `wireless_sensors` the same way
* Wireless sensors are judged by their limits exactly like the numeric hardware sensors
* For state-class sensors, displays the state description instead of the raw numeric value
* For numeric sensors, compares the value against its four configured limits the same way LibreNMS does on its device health pages (warning and critical, low and high) and displays the value together with its low/high range
* Supports filtering by device group (`--device-group`, with SQL wildcards), device hostname (`--device-hostname`, repeatable), and device type (`--device-type`, repeatable)
* Narrows the selection further by regular expression with `--match` and `--ignore`, both tried against the hostname and the sysName of a device. A check per device (`--match='^switch01$'`) plus one check that ignores all of them (`--ignore='^(switch01|switch02)$'`) reports each known device on its own and still covers every device added later
* Reports each sensor once. A device that belongs to several device groups otherwise arrives with a full set of copies, and some hardware, Cisco switches above all, discovers the same physical sensor more than once. Sensors that merely share a name, such as the status and the temperature of a disk, stay separate. Where two copies of one sensor disagree, the worse reading is the one reported, so a healthy copy cannot hide an alert
* Reports the sensors of a device that LibreNMS marks as down as UNKNOWN and names the device. LibreNMS does not read sensors while a device does not answer, so their last readings are stale. Devices disabled in LibreNMS are skipped
* Orders the table by severity, worst first, then by device and sensor name. The row to act on is therefore the top one, and the order is stable between runs
* Lists all sensors, those that need attention first; `--brief` hides the sensors that are ok, `--lengthy` adds extended details (type, location, last update time)
* If `--match` and `--ignore` leave no device, reports how many sensors there are and which filter dropped them, in the state set by `--no-match-severity`


## Fact Sheet

| Fact | Value |
|----|----|
| Check Plugin Download                 | <https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/librenms-health> |
| Nagios/Icinga Check Name              | `check_librenms_health` |
| Check Interval Recommendation         | Every hour |
| Can be called without parameters      | No (`--defaults-file` with valid MySQL/MariaDB credentials is required) |
| Runs on                               | Cross-platform |
| Compiled for Windows                  | No (runs with Python interpreter) |
| 3rd Party Python modules              | `pymysql` |


## Help

```text
usage: librenms-health [-h] [-V] [--always-ok] [--brief]
                       [--defaults-file DEFAULTS_FILE]
                       [--defaults-group DEFAULTS_GROUP]
                       [--device-group DEVICE_GROUP]
                       [--device-hostname DEVICE_HOSTNAME]
                       [--device-type DEVICE_TYPE] [--ignore IGNORE]
                       [--lengthy] [--match MATCH]
                       [--no-match-severity {ok,warn,crit,unknown}]
                       [--no-perfdata] [--timeout TIMEOUT]

Retrieves hardware sensor information (temperature, humidity, voltage, power,
etc.) and wireless sensor information (clients, utilization, signal, etc.) for
each device from a LibreNMS instance. Alerts when sensor values exceed their
configured thresholds. Sensors of a device that LibreNMS marks as down are
reported as UNKNOWN, because their readings are stale; disabled devices are
skipped. Requires direct access to the LibreNMS MySQL/MariaDB database.
Supports extended reporting via --lengthy and compact output via --brief.

options:
  -h, --help            show this help message and exit
  -V, --version         show program's version number and exit
  --always-ok           Always returns OK.
  --brief               Hide the rows that are within the thresholds and show
                        only those in a WARN or CRIT state. Perfdata and
                        alerting are unaffected: every item still emits
                        performance data and still drives the overall check
                        state, so this is safe to leave on.
  --defaults-file DEFAULTS_FILE
                        Specifies a cnf file to read parameters like user,
                        host and password from (for MySQL/MariaDB cnf-style
                        files). Example: `--defaults-
                        file=/var/spool/icinga2/.my.cnf`. Default:
                        /var/spool/icinga2/.my.cnf
  --defaults-group DEFAULTS_GROUP
                        Group/section to read from in the cnf file. Default:
                        client
  --device-group DEVICE_GROUP
                        Filter by LibreNMS device group. Supports SQL
                        wildcards.
  --device-hostname DEVICE_HOSTNAME
                        Filter by LibreNMS hostname. Can be specified multiple
                        times.
  --device-type DEVICE_TYPE
                        Filter by LibreNMS device type. Case-insensitive. Can
                        be specified multiple times. Example: `--device-
                        type=network --device-type=storage`
  --ignore IGNORE       Applies to the LibreNMS hostname and the sysName of a
                        device. Any item matching this Python regex will be
                        ignored. Can be specified multiple times. Example:
                        `(?i)linuxfabrik` for a case-insensitive match.
  --lengthy             Extended reporting.
  --match MATCH         Applies to the LibreNMS hostname and the sysName of a
                        device. Filter by this Python regular expression.
                        Case-sensitive by default; use `(?i)` for case-
                        insensitive matching. Can be specified multiple times.
                        If both `--match` and `--ignore` are given, an item
                        must match `--match` AND not match `--ignore` to be
                        reported (include first, exclude second). Examples:
                        `(?i)example` to match "example" regardless of case.
                        `^(?!.*example).*$` to match any string except
                        "example" (negative lookahead).
  --no-match-severity {ok,warn,crit,unknown}
                        State to report when no item matches the filters and
                        nothing is checked. Default: ok
  --no-perfdata         Suppress the performance data section from the output.
                        The status message and the exit code are unaffected,
                        so alerting keeps working while trending data is
                        dropped.
  --timeout TIMEOUT     Network timeout in seconds. Default: 3 (seconds)

Documentation:
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/librenms-health/
```


## Usage Examples

```bash
./librenms-health --defaults-file=/var/spool/icinga2/.my.cnf
```

Output:

```text
There are 3 alerts. Checked 4 sensors.

Hostname   ! SysName        ! Sensor                   ! Class    ! Val (warn/crit Range)        ! State
-----------+----------------+--------------------------+----------+------------------------------+-----------
192.0.2.11 ! pdu-a1         ! lgpEnvSupplyAirHumidity  ! humidity ! 71.7 (35.0..65.0/30.0..70.0) ! [CRITICAL]
192.0.2.11 ! pdu-a1         ! lgpEnvReturnAirHumidity  ! humidity ! 82.0 (-/20.0..70.0)          ! [CRITICAL]
nas01      ! nas-b3-04      ! Disk 17 MZILT1T9HAJQ/007 ! state    ! NotInitialized               ! [WARNING]
sw01       ! core-switch-01 ! PSU 1 Voltage            ! voltage  ! 12.0 (11.8..12.6/11.4..13.0) ! [OK]
```

With `--brief`, only the sensors that need attention:

```text
There are 3 alerts. Checked 4 sensors.

Hostname   ! SysName   ! Sensor                   ! Class    ! Val (warn/crit Range)        ! State
-----------+-----------+--------------------------+----------+------------------------------+-----------
192.0.2.11 ! pdu-a1    ! lgpEnvSupplyAirHumidity  ! humidity ! 71.7 (35.0..65.0/30.0..70.0) ! [CRITICAL]
192.0.2.11 ! pdu-a1    ! lgpEnvReturnAirHumidity  ! humidity ! 82.0 (-/20.0..70.0)          ! [CRITICAL]
nas01      ! nas-b3-04 ! Disk 17 MZILT1T9HAJQ/007 ! state    ! NotInitialized               ! [WARNING]
```

With `--lengthy`:

```text
There are 3 alerts. Checked 4 sensors.

Hostname   ! SysName        ! Type    ! Location    ! Sensor                   ! Class    ! Changed ! Val (warn/crit Range)        ! State
-----------+----------------+---------+-------------+--------------------------+----------+---------+------------------------------+-----------
192.0.2.11 ! pdu-a1         ! power   ! DC1 Rack A1 ! lgpEnvSupplyAirHumidity  ! humidity ! 3m 22s  ! 71.7 (35.0..65.0/30.0..70.0) ! [CRITICAL]
192.0.2.11 ! pdu-a1         ! power   ! DC1 Rack A1 ! lgpEnvReturnAirHumidity  ! humidity ! 23m 27s ! 82.0 (-/20.0..70.0)          ! [CRITICAL]
nas01      ! nas-b3-04      ! storage ! DC1 Rack B3 ! Disk 17 MZILT1T9HAJQ/007 ! state    ! 2h 15m  ! NotInitialized               ! [WARNING]
sw01       ! core-switch-01 ! network ! DC1 Rack A2 ! PSU 1 Voltage            ! voltage  ! 5m 1s   ! 12.0 (11.8..12.6/11.4..13.0) ! [OK]
```

The value column shows each sensor's current reading followed by its two limit ranges, the warning range first and the critical range second:

```text
71.7 (35.0..65.0/30.0..70.0)
     `----------'`----------'
      warn range   crit range
     low..high     low..high
```

* A range that has a limit on only one side is left open on the other, for example `31.0 (..30.0/..35.0)` for a sensor with high limits but no low limits.
* A range that is not configured at all is shown as `-`, for example `82.0 (-/20.0..70.0)` for a sensor that has critical limits but no warning limits. This is common: LibreNMS auto-discovery sets only the critical limits for most sensors and leaves the warning limits empty, so a lot of sensors report only a critical range and can therefore only ever reach CRITICAL, never WARNING.
* Discrete state sensors have no numeric limits and show only their state description.

Warning (and critical) limits can be set per sensor in LibreNMS: open the device, go to its settings (the gear icon), and edit the values on the **Health** tab. Once a warning limit is filled in, that sensor starts reporting WARNING before it reaches its critical limit, and its warning range appears here in place of the `-`.


## States

* OK if all sensors are within their LibreNMS-configured limits.
* Numeric sensors (temperature, humidity, voltage, power, etc.) report CRIT when the value is at or beyond its critical low/high limit, and WARN when it is at or beyond its warning low/high limit.
* Discrete state sensors (fan, power supply, disk state, etc.) report the severity LibreNMS assigned to the current state: WARN, CRIT or UNKNOWN.
* A sensor without a current reading is UNKNOWN, and so is a state sensor whose value LibreNMS has no translation for.
* UNKNOWN for every sensor of a device that LibreNMS marks as down, because its last reading is stale.
* Sensors with alerting disabled in LibreNMS and the sensors of a disabled device are excluded and do not affect the check state.
* OK, WARN, CRIT or UNKNOWN as set by `--no-match-severity` (default: OK) if `--match` and `--ignore` leave no device.
* The table is ordered CRITICAL, WARNING, UNKNOWN, OK. That is deliberately not the order of the return codes, which put UNKNOWN last: an unreadable sensor is a gap in coverage, a critical one is a fire, and the fire belongs at the top.
* `--always-ok` suppresses all alerts and always returns OK.


## Perfdata / Metrics

| Name | Type | Description |
|----|----|----|
| alert_count | Number | Number of sensor alerts. |
| sensor_count | Number | Number of sensors checked. |


## Credits, License

* Authors: [Linuxfabrik GmbH, Zurich](https://www.linuxfabrik.ch)
* License: The Unlicense, see [LICENSE file](https://unlicense.org/).
