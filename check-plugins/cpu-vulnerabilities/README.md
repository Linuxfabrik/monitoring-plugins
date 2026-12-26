# Check cpu-vulnerabilities


## Overview

Reports which of the CPU vulnerabilities the kernel knows about are left without a mitigation on this host. The kernel publishes its own verdict per vulnerability, so the check reports what the running kernel, the microcode and the boot parameters together actually achieve, and not what the CPU model would allow. This works in a virtual machine as well, where the answer additionally depends on what the hypervisor hands through. A vulnerability the kernel cannot decide on is reported separately and does not alert by default, because a guest regularly cannot see what its host does; so is a missing CPU feature or microcode that its hypervisor may merely not hand through. Raise `--unknown-severity` to flag it where the answer is expected. Alerts when a vulnerability the CPU is affected by has no mitigation in effect.

**What the kernel reports:**

The kernel keeps one file per vulnerability, named after its code name (`meltdown`, `spectre_v2`, `mds`, `retbleed` and so on), and writes a line into each that says where this machine stands. There are four verdicts:

| Verdict | Meaning |
|----|----|
| `Not affected` | This CPU does not have the flaw. |
| `Mitigation: <how>` | It has it, and something is holding it off. The text names what. |
| `Vulnerable[: <why>]` | It has it and nothing is holding it off. The text names what is missing, most often the microcode. |
| `Unknown[: <why>]` | The kernel cannot decide. Practically always a guest whose answer belongs to its hypervisor. |

A guest additionally gets one verdict rewritten: a `Vulnerable` line that ends in `no microcode` is reported as undecided, and so is a bare `Vulnerable` in `retbleed` on Intel and in `spec_store_bypass` when the hypervisor withholds the CPU flags the kernel needs, see "Important Notes".

Two files word their verdict differently, and the check reads both. `itlb_multihit` speaks for the KVM side only and puts the component in front, so it reports `KVM: Vulnerable` or `KVM: Mitigation: VMX unsupported`; on a kernel built without KVM support it reports `Processor vulnerable` instead.

**Important Notes:**

* **The first line starts with the CPU vendor**, `AMD`, `Centaur`, `Hygon`, `IBM` (s390), `Intel` or `Zhaoxin`, read from `vendor_id` in `/proc/cpuinfo`, and `Other` for anything else, for example an arm64 machine. Which flaws a CPU has depends on who made it, so the vendor tells at a glance which list to expect.
* **The verdict is the first word of the line, never a word somewhere in it.** Several files append markers that describe a residual risk *inside* an applied mitigation, for example `; SMT vulnerable`, `; BHI: Vulnerable` or `; PBRSB-eIBRS: Vulnerable`. A host reporting `Mitigation: Enhanced / Automatic IBRS; IBPB: conditional; BHI: Vulnerable` is mitigated in the kernel's own judgement, and a check that greps for the word "Vulnerable" calls it the opposite. The full line is in the output, so the residual markers stay visible to anyone reading it.
* **Two states contradict their own prefix, and both read as vulnerable.** Booted with `indirect_target_selection=vmexit` the kernel writes `Mitigation: Vulnerable, KVM: Not affected` into `indirect_target_selection`; its own documentation calls that state "System is vulnerable to intra-mode BTI, but not affected by eIBRS guest/host isolation", so only the guests are covered and the host is not. And the kernel documentation lists `Mitigation: None` for `spectre_v2` and explains it as "Vulnerable, no mitigation", although no kernel from 4.15 to 7.1 actually writes it. These are the only two places where the check does not follow the leading word.
* **In a virtual machine the answer is only half the truth.** A guest sees the CPU model and the microcode its hypervisor hands through, and nothing of what the hypervisor itself does. That is why `srbds` and `gather_data_sampling` report `Unknown: Dependent on hypervisor status` on an affected CPU under a hypervisor. Run the check on the hypervisor as well; that host is the one that can answer. On a virtual machine the output says so, names the vulnerabilities that only the hypervisor can answer, and sends you there.
* **In a virtual machine, `no microcode` is not a finding.** The kernel derives that wording from a CPUID or MSR bit that the hypervisor hands to the guest, never from the microcode itself, and a guest must not probe the hardware for it, because live migration can take the answer away. A hypervisor that runs on a fully patched host but does not pass the bit through produces the same line as a host without the update. That is why `Vulnerable: Safe RET, no microcode` and `Vulnerable: No microcode` in `spec_rstack_overflow`, `Vulnerable: No microcode` in `tsa` and `reg_file_data_sampling`, and `Vulnerable: Clear CPU buffers attempted, no microcode` in `mds`, `mmio_stale_data` and `tsx_async_abort` are reported as undecided when the CPU flags of the machine list `hypervisor`. The kernel's own wording stays in the table. On a host without that flag the same lines still alert. `Vulnerable: Microcode, no safe RET` is not affected: there the guest sees the microcode and judges its own kernel.
* **In a virtual machine, a bare `Vulnerable` in `retbleed` and `spec_store_bypass` can also be the hypervisor's doing.** The kernel mitigates `spec_store_bypass` only if the CPU flags list `ssbd`, and `retbleed` on Intel only if they list `ibrs` or `ibrs_enhanced`. A guest gets these flags from its hypervisor, and without them it reads `Vulnerable` however its command line looks. The check reports the line as undecided when the machine lists `hypervisor` and none of the flags. With a flag present, on AMD, or on a host, the line comes from the kernel configuration (`mitigations=off`, `retbleed=off`, `spec_store_bypass_disable=off`) and still alerts. RHEL 8, 9 and 10 kernels decide the same way.
* **`Vulnerable: No microcode` is often not the administrator's fault.** The vendor may never have shipped microcode for that CPU generation. Where nothing can be done about it, silence that one vulnerability with `--ignore` instead of switching the whole check off, so the rest keeps alerting.
* **The check is about posture, not about traffic.** Its result changes on a reboot, a microcode update, a kernel update or a change to the kernel command line, and at no other time, which is why the Director template runs it once a day.
* **Every vulnerability is always listed**, with the kernel's own wording, below the summary line. How many there are is a property of the kernel, not of the host: a 7.1 kernel publishes nineteen entries, the 4.18 kernel of RHEL 8 fifteen. The check reads whatever is there, so a flaw that gets a name tomorrow is covered by a kernel update alone.
* Related checks: `about-me` reports what the machine is, `rpm-updates` and `deb-updates` whether the kernel and microcode packages are current, and `needs-restarting` whether a reboot is still pending after they were installed.

**Data Collection:**

* Reads every file below `/sys/devices/system/cpu/vulnerabilities`
* Reads the verdict from the beginning of each line and never from a substring
* Reads whatever code names the running kernel publishes instead of a built-in list
* Needs no root and no `sudo`


## Fact Sheet

| Fact | Value |
|----|----|
| Check Plugin Download                 | <https://github.com/Linuxfabrik/monitoring-plugins/tree/main/check-plugins/cpu-vulnerabilities> |
| Nagios/Icinga Check Name              | `check_cpu_vulnerabilities` |
| Check Interval Recommendation         | Every day |
| Can be called without parameters      | Yes |
| Runs on                               | Linux |
| Compiled for Windows                  | No |


## Help

```text
usage: cpu-vulnerabilities [-h] [-V] [--always-ok] [--brief] [--ignore IGNORE]
                           [--match MATCH]
                           [--no-match-severity {ok,warn,crit,unknown}]
                           [--no-perfdata] [--severity {ok,warn,crit,unknown}]
                           [--unknown-severity {ok,warn,crit,unknown}]

Reports which of the CPU vulnerabilities the kernel knows about are left
without a mitigation on this host. The kernel publishes its own verdict per
vulnerability, so the check reports what the running kernel, the microcode and
the boot parameters together actually achieve, and not what the CPU model
would allow. This works in a virtual machine as well, where the answer
additionally depends on what the hypervisor hands through. A vulnerability the
kernel cannot decide on is reported separately and does not alert by default,
because a guest regularly cannot see what its host does; so is a missing CPU
feature or microcode that its hypervisor may merely not hand through. Raise
--unknown-severity to flag it where the answer is expected. Alerts when a
vulnerability the CPU is affected by has no mitigation in effect.

options:
  -h, --help            show this help message and exit
  -V, --version         show program's version number and exit
  --always-ok           Always returns OK.
  --brief               Hide the rows that are within the thresholds and show
                        only those in a WARN or CRIT state. Perfdata and
                        alerting are unaffected: every item still emits
                        performance data and still drives the overall check
                        state, so this is safe to leave on.
  --ignore IGNORE       Any item matching this Python regex will be ignored.
                        Can be specified multiple times. Example:
                        `(?i)linuxfabrik` for a case-insensitive match.
  --match MATCH         Filter by this Python regular expression. Case-
                        sensitive by default; use `(?i)` for case-insensitive
                        matching. Can be specified multiple times. If both
                        `--match` and `--ignore` are given, an item must match
                        `--match` AND not match `--ignore` to be reported
                        (include first, exclude second). Examples:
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
  --severity {ok,warn,crit,unknown}
                        Severity for alerting. Applies to a vulnerability the
                        CPU is affected by that has no mitigation in effect.
                        Default: warn
  --unknown-severity {ok,warn,crit,unknown}
                        State to report for a vulnerability whose state cannot
                        be determined, and for a kernel that publishes no
                        vulnerability information at all. A guest sees only
                        what its hypervisor hands through and regularly cannot
                        decide, which is why this defaults to not alerting.
                        Default: ok

Documentation:
https://linuxfabrik.github.io/monitoring-plugins/check-plugins/cpu-vulnerabilities/
```


## Usage Examples

```bash
./cpu-vulnerabilities
```

Output on a host where everything the CPU is affected by is held off:

```text
Intel. No CPU vulnerability is left without a mitigation. 4 mitigated, 15 not affected.
```

Output on a virtual machine on an older Intel host, without a current microcode and with `nx_huge_pages` switched off on the hypervisor:

```text
Intel. 3 of 19 CPU vulnerabilities have no mitigation in effect: itlb_multihit, retbleed, spec_store_bypass.
This is a virtual machine. gather_data_sampling, mds, mmio_stale_data, srbds depend on what the hypervisor hands through and cannot be decided from here; check them on the hypervisor.
Install the current microcode package, rebuild the initial ramdisk and reboot, run a current kernel, and check whether the kernel command line switches mitigations off (`mitigations=off`, `nopti`, `nospectre_v2` and the like).
```

The table below the summary lists every vulnerability with the kernel's own words, which is where the residual markers inside an applied mitigation become visible:

```text
Intel. No CPU vulnerability is left without a mitigation. 4 mitigated, 15 not affected.

Vulnerability             ! Kernel Report                                                                                       ! State
--------------------------+-----------------------------------------------------------------------------------------------------+-------------
gather_data_sampling      ! Not affected                                                                                        ! not affected
ghostwrite                ! Not affected                                                                                        ! not affected
indirect_target_selection ! Not affected                                                                                        ! not affected
itlb_multihit             ! Not affected                                                                                        ! not affected
l1tf                      ! Not affected                                                                                        ! not affected
mds                       ! Not affected                                                                                        ! not affected
meltdown                  ! Not affected                                                                                        ! not affected
mmio_stale_data           ! Not affected                                                                                        ! not affected
old_microcode             ! Not affected                                                                                        ! not affected
reg_file_data_sampling    ! Not affected                                                                                        ! not affected
retbleed                  ! Not affected                                                                                        ! not affected
spec_rstack_overflow      ! Not affected                                                                                        ! not affected
spec_store_bypass         ! Mitigation: Speculative Store Bypass disabled via prctl                                             ! mitigated
spectre_v1                ! Mitigation: usercopy/swapgs barriers and __user pointer sanitization                                ! mitigated
spectre_v2                ! Mitigation: Enhanced / Automatic IBRS; IBPB: conditional; PBRSB-eIBRS: Not affected; BHI: BHI_DIS_S ! mitigated
srbds                     ! Not affected                                                                                        ! not affected
tsa                       ! Not affected                                                                                        ! not affected
tsx_async_abort           ! Not affected                                                                                        ! not affected
vmscape                   ! Mitigation: IBPB before exit to userspace                                                           ! mitigated
```

Accept the one vulnerability nobody can do anything about on this hardware and keep alerting on the rest:

```bash
./cpu-vulnerabilities --ignore='^srbds$'
```

On a host where an unmitigated CPU is a reason to act at night:

```bash
./cpu-vulnerabilities --severity=crit
```

On a hypervisor, where a verdict the kernel cannot reach is worth looking into rather than accepting:

```bash
./cpu-vulnerabilities --unknown-severity=warn
```


## States

* OK if every vulnerability the CPU is affected by has a mitigation in effect, and everything else is reported as not affected.
* WARN if at least one vulnerability the CPU is affected by has no mitigation in effect. `--severity` lowers that to `ok` or raises it to `crit` or `unknown`.
* OK with an explanation if the kernel cannot decide on a vulnerability, if a guest cannot verify a `no microcode` line or a bare `Vulnerable` in `retbleed` or `spec_store_bypass` because its hypervisor withholds the CPU flags, or if the kernel reports it in wording this check does not know. `--unknown-severity` raises that to `warn`, `crit` or `unknown`.
* OK with an explanation if the kernel publishes no vulnerability information at all, which means it was built without `CONFIG_GENERIC_CPU_VULNERABILITIES`. `--unknown-severity` applies here as well.
* OK if `--match` and `--ignore` leave nothing to check. `--no-match-severity` raises that.
* UNKNOWN if `--match` or `--ignore` is not a valid Python regular expression.
* UNKNOWN if the check does not run on Linux.
* `--always-ok` suppresses all alerts and always returns OK.


## Perfdata / Metrics

All values are counts of vulnerabilities after `--match` and `--ignore` have been applied, so silencing one with `--ignore` takes it out of the graph as well.

| Name | Type | Description |
|----|----|----|
| checked      | Number | Vulnerabilities the kernel publishes and the filters kept. The sum of the four below. |
| mitigated    | Number | The CPU is affected and something is holding the vulnerability off. |
| not_affected | Number | The CPU does not have the flaw. |
| unknown      | Number | The kernel cannot decide, a guest cannot verify a `no microcode` line or a bare `Vulnerable` in `retbleed` or `spec_store_bypass`, or the kernel words its verdict in a way this check does not know. |
| vulnerable   | Number | The CPU is affected and nothing is holding the vulnerability off. This is the value the check alerts on. |


## Troubleshooting

### A vulnerability has no mitigation in effect

Work through the four things that decide the answer, in this order.

1. Install the current microcode and reboot. Most `Vulnerable: No microcode`, `Vulnerable: Safe RET, no microcode` and `Vulnerable: Clear CPU buffers attempted, no microcode` lines disappear with it. The package differs per vendor and per distribution:

    ```bash
    dnf install microcode_ctl          # Red Hat family, Intel
    dnf install linux-firmware         # RHEL, Rocky and rebuilds, AMD
    dnf install amd-ucode-firmware     # Fedora, AMD
    apt install intel-microcode        # Debian family, Intel
    apt install amd64-microcode        # Debian family, AMD
    reboot
    ```

    **On an AMD host in the Red Hat family, installing the package is not enough.** The processor takes its microcode from the initial ramdisk before anything else runs, and dracut builds that with `early_microcode="yes"` by default, copying `/lib/firmware/amd-ucode` into the image. `microcode_ctl` regenerates the ramdisk itself after an update, but `linux-firmware`, which carries the AMD microcode there, does not. Regenerate it by hand, otherwise the reboot comes up with the old microcode and the check keeps reporting the same thing:

    ```bash
    dracut --force
    reboot
    ```

    Add `--regenerate-all` to cover every installed kernel rather than only the running one.

    On Debian both packages sit in the `non-free-firmware` component, which is not enabled on a minimal installation. Where `apt` claims the package does not exist, add that component to `/etc/apt/sources.list.d/debian.sources` and run `apt update` first. Both packages rebuild the initial ramdisk on their own.

2. Run a current kernel. A mitigation that does not exist in the running kernel cannot be in effect, however new the microcode is.

    ```bash
    uname --kernel-release
    ```

3. Read the kernel command line. A single `mitigations=off` switches every mitigation off at once, and the per-vulnerability switches (`nopti`, `nospectre_v1`, `nospectre_v2`, `nospec_store_bypass_disable`, `mds=off`, `tsx_async_abort=off`, `no_stf_barrier` and their relatives) do it one at a time. They frequently arrive as a performance tweak somebody applied years ago and nobody removed.

    ```bash
    cat /proc/cmdline
    ```

    Remove what you find and reboot:

    ```bash
    grubby --update-kernel=ALL --remove-args="mitigations=off"    # Red Hat family
    reboot
    ```

4. On a virtual machine, repeat all of the above on the hypervisor. A `no microcode` line does not even appear as unmitigated there, see below. The guest gets the CPU features and the microcode the hypervisor hands it, so a guest cannot mitigate what its host does not expose. A CPU model pinned for live migration (`Nehalem`, `Westmere`, `Skylake-Client` and the like) hides the feature bits several mitigations need.

Where the answer is that this hardware will never get a mitigation, keep the rest of the check alive and silence the one entry:

```bash
./cpu-vulnerabilities --ignore='^srbds$'
```

### `Unknown: Dependent on hypervisor status`

The CPU is affected and the mitigation lives outside this machine, so the guest kernel refuses to guess. `srbds` and `gather_data_sampling` report this on an affected Intel CPU under any hypervisor.

Run the same check on the hypervisor. That host has the microcode, sees the real CPU and gives a real verdict:

```bash
./cpu-vulnerabilities
```

The guest cannot be fixed from inside; a hypervisor that is clean makes the guest safe without changing what the guest reports.

### `Vulnerable: Safe RET, no microcode` in a virtual machine

The check reports this as undecided, and the table keeps the kernel's line. The guest sees only the CPUID bits its hypervisor sets, and `Safe RET, no microcode` means that the bit for the extended IBPB (`IBPB_BRTYPE`) is missing, not that the microcode of the host is old. The guest often shows a current microcode revision in `/proc/cpuinfo` at the same time. The same holds for the other `no microcode` lines in `tsa`, `reg_file_data_sampling`, `mds`, `mmio_stale_data` and `tsx_async_abort`.

On AMD Zen 1 and Zen 2 without SMT, `spec_rstack_overflow` is not exploitable at all, and most kernels say so with `Mitigation: SMT disabled`. The RHEL 8 kernel makes that decision only when it sees the microcode, so the same virtual CPU shows `Safe RET, no microcode` there while a RHEL 9 or RHEL 10 guest on the same hypervisor shows `Mitigation: SMT disabled`.

Run the check on the hypervisor and update its BIOS and microcode there. Then see whether the hypervisor passes the CPU features through to the guest: a CPU model pinned for live migration hides the bits. Where the host is current and the bits stay hidden, accept the line for those virtual machines with `--ignore='^spec_rstack_overflow$'`, which keeps the rest of the check alerting.

### `Vulnerable` in `retbleed` or `spec_store_bypass` in a virtual machine

The check reports this as undecided when the CPU flags of the guest lack the feature the kernel needs: `ssbd` for `spec_store_bypass`, `ibrs` or `ibrs_enhanced` for `retbleed` on an Intel CPU. Compare the flags, and have the hypervisor hand the bits through:

```bash
grep --only-matching --word-regexp --extended-regexp 'ibrs|ibrs_enhanced|ssbd|amd_ssbd|virt_ssbd' /proc/cpuinfo | sort --unique
```

A CPU model that is generic or pinned for live migration (`qemu64`, `kvm64`, `Nehalem` and the like) hides them. Use the host CPU model, or add the features `spec-ctrl`, `ssbd` and, on AMD, `amd-ssbd` and `virt-ssbd` to the model, and power the virtual machine off and on again. A reboot inside the guest keeps the old CPU definition. Where the hypervisor is OpenStack Nova, set `cpu_mode = host-passthrough` or list the flags in `cpu_model_extra_flags` in the `[libvirt]` section of `nova.conf` and hard reboot the instance. Where the flags are present and the line stays `Vulnerable`, look at the kernel command line for `mitigations=off`, `retbleed=off` or `spec_store_bypass_disable=off`.

### `This kernel publishes no CPU vulnerability information`

The kernel was built without `CONFIG_GENERIC_CPU_VULNERABILITIES`, so it created no `/sys/devices/system/cpu/vulnerabilities` at all. Every distribution kernel on x86, arm64 and powerpc has it, so this points at a self-built or an embedded kernel. Read what the running kernel was built with:

```bash
grep CONFIG_GENERIC_CPU_VULNERABILITIES /boot/config-$(uname --kernel-release)
```

Where the file is not shipped, the same setting is readable through `/proc/config.gz` on a kernel built with `CONFIG_IKCONFIG_PROC`:

```bash
zgrep CONFIG_GENERIC_CPU_VULNERABILITIES /proc/config.gz
```

### `reported in wording this check does not know`

The kernel wrote a verdict that starts with none of the four words the interface has used since it was introduced. No verdict is derived from it, because guessing one would be the wrong kind of answer for a security property, and the raw line is printed instead. Please open an issue with that line so the check learns the wording.

### The output says mitigated although the line contains "Vulnerable"

Correct and not a defect. A mitigation line may end in `; SMT vulnerable`, `; BHI: Vulnerable` or `; PBRSB-eIBRS: Vulnerable`, and each of those names a residual risk inside a mitigation that is in effect, not a missing mitigation. The kernel's verdict for the file is its first word, and that is what this check reports.

The most common of them, `; SMT vulnerable`, says that the mitigation covers everything except what a sibling hyperthread can reach. Where that matters, the answer is to switch simultaneous multithreading off, which costs throughput on every workload that used those siblings:

```bash
cat /sys/devices/system/cpu/smt/control
echo off > /sys/devices/system/cpu/smt/control
```

The file answers `on`, `off`, `forceoff`, `notsupported` or `notimplemented`, and rejects a write in the last three states. Make the change survive a reboot with `nosmt` on the kernel command line.


## Credits, License

* Authors: [Linuxfabrik GmbH, Zurich](https://www.linuxfabrik.ch)
* License: The Unlicense, see [LICENSE file](https://unlicense.org/).
