# vSRX bootstrap-ISO test

Applies a startup config to a fresh vSRX via Juniper's bootstrap-ISO mechanism
(ISO with `juniper.conf` at its root, attached as CD-ROM, read on first boot only).

## Files

- `vsrx-bootstrap.sh <image.qcow2> <startup.conf> [workdir]` — does everything:
  1. `qemu-img create -b` overlay → original qcow2 untouched
  2. `cp startup.conf iso/juniper.conf && genisoimage -l -o config.iso iso/` → file **must** be `juniper.conf`
  3. boots QEMU/KVM: qcow2 on `if=ide,index=0`, ISO on `if=ide,index=1,media=cdrom`, serial on stdio
- `startup.conf` — test config (curly-brace format, **not** `set` commands): hostname
  `bootstrap-test`, root password `Bootstrap123!`, ssh, fxp0 dhcp
- `verify.exp` — automated check: boots via the script, fails on `Amnesiac` prompt,
  logs in as root, asserts `host-name bootstrap-test` in committed config, powers off

## Run

```sh
expect verify.exp /home/lab/docker_images/vrnetlab/juniper/vsrx/junos-vsrx3-x86-64-25.2R2.9.qcow2 startup.conf
# or just boot interactively:
./vsrx-bootstrap.sh <image.qcow2> startup.conf
```

## Gotchas

- Config is read on **first boot of the disk image only** → always start from a fresh
  overlay/copy (the script does).
- Bootstrap config **replaces** everything; it must include root-authentication or the
  commit fails.
- virsh equivalent of step 3: attach `config.iso` with
  `virsh attach-disk <dom> config.iso hdc --type cdrom --mode readonly --config` before first boot.
