# Check by-winrm


## Overview

Executes a PowerShell command or script on a remote Windows host via WinRM, JEA endpoints included, and evaluates the result. Returns STDOUT and, in case of failure, STDERR and the command's exit code. Supports pattern matching on STDOUT to detect specific conditions, with configurable alert severities per match. Can also alert on single numeric return values against warning and critical thresholds.

**Important Notes:**

* Supports NTLM, Kerberos, CredSSP, Basic, and plaintext transports
* JEA endpoints are only supported with `pypsrp` (via `--winrm-configuration-name`). A JEA endpoint runs a single cmdlet with its parameters and no script text, so `--command` is split into the cmdlet and its parameters there, and pipes are refused. The objects the cmdlet returns arrive as one `Property : Value` line per property, like `Format-List`, so patterns can match their properties.
* This plugin is ideal for retrieving Windows-specific metrics, running custom PowerShell-based health checks (such as inventory, backup status, or failover cluster queries), and accessing systems like Active Directory, Exchange, SQL Server, or Hyper-V
* It is especially useful in environments where installing a monitoring agent is not possible or desired
* With Kerberos transport and a keytab on the monitoring host, `--winrm-username` and `--winrm-password` stay empty, so no password is stored in the monitoring configuration. See [Kerberos](#kerberos) below for the setup.
* When `--winrm-domain` is set, the username is sent as `user@DOMAIN` for NTLM authentication. Not needed for Kerberos or local accounts.

**Data Collection:**

* Connects to the remote Windows host via WinRM and executes the specified PowerShell command
* Automatically prefers PSRP (PowerShell Remoting / JEA) when `pypsrp` is installed, and falls back to classic WinRM (`pywinrm`) when needed
* Captures STDOUT, STDERR, and the command's return code
* Evaluates results through pattern matching (`--warning-pattern`, `--critical-pattern`), regex matching (`--warning-regex`, `--critical-regex`), and numeric threshold checks (`--warning`, `--critical` with Nagios range support)
* Configurable severity levels for different failure modes (STDOUT, STDERR, return code, connection timeout)
* Supports `--skip-stdout` and `--skip-stderr` to ignore all or the first N lines of output


## Fact Sheet

| Fact | Value |
|----|----|
| Check Plugin Download                 | <https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/by-winrm> |
| Nagios/Icinga Check Name              | `check_by_winrm` |
| Check Interval Recommendation         | Every minute |
| Can be called without parameters      | No (`--command` and `--winrm-hostname` are required) |
| Runs on                               | Cross-platform |
| Compiled for Windows                  | No (runs with Python interpreter) |
| 3rd Party Python modules              | `pypsrp` (supports JEA). Alternative without JEA: `pywinrm`, `pywinrm[kerberos]`, `pywinrm[credssp]` |


## Prerequisites

### Windows (Remote Host)

Enable WinRM on the target Windows host:

```powershell
Enable-PSRemoting -Force
```

By default, WinRM listens on port **5985** (HTTP) and **5986** (HTTPS). Ensure the corresponding firewall port is open.

Depending on the chosen transport, additional configuration may be required:

| Transport | When to use | Extra Setup on Windows |
|----|----|----|
| `ntlm` (default) | Domain and workgroup environments. Works out of the box. | None - works with `Enable-PSRemoting`. |
| `kerberos` | Active Directory environments. Most secure; with a keytab on the monitoring host, no password is needed in the monitoring configuration. | Requires AD domain membership. |
| `basic` | Testing or HTTPS-only setups. Credentials are base64-encoded (not encrypted). | `winrm set winrm/config/service/auth @{Basic="true"}`. Use HTTPS in production. |
| `credssp` | Multi-hop scenarios where credentials must be delegated to a third system. | `Enable-WSManCredSSP -Role Server` on the target host. |
| `plaintext` | Same as `basic` but explicitly over HTTP. | Same as `basic`. Insecure - avoid in production. |

### Linux (Monitoring Host)

NTLM, CredSSP, Basic and plaintext need nothing beyond the Python modules of the plugin.

### Kerberos

Kerberos authenticates with a ticket instead of a password. The plugin gets its tickets from a keytab, a file holding the key derived from the account's password, and renews them on its own, so `--winrm-username` and `--winrm-password` stay empty. The monitoring host does not have to join the domain. It needs:

* A domain account for the checks, not a local account on the Windows hosts.
* Access to the domain controllers on port 88 (TCP and UDP), and a clock that differs from theirs by less than 5 minutes.
* DNS that resolves the Windows hosts by their FQDN. Pass that FQDN as `--winrm-hostname`: an IP address does not match the service principal of the host (`HTTP/<fqdn>`).

The steps below use `svc-monitoring` as the account, `EXAMPLE.COM` as the realm (the DNS name of the AD domain in uppercase) and `icinga` as the user that runs the plugins (`nagios` on Debian and Ubuntu).

**Step 1: Add Kerberos support to the venv of the plugins.**

Neither the RPM and DEB packages nor the `--source` and `--zip` installs put it into the venv. The `gssapi` module is built from source, which needs a compiler and the Kerberos and Python headers. The Python headers must match the version of the venv:

```bash
/usr/lib64/linuxfabrik-monitoring-plugins/venv/bin/python3 --version

# RHEL family, here for a venv on Python 3.12
dnf install gcc krb5-devel krb5-workstation python3.12-devel
# Debian and Ubuntu
apt install gcc krb5-user libkrb5-dev python3-dev
```

With the RPM and DEB packages, the venv comes without pip, so that the advisories of pip do not show up on every monitored host. Bring it back for the install and remove it again afterwards. On Debian and Ubuntu, `ensurepip` needs the `python3-venv` package:

```bash
apt install python3-venv    # Debian and Ubuntu only

/usr/lib64/linuxfabrik-monitoring-plugins/venv/bin/python3 -m ensurepip
/usr/lib64/linuxfabrik-monitoring-plugins/venv/bin/python3 -m pip install 'pyspnego[kerberos]'
/usr/lib64/linuxfabrik-monitoring-plugins/venv/bin/python3 -m pip uninstall --yes pip
```

With `--source` and `--zip`, the venv keeps its pip, so the install alone is enough:

```bash
/usr/lib64/linuxfabrik-monitoring-plugins/venv/bin/python3 -m pip install 'pyspnego[kerberos]'
```

The compiler and the header packages can be removed afterwards. Repeat this step whenever the venv is rebuilt: with the packages after an update that changes the Python version of the venv, with `--source` and `--zip` whenever the installer reports `creating dependency venv`.

**Step 2: Configure Kerberos.**

On the RHEL family, create `/etc/krb5.conf.d/00-by-winrm.conf`. On Debian and Ubuntu, whose `/etc/krb5.conf` reads no drop-in directory, add the same lines to the sections of `/etc/krb5.conf` itself:

```ini
[libdefaults]
    default_ccache_name = FILE:/var/kerberos/krb5/user/%{uid}/krb5cc
    default_client_keytab_name = FILE:/var/kerberos/krb5/user/%{euid}/client.keytab
    default_realm = EXAMPLE.COM
    dns_lookup_kdc = true

[domain_realm]
    .example.com = EXAMPLE.COM
    example.com = EXAMPLE.COM
```

* The keytab and the ticket cache are set here and not through the `KRB5_CLIENT_KTNAME` and `KRB5CCNAME` environment variables. Where the plugin runs in an SELinux domain of its own (RHEL family), it starts in secure mode, and Kerberos then ignores all `KRB5_*` environment variables without saying so.
* The cache is a file. The default of the RHEL family, `KEYRING:`, is limited by the kernel key quota of the user, which the service tickets for many Windows hosts can exceed.
* For each setting, the first value read wins, and `/etc/krb5.conf` reads `/etc/krb5.conf.d/` in alphabetical order before its own lines. The `00-` prefix keeps this file ahead of `kcm_default_ccache` from `sssd-kcm`, which would otherwise set the cache to `KCM:`. A setting in the wrong section is ignored without a message.
* `dns_lookup_kdc` finds the domain controllers through DNS. Check that `dig +short SRV _kerberos._tcp.example.com` lists them. If it does not, name them instead:

    ```ini
    [realms]
        EXAMPLE.COM = {
            kdc = dc1.example.com
            kdc = dc2.example.com
        }
    ```

The configuration is read by every run of the plugin, so the monitoring daemon needs no restart.

**Step 3: Create the keytab.**

The name in front of the `@` must be the `sAMAccountName` of the account, spelled with the same upper and lower case: the key is derived from the password, the realm and this name. `ktutil` does not check the password, a wrong one only shows in step 4.

```bash
install --directory --owner=icinga --group=icinga --mode=0700 /var/kerberos/krb5/user/$(id -u icinga)

read -r -s -p 'Password: ' PW; echo
printf '%s\n' \
    'add_entry -password -p svc-monitoring@EXAMPLE.COM -k 1 -e aes256-cts-hmac-sha1-96' \
    "${PW}" \
    "write_kt /var/kerberos/krb5/user/$(id -u icinga)/client.keytab" \
    'quit' | ktutil
unset PW

chown icinga:icinga /var/kerberos/krb5/user/$(id -u icinga)/client.keytab
chmod 0600 /var/kerberos/krb5/user/$(id -u icinga)/client.keytab
restorecon -Rv /var/kerberos/krb5/user    # RHEL family
klist -k -t -e /var/kerberos/krb5/user/$(id -u icinga)/client.keytab
```

`write_kt` appends to an existing keytab. When the password of the account changes, delete the keytab and create it again.

**Step 4: Test as the user that runs the plugins.**

```bash
sudo -u icinga kinit -k -i svc-monitoring@EXAMPLE.COM
sudo -u icinga klist                            # expected: `Ticket cache: FILE:/var/kerberos/krb5/user/<uid>/krb5cc`
sudo -u icinga kvno HTTP/winsrv.example.com     # expected: prints a key version number

sudo -u icinga /usr/lib64/nagios/plugins/by-winrm \
    --winrm-hostname=winsrv.example.com \
    --winrm-transport=kerberos \
    --command='hostname'
```

`kinit` is only needed for this test. In operation, the plugin gets its tickets from the keytab itself.

**Step 5: Grant the account access on the Windows hosts.**

Add the account to the local group `Remote Management Users`, or, for a JEA endpoint, to its `RoleDefinitions` as `EXAMPLE\svc-monitoring`. Administrator rights are not needed for WinRM itself; what the commands read may need more, for example `Event Log Readers` for event logs.

In the monitoring configuration, set `--winrm-transport=kerberos` and leave `--winrm-username`, `--winrm-password` and `--winrm-domain` empty. With username and password set, the plugin logs in with the password instead of the keytab.


## Help

```text
usage: by-winrm [-h] [-V] [--always-ok] --command COMMAND [-c CRIT]
                [--critical-pattern CRIT_PATTERN]
                [--critical-regex CRIT_REGEX] [--no-perfdata]
                [--severity-retc {ok,warn,crit,unknown}]
                [--severity-stderr {ok,warn,crit,unknown}]
                [--severity-stdout {ok,warn,crit,unknown}]
                [--severity-timeout {ok,warn,crit,unknown}]
                [--skip-stderr SKIP_STDERR] [--skip-stdout SKIP_STDOUT]
                [--timeout TIMEOUT] [--verbose] [-w WARN]
                [--warning-pattern WARN_PATTERN] [--warning-regex WARN_REGEX]
                [--winrm-configuration-name WINRM_CONFIGURATION_NAME]
                [--winrm-domain WINRM_DOMAIN] --winrm-hostname WINRM_HOSTNAME
                [--winrm-password WINRM_PASSWORD]
                [--winrm-transport {basic,ntlm,kerberos,credssp,plaintext}]
                [--winrm-username WINRM_USERNAME]

Executes a PowerShell command or script on a remote Windows host via WinRM,
JEA endpoints included, and evaluates the result. Returns STDOUT and, in case
of failure, STDERR and the command's exit code. Supports pattern matching on
STDOUT to detect specific conditions, with configurable alert severities per
match. Can also alert on single numeric return values against warning and
critical thresholds.

options:
  -h, --help            show this help message and exit
  -V, --version         show program's version number and exit
  --always-ok           Always returns OK.
  --command COMMAND     PowerShell command or script to execute on the remote
                        host. Supports pipelines and complex expressions. With
                        `--winrm-configuration-name` (JEA), a single cmdlet
                        with its parameters, all by name or all by position.
                        Example: `--command="Get-Service -Name W32Time"`.
  -c, --critical CRIT   CRIT threshold for single numeric return values.
                        Supports Nagios ranges. Example: `@10:20` alerts if
                        STDOUT is in range 10..20.
  --critical-pattern CRIT_PATTERN
                        Any line matching this pattern (case-insensitive) will
                        count as a critical. Can be specified multiple times.
  --critical-regex CRIT_REGEX
                        Any line matching this Python regex (case-insensitive)
                        will count as a critical. Can be specified multiple
                        times.
  --no-perfdata         Suppress the performance data section from the output.
                        The status message and the exit code are unaffected,
                        so alerting keeps working while trending data is
                        dropped.
  --severity-retc {ok,warn,crit,unknown}
                        Severity for alerting if there is a return code != 0.
                        Default: warn
  --severity-stderr {ok,warn,crit,unknown}
                        Severity for alerting if there is an output on STDERR.
                        Default: warn
  --severity-stdout {ok,warn,crit,unknown}
                        Severity for alerting if there is an output on STDOUT.
                        Default: ok
  --severity-timeout {ok,warn,crit,unknown}
                        Severity on connection problems, and on a command that
                        does not finish within `--timeout` (WARN if this
                        parameter is not specified). Default: unknown
  --skip-stderr SKIP_STDERR
                        Ignore all (0) or first n lines on STDERR. Default: -1
                        (no ignore)
  --skip-stdout SKIP_STDOUT
                        Ignore all (0) or first n lines on STDOUT. Default: -1
                        (no ignore)
  --timeout TIMEOUT     Network timeout in seconds. Default: 8 (seconds)
  --verbose             Makes this plugin verbose during the operation. Useful
                        for debugging and seeing what is going on under the
                        hood.
  -w, --warning WARN    WARN threshold for single numeric return values.
                        Supports Nagios ranges. Example: `@10:20` alerts if
                        STDOUT is in range 10..20.
  --warning-pattern WARN_PATTERN
                        Any line matching this pattern (case-insensitive) will
                        count as a warning. Can be specified multiple times.
  --warning-regex WARN_REGEX
                        Any line matching this Python regex (case-insensitive)
                        will count as a warning. Can be specified multiple
                        times.
  --winrm-configuration-name WINRM_CONFIGURATION_NAME
                        PowerShell session configuration name (JEA endpoint).
                        Only supported with pypsrp.
  --winrm-domain WINRM_DOMAIN
                        AD domain name for NTLM authentication. When set, the
                        username is sent as user@DOMAIN. Not needed for
                        Kerberos or local accounts.
  --winrm-hostname WINRM_HOSTNAME
                        Target Windows computer on which the command will be
                        executed.
  --winrm-password WINRM_PASSWORD
                        WinRM account password. Optional for Kerberos (uses
                        the credential cache from kinit).
  --winrm-transport {basic,ntlm,kerberos,credssp,plaintext}
                        WinRM transport type. Default: ntlm
  --winrm-username WINRM_USERNAME
                        WinRM account name. Optional for Kerberos (uses the
                        credential cache from kinit).

Documentation:
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/by-winrm/
```


## Usage Examples

Simple example - returns CRIT if the PowerShell Command `1+1` is not in the range `3..infinity`:

```bash
./by-winrm \
    --winrm-hostname=winsrv.example.com \
    --winrm-username=Administrator \
    --winrm-password=linuxfabrik \
    --winrm-domain=EXAMPLE.COM \
    --winrm-transport=ntlm \
    --command='1+1' \
    --critical='3:'
```

Output:

```text
2 [CRITICAL]
```

Get a warning if CPU usage is >= 2.1%:

```bash
./by-winrm \
    --winrm-hostname=winsrv.example.com \
    --winrm-username=Administrator \
    --winrm-password=linuxfabrik \
    --winrm-domain=EXAMPLE.COM \
    --winrm-transport=ntlm \
    --command='(Get-Counter "\Processor(_Total)\% Processor Time" -SampleInterval 1 -MaxSamples 1).CounterSamples[0].CookedValue' \
    --warning=2.1
```

Output:

```text
2.78062697768402 [WARNING]
```

Check if the Windows Update service is running - alert with CRIT if it is stopped (uses a pipeline and pattern matching):

```bash
./by-winrm \
    --winrm-hostname=winsrv.example.com \
    --winrm-username=Administrator \
    --winrm-password=linuxfabrik \
    --winrm-domain=EXAMPLE.COM \
    --command='(Get-Service -Name wuauserv).Status' \
    --critical-pattern='Stopped'
```

Output if the service is stopped:

```text
The output matches a critical pattern [CRITICAL]

Stopped
```

Use regex matching - alert with WARNING if any of the last 50 system event log messages contain "disk", or CRIT if they contain "error" or "fail":

```bash
./by-winrm \
    --winrm-hostname=winsrv.example.com \
    --winrm-username=Administrator \
    --winrm-password=linuxfabrik \
    --winrm-domain=EXAMPLE.COM \
    --command='Get-EventLog -LogName System -Newest 50 | Select-Object -ExpandProperty Message' \
    --warning-pattern='disk' \
    --critical-regex='error|fail'
```

Use Kerberos authentication with a keytab set up as described in [Kerberos](#kerberos), without username and password:

```bash
./by-winrm \
    --winrm-hostname=winsrv.example.com \
    --winrm-transport=kerberos \
    --command='Get-CpuPercent'
```

Use a JEA (Just Enough Administration) endpoint - requires `pypsrp`:

```bash
./by-winrm \
    --winrm-hostname=winsrv.example.com \
    --winrm-username=jea-operator \
    --winrm-password=linuxfabrik \
    --winrm-domain=EXAMPLE.COM \
    --winrm-configuration-name=MyJEAEndpoint \
    --command='Get-DiskSpace'
```

The `--winrm-configuration-name` specifies the PowerShell session configuration (JEA endpoint) on the target host. Only the cmdlets allowed by the JEA role capability will be available.

With JEA, give the cmdlet's parameters all by name or all by position. The output of a service query looks like this, so `--warning-pattern=Stopped` finds a stopped service:

```bash
./by-winrm \
    --winrm-hostname=winsrv.example.com \
    --winrm-username=jea-operator \
    --winrm-password=linuxfabrik \
    --winrm-configuration-name=MyJEAEndpoint \
    --command='Get-Service -Name W32Time' \
    --warning-pattern=Stopped
```

```text
DisplayName         : Windows Time
ServiceName         : W32Time
Status              : Running
StartType           : Automatic
...
```

A cmdlet that works with files needs the FileSystem provider in the role capability (`VisibleProviders = 'FileSystem'`); without it, JEA answers with a `ProviderNotFoundException`.

What error output looks like - for example when authentication fails:

```bash
./by-winrm \
    --winrm-hostname=winsrv.example.com \
    --winrm-username=Administrator \
    --winrm-password=wrong-password \
    --winrm-domain=EXAMPLE.COM \
    --command='Get-Service'
```

Output:

```text
Unable to run the command on winsrv.example.com: AuthenticationError: Failed to authenticate the user Administrator with ntlm [UNKNOWN]
```


## States

States are computed in this particular order. The worst state is returned (CRIT before WARN before UNKNOWN before OK).

The first line says what raised the state: the value of a single number, a matching pattern, the exit code or the first line of STDERR. The full output follows below it.

Output on STDOUT?

* Depending on the given `--severity-stdout`, returns OK (default), WARN, CRIT or UNKNOWN.
* Returns WARN or CRIT depending on single numeric return values and `--warning` / `--critical` (Nagios ranges).
* Returns WARN depending on the results of `--warning-pattern` or `--warning-regex`.
* Returns CRIT depending on the results of `--critical-pattern` or `--critical-regex`.

Output on STDERR?

* Depending on the given `--severity-stderr`, returns OK, WARN (default), CRIT or UNKNOWN if there is output on STDERR.

Return code != 0?

* Depending on the given `--severity-timeout`, returns OK, WARN, CRIT or UNKNOWN (default) if WinRM can't connect (no command output but error present). Nothing ran then, so this alone decides the state, and the first line says why the connection failed.
* Depending on the given `--severity-retc`, returns OK, WARN (default), CRIT or UNKNOWN if there is a return code != 0.

Command does not finish in time?

* Returns WARN with "Timeout after ..." if the command has not finished after `--timeout` seconds (default: 8), or the state `--severity-timeout` names if it is specified. A connection WinRM itself gives up on before that follows `--severity-timeout`.

`--always-ok` suppresses all alerts and always returns OK.


## Perfdata / Metrics

| Name | Type | Description |
|----|----|----|
| remote_runtime | Seconds | Time connecting, running the command on the remote host and disconnecting. |


## Troubleshooting

For Kerberos errors, `KRB5_TRACE=/dev/stderr` in front of `kinit`, `kvno` or the plugin shows which domain controller is asked and what it answers. It only works in a shell, not when the monitoring daemon runs the plugin (see [Kerberos](#kerberos), step 2).

### `failed to map segment from shared object`

pip fails with this while installing `pyspnego[kerberos]`: `/tmp` is mounted `noexec`, and pip builds `gssapi` there. Build in a directory that allows execution:

```bash
install --directory --mode=0700 /root/pip-build
TMPDIR=/root/pip-build /usr/lib64/linuxfabrik-monitoring-plugins/venv/bin/python3 -m pip install 'pyspnego[kerberos]'
rm -rf /root/pip-build
```

### `Client '...' not found in Kerberos database`

The domain controller does not know the account in this realm. The name in front of the `@` is not the `sAMAccountName`, the realm is not the DNS name of the domain the account lives in, or the account is a local account on the Windows hosts, which Kerberos cannot use. `Get-ADUser -Identity <name>` shows `SamAccountName` and `UserPrincipalName`, `(Get-ADDomain).DNSRoot` the realm.

### `Preauthentication failed`

The account exists, but the key in the keytab does not match. The keytab was created with a wrong password, the name was spelled with a different upper and lower case than the `sAMAccountName`, or the password has changed since. Create the keytab again.

### `Clock skew too great`

The clock of the monitoring host differs from that of the domain controllers by 5 minutes or more. Check the time synchronization, for example with `chronyc tracking`.

### `Server not found in Kerberos database`

There is no service principal for the name passed as `--winrm-hostname`. Use the FQDN of the Windows host, not its IP address.

### `No Kerberos credentials available`

The plugin found neither a ticket nor the keytab. `sudo -u icinga klist` must show the `FILE:` cache from step 2; `KEYRING:` or `KCM:` means the setting is not read, mostly because it is outside `[libdefaults]` or behind `kcm_default_ccache`. Check that the keytab exists at the configured path and belongs to the user that runs the plugins. If the plugin works from a shell and fails only when the monitoring daemon runs it, the keytab or the cache is still set through `KRB5_*` environment variables, which the plugin ignores there.

### `AuthenticationError: Failed to authenticate the user None with kerberos`

The plugin got a ticket, and the Windows host refused it. `None` only stands for the empty username. Mostly the account lacks access to WinRM (see [Kerberos](#kerberos), step 5). Less often, `HTTP/<fqdn>` is registered on another account in AD (`setspn -Q HTTP/winsrv.example.com` must list nothing or only the computer account of the host), or `--winrm-hostname` resolves to a different host. The Security event log of the Windows host tells them apart: event 4624 for the account means the login worked and access is missing, event 4625 means the login failed.


## Credits, License

* Authors: [Linuxfabrik GmbH, Zurich](https://www.linuxfabrik.ch); originally written by Dominik Riva, Universitätsspital Basel/Switzerland
* License: The Unlicense, see [LICENSE file](https://unlicense.org/).
