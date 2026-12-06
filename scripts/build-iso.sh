#!/usr/bin/env bash
# Assemble the installer ISO: Arch's stock live-USB profile ("releng") plus
# the CrunchyBoy installer, configuration and offline package repository.
#
# usage: build-iso.sh <package-repo-dir> <work-dir> <output-dir> [system-image.sfs]
#
# With a system image (from build-image.sh) the ISO carries that instead of
# the package repository, and the installer unpacks it.
set -euo pipefail

here=$(cd "$(dirname "$0")/.." && pwd)
repo=$(realpath "$1") work=$(realpath -m "$2") out=$(realpath -m "$3")
image=${4:+$(realpath "$4")}

profile=$work/profile
rm -rf "$profile"
mkdir -p "$work" "$out"
cp -R /usr/share/archiso/configs/releng "$profile"

root=$profile/airootfs
cb=$root/opt/crunchyboy
mkdir -p "$cb" "$root/usr/local/bin"
if [[ -n $image ]]; then
    cp "$image" "$cb/system.sfs"
else
    cp -R "$repo" "$cb/repo"
    cp -R "$here/rootfs" "$here/packages" "$cb/"
fi
cp "$here/installer/chroot-setup" "$here/installer/install-packages" "$cb/"
cp "$here/installer/crunchyboy-install" "$here/live/crunchyboy-live" \
   "$here/rootfs/usr/local/bin/crunchyboy-hwcheck" "$root/usr/local/bin/"
(cd "$cb" && find . -type f ! -name SHA256SUMS -print0 | sort -z | xargs -0 sha256sum >SHA256SUMS)
echo 'crunchyboy-live' >>"$root/root/.zlogin"

# A quiet boot: no kernel or service chatter over the installer screen, and
# no doomed attempt to build a shutdown image on the read-only live system.
grep -rlZ 'archisosearchuuid=' "$profile/efiboot" "$profile/syslinux" "$profile/grub" |
    xargs -0 sed -i 's/archisosearchuuid=%ARCHISO_UUID%/& quiet/'
mkdir -p "$root/etc/systemd/system"
ln -sf /dev/null "$root/etc/systemd/system/mkinitcpio-generate-shutdown-ramfs.service"

# archiso resets file modes unless told otherwise.
perms=''
for f in /usr/local/bin/crunchyboy-{install,live,hwcheck} /opt/crunchyboy/{chroot-setup,install-packages}; do
    perms+="  [\"$f\"]=\"0:0:755\"\n"
done
[[ -n $image ]] || for f in "$here"/rootfs/usr/local/bin/*; do
    perms+="  [\"/opt/crunchyboy/rootfs/usr/local/bin/${f##*/}\"]=\"0:0:755\"\n"
done
sed -i -e 's/^iso_name=.*/iso_name="crunchyboy"/' \
       -e "s/^iso_label=.*/iso_label=\"CRUNCHYBOY_$(date +%Y%m)\"/" \
       -e 's/^iso_application=.*/iso_application="CrunchyBoy installer"/' \
       -e "s|^file_permissions=(|file_permissions=(\n$perms|" \
       "$profile/profiledef.sh"
# The bundled packages are already compressed; a light, fast squashfs setting
# saves many minutes of build time for almost no size difference.
sed -i "/^airootfs_image_tool_options=/c airootfs_image_tool_options=('-comp' 'zstd' '-Xcompression-level' '3' '-b' '1M')" \
    "$profile/profiledef.sh"

mkarchiso -v -w "$work/mkarchiso" -o "$out" "$profile"
ls -lh "$out"
