#!/usr/bin/env bash
# End-to-end test of the installer ISO in a virtual machine:
#   1. boot the ISO, run the unattended install onto a blank virtual disk
#   2. boot the installed disk, check the system, roll back to the baseline snapshot
#   3. boot again, check the rollback took effect
# Needs qemu and edk2-ovmf. Uses KVM when available, slow emulation otherwise.
#
# usage: vm-test.sh <iso> [work-dir]
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
iso=$(realpath "$1")
work=$(realpath -m "${2:-$(mktemp -d)}")
mkdir -p "$work"; cd "$work"

if [[ -w /dev/kvm ]]; then
    accel=(-enable-kvm -cpu host); t_install=1800; t_boot=600
else
    echo "no KVM: using software emulation, this will be slow"
    accel=(-accel tcg,thread=multi -cpu max); t_install=14400; t_boot=3600
fi

cp /usr/share/edk2/x64/OVMF_VARS.4m.fd vars.fd
rm -f disk.qcow2
qemu-img create -q -f qcow2 disk.qcow2 40G

qemu=(qemu-system-x86_64 "${accel[@]}" -machine q35 -m 6G -smp "$(nproc)"
      -display none -no-reboot -device virtio-vga
      -netdev user,id=net0 -device virtio-net-pci,netdev=net0
      -drive if=pflash,format=raw,readonly=on,file=/usr/share/edk2/x64/OVMF_CODE.4m.fd
      -drive if=pflash,format=raw,file=vars.fd
      -drive if=virtio,format=qcow2,file=disk.qcow2)

echo "::group::Phase 1: install from ISO"
bsdtar -xf "$iso" arch/boot/x86_64/vmlinuz-linux arch/boot/x86_64/initramfs-linux.img
uuid=$(blkid -s UUID -o value "$iso")
timeout "$t_install" "${qemu[@]}" -cdrom "$iso" \
    -kernel arch/boot/x86_64/vmlinuz-linux -initrd arch/boot/x86_64/initramfs-linux.img \
    -append "archisobasedir=arch archisosearchuuid=$uuid crunchyboy.autotest console=ttyS0" \
    -serial file:install.log || true
grep -av '^\s*$' install.log | tail -40
echo "::endgroup::"
grep -aq CRUNCHYBOY-INSTALL-OK install.log || { echo "install failed"; exit 1; }

# The self-test is handed to the installed system as systemd credentials via
# SMBIOS, so the disk image under test is exactly what the installer produced.
b64() { base64 -w0; }
unit=$(b64 <<'UNIT'
[Unit]
Description=CrunchyBoy self-test
After=multi-user.target

[Service]
Type=oneshot
ExecStart=/bin/bash /run/credentials/@system/cb.selftest
UNIT
)
dropin=$(printf '[Unit]\nWants=cb-selftest.service\n' | b64)
boot_installed() { # <phase>
    local phase=$1
    echo "::group::Phase: boot installed system ($phase)"
    timeout "$t_boot" "${qemu[@]}" -serial "file:$phase.log" \
        -smbios "type=11,value=io.systemd.credential.binary:systemd.extra-unit.cb-selftest.service=$unit" \
        -smbios "type=11,value=io.systemd.credential.binary:systemd.unit-dropin.multi-user.target=$dropin" \
        -smbios "type=11,value=io.systemd.credential.binary:cb.selftest=$(b64 <"$here/selftest.sh")" \
        -smbios "type=11,value=io.systemd.credential:cb.phase=$phase" || true
    cat "$phase.log"
    echo "::endgroup::"
    grep -aq "CRUNCHYBOY-SELFTEST-OK $phase" "$phase.log" || { echo "self-test failed in phase: $phase"; exit 1; }
}
boot_installed install
boot_installed rollback
echo "All VM tests passed."
