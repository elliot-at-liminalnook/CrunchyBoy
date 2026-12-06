# CrunchyBoy

A minimal Arch Linux based desktop for one gaming PC (Ryzen 7 7800X3D,
Radeon RX 9070 XT), built as an offline USB installer.

- Hyprland desktop with a Quickshell bar and launcher, Tokyo Night theme
- Steam with the 32-bit AMD graphics stack, linux-zen kernel
- btrfs with a snapshot before and after every package update, bootable from
  the boot menu
- Everything is installed from packages bundled on the USB stick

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
