#!/usr/bin/env bash
# Full build inside an Arch Linux container: AUR packages, offline package
# repository, ISO. Run as root with the repository mounted at /work.
#
# usage: ci-build.sh <build-dir>
set -euo pipefail

here=$(cd "$(dirname "$0")/.." && pwd)
build=$(realpath -m "$1")
mkdir -p "$build"

# The container image ships without a usable signing keyring.
pacman-key --init
pacman-key --populate archlinux

grep -q '^\[multilib\]' /etc/pacman.conf ||
    printf '[multilib]\nInclude = /etc/pacman.d/mirrorlist\n' >>/etc/pacman.conf
pacman -Syu --noconfirm --needed archiso base-devel git rust squashfs-tools arch-install-scripts

id builder &>/dev/null || useradd -m builder
install -d -o builder "$build/aur"
runuser -u builder -- "$here/scripts/build-aur.sh" "$build/aur"

"$here/scripts/build-repo.sh" "$build/repo" "$build/aur"
"$here/scripts/security-report.sh" "$build/repo" "$build/aur" "$build/security"
# Install the system once, here, so the installer only has to unpack it.
"$here/scripts/build-image.sh" "$build/repo" "$build/work" "$build/system.sfs"
"$here/scripts/build-iso.sh" "$build/repo" "$build/work" "$build/out" "$build/system.sfs"
rm -f "$build/system.sfs"
rm -rf "$build/work"
(cd "$build/out" && sha256sum ./*.iso >SHA256SUMS)
