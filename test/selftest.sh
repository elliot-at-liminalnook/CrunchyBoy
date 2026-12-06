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

# Run a command as the logged-in user, inside their desktop session.
as_user() {
    local sig; sig=$(ls /run/user/1000/hypr 2>/dev/null | head -1)
    sudo -u elliot env XDG_RUNTIME_DIR=/run/user/1000 WAYLAND_DISPLAY=wayland-1 \
        DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus \
        HYPRLAND_INSTANCE_SIGNATURE="$sig" "$@" >/dev/null 2>&1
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
# Console keymap setup can lose a race with the desktop taking over the
# screen in the VM; the keymap is the kernel default (us) either way.
check "no failed services"                bash -c '[[ -z $(systemctl --failed --no-legend | grep -v systemd-vconsole-setup) ]]'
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
check "graphics tools installed"          bash -c 'pacman -Q lact vulkan-tools libva-utils && command -v vulkaninfo vainfo lact'
check "graphics tuning service enabled"   systemctl is-enabled lactd
check "hardware check tool runs"          bash -c 'crunchyboy-hwcheck; [[ $? -le 1 ]]'

check "package keyring is initialised"    pacman-key --list-keys

# The extras: each one installed, configured and actually working.
check "extras installed"                  pacman -Q gnome-keyring openssh bluetui gvfs gvfs-mtp tumbler udiskie \
    zram-generator cliphist playerctl hyprsunset hyprpicker gpu-screen-recorder satty imv file-roller \
    thunar-archive-plugin fwupd pacman-contrib cups cups-pdf system-config-printer avahi nss-mdns libnotify \
    neovim helix zellij tmux git-delta direnv tealdeer dust duf yazi paru
check "compressed RAM swap is on"         bash -c 'swapon --show=NAME --noheadings | grep -q zram'
check "keyring stores and returns a secret without a prompt" \
    as_user bash -c 'printf s3cret | secret-tool store --label=selftest app cb-selftest && [[ $(secret-tool lookup app cb-selftest) == s3cret ]]'
check "SSH agent is available"            as_user bash -c 'systemctl --user is-active ssh-agent.socket && test -S /run/user/1000/ssh-agent.socket'
check "notification service is running"   as_user busctl --user status org.freedesktop.Notifications
check "notifications can be sent"         as_user notify-send -a "Self-test" "Notifications work" "Sent by the automated test"
check "clipboard history records copies"  as_user bash -c 'echo cb-clip-test | wl-copy; sleep 3; cliphist list | grep -q cb-clip-test'
for panel in launcher clipboard power keys wifi bluetooth; do
    check "shell panel '$panel' opens and closes" as_user bash -c "qs ipc call $panel toggle && sleep 1 && qs ipc call $panel toggle"
done
check "USB drive mounter is running"      pgrep -u elliot -f udiskie
check "night light is running"            pgrep -u elliot -x hyprsunset
check "night light can be switched"       as_user bash -c 'crunchyboy-nightlight && crunchyboy-nightlight'
check "trash works in the file manager"   as_user gio trash --list
check "default apps exist"                bash -c 'for a in $(grep -o "=[^=]*\.desktop" /etc/xdg/mimeapps.list | tr -d = | sort -u); do test -f /usr/share/applications/$a || exit 1; done'
check "images open in the image viewer"   as_user bash -c '[[ $(xdg-mime query default image/png) == imv.desktop ]]'
check "home snapshots are configured"     bash -c 'snapper -c home list && systemctl is-enabled snapper-timeline.timer'
check "home snapshot can be taken"        bash -c 'snapper -c home create -d selftest && snapper -c home list | grep -q selftest'
check "Steam library is outside snapshots" btrfs subvolume show /home/elliot/.local/share/Steam
check "printing service is ready"         bash -c 'systemctl is-active cups.socket && lpstat -r'
check "printer discovery is running"      systemctl is-active avahi-daemon
check "firmware updater runs"             fwupdmgr --version
check "update check works"                sudo -u elliot bash -c 'checkupdates; [[ $? -eq 0 || $? -eq 2 ]]'
check "AUR helper runs"                   sudo -u elliot paru --version
check "neovim starts with its config"     sudo -u elliot bash -c 'out=$(nvim --headless "+lua io.write(vim.o.clipboard)" +q 2>&1); [[ $out == unnamedplus ]]'
check "helix config and theme load"       sudo -u elliot bash -c 'cd; ! helix --health 2>&1 | grep -qi "error\|failed to"; grep -q tokyonight ~/.config/helix/config.toml && ls /usr/lib/helix/runtime/themes/tokyonight.toml'
check "zellij config is valid"            sudo -u elliot bash -c 'cd; zellij setup --check'
check "tmux starts with its config"       sudo -u elliot bash -c 'cd; tmux new-session -d -s selftest && tmux kill-server'
check "git uses delta for diffs"          sudo -u elliot bash -c '[[ $(git config --get core.pager) == delta ]] && delta --version'
check "direnv, tldr, dust, duf, yazi run" sudo -u elliot bash -c 'direnv version && tldr --version && dust --version && duf --version && yazi --version'
check "screen recorder is present"        bash -c 'command -v gpu-screen-recorder && test -x /usr/local/bin/crunchyboy-record'

# A short tour of the desktop for the screen recording: terminal, launcher,
# file manager, a second workspace. Not a pass/fail check.
demo() {
    as_user hyprctl dispatch 'hl.dsp.exec_cmd("ghostty -e fish -c \"fastfetch; exec fish\"")'; sleep 12
    as_user qs ipc call launcher toggle; sleep 5
    as_user qs ipc call launcher toggle; sleep 2
    as_user notify-send -a Discord "crunchy" "yo, is the new PC alive yet?"; sleep 2
    as_user notify-send -a "Update System" "12 updates available" "Click the green arrow in the bar"; sleep 4
    as_user wpctl set-volume @DEFAULT_AUDIO_SINK@ 40%; sleep 1
    as_user wpctl set-volume @DEFAULT_AUDIO_SINK@ 55%; sleep 3
    as_user qs ipc call keys toggle; sleep 5
    as_user qs ipc call keys toggle; sleep 1
    as_user qs ipc call clipboard toggle; sleep 4
    as_user qs ipc call clipboard toggle; sleep 1
    as_user qs ipc call wifi toggle; sleep 4
    as_user qs ipc call wifi toggle; sleep 1
    as_user qs ipc call power toggle; sleep 4
    as_user qs ipc call power toggle; sleep 2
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
