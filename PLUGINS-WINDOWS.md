# Windows Plugins

On Windows, the Icinga 2 agent starts the plugins with the rights of its own service account. That is `NT AUTHORITY\NetworkService` after a default installation, and it is enough for almost every plugin. A few plugins need to see more than that account may see. This page lists them and shows how to grant them those rights without handing them to the agent and to every other plugin as well.


## Plugins that need more rights

Measured with the Icinga 2 agent on Windows Server 2025. Under `NetworkService`, or under any other account without administrative rights:

* `procs`: `--argument` and `--username` cannot read the command line and the user of processes that belong to SYSTEM or to other accounts. The check skips them and says how many it skipped.
* `scheduled-task`: does not see tasks that an administrator created in a folder of their own and reports them as not found.
* `updates`: the Windows Update search fails with `0x80070005 (E_ACCESSDENIED)`.

Every other plugin with a Windows build works with the rights of the agent's account.


## Recommended: a JEA Endpoint for These Plugins

[Just Enough Administration (JEA)](https://learn.microsoft.com/en-us/powershell/scripting/security/remoting/jea/overview) lets an account without administrative rights run a fixed set of commands with administrative rights. The setup below creates a JEA endpoint named `LinuxfabrikMonitoringPlugins` that runs the plugins listed above, and nothing else, as a temporary virtual account with administrative rights. The agent and every other plugin keep running without those rights.

The JEA profile of Icinga for Windows (`Install-IcingaSecurity`, `Install-IcingaJEAProfile`) does not help here: it only covers the PowerShell commands of the Icinga for Windows modules, while the agent starts these plugins as programs of their own. The endpoint below can be used alongside it.


### How It Works (Icinga Agent)

* The Icinga 2 agent runs as a local account without administrative rights, `icinga` by default. A JEA endpoint is reached over WinRM, even from the same host, and `NetworkService` authenticates there as the computer account, which cannot be given a role. An account the agent already runs as, for example the one `Install-IcingaSecurity` created, is kept.
* The endpoint admits only that account. It exposes a single command, which starts one of the allowed plugins and returns its output and exit code.
* The agent calls a wrapper script instead of the plugin. The wrapper connects to the endpoint, runs the plugin there and passes on output and exit code. A plugin that is not allowed ends as UNKNOWN.
* Module, wrapper and endpoint definition live below `C:\Program Files\WindowsPowerShell\Modules\LinuxfabrikMonitoringPlugins`, where only administrators may change them. The plugins keep their state files in its `state` folder, which only SYSTEM and administrators can read or write.
* The endpoint stops a plugin that is still running after 600 seconds.


### Requirements

* Windows Server 2016 or Windows 10 and later, the same versions the plugins support. JEA is part of the Windows PowerShell 5.1 they ship with.
* WinRM enabled. It is on by default on Windows Server. On Windows 10 and 11, run `Enable-PSRemoting` in an elevated PowerShell first.
* The Linuxfabrik Monitoring Plugins installed from the MSI or the ZIP to `C:\Program Files\ICINGA2\sbin\linuxfabrik`. Both ship the setup in its `jea` folder.
* Not a domain controller. There the virtual account the endpoint runs the plugins as is a member of Domain Admins instead of the local Administrators, and the setup script refuses to run unless `-DomainController` is given.


### Setup

Install the MSI and set up the endpoint in one go, in an elevated PowerShell:

```powershell
& ([scriptblock]::Create((irm https://repo.linuxfabrik.ch/install-monitoring-plugins.ps1))) -Jea
```

On a host that already has the plugins, run the setup script from the installation in an elevated PowerShell (`-ExecutionPolicy Bypass`, because Windows 10 and 11 refuse script files by default, and `-Command`, because `-File` would pass `-Plugin procs, updates` as `procs` alone):

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "& 'C:\Program Files\ICINGA2\sbin\linuxfabrik\jea\Install-LinuxfabrikJea.ps1'"
```

To allow fewer plugins or to use another account:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "& 'C:\Program Files\ICINGA2\sbin\linuxfabrik\jea\Install-LinuxfabrikJea.ps1' -Plugin procs, updates -User icinga"
```

The script restarts WinRM at the end, which ends every open WinRM session, including a remote PowerShell that runs the script. Run it in a local console, over RDP or over SSH. It can be run again, for example after changing `-Plugin`.

The script:

1. Creates the local account (with a random password nobody needs to know), grants it the right to log on as a service and write access to `C:\ProgramData\icinga2`, and switches the Icinga 2 agent to it.
2. Installs the module `LinuxfabrikMonitoringPlugins`, the wrapper `Invoke-LinuxfabrikPlugin.ps1` and the `state` folder.
3. Registers the endpoint `LinuxfabrikMonitoringPlugins` for that account.
4. Restarts WinRM.

To remove the endpoint, the module and the state again, before uninstalling the MSI for example:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "& 'C:\Program Files\ICINGA2\sbin\linuxfabrik\jea\Install-LinuxfabrikJea.ps1' -Uninstall"
```

The Icinga 2 agent keeps running as the local account; switch it back with `sc.exe config icinga2 obj= <account>` if needed.


### Check Command

Call the wrapper with the name of the plugin, followed by the plugin's usual arguments:

```text
C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "C:\Program Files\WindowsPowerShell\Modules\LinuxfabrikMonitoringPlugins\Invoke-LinuxfabrikPlugin.ps1" updates --warning=2
```

In the Icinga DSL:

```text
object CheckCommand "cmd-check-updates-windows-jea" {
    command = [
        "C:\\Windows\\System32\\WindowsPowerShell\\v1.0\\powershell.exe",
        "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass",
        "-File", "C:\\Program Files\\WindowsPowerShell\\Modules\\LinuxfabrikMonitoringPlugins\\Invoke-LinuxfabrikPlugin.ps1",
        "updates",
    ]
    arguments = {
        "--warning" = "$updates_windows_warning$"
        "--critical" = "$updates_windows_critical$"
    }
}
```

In Icinga Director, clone the plugin's `-windows` command, set the command to the path of `powershell.exe`, and add the fixed arguments `-NoProfile`, `-NonInteractive`, `-ExecutionPolicy Bypass`, `-File <wrapper>` and the plugin name as arguments without a key and with a negative position, so that they come before the plugin's own arguments.

The wrapper takes the plugin's arguments through `-File`, so they reach the plugin as they are. Written into a `-Command` script instead, they would be parsed as PowerShell code, a `$` would have to be written as `$$` because the agent reads it as a macro, and a `€` in an argument would break the command: the agent passes the command line in the ANSI code page, which turns a `€` into characters PowerShell reads as a quote.


### Security Considerations

* The allowed plugins run with administrative rights, and the endpoint cannot restrict their arguments. Whoever can run checks as the agent's account can call them with any argument. The setup script therefore accepts only the plugins listed above, which read and never open a file or run a program a parameter names (as `logfile`, `file-*` or `csv-values` do).
* The endpoint needs WinRM. `Enable-PSRemoting` also opens WinRM to the network; the endpoint itself admits only the agent's account, and the Windows firewall decides who can reach WinRM at all.
* An update of the Linuxfabrik Monitoring Plugins replaces the plugins, while the endpoint stays as it is. Run the setup script again after adding a plugin to `-Plugin`.


## Not Recommended: Running the Agent as LocalSystem

Running the Icinga 2 agent as `LocalSystem` also gives the plugins above what they need, and it is a single setting. It is the fallback where JEA is not possible or not wanted, and it comes with these drawbacks:

* Every plugin runs with full system rights, not just the three that need them, including those that open files or run programs a parameter names.
* The agent itself runs with full system rights. It listens on the network (port 5665), so a flaw in the agent gives the attacker the whole host instead of an unprivileged account. [CVE-2024-49369](https://github.com/Icinga/icinga2/security/advisories/GHSA-j7wq-r9mg-9wpv) was such a flaw, a TLS certificate validation bypass fixed in Icinga 2 2.14.3, 2.13.10 and 2.12.11.
* Every command a monitoring server can send to the agent runs with full system rights.

If you still choose it, keep the agent updated and restrict who can reach port 5665.


## Troubleshooting

### Directory C:\Windows\TEMP lets other accounts replace its entries

A plugin that keeps a cache or state file stops with `Directory C:\Windows\TEMP lets other accounts replace its entries, refusing to use it` or `... belongs to another account, refusing to use it`. This happens when the Icinga 2 agent runs as `LocalSystem`, whose temporary directory is `C:\Windows\Temp`, and an installer or an administrator has given other accounts more rights on it than Windows does. Such an account could swap the plugins' files for its own, so the plugins refuse to use the directory. A common example is Microsoft Entra Connect (Azure AD Connect), whose sync service account `AAD_<id>` may hold Modify and Delete Subfolders and Files on `C:\Windows\Temp`.

`icacls C:\Windows\Temp` shows the current permissions. To back them up, reset owner and permissions to the Windows default, and delete the plugins' cache, which may have been tampered with, run in an elevated PowerShell:

```powershell
icacls C:\Windows\Temp /save C:\Windows\Temp-acl.bak
$acl = Get-Acl -LiteralPath C:\Windows\Temp
$acl.SetSecurityDescriptorSddlForm('O:SYG:SYD:PAI(A;OICIIO;GA;;;CO)(A;OICIIO;GA;;;SY)(A;;FA;;;SY)(A;OICIIO;GA;;;BA)(A;;FA;;;BA)(A;CI;0x100026;;;BU)')
Set-Acl -LiteralPath C:\Windows\Temp -AclObject $acl
Remove-Item -LiteralPath C:\Windows\Temp\linuxfabrik-monitoring-plugins-S-1-5-18 -Recurse -Force
```

This is the default of Windows 10, Windows 11 and Windows Server 2016 to 2025: owner SYSTEM, full control for SYSTEM and Administrators, and Users may only create files and folders. Any account in Users can still create files and folders in `C:\Windows\Temp` and keeps full control over its own, so applications that only use their own temporary files keep working. If an application relied on the removed permissions, give it a directory of its own instead. To restore the saved permissions:

```powershell
icacls C:\Windows /restore C:\Windows\Temp-acl.bak
```
