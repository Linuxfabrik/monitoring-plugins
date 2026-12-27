# Grafana Integration

Many check plugins ship a Grafana dashboard at
`check-plugins/<plugin>/grafana/<plugin>.yml`. On top, the shared files in
`assets/grafana/` provide the folder definition, a generic fallback dashboard and
an Icinga-focused overview dashboard. All of them are plain YAML in the Grizzly
`grafana.com/v1alpha1` format, so they live alongside the plugins in Git and are
deployed "as code" against a running Grafana instance.

This page explains how to provision them today with
[Grizzly (`grr`)](https://github.com/grafana/grizzly) and outlines the planned
migration to [Grafana CLI (`gcx`)](https://github.com/grafana/gcx).


## What You Get

* `assets/grafana/folder.yml`: the `Linuxfabrik Monitoring Plugins` folder that
  groups everything below.
* `assets/grafana/dashboard-default.yml`: a fallback dashboard that uses textbox
  variables for command and hostname, useful when you quickly want a panel for
  a plugin you haven't deployed a per-plugin dashboard for yet.
* `assets/grafana/dashboard-icinga.yml`: an overview dashboard aimed at the
  Icinga-side perfdata (service state, check runtime, etc.).
* `check-plugins/<plugin>/grafana/<plugin>.yml`: one dedicated dashboard per
  plugin, wired to the plugin's performance data names.

Dashboards assume an InfluxDB datasource configured with **InfluxQL** (not
Flux); Icinga perfdata typically flows in via `icinga2-InfluxDB2Writer` or
Telegraf and lands there.


## Provisioning with Grizzly

Grizzly is the tool we use today: it reads the YAMLs, talks to the Grafana REST
API and creates or updates the corresponding dashboards and folders. Install
`grr` on a deployment host, grant it a Service Account token, then `grr apply`
the YAMLs.


### Install `grr`

Use **v0.2.0**. Our dashboards currently do not render when deployed with
later Grizzly releases, and we have not yet tracked down the exact schema
change that breaks them. Since `gcx` is on the roadmap anyway (see
below), we accept the pin rather than chase it:

```bash
VER=0.2.0
sudo curl --fail --show-error --location \
    --output /usr/local/bin/grr \
    "https://github.com/grafana/grizzly/releases/download/v${VER}/grr-linux-amd64"
sudo chmod a+x /usr/local/bin/grr
grr --help
```


### Create a Grafana Service Account

In Grafana: *Administration > Users and access > Service accounts > Add
service account*.

* Name: `grizzly` (or anything you prefer).
* Role: `Editor` is enough to create and update dashboards.
  Promote to `Admin` only if the same Service Account is also supposed to
  create folders or provision datasources.

Then click *Add service account token* and copy the generated token — it is
shown once.


### Deploy

On your deployment host, export the connection details:

```bash
export GRAFANA_URL=http://grafana.example.com:3000
export GRAFANA_USER=grizzly
export GRAFANA_TOKEN=<token from the previous step>
```

Create the dashboard folder (needs an Admin-role Service Account):

```bash
grr apply monitoring-plugins/assets/grafana/folder.yml
```

Deploy a single plugin dashboard (Editor is enough from here on):

```bash
grr apply monitoring-plugins/check-plugins/cpu-usage/grafana/cpu-usage.yml
```

Deploy all of them at once:

```bash
find monitoring-plugins/check-plugins -path '*/grafana/*.yml' \
    -exec grr apply {} \;
grr apply monitoring-plugins/assets/grafana/dashboard-default.yml
grr apply monitoring-plugins/assets/grafana/dashboard-icinga.yml
```


## Result

It should end up looking very similar to the one shown below:

![image](https://download.linuxfabrik.ch/monitoring-plugins/assets/img/linuxfabrik-grafana-dashboards.png)


## Troubleshooting

If `grr apply` succeeds but panels stay empty and the Grafana UI reports "No
queries applied", check the Grafana server log for entries like:

```text
SHOW TAG VALUES FROM "cmd-check-about-me" WITH KEY = "hostname"
```

That is InfluxQL syntax. The dashboards require an InfluxDB datasource
configured with the **InfluxQL** query language. Reconfigure (or add) a
datasource with InfluxQL instead of Flux and point the dashboard at it.


## Outlook: Migration to Grafana CLI (`gcx`)

Grizzly is archived and its proposed successor `grafanactl` is deprecated. Keep provisioning the existing YAML with `grr` until the direct migration to [Grafana CLI (`gcx`)](https://github.com/grafana/gcx) tracked in [#1062](https://github.com/Linuxfabrik/monitoring-plugins/issues/1062).

Before switching, confirm that the `gcx` resource format is stable and all target instances run **Grafana 12 or newer**. A CLI upgrade alone does not upgrade the server. Verify folder placement, dashboard UIDs and queries on a test instance before converting all dashboards in one release. Do not mix resource formats in the repository.
