# CrunchyBoy

A minimal Arch Linux based desktop for one gaming PC (Ryzen 7 7800X3D,
Radeon RX 9070 XT), built as an offline USB installer.

- Hyprland desktop with a Quickshell bar and launcher, Tokyo Night theme
- Steam with the 32-bit AMD graphics stack, linux-zen kernel
- btrfs with a snapshot before and after every package update, bootable from
  the boot menu
- Everything is installed from packages bundled on the USB stick

## What it looks like

Recorded by the build's virtual-machine test, so these show the latest ISO
that was built, not a staged demo.

**Installing from the USB stick**

![The installer checking hardware, asking to type "wipe", then installing packages](https://raw.githubusercontent.com/elliot-at-liminalnook/CrunchyBoy/media/1-install.gif)

**First boot and the desktop**

![First boot into the Hyprland desktop with the bar and a system monitor open](https://raw.githubusercontent.com/elliot-at-liminalnook/CrunchyBoy/media/2-first-boot-and-desktop.gif)

**Booting again after a rollback**

![The system starting the desktop again after rolling back to a snapshot](https://raw.githubusercontent.com/elliot-at-liminalnook/CrunchyBoy/media/3-after-rollback.gif)

## Layout

| Path | What it is |
|---|---|
| `packages/` | What gets installed, and the pinned AUR recipe commits |
| `rootfs/` | Files copied over the installed system (configs, `/etc/skel` dotfiles) |
| `installer/` | The installer that runs from the USB stick |
| `live/` | Glue that starts the installer on the live USB |
| `scripts/` | Build scripts: AUR packages, offline package repo, ISO |
| `test/` | Virtual-machine test of the ISO |

## Build

GitHub Actions builds the ISO on every push to `main`, installs it in a
virtual machine, checks the result, and uploads the ISO as the
`crunchyboy-iso` artifact of the run.

To build by hand on an Arch machine or container, as root:

    scripts/ci-build.sh build
    test/vm-test.sh build/out/*.iso

## Security checks in the build

- Arch package signatures are verified when the offline repository is built.
- AUR recipes are pinned to reviewed commits (`packages/aur.txt`); the vendor
  binaries they repackage are scanned with ClamAV.
- `arch-audit` reports open Arch security advisories for the exact package
  versions shipped (in the run summary and the `reports` artifact).
- ShellCheck, gitleaks (secrets) and zizmor (workflow audit) run on every push.
- The ISO gets a signed build-provenance attestation. Before flashing:

      gh attestation verify crunchyboy-*.iso --repo elliot-at-liminalnook/CrunchyBoy

- The installer checks every file on the stick against hashes recorded at
  build time before it touches the disk.
- The installed system has a default-deny inbound firewall (`/etc/nftables.conf`).

## Install

1. Write the ISO to a USB stick (`dd`, balenaEtcher, Rufus in DD mode).
2. In the firmware setup, turn Secure Boot off and boot the stick.
3. The installer starts by itself. It asks which disk to erase (if there is
   more than one), asks you to type `wipe`, and asks for a password.

## Roll back a bad update

Pick a snapshot under "CrunchyBoy snapshots" in the boot menu. If it works,
make it permanent:

    crunchyboy-rollback

Or, from a running system, `snapper list` and `crunchyboy-rollback <number>`.
`/home` is never touched by a rollback.

## Day to day

The full list of customisations and how to extend them is in
[docs/GUIDE.md](docs/GUIDE.md).

Press **Super+/** for a searchable list of every key binding. The ones worth
knowing first:

| Key | What it does |
| --- | --- |
| Super+Space | App launcher |
| Super+Return | Terminal |
| Super+C | Clipboard history |
| Super+N / Super+Shift+B | Wi-Fi / Bluetooth panels |
| Super+Escape | Lock, log out, restart, shut down |
| Super+R | Start or stop a screen recording (saved to `~/Videos`) |
| Super+Shift+S | Screenshot a region and annotate it |

- **Updates:** a green arrow appears in the bar when updates are waiting.
  Click it, or run `update`. It updates packages, the AUR apps and checks
  for firmware; a snapshot is taken before and after.
- **Your files:** `/home` is snapshotted hourly (kept for about a week) in
  `/home/.snapshots`. The Steam library and `~/.cache` are left out.
- **Logins:** apps store logins in a keyring that opens automatically at
  login. It has no password of its own, so its contents are protected only by
  file permissions, in keeping with auto-login and an unencrypted disk.
- **Desktop shell:** the bar, notifications and every panel are QML files in
  `~/.config/quickshell`. Edit and save; the shell reloads itself.
