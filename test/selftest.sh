#!/usr/bin/env bash
# Runs as root inside the installed system during the VM test (injected by
# vm-test.sh; it is not part of the installed OS). Reports over the serial port.
exec >/dev/ttyS0 2>&1
phase=$(cat /run/credentials/@system/cb.phase)
fail=0
check() {
    local desc=$1; shift
    if "$@" >/dev/null 2>&1; then echo "PASS  $desc"; else echo "FAIL  $desc"; fail=1; fi
}

echo "=== CrunchyBoy self-test: $phase ==="
# Give the desktop session time to come up.
for _ in {1..90}; do pgrep -u elliot -x Hyprland >/dev/null && break; sleep 2; done
sleep 10

check "running the zen kernel"            bash -c 'uname -r | grep -q zen'
check "root is the @ subvolume"           bash -c 'findmnt -no OPTIONS / | grep -q "subvol=/@$\|subvol=/@,"'
check "/home is its own subvolume"        bash -c 'findmnt -no OPTIONS /home | grep -q "subvol=/@home"'
check "EFI partition mounted"             findmnt /efi
check "baseline snapshot exists"          bash -c 'snapper -c root list | grep -q "Fresh install"'
check "snapshot boot menu generated"      test -s /boot/grub/grub-btrfs.cfg
for unit in NetworkManager tailscaled docker.socket grub-btrfsd coolercontrold; do
    check "service $unit is active"       systemctl is-active "$unit"
done
check "firewall is enabled at boot"        systemctl is-enabled nftables
check "firewall drops inbound by default"  bash -c 'nft list chain inet crunchyboy input | grep -q "policy drop"'
check "no failed services"                bash -c '[[ -z $(systemctl --failed --no-legend) ]]'
check "elliot is logged in automatically" bash -c 'loginctl list-users --no-legend | grep -q elliot'
check "elliot can use docker"             bash -c 'id -nG elliot | grep -qw docker'
check "Hyprland is running"               pgrep -u elliot -x Hyprland
check "Quickshell is running"             pgrep -u elliot -f '(^|/)(qs|quickshell)( |$)'
check "audio server is running"           pgrep -u elliot -x pipewire
check "shell tools work in fish"          sudo -u elliot fish -c 'type -q starship; and type -q eza; and type -q zoxide'
check "key applications installed"        pacman -Q steam firefox chromium discord signal-desktop telegram-desktop vlc ghostty thunar
check "dev tools installed"               pacman -Q docker kubectl helm k9s kind tailscale
check "AUR applications installed"        pacman -Q visual-studio-code-bin 1password zoom claude-code
check "32-bit graphics driver for Steam"  pacman -Q lib32-vulkan-radeon lib32-mesa

# Drivers for the real PC's hardware (hardware/devices.tsv): the VM does not
# have these devices, so ask the installed kernel which driver claims each ID.
while IFS=$'\t' read -r name alias driver; do
    [[ -n $name ]] || continue
    check "driver for $name ($driver)" bash -c "modprobe -R '$alias' | grep -qx '$driver'"
done </run/credentials/@system/cb.devices
check "graphics card firmware present"    bash -c 'ls /usr/lib/firmware/amdgpu/gc_12_0_1_*.zst /usr/lib/firmware/amdgpu/psp_14_0_3_*.zst'
check "hardware check tool runs"          bash -c 'crunchyboy-hwcheck; [[ $? -le 1 ]]'

check "package keyring is initialised"    pacman-key --list-keys

# A short tour of the desktop for the screen recording: terminal, launcher,
# file manager, a second workspace. Not a pass/fail check.
as_user() {
    local sig; sig=$(ls /run/user/1000/hypr 2>/dev/null | head -1)
    sudo -u elliot env XDG_RUNTIME_DIR=/run/user/1000 WAYLAND_DISPLAY=wayland-1 \
        HYPRLAND_INSTANCE_SIGNATURE="$sig" "$@" >/dev/null 2>&1
}
demo() {
    as_user hyprctl dispatch 'hl.dsp.exec_cmd("ghostty -e fish -c \"fastfetch; exec fish\"")'; sleep 12
    as_user qs ipc call launcher toggle; sleep 6
    as_user qs ipc call launcher toggle; sleep 2
    as_user hyprctl dispatch 'hl.dsp.exec_cmd("thunar")'; sleep 10
    as_user hyprctl dispatch 'hl.dsp.focus({ workspace = 2 })'; sleep 3
    as_user hyprctl dispatch 'hl.dsp.exec_cmd("ghostty -e btop")'; sleep 10
    as_user hyprctl dispatch 'hl.dsp.focus({ workspace = 1 })'; sleep 4
}

case $phase in
    install)
        pgrep -u elliot -x Hyprland >/dev/null && demo
        # Change the system, then roll back to the baseline snapshot. The next
        # boot (phase "rollback") must not see the change.
        touch /etc/crunchyboy-rollback-marker
        check "rollback command succeeds" crunchyboy-rollback 1
        ;;
    rollback)
        check "rollback removed the change" test ! -e /etc/crunchyboy-rollback-marker
        check "previous system was kept"    bash -c 'mount -o subvolid=5 /dev/disk/by-label/crunchyboy /mnt && ls -d /mnt/@broken-*'
        ;;
esac

if ((fail)); then
    echo "--- failed units"; systemctl --failed --no-legend
    echo "--- errors this boot"; journalctl -b -p err --no-pager | tail -40
    echo "--- hyprland"; tail -30 /run/user/1000/hypr/*/hyprland.log 2>/dev/null
    echo "CRUNCHYBOY-SELFTEST-FAILED $phase"
else
    echo "CRUNCHYBOY-SELFTEST-OK $phase"
fi
systemctl poweroff
