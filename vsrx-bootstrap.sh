#!/usr/bin/env bash
# Boot a fresh vSRX with a startup config applied via Juniper's bootstrap-ISO
# mechanism (config on CD-ROM, read on first boot only).
#
# Steps:
#   1. qcow2 overlay        -> original image is never modified
#   2. bootstrap ISO        -> config MUST be named juniper.conf at ISO root
#   3. boot QEMU            -> ISO attached as IDE CD-ROM, serial on stdio
#
# Usage: vsrx-bootstrap.sh <image.qcow2> <startup.conf> [workdir]
set -euo pipefail

IMG=$(realpath "$1")
CONF=$(realpath "$2")
WORK=${3:-$(mktemp -d /tmp/vsrx-boot.XXXX)}
mkdir -p "$WORK/iso"
echo ">>> workdir: $WORK" >&2

# 1. overlay disk
qemu-img create -q -f qcow2 -F qcow2 -b "$IMG" "$WORK/disk.qcow2"

# 2. bootstrap ISO
cp "$CONF" "$WORK/iso/juniper.conf"
genisoimage -quiet -l -o "$WORK/config.iso" "$WORK/iso"

# 3. boot (first NIC = fxp0; QEMU user-net DHCP serves it -> proves dhcp config works)
exec qemu-system-x86_64 -enable-kvm -M pc -cpu host -m 4096 -smp 2 \
    -drive if=ide,index=0,file="$WORK/disk.qcow2" \
    -drive if=ide,index=1,media=cdrom,file="$WORK/config.iso" \
    -nic user,model=virtio-net-pci \
    -display none -serial mon:stdio
