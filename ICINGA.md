# Icinga Director Integration

The Linuxfabrik Monitoring Plugins ship a complete Icinga Director configuration: one Command per plugin, Host Templates, Service Templates, ~150 Service Sets with ready-made `assign` filters, Time Periods, a Notification setup, and the Data Lists and Datafields they reference. You get from "fresh Director" to "Linux and Windows hosts are monitored" by importing one basket and tagging your hosts.

This document explains what the basket contains, how to import it, how to operate it day-to-day, and how we expect you to extend it. Plugin authors looking for the per-plugin basket workflow (editing the YAML under `check-plugins/<name>/icingaweb2-module-director/`, regenerating with `build-basket`) should read the Icinga Director Basket Config section in [docs/developer-guide/integrations.md](https://github.com/Linuxfabrik/monitoring-plugins/blob/main/docs/developer-guide/integrations.md#icinga-director-basket-config) instead.


## Quick Start

1. Find the joined basket. The packages and the installer place it next to the plugins, in the version of the plugins installed: `<plugin-dir>/assets/icingaweb2-module-director-basket.json`, for example `/usr/lib64/nagios/plugins/assets/icingaweb2-module-director-basket.json` on RHEL. Without the plugins on the master, build it from a checkout of this repository:

    ```bash
    ./tools/basket-join
    ```

    This writes `icingaweb2-module-director-basket.json` at the repository root. On any Director v1.9.0 or newer (that is, every currently supported release), the file imports as-is. The legacy `basket-remove-uuids` tool is still available for the rare edge cases described in *Troubleshooting*.

2. Import it on the Icinga 2 master:

    ```bash
    sudo icingacli director basket restore --verbose \
        < /usr/lib64/nagios/plugins/assets/icingaweb2-module-director-basket.json
    ```

    Alternatively, upload the file in the Director GUI under *Configuration Baskets > Upload*, then open the freshly uploaded snapshot and click *Restore*.

3. Deploy the configuration to Icinga 2:

    ```bash
    sudo icingacli director config deploy
    ```

    Or in the Director under *Activity Log > Deploy*.

4. Create your first host:

    * Import template `tpl-host-linux` (or `tpl-host-windows`).
    * Set `host_criticality` (A, B, or C) and `tag_list` (e.g. `rocky10`, `nextcloud`, `mysql`).

    Service Sets are applied automatically based on the tags you set. No `apply` rules to write by hand.


## What the Basket Ships

The basket is assembled by `tools/basket-join` from two sources:

* Per-plugin baskets at `check-plugins/<name>/icingaweb2-module-director/<name>.json` (generated from the matching `<name>.yml` by `tools/build-basket`). Each contributes one Command, one Service Template, the Datafields its parameters need, and occasionally an extra Service Set.
* The shared framework in `assets/icingaweb2-module-director/all-the-rest.json`: Host Templates, core Service Templates, Service Sets, Time Periods, Notifications, a User Template, Data Lists.

The result has the following object classes. Inspect the joined JSON if you need the full list.


### Host Templates

* `tpl-host-generic`: base template, sets check interval and notification policy.
* `tpl-host-hardware-server`: extends `tpl-host-generic` for physical servers.
* `tpl-host-linux`: Linux hosts, pulls in the Linux Service Set baseline.
* `tpl-host-other`: for appliances, switches and anything that is neither Linux nor Windows. No OS-specific Service Sets.
* `tpl-host-windows`: Windows hosts.
* `tpl-host-without-ping`: hosts that do not answer ICMP (for example, hosts only reachable through the Icinga Agent on a non-routed management interface).


### Service Templates

All service templates inherit the `criticality` concept (see *Core Concepts*) and link `notes_url` to the matching docs page on <https://linuxfabrik.github.io/monitoring-plugins/>.

* `tpl-service-cert`: certificate checks that run on the Icinga Agent of the host owning the certificate.
* `tpl-service-cert-no-agent`: certificate checks executed from the Icinga master against a remote endpoint.
* `tpl-service-generic`: base for all active checks. Most per-plugin Service Templates import this.
* `tpl-service-icinga`: for checks targeting the Icinga 2 infrastructure itself.
* `tpl-service-passive`: for passive checks fed by external sources.
* `tpl-service-url`: HTTP(S) URL checks that run on an Icinga Agent.
* `tpl-service-url-no-agent`: HTTP(S) URL checks from the master (no agent needed on the target).


### Service Sets

The basket ships roughly 150 Service Sets that cover operating systems (Debian 11-13, Fedora, RHEL 8-10, SLES 15-16, Ubuntu 22-26, Windows 10 and 11, Windows Server 2016-2025, ...), applications (Apache HTTPD, MySQL, Nextcloud, Postfix, Rocket.Chat, WildFly, ...) and roles (mail server, backup target, DHCP server, ...).

Each Service Set is auto-applied by an `assign_filter` of the form:

```text
"<tag>"=host.vars.tags
```

The set activates on any host that has the matching tag in its `tag_list`. Example: the `AIDE Service Set` activates for hosts tagged `aide` and ships an `aide-logfile` check and two `systemd-unit` services (`aidecheck.service`, `aidecheck.timer`).

Rather than documenting every set, browse the sets directly in the Director GUI after import (*Services > Service Sets*) or grep the joined basket file:

```bash
jq '.ServiceSet | keys[]' icingaweb2-module-director-basket.json
```


### Time Periods

The basket defines five periods we rely on in the notification rules:

* `5x12`: Monday to Friday, 07:00 to 19:00.
* `7x8`: every day, 08:00 to 16:00.
* `7x12`: every day, 07:00 to 19:00.
* `7x24`: always on.
* `Non-working-hours`: the complement of `5x12`, used to mute warnings that only matter during business hours.


### Notifications and User Template

Four notification templates are provided for Host and Service Notifications during `5x12` and `7x24`. They are marked `do not use directly - clone to use`: to make a notification rule that actually sends, clone the matching template, set your notification command, and link the user (or a group derived from the `tpl-user` template).


### Data Lists

* `host_criticality_list`: enum A, B, C for the host's `criticality` field.
* `size_unit_list`, `time_unit_list`: reused across Datafields.
* `tag_list`: the fundamental list of tags. Assign one or more of these to each host to activate the matching Service Sets.
* `delete_me_custom_tag_list`: a placeholder demonstrating how a site can add custom tag lists next to ours. Rename it to your actual list name after import and drop the suffix.


### Datafields

Around 35 Datafields are shared across plugins (common parameters like `--warning`, `--critical`, `--url`, `--username`, `--timeout`). `basket-join` renumbers their IDs while merging so you end up with a single, conflict-free ID space.


## Core Concepts


### Host-to-Service Assignment via Tags

Every Service Set carries an `assign_filter` of the form `"<tag>"=host.vars.tags`. To activate services on a host, drop the matching tags into its `tag_list` custom variable. No manual per-host service assignment and no `apply` rules are needed.

Typical tags you will set: an OS family and release (for example `rocky10`), one or more hardware/role tags, and one tag per installed application you monitor.

If you need tags outside of our list, create your own Data List (or rename the shipped `delete_me_custom_tag_list`) and reference it from an additional Datafield attached to your Host Template. Do not edit our `tag_list`; see *Day-to-Day Operations*.


### Criticality

We manage notifications with a custom variable `criticality`, present on both hosts and services. A criticality of `A` triggers notifications 7x24, `B` during `5x12`, `C` never.
`A+` can be used for important hosts and services to send *additional* notifications, for example SMS notifications. Besides the additional notifications, it acts the same way as `A`.

The host's criticality caps its services' effective criticality. A service tagged `A` on a host tagged `B` is treated as `B`. We try to set reasonable defaults in the Service Templates, so in most cases you only need to set the host criticality.

Host notifications:

| Host Criticality | Result           |
|------------------|------------------|
| `A`              | sent during 7x24 |
| `B`              | sent during 5x12 |
| `C`              | not sent         |
| unset            | not sent         |

Service notifications:

| Host Criticality | Service Criticality | Result           |
|------------------|---------------------|------------------|
| `A`              | `A`                 | sent during 7x24 |
| `A`              | `B`                 | sent during 5x12 |
| `A`              | `C`                 | not sent         |
| `B`              | `A`                 | sent during 5x12 |
| `B`              | `B`                 | sent during 5x12 |
| `B`              | `C`                 | not sent         |
| `C`              | `A`                 | not sent         |
| `C`              | `B`                 | not sent         |
| `C`              | `C`                 | not sent         |
| any              | unset               | not sent         |
| unset            | any                 | not sent         |

The criticality behaviour relies on the notification rules in `all-the-rest.json`. If you replace those, the table no longer applies.


### Agent vs. Agentless

Most checks run on the Icinga Agent of the monitored host (the plugin files are deployed there). Checks where that is impossible or wasteful (typical example: external HTTPS endpoints, certificate checks from a central vantage point) use the `-no-agent` variants of `tpl-service-url` / `tpl-service-cert`, which run from the Icinga master instead. Pick the variant that matches where you want the check to actually execute.


### Distributed Monitoring (master / satellite / agent)

The shipped base templates `tpl-host-generic` and `tpl-service-generic` pin `"zone": "master"`. Every other host and service template sets no zone and inherits master through the template imports, so those two are the single control point for the zone of the whole shipped configuration.

This is a security default. Icinga's config sync distributes a zone's configuration to every endpoint in that zone and below it, and a global zone to every endpoint there is. Without the pin, the templates and the services a Service Set generates end up in the global zone, so any credential on them is written to disk on every agent in the network. With the pin they stay in the master zone, where the check is scheduled anyway: the scheduling node resolves the command and passes it to the agent over the cluster connection at execution time, so an agent never needs a credential on disk. All it needs locally is the check command, and that carries macro names, not values.

The trade-off is Icinga's topology rule. A checkable's `command_endpoint` has to be in the checkable's own zone or in a *direct child* of it:

```text
critical/config: Error: Validation failed for object 'host.example.com!Load' of type 'Service'; Attribute 'command_endpoint': Command endpoint must be in zone 'master' or in a direct child zone thereof.
```

* **Single node, and master → agent.** Works. The agent zone is a direct child of the master zone, so the rule holds. The configuration and its credentials stay on the master and the check still executes on the agent. The plugin files themselves still have to be installed on the agent. Every service that inherits from `tpl-service-generic` needs an `Endpoint` object named after its host, so such a host is either an Agent host in the Director or named after the endpoint that checks it. Otherwise the deployment is rejected with `Object '<host>' of type 'Endpoint' does not exist`, and the check belongs on one of the `-no-agent` templates instead.
* **master → satellite → agent.** Breaks, in one of two ways, depending on who owns the agent zone.

    If the agent zone is a child of your satellite zone, the deployment is rejected with the error above.

    If you let the Director create the agent zone while the host itself stays in the master zone, that zone is created as a direct child of the *master*. The deployment then succeeds, but the master schedules the check and has to reach the agent itself, and the satellite never learns about the agent, because its `Endpoint` and `Zone` objects render into `zones.d/master`. An agent that can only reach the satellite is rejected there with `Unknown endpoint`, and its services stay UNKNOWN with no output at all.

**One satellite zone.** Replace the zone in the basket with the name of that zone before importing:

```bash
sed --in-place 's/"zone": "master"/"zone": "icinga-satellite-zone"/g' \
    icingaweb2-module-director-basket.json
```

Hosts, services, the services a Service Set generates and the agent zones the Director creates then all render into `zones.d/<satellite zone>`. The agent zone becomes a direct child of the satellite, so the satellite schedules the checks and the agent executes them. Config sync only carries a zone to the endpoints in it and below it, so that configuration reaches the satellite and never reaches an agent.

**Several satellite zones.** One template carries one zone, and cloning the pair per zone does not work, because every shipped service template imports `tpl-service-generic` by name. Unset the zone on both base templates instead, and set the Cluster Zone on each host or on one host template per site. Hosts and their services then follow the zone of their host. With the pin still in place, a Cluster Zone on the host alone is not enough: the services keep the zone they inherit through the imports, and the deployment is rejected again.

What moves to the global zone in that layout are the templates and the apply rules a Service Set generates. Those rules carry no zone of their own and their services inherit the zone of their host at runtime, so the checks work, but the rules and their variables are on every agent's disk.

Never put a credential on a template or on a Service Set. A template applies to every object that imports it, and a Service Set's variables are copied onto every service it generates. Secrets belong on the concrete host or service object.

While a check runs, its command line is visible in the process list of the node that executes it. Plugins that accept `--password-file` read the secret from a file on that node instead, which keeps it out of both the Icinga configuration and the process list. To keep that file encrypted on disk, see [CREDENTIALS.md](CREDENTIALS.md).

The underlying problem is not ours. Icinga rejects a `command_endpoint` two tiers below the checkable by design, and the Director resolves a single zone per template chain. All the basket can do is place its templates so that your topology satisfies both.

See also:

* [Icinga/icinga2#6495](https://github.com/Icinga/icinga2/issues/6495)
* [Icinga/icingaweb2-module-director#1807](https://github.com/Icinga/icingaweb2-module-director/issues/1807)
* [Icinga/icingaweb2-module-director#3023](https://github.com/Icinga/icingaweb2-module-director/issues/3023)


### Notes URL

Each Service Template's `notes_url` points at the matching plugin documentation page on <https://linuxfabrik.github.io/monitoring-plugins/>. In the Icinga Web 2 service detail view, click the book icon to jump straight to that page. If you regenerate the basket after editing Service Templates locally, re-run `tools/build-basket --auto` so the links stay in sync.


## Upstream Director vs. Linuxfabrik Fork

The basket is designed for the [upstream Icinga Director](https://github.com/Icinga/icingaweb2-module-director) from v1.9.0 onwards (UUIDs are supported there since 2022). That is our recommended deployment target.

We additionally maintain a [fork](https://github.com/Linuxfabrik/icingaweb2-module-director) that adds one feature: **automatic renaming of applied related vars during basket imports**. Use it only if you regularly reimport baskets and want the values you already set on hosts and services to follow when a Datafield is renamed. The renaming does not reach the per-host overrides of services ("Modify"): such an override keeps the old name and no longer has an effect. The check `icinga-director-overrides` lists it as "not used by the check command" (see *Keeping Track of Deviations*). Everything else in this document applies to both.


## Importing


### Full Basket

Use this for fresh installs and for version upgrades.

1. On a master with the plugins installed, the joined basket is at `<plugin-dir>/assets/icingaweb2-module-director-basket.json`. Copy it to a working directory if you need to replace the zone in the next step. Without the plugins on the master, build it from a checkout of the monitoring-plugins repository:

    ```bash
    ./tools/basket-join
    ```

    This writes `icingaweb2-module-director-basket.json` at the repository root. The file merges every per-plugin basket with `all-the-rest.json` and renumbers Datafield IDs.

2. If your Icinga 2 master zone is not named `master`, replace the placeholder in your copy:

    ```bash
    sed --in-place 's/"zone": "master"/"zone": "your-master-zone"/g' \
        icingaweb2-module-director-basket.json
    ```

3. Import on the master:

    ```bash
    sudo icingacli director basket restore --verbose \
        < icingaweb2-module-director-basket.json
    ```

    Or upload the file in the GUI under *Configuration Baskets > Upload*, then open the new snapshot and click *Restore*.

4. Deploy the configuration to Icinga 2:

    ```bash
    sudo icingacli director config deploy
    ```

    Or in the Director under *Activity Log > Deploy*.


### Single-Plugin Basket

Each per-plugin basket under `check-plugins/<name>/icingaweb2-module-director/<name>.json` is importable on its own. Use this to try out a new plugin on a Director that already has your production config, without touching anything else:

```bash
icingacli director basket restore --verbose < cpu-usage.json
```

The per-plugin basket ships the Command and the Service Template only; Host Templates, Service Sets, Time Periods and Notifications come with the full basket.


### Manual Command Definition

If you do not want to use baskets at all, you can re-create one Command by hand. For `cpu-usage`:

* *Director > Commands > Commands > Add*, type *Plugin Check Command*.
* Command name `cmd-check-cpu-usage`, Command `/usr/lib64/nagios/plugins/cpu-usage`, Timeout `10`.
* Under *Arguments*, add an argument for every option the plugin supports, for example:

    * `--always-ok`, Value type *String*, Condition `$cpu_usage_always_ok$`
    * `--count`, Value type *String*, Value `$cpu_usage_count$`
    * `--critical`, Value type *String*, Value `$cpu_usage_critical$`
    * `--warning`, Value type *String*, Value `$cpu_usage_warning$`

* Under *Fields*, expose the arguments as user-facing fields (`CPU Usage: Warning`, etc.).

Run the plugin's `--help` to see the full option list. This path is tedious across the whole collection: we mention it for completeness, but recommend the basket workflow.


## Day-to-Day Operations


### Onboarding a new host

1. Create the host, import `tpl-host-linux` or `tpl-host-windows`.
2. Set `host_criticality` (A, B, C).
3. Set `tag_list` with one OS tag plus one tag per application or role you want monitored on this host.
4. Deploy.


### Keeping Track of Deviations

Three checks show where your Director deviates from the basket, each answering one question:

* [icinga-director-basket-drift](https://linuxfabrik.github.io/monitoring-plugins/check-plugins/icinga-director-basket-drift/): Is the Director up to date with the basket that ships with the installed plugins, and which Linuxfabrik objects would an import change? Warns until the basket of a new release is imported, and lists changes made to our objects in the Director, which the next import would overwrite.
* [icinga-director-overrides](https://linuxfabrik.github.io/monitoring-plugins/check-plugins/icinga-director-overrides/): Which service variables are overridden on single hosts ("Modify"), and which of these overrides no longer have an effect?
* [icinga-director-template-overrides](https://linuxfabrik.github.io/monitoring-plugins/check-plugins/icinga-director-template-overrides/): Which templates of your own override the defaults of our templates?

All three run on the Icinga master and come with the `Icinga Web 2 Service Set`: add the tag `icingaweb2` to the host object of the master. The account running the checks has to be able to read the Icinga Web 2 configuration, see their READMEs.


### Updating After a Plugin Release

An update of the plugins on the master also updates the basket at `<plugin-dir>/assets/icingaweb2-module-director-basket.json`, while the Director still holds the objects of the previous release. Until the new basket is imported, the service "Icinga Director Basket Drift" warns and lists what the import would change.

1. Update the plugins on the master.
2. Review what the import would change. Run the check by hand to see every difference with its full values:

    ```bash
    sudo -u icinga /usr/lib64/nagios/plugins/icinga-director-basket-drift --lengthy
    ```

    A row is either a change of the new release, or a change someone made to our objects in the Director. The import overwrites both alike.

3. Move the changes you want to keep out of our objects: into a template of your own (see *Overriding our Service Templates*), or into a per-host override with "Modify".
4. Import the basket and deploy:

    ```bash
    sudo icingacli director basket restore --verbose \
        < /usr/lib64/nagios/plugins/assets/icingaweb2-module-director-basket.json
    sudo icingacli director config deploy
    ```

5. Look for overrides without effect in "Icinga Director Overrides" and "Icinga Director Template Overrides". A parameter the release renamed shows up there with its old name, listed as "not used by the check command". Move the value to the new variable.

If you build the basket from a checkout instead, point the check at it with `--basket=icingaweb2-module-director-basket.json` before importing.

For Director Branches users: test the new basket in a branch first. The Linuxfabrik fork is not tested with the Configuration Branches module.


### Adding your own Service Sets

Append them to `assets/icingaweb2-module-director/all-the-rest.json`, generate a new UUID for every object you add, and run `./tools/basket-join` again. A quick syntax check:

```bash
jq . assets/icingaweb2-module-director/all-the-rest.json > /dev/null
```

If you need deeper hooks into the basket generation (for example, per-OS variants of a check command), see the section [Icinga Director Basket Config](https://github.com/Linuxfabrik/monitoring-plugins/blob/main/docs/developer-guide/integrations.md#icinga-director-basket-config) of the developer guide.


### Overriding our Service Templates

Do not edit our templates in place, as basket reimports will overwrite them. Create a service template of your own, for example `tpl-service-<name>-local`, that imports ours, set only the variables you want to change, and have your services import it. Unlike a clone, it keeps following the updates of our template, and the check `icinga-director-template-overrides` lists what it overrides.

The services of our Service Sets import our templates, and a change to a Service Set is overwritten by the next import as well. Override their variables per host with "Modify" instead, or on a host template of your own, which passes the override on to every host that imports it.


## Parameter Handling

A value you type into a Director field travels through two layers before the plugin sees it, and each layer reserves a character. The Director escapes most of them for you, but two have to be escaped by hand. This bites regex parameters such as `--match` and `--ignore` most often, but applies to any field whose value reaches a check command, including custom variables you reference from a command argument.

| Character        | Enter in Director | Why                                                                                                                              |
|------------------|-------------------|----------------------------------------------------------------------------------------------------------------------------------|
| `$` (dollar)     | `$$`              | Icinga 2 resolves `$name$` as a macro at check time. A lone `$` has no closing partner and aborts the deploy (see example below). |
| leading `-`      | `\-`              | A value starting with `-` is read by Python `argparse` as another option. The backslash hides it from `argparse`; the plugin strips the backslash again (see note below). |

Only the *first* `-` of a value needs the backslash, and only `$` signs you want to keep literally need doubling. Everything else (backslash, double quote, tab, newline) is escaped by the Director automatically, so type it as-is.

The backslash is removed inside the plugin by the `lib.base` range parser, so the `\-` trick works for threshold and range parameters such as `--warning` and `--critical` (`linuxfabrik-lib` v2024112001+, v2.0.0.0+). A plugin may additionally strip it for a specific parameter whose value can never legitimately start with a backslash, such as `journald-query --since` (a relative time like `-8h`). All other parameters keep the backslash, so for a non-threshold value that has to start with `-`, set it through a custom variable instead. See [#789](https://github.com/Linuxfabrik/monitoring-plugins/issues/789).

Examples:

| You want the plugin to receive | Enter in Director |
|--------------------------------|-------------------|
| regex `error$`                 | `error$$`         |
| regex `^started$`              | `^started$$`      |
| range `-60:3600`               | `\-60:3600`       |
| range `-60:-3600`              | `\-60:-3600`      |
| relative time `-8h`            | `\-8h`            |

If you forget to double a `$`, the deployment fails with `Closing $ not found in macro format string`. Icinga 2 reduces `$$` back to a single `$` before the plugin runs, so the regex stays correct.

Calling the plugins directly from a shell instead of through the Director follows different rules (no Icinga macro layer, single quotes instead of backslash escaping). See the Parameter Handling section in the [README](https://github.com/Linuxfabrik/monitoring-plugins/blob/main/README.md#parameter-handling).


## Troubleshooting


### The check reports a value you never configured

Running the plugin by hand works, while the service in the web interface fails, often naming a path, URL or host you did not type:

```text
No WordPress installation below "/var/www/html/wordpress".
```

Every Service Template ships a default for each of its datafields, and a service created from it keeps that default until the custom variable is overridden on the service or the host object. What you type in a shell never reaches the service, because the command argument is bound to the variable rather than to your shell history:

```json
"--path": { "value": "$wordpress_checksums_path$" }
"wordpress_checksums_path": "/var/www/html/wordpress"
```

The give-away is in the plugin output itself: our plugins name the value they actually used. If that value is not the one you passed by hand, the command Icinga runs is not the command you ran, and the plugin is not where the problem is.

Look at the rendered command rather than at the plugin. On the Icinga host, `icinga2 object list --type Service --name '<host>!<service>'` prints the variables the service really carries; in the Director, the service's Fields tab shows which ones are set and which are inherited. Then set the variable on the object, using the name from the datafield (`<plugin_name_with_underscores>_<parameter>`), not the plugin's parameter name. See [#1464](https://github.com/Linuxfabrik/monitoring-plugins/issues/1464). The check `icinga-director-overrides` lists every variable overridden per host next to its default, including overrides that do not reach the plugin.


### "exceeds the defined ini size" on Upload

The joined basket can exceed a few megabytes. If the GUI rejects the upload, increase your PHP and database limits ([upstream issue #2458](https://github.com/Icinga/icingaweb2-module-director/issues/2458)):

* PHP: `upload_max_filesize` and `post_max_size` in `php.ini`. Restart `php-fpm` if you use it.
* MariaDB / MySQL: `max_allowed_packet` in the server config.

As a workaround, use the CLI (`icingacli director basket restore < file`), which is not subject to the PHP upload limit.


### Basket Import Fails with UUID Conflicts

On Director v1.9.0 and later, the UUID-carrying basket imports cleanly. This section applies to two narrow edge cases only:

* a Director installation older than v1.9.0 that predates UUID support,
* a reimport where a UUID in the basket collides with a different object that already owns that UUID in the target database (typically after the basket was regenerated from a different source tree).

Strip UUIDs and import the cleaned file:

```bash
./tools/basket-join
./tools/basket-remove-uuids \
    --input-file icingaweb2-module-director-basket.json \
    --output-file icingaweb2-module-director-basket-no-uuids.json
icingacli director basket restore --verbose \
    < icingaweb2-module-director-basket-no-uuids.json
```

Trade-off: without UUIDs, Director falls back to name-based object matching, which loses the ability to rename a Datafield while preserving the values already set on hosts and services. Use this only after an actual import error.


### Basket Import Fails on "Huawei Dorado Alarm"

A Director that once imported the v7.0.0 basket fails on every basket from v8.0.0 on:

```text
Storing icinga_service[{"service_set_id":"45","object_name":"Huawei Dorado Alarm"}] failed: SQLSTATE[23000]: Integrity constraint violation: 1062 Duplicate entry '...' for key 'uuid'
```

In v7.0.0, six services of the Huawei Dorado Service Set shared the name "Huawei Dorado System". The import runs in a transaction, so the Director stays unchanged. Rename the five services by their UUID in the Director database, then import the basket as usual. On a Director without the duplicates, the statement changes nothing.

```sql
UPDATE icinga_service s
  JOIN icinga_service_set ss ON ss.id = s.service_set_id
   SET s.object_name = CASE LOWER(HEX(s.uuid))
       WHEN '627be1e351744b1b840c2d535d4dbe6e' THEN 'Huawei Dorado Alarm'
       WHEN '52f00fd44b4b42b7b05966da46ccee5b' THEN 'Huawei Dorado Expansion Board'
       WHEN '9597de55e784495787696fe3506d57bd' THEN 'Huawei Dorado LUN'
       WHEN 'f9dd7993edff4836b0e5acb5660f5498' THEN 'Huawei Dorado Port'
       WHEN '277f64aec5cf45a39981d67c286fce6b' THEN 'Huawei Dorado SFP'
       END
 WHERE ss.object_name = 'Huawei Dorado Service Set'
   AND s.object_name = 'Huawei Dorado System'
   AND LOWER(HEX(s.uuid)) IN (
       '627be1e351744b1b840c2d535d4dbe6e',
       '52f00fd44b4b42b7b05966da46ccee5b',
       '9597de55e784495787696fe3506d57bd',
       'f9dd7993edff4836b0e5acb5660f5498',
       '277f64aec5cf45a39981d67c286fce6b'
   );
```


### Master zone is not named `master`

The shipped base templates `tpl-service-generic` and `tpl-host-generic` carry `"zone": "master"`, and every other template inherits it (see the "Distributed Monitoring" section under Core Concepts for the reasoning). If your Icinga 2 master zone has a different name, replace the literal before importing so the checks still target your master:

```bash
sed --in-place 's/"zone": "master"/"zone": "icinga-master-zone"/g' \
    icingaweb2-module-director-basket.json
```


### Icinga does not forward `http_proxy` to the plugins

The plugins honour `HTTP_PROXY` / `HTTPS_PROXY` if they reach the process, but Icinga does not forward environment variables to check commands by default, and this setting cannot be made in Icinga Director. On the Icinga master, set the variable on the default `CheckCommand` template in `/etc/icinga2/icinga2.conf`:

```
template CheckCommand default {
    env.http_proxy = "http://username:password@proxy.example.com:port"
    env.https_proxy = "http://username:password@proxy.example.com:port"
}
```

If some plugins are invoked via `sudo`, also preserve the variables in the matching drop-in under `/etc/sudoers.d/`:

```
Defaults env_keep += "http_proxy https_proxy"
```

A value defined in both `/etc/environment` and `/etc/icinga2/icinga2.conf` is overridden by the Icinga config.


## Next Steps

* Grafana dashboards and panels: see [GRAFANA.md](GRAFANA.md).
* Plugin groups with shared Icinga setup (Keycloak, MySQL, Rocket.Chat, WildFly): see the corresponding `PLUGINS-*.md` files at the repository root.
