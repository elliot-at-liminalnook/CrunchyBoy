#!/usr/bin/env bash
# End-to-end test of the installer ISO in a virtual machine, with the screen
# recorded at every stage:
#   1. boot the ISO and drive the real interactive installer with keystrokes
#   2. boot the installed disk, check the system, run a short desktop demo,
#      then roll back to the baseline snapshot
#   3. boot again and check the rollback took effect
# Needs qemu, edk2-ovmf, socat and ffmpeg. Uses KVM when available.
#
# usage: vm-test.sh <iso> [work-dir]
#   work-dir ends up holding *.log (serial output) and *.gif (screen recordings)
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
iso=$(realpath "$1")
work=$(realpath -m "${2:-$(mktemp -d)}")
mkdir -p "$work"; cd "$work"
password=crunchy1

if [[ -w /dev/kvm ]]; then
    accel=(-enable-kvm -cpu host); t_install=1800; t_boot=900
else
    echo "no KVM: using software emulation, this will be slow"
    accel=(-accel "tcg,thread=multi" -cpu max); t_install=14400; t_boot=5400
fi

cp /usr/share/edk2/x64/OVMF_VARS.4m.fd vars.fd
rm -f disk.qcow2 ./*.gif
qemu-img create -q -f qcow2 disk.qcow2 40G

qemu=(qemu-system-x86_64 "${accel[@]}" -machine q35 -m 6G -smp "$(nproc)"
      -display none -no-reboot -device "virtio-vga,xres=1920,yres=1080"
      -netdev "user,id=net0" -device "virtio-net-pci,netdev=net0"
      -drive "if=pflash,format=raw,readonly=on,file=/usr/share/edk2/x64/OVMF_CODE.4m.fd"
      -drive "if=pflash,format=raw,file=vars.fd"
      -drive "if=virtio,format=qcow2,file=disk.qcow2"
      -monitor "unix:mon.sock,server,nowait")

monitor() { echo "$1" | socat - UNIX-CONNECT:mon.sock >/dev/null 2>&1 || true; }

type_text() { # send a string to the VM's keyboard, then Enter
    local i c
    for ((i = 0; i < ${#1}; i++)); do
        c=${1:i:1}
        monitor "sendkey $c"; sleep 0.25
    done
    monitor "sendkey ret"
}

wait_for() { # <file> <pattern> <seconds>
    local n=0
    until grep -aq "$2" "$1" 2>/dev/null; do
        sleep 2; n=$((n + 2))
        ((n < $3)) || return 1
        kill -0 "$qemu_pid" 2>/dev/null || return 1
    done
}

start_recording() { # <name> [seconds between frames]
    local name=$1 every=${2:-2} i=0
    rm -rf "frames-$name"; mkdir -p "frames-$name"
    (while kill -0 "$qemu_pid" 2>/dev/null; do
        monitor "screendump frames-$name/$(printf %06d $i).ppm"
        i=$((i + 1)); sleep "$every"
    done) &
}

make_gif() { # <name> [frames per second]: drop repeated frames, 960 px wide
    local name=$1 fps=${2:-6}
    compgen -G "frames-$name/*.ppm" >/dev/null || return 0
    find "frames-$name" -name '*.ppm' -size -1k -delete
    ffmpeg -loglevel error -y -framerate "$fps" -pattern_type glob -i "frames-$name/*.ppm" \
        -vf "mpdecimate,setpts=N/$fps/TB,scale=960:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=128[p];[b][p]paletteuse" \
        "$name.gif" || echo "could not build $name.gif"
    rm -rf "frames-$name"
}

echo "::group::Phase 1: install from ISO"
bsdtar -xf "$iso" arch/boot/x86_64/vmlinuz-linux arch/boot/x86_64/initramfs-linux.img
uuid=$(blkid -s UUID -o value "$iso")
: >install.log
timeout "$t_install" "${qemu[@]}" -cdrom "$iso" \
    -kernel arch/boot/x86_64/vmlinuz-linux -initrd arch/boot/x86_64/initramfs-linux.img \
    -append "archisobasedir=arch archisosearchuuid=$uuid quiet crunchyboy.vmtest" \
    -serial file:install.log &
qemu_pid=$!
sleep 3
start_recording 1-install
if wait_for install.log CRUNCHYBOY-INSTALLER-STARTED 600; then
    sleep 4;  type_text wipe          # "Type 'wipe' to continue"
    sleep 3;  type_text "$password"   # password
    sleep 2;  type_text "$password"   # again
    if wait_for install.log 'CRUNCHYBOY-INSTALL-\(OK\|FAILED\)' "$t_install"; then
        sleep 6; monitor "sendkey ret" # "Press Enter to reboot"
    fi
fi
sleep 5
kill "$qemu_pid" 2>/dev/null || true
wait "$qemu_pid" 2>/dev/null || true
make_gif 1-install 4
cat install.log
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
boot_installed() { # <phase> <recording-name>
    local phase=$1 name=$2
    echo "::group::Phase: boot installed system ($phase)"
    timeout "$t_boot" "${qemu[@]}" -serial "file:$phase.log" \
        -smbios "type=11,value=io.systemd.credential.binary:systemd.extra-unit.cb-selftest.service=$unit" \
        -smbios "type=11,value=io.systemd.credential.binary:systemd.unit-dropin.multi-user.target=$dropin" \
        -smbios "type=11,value=io.systemd.credential.binary:cb.selftest=$(b64 <"$here/selftest.sh")" \
        -smbios "type=11,value=io.systemd.credential.binary:cb.devices=$(grep -v '^#' "$here/../hardware/devices.tsv" | b64)" \
        -smbios "type=11,value=io.systemd.credential:cb.phase=$phase" &
    qemu_pid=$!
    sleep 2
    start_recording "$name" 1
    wait "$qemu_pid" || true
    make_gif "$name" 2
    cat "$phase.log"
    echo "::endgroup::"
    grep -aq "CRUNCHYBOY-SELFTEST-OK $phase" "$phase.log" || { echo "self-test failed in phase: $phase"; exit 1; }
}
boot_installed install 2-first-boot-and-desktop
boot_installed rollback 3-after-rollback
echo "All VM tests passed."
