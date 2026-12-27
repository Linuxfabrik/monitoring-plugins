# Check kubectl-get-pods


## Overview

Checks the health and status of Kubernetes pods by running `kubectl get pods` and parsing the JSON output. Lists namespace, pod name, readiness, status, restart count, age, and IP address for each pod, with the same readiness, status and restart count that `kubectl get pods` prints. Alerts with configurable severity when a pod is pending or failed, or when its containers do not run, for example in status `CrashLoopBackOff`, `Error` or `ImagePullBackOff`. Results can be filtered with a custom SQL query. Supports all namespaces or a single one.

**Important Notes:**

* OIDC-based login to Kubernetes is not yet supported.
* For the `--query` parameter, the following columns can be used: `namespace` (TEXT), `name` (TEXT), `ready` (TEXT, as in `1/2`), `status` (TEXT, what `kubectl get pods` shows, such as `Running` or `CrashLoopBackOff`), `phase` (TEXT, one of `Pending`, `Running`, `Succeeded`, `Failed`, `Unknown`), `restarts` (INT, all containers of the pod), `age` (INT, seconds since the pod was created), `ip` (TEXT).
* A pod whose readiness probe fails is in status `Running`, here as in `kubectl get pods`, and does not alert. Find it with a query on `ready`.
* A pod in status `Terminating` does not alert, because pods terminate on every rollout.

**Data Collection:**

* Executes `kubectl get pods --output=json` to collect pod data from the Kubernetes cluster
* Optionally queries all namespaces via `--all-namespaces` (by default, only the current namespace is checked)
* Stores results in a temporary local SQLite database (no persistent history) to enable SQL-based filtering via `--query`
* Requires a valid kubeconfig file (default: `/var/spool/icinga2/.kubeconfig`)


## Fact Sheet

| Fact | Value |
|----|----|
| Check Plugin Download                 | <https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/kubectl-get-pods> |
| Nagios/Icinga Check Name              | `check_kubectl_get_pods` |
| Check Interval Recommendation         | Every minute |
| Can be called without parameters      | Yes |
| Runs on                               | Cross-platform |
| Compiled for Windows                  | No (runs with Python interpreter) |


## Help

```text
usage: kubectl-get-pods [-h] [-V] [--all-namespaces] [--always-ok]
                        [--kubeconfig KUBECONFIG] [--no-perfdata]
                        [--query QUERY] [--severity {warn,crit}]

Checks the health and status of Kubernetes pods by running "kubectl get pods"
and parsing the results. Lists namespace, pod name, readiness, status, restart
count, age, and IP address, with the same readiness, status and restart count
that "kubectl get pods" prints. Alerts with configurable severity when a pod
is pending or failed, or when its containers do not run, for example in status
CrashLoopBackOff, Error or ImagePullBackOff. Results can be filtered with a
custom SQL query. Supports all namespaces or a single one.

options:
  -h, --help            show this help message and exit
  -V, --version         show program's version number and exit
  --all-namespaces      List pods across all namespaces. Namespace in current
                        context is ignored even if specified with
                        `--namespace`.
  --always-ok           Always returns OK.
  --kubeconfig KUBECONFIG
                        Path to the kubeconfig file. Default:
                        /var/spool/icinga2/.kubeconfig
  --no-perfdata         Suppress the performance data section from the output.
                        The status message and the exit code are unaffected,
                        so alerting keeps working while trending data is
                        dropped.
  --query QUERY         SQL WHERE clause to narrow down results. Have a look
                        at the README for a list of available columns.
                        Example: `namespace = 'mynamespace' and name like
                        'prod-%' and status != 'running'`. Default: 1
  --severity {warn,crit}
                        Severity for alerting. Default: crit

Documentation:
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/kubectl-get-pods/
```


## Usage Examples

```bash
./kubectl-get-pods \
    --all-namespaces \
    --kubeconfig=/var/spool/icinga2/.kubeconfig \
    --query='namespace = "mynamespace" and name like "mycontainer-%"'
```

Output:

```text
Everything is ok.

NAMESPACE   ! NAME                                ! RDY ! RSTRT ! AGE    ! IP         ! STATUS
------------+-------------------------------------+-----+-------+--------+------------+--------
mynamespace ! mycontainer-mariadb-555df66f6c-5z8h ! 1/1 ! 0     ! 1D 2h  ! 192.0.2.11 ! Running
mynamespace ! mycontainer-postgres-775cb466bb-qkw ! 1/1 ! 0     ! 1M 11h ! 192.0.2.12 ! Running
```

Pods that restarted more than three times and are older than one hour:

```bash
./kubectl-get-pods \
    --all-namespaces \
    --query='restarts > 3 and age > 3600'
```

Output:

```text
2 of 2 pods are not healthy.

NAMESPACE   ! NAME                    ! RDY ! RSTRT ! AGE   ! IP         ! STATUS
------------+-------------------------+-----+-------+-------+------------+----------------------------
mynamespace ! mycontainer-app-7d9f8b6 ! 1/2 ! 17    ! 2h 5m ! 192.0.2.13 ! CrashLoopBackOff [CRITICAL]
mynamespace ! mycontainer-job-x2k4q   ! 0/1 ! 6     ! 1h 9m ! 192.0.2.14 ! Init:Error [CRITICAL]
```


## States

* OK if every pod is in status `Running`, `Completed`, `Succeeded` or `Terminating`.
* WARN or CRIT (default: CRIT, configurable via `--severity`) if any pod is in phase Pending or Failed, or in any other status, such as `CrashLoopBackOff`, `Error`, `ImagePullBackOff`, `ContainerCreating`, `Init:Error` or `NotReady`.
* UNKNOWN if any pod is in Unknown state (usually due to communication errors with the host where the pod should be running).
* `--always-ok` suppresses all alerts and always returns OK.


## Perfdata / Metrics

| Name | Type | Description |
|----|----|----|
| failed | Number | Number of pods in phase Failed. |
| pending | Number | Number of pods in phase Pending. |
| running | Number | Number of pods in phase Running, whatever their status. |
| succeeded | Number | Number of pods in phase Succeeded. |
| unknown | Number | Number of pods in phase Unknown. |


## Credits, License

* Authors: [Linuxfabrik GmbH, Zurich](https://www.linuxfabrik.ch)
* License: The Unlicense, see [LICENSE file](https://unlicense.org/).
