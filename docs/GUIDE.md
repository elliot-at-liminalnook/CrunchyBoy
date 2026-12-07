# CrunchyBoy guide: what was customised, and how to extend it

This lists every utility and customisation in CrunchyBoy, where each one
lives, and how to change or add to it.

## Two places to make a change

| Where | Affects | Use it for |
| --- | --- | --- |
| The installed machine (`~/.config/...`, `/etc/...`) | That install only, immediately | Trying things out, personal tweaks |
| This repository (`rootfs/`, `packages/`, ...) | Every future ISO | Anything you want to survive a reinstall |

Files under `rootfs/` are copied onto the new system as-is, so
`rootfs/etc/nftables.conf` becomes `/etc/nftables.conf`. Files under
`rootfs/etc/skel/` become the user's home directory when the account is
created at install time. Editing `skel` in the repo does not change an
existing home directory; copy the file to `~/.config/` yourself for that.

A good loop: change it live on the machine until it is right, then copy the
file back into the same path under `rootfs/` and push.

## Repository map

| Path | What it is |
| --- | --- |
| `packages/official.txt` | Packages from the Arch repositories, grouped with comments |
| `packages/aur.txt` | AUR packages, each pinned to an exact commit |
| `rootfs/` | Files laid over the installed system (configs, scripts, artwork) |
| `installer/crunchyboy-install` | The installer: disk, password, packages, setup |
| `installer/chroot-setup` | Setup run inside the new system (user, services, snapshots, bootloader) |
| `live/crunchyboy-live` | What the USB stick shows on boot (banner, hardware check, installer) |
| `art/` | Generator for wallpapers, logo and boot-menu background |
| `hardware/devices.tsv` | Device IDs of the target PC, checked against the kernel in CI |
| `scripts/` | Build: AUR packages, offline package repo, security report, ISO |
| `test/vm-test.sh`, `test/selftest.sh` | VM test and the checks run inside the installed system |
| `.github/workflows/build.yml` | CI: static checks, build, scans, VM test, recordings, attested ISO |

## Desktop

### Window manager: Hyprland

- **File:** `~/.config/hypr/hyprland.lua` (Lua; reloads when saved).
- **Customised:** Tokyo Night borders, gaps and rounding, spring and slide
  animations, highest refresh rate, variable refresh rate, tearing for
  fullscreen games, flat mouse acceleration, arrow-key navigation.
- **Check a change before saving over a working config:**
  `Hyprland --verify-config -c ~/.config/hypr/hyprland.lua`

Add a key binding:

```lua
hl.bind(mod .. " + T", hl.dsp.exec_cmd("telegram-desktop"))
```

Start something at login (inside the `hyprland.start` block):

```lua
hl.exec_cmd("discord --start-minimized")
```

Make a rule for one app's windows:

```lua
hl.window_rule({
    name  = "float-pavucontrol",
    match = { class = "^org.pulseaudio.pavucontrol$" },
    float = true,
})
```

When you add a binding, add a line to `Keys.qml` too (see below) so the
cheat sheet stays true.

### Key bindings

| Key | Action |
| --- | --- |
| Super+Space | App launcher |
| Super+Return | Terminal (Ghostty) |
| Super+B / Super+E | Browser (Firefox) / Files (Thunar) |
| Super+C | Clipboard history |
| Super+N / Super+Shift+B | Wi-Fi panel / Bluetooth panel |
| Super+Escape | Power menu |
| Super+L | Lock |
| Super+/ | Searchable list of all keys |
| Super+Q / F / V / J | Close / fullscreen / float / flip split |
| Super+Arrows, Super+Shift+Arrows | Move focus / move window |
| Super+1..0, Super+Shift+1..0 | Go to workspace / send window there |
| Super+mouse drag | Move (left button) or resize (right button) |
| Print | Screenshot a region to the clipboard |
| Super+Shift+S | Screenshot a region and annotate it |
| Super+R | Start or stop a screen recording |
| Super+P | Pick a colour from the screen |
| Super+Shift+N | Night light on or off |
| Super+Shift+E | Log out immediately |
| Volume and media keys | Volume, mute, play/pause, next, previous |

### Desktop shell: Quickshell

Everything on screen that is not an app window is QML in
`~/.config/quickshell/`. Save a file and the shell reloads. Run `qs` in a
terminal to see errors. Docs: <https://quickshell.org/docs>

| File | What it draws |
| --- | --- |
| `shell.qml` | Entry point: lists every component below |
| `Theme.qml` | Colours, font, bar height, wallpaper path |
| `Bar.qml` | Top bar: workspaces, clock, tray, recording, updates, network, Bluetooth, volume, power |
| `Wallpaper.qml` | Background image with a fade-in |
| `Notifications.qml` | Notification pop-ups, top right |
| `Osd.qml` | Volume read-out when the volume changes |
| `Picker.qml` | The reusable searchable list every panel is built from |
| `Launcher.qml` | App launcher |
| `Clipboard.qml` | Clipboard history |
| `PowerMenu.qml` | Lock, log out, restart, shut down |
| `Keys.qml` | Key-binding cheat sheet |
| `Wifi.qml` | Wi-Fi networks, join with password |
| `BluetoothPanel.qml` | Pair, connect, disconnect devices |

**Change the look:** edit `Theme.qml`. Every component reads its colours and
font from there, so one edit restyles the whole shell.

**Change the wallpaper:** set `wallpaper` in `Theme.qml` to another file.
`/usr/share/backgrounds/crunchyboy/` has `horizon.png` and `circuit.png`.

**Add a panel.** A panel is a `Picker` with a list, a label for each row, and
an action. Create `~/.config/quickshell/Projects.qml`:

```qml
import Quickshell
import Quickshell.Io

Picker {
    id: projects
    title: "Projects"
    items: [
        { name: "CrunchyBoy", path: "/home/elliot/Projects/crunchyboy" },
        { name: "Dotfiles",   path: "/home/elliot/Projects/dotfiles" },
    ]
    detailOf: item => item.path
    onChosen: item => Quickshell.execDetached(["code", item.path])

    IpcHandler {
        target: "projects"
        function toggle(): void { projects.toggle() }
    }
}
```

Then add `Projects {}` to `shell.qml` and bind a key in `hyprland.lua`:

```lua
hl.bind(mod .. " + O", hl.dsp.exec_cmd("qs ipc call projects toggle"))
```

`Picker` properties: `items`, `labelOf`, `detailOf`, `title`, `note` (shown
when empty), `keepOpen`, and `question(text, secret)` with the `answered`
signal for asking for input (see `Wifi.qml`). To fill a list from a command,
use a `Process` with a `StdioCollector` (see `Clipboard.qml`).

**Add something to the bar.** In `Bar.qml`, inside the right-hand
`RowLayout`, add a `Label`:

```qml
Label {
    text: "vpn"
    color: Theme.green
    onClicked: Quickshell.execDetached(["ghostty", "-e", "tailscale", "status"])
}
```

For a value that comes from a command, copy the `updateCheck` pattern in
`Bar.qml`: a `Process`, a `Timer` to run it, and a property the label shows.

**Hide a launcher entry:** add the start of its name to the `hidden` list in
`Launcher.qml`.

**Add a launcher entry for a website or command:** drop a `.desktop` file in
`~/.local/share/applications/` (or `rootfs/usr/local/share/applications/` in
the repo). `whatsapp.desktop` is the example to copy.

### Lock, idle and night light

| File | Controls |
| --- | --- |
| `~/.config/hypr/hyprlock.conf` | Lock screen appearance |
| `~/.config/hypr/hypridle.conf` | Lock after 10 idle minutes, screen off after 15, never suspends |
| `~/.config/hypr/hyprsunset.conf` | Night light schedule: warm from 21:00, normal from 7:00 |

### Boot look

| Piece | File | To change it |
| --- | --- | --- |
| Boot menu | `/etc/default/grub` | Edit, then `sudo grub-mkconfig -o /boot/grub/grub.cfg` |
| Boot splash | `/usr/share/plymouth/themes/crunchyboy/` | Edit, then `sudo mkinitcpio -P` |
| Artwork | `art/generate.py`, `art/render.js` in the repo | Edit the generator, re-render, commit the PNGs |

## Apps and defaults

- **Default apps:** `/etc/xdg/mimeapps.list` (images open in imv, archives in
  File Roller, video in VLC, web and PDF in Firefox). Override per user in
  `~/.config/mimeapps.list`.
- **Dark theme for GTK apps:** `~/.config/gtk-3.0/settings.ini` and
  `gtk-4.0/settings.ini`.
- **Files (Thunar):** USB drives mount automatically (udiskie), with trash,
  phone access, thumbnails and archive handling.
- **WhatsApp:** a Chromium app window, defined in
  `/usr/local/share/applications/whatsapp.desktop`.

## Terminal and tools

| Tool | Config | Notes |
| --- | --- | --- |
| Ghostty | `~/.config/ghostty/config` | Tokyo Night, JetBrains Mono, starts fish |
| fish | `~/.config/fish/config.fish` | Prompt, aliases, tool hooks |
| fastfetch | `~/.config/fastfetch/` | System summary with the chip logo |
| git | `/etc/gitconfig` | `delta` for diffs, `main` as default branch, rebase on pull |
| neovim | `~/.config/nvim/init.lua` | Plugin-free, Tokyo Night colours, shared clipboard |
| helix | `~/.config/helix/config.toml` | Command is `helix` (aliased to `hx` in fish) |
| zellij / tmux | `~/.config/zellij/config.kdl`, `~/.config/tmux/tmux.conf` | Terminal multiplexers |
| satty | `~/.config/satty/config.toml` | Screenshot annotation |
| tldr | `~/.config/tealdeer/config.toml` | Example pages download on first use |
| mise, direnv | hooked in `config.fish` | Per-project language versions and environment |

Aliases in fish: `ls`/`ll` (eza), `cat` (bat), `lg` (lazygit), `k`
(kubectl), `vim` (nvim), `hx` (helix), `du` (dust), `df` (duf), `update`.

Add an alias: one line inside the `if status is-interactive` block of
`config.fish`, for example `alias gs 'git status'`.

## CrunchyBoy commands

All are plain bash in `/usr/local/bin/` (repo: `rootfs/usr/local/bin/`).

| Command | What it does |
| --- | --- |
| `crunchyboy-update` (alias `update`) | Updates packages and AUR apps, checks for firmware updates |
| `crunchyboy-rollback [N]` | Makes snapshot N the system; keeps the old one aside |
| `crunchyboy-record` | Starts or stops a screen recording to `~/Videos` |
| `crunchyboy-nightlight` | Switches the night light by hand |
| `crunchyboy-hwcheck` | Lists hardware and the driver for each device |

Add your own: put an executable script in `/usr/local/bin/`. A script added
to the repo is picked up by the ISO build automatically.

## System

| Area | What was set up | File or command |
| --- | --- | --- |
| Kernel | `linux-zen` by default, stock `linux` as fallback | `/etc/default/grub` |
| Login | Auto-login on the first console, straight into Hyprland | `/etc/systemd/system/getty@tty1.service.d/autologin.conf`, `~/.bash_profile` |
| Swap | Compressed swap in RAM (half of RAM, 8 GB at most) | `/etc/systemd/zram-generator.conf` |
| Firewall | Inbound blocked; Tailscale, Docker and printer discovery allowed | `/etc/nftables.conf` |
| Audio | PipeWire with a "Noise-cancelled microphone" input | `/etc/pipewire/pipewire.conf.d/99-noise-suppression.conf` |
| Keyring | Opens at login with no password of its own | `~/.local/share/keyrings/` |
| SSH | Key agent per login; keys remembered after first use | `/etc/ssh/ssh_config.d/10-crunchyboy.conf` |
| Printing | CUPS with network discovery | "Print Settings" in the launcher |
| Graphics card | LACT for fans, power limit and temperatures | "LACT" in the launcher |
| Cooling and RGB | CoolerControl, OpenRGB, liquidctl | Launcher |

**Open a firewall port:** add a line to the `input` chain in
`/etc/nftables.conf`, then `sudo systemctl reload nftables`. The file has a
Steam Remote Play example in its header.

**Use a password-protected keyring instead:** delete
`~/.local/share/keyrings/` and log in again; the first app to store a secret
will ask you to set a password, and you will be asked for it once per boot.

### Snapshots

| What | When | Kept | Where |
| --- | --- | --- | --- |
| System (`/`) | Before and after every package change | 10, plus 5 marked important | `/.snapshots`, listed in the boot menu |
| Home (`/home`) | Hourly | 8 hourly, 7 daily, 2 weekly | `/home/.snapshots` |

- **Undo a bad update:** pick a snapshot in the boot menu to try it, then run
  `crunchyboy-rollback` to keep it. Or run `crunchyboy-rollback N` directly.
- **Get an old file back:** copy it out of
  `/home/.snapshots/N/snapshot/elliot/...`.
- **List snapshots:** `snapper -c root list` or `snapper -c home list`.
- **Change how many are kept:** `/etc/snapper/configs/root` and `.../home`.
- **Left out of snapshots:** the Steam library, `~/.cache`, logs, Docker
  data and the package cache, so deleting a game frees its space at once.

## Adding software

**On the installed machine:**

```sh
sudo pacman -S <package>     # official repositories
paru -S <package>            # AUR: read the PKGBUILD it shows you first
```

**In the ISO, from the official repositories:**

1. Look the package up on <https://archlinux.org/packages/> and check the
   upstream, maintainer and last update.
2. Add its name to `packages/official.txt` under a fitting comment.
3. If it has a service, add it to the `systemctl enable` list in
   `installer/chroot-setup`.
4. If it needs a config, add the file under `rootfs/`.
5. Add a check to `test/selftest.sh` so CI proves it works.

**In the ISO, from the AUR:**

1. Clone `https://aur.archlinux.org/<package>.git` and read the `PKGBUILD`
   and any `.install` file: where the source comes from, checksums, what the
   scripts run.
2. Add `<package> <commit-hash>` to `packages/aur.txt`. The build uses
   exactly that commit, so an AUR change cannot slip in unreviewed.
3. If it compiles from source, add its build tools to the `pacman -Syu`
   line in `scripts/ci-build.sh`.

To update a pinned AUR package later, read the new commits, then change the
hash.

## Tests and build

- **A check in the self-test** is one line in `test/selftest.sh`:

  ```sh
  check "my tool runs"   sudo -u elliot mytool --version
  ```

  Use `as_user` in place of `sudo -u elliot` for anything that needs the
  desktop session (notifications, clipboard, `qs ipc`).
- **The desktop tour** in the recordings is the `demo()` function in the
  same file.
- **A new device to verify drivers for:** add a line to
  `hardware/devices.tsv` (name, modalias, expected driver).
- **CI** runs on every push to `main`: static checks, build, security scans,
  the VM test, then publishes recordings to the `media` branch and uploads
  the attested ISO as the `crunchyboy-iso` artifact.
- **Build locally** (needs Docker with privileged containers and KVM for the
  test): see "Build" in `README.md`.

## Not verified on real hardware yet

These were tested only in a VM, which has no GPU, Wi-Fi or Bluetooth:

- Joining Wi-Fi and pairing Bluetooth through the Quickshell panels.
  Terminal fallbacks: `nmtui` and `bluetui`.
- Screen recording, which needs the real graphics card.
- LACT and the cooler tools seeing the actual hardware.
- The lock screen's appearance.
