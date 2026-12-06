#!/usr/bin/env bash
# Build the pre-built system image: install and configure the whole system
# once, here, then pack it so the installer only has to unpack it.
# Must run as root (it mounts and chroots).
#
# usage: build-image.sh <package-repo-dir> <work-dir> <output.sfs>
set -euo pipefail

here=$(cd "$(dirname "$0")/.." && pwd)
repo=$(realpath "$1") work=$(realpath -m "$2") out=$(realpath -m "$3")

root=$work/image-root
stage=$work/image-stage
if mountpoint -q "$root"; then umount -R -l "$root"; fi
rm -rf "$root" "$stage"
mkdir -p "$root" "$stage" "$(dirname "$out")"
mount --bind "$root" "$root" # pacstrap and arch-chroot want a mount point
trap 'umount -R "$root" 2>/dev/null || true' EXIT

# Same inputs, same steps and same order as a package-by-package install.
ln -s "$repo" "$stage/repo"
cp -R "$here/packages" "$stage/"
install -Dm644 "$here/rootfs/etc/mkinitcpio.conf.d/crunchyboy.conf" -t "$root/etc/mkinitcpio.conf.d/"
install -Dm644 "$here/rootfs/etc/vconsole.conf" -t "$root/etc/"
"$here/installer/install-packages" "$stage" "$root"
cp -a --no-preserve=ownership "$here/rootfs/." "$root/"
chmod 755 "$root"/usr/local/bin/*
install -m755 "$here/installer/chroot-setup" "$root/root/chroot-setup"
HOSTNAME=crunchyboy TIMEZONE=America/New_York arch-chroot "$root" /root/chroot-setup image
rm "$root/root/chroot-setup"

# Nothing that must be unique to one install may ship in the image: the
# package-signing key and machine ID are created at install time, and the
# boot images are rebuilt there for the hardware they will run on.
rm -rf "$root/etc/pacman.d/gnupg" "$root"/boot/initramfs-*.img "$root"/var/cache/pacman/pkg/* \
       "$root"/var/log/* "$root"/var/lib/pacman/sync/*
: >"$root/etc/machine-id"
# Key-management helpers started inside the chroot can outlive it.
for p in /proc/[0-9]*; do
    [[ $(readlink "$p/root" 2>/dev/null) == "$root" ]] && kill "${p#/proc/}" 2>/dev/null
done
sleep 1
umount -R "$root"
trap - EXIT

rm -f "$out"
mksquashfs "$root" "$out" -comp zstd -Xcompression-level 10 -b 1M -noappend -no-progress
rm -rf "$root" "$stage"
echo "image: $(du -h "$out" | cut -f1)"
