#!/usr/bin/env bash
# Assemble the installer ISO: Arch's stock live-USB profile ("releng") plus
# the CrunchyBoy installer, configuration and offline package repository.
#
# usage: build-iso.sh <package-repo-dir> <work-dir> <output-dir>
set -euo pipefail

here=$(cd "$(dirname "$0")/.." && pwd)
repo=$(realpath "$1") work=$(realpath -m "$2") out=$(realpath -m "$3")

profile=$work/profile
rm -rf "$profile"
mkdir -p "$work" "$out"
cp -r /usr/share/archiso/configs/releng "$profile"

root=$profile/airootfs
cb=$root/opt/crunchyboy
mkdir -p "$cb" "$root/usr/local/bin" "$root/etc/systemd/system/multi-user.target.wants"
cp -r "$repo" "$cb/repo"
cp -r "$here/rootfs" "$here/packages" "$cb/"
cp "$here/installer/chroot-setup" "$cb/"
cp "$here/installer/crunchyboy-install" "$here"/live/crunchyboy-{live,autotest} "$root/usr/local/bin/"
cp "$here/live/crunchyboy-autotest.service" "$root/etc/systemd/system/"
ln -s ../crunchyboy-autotest.service "$root/etc/systemd/system/multi-user.target.wants/"
echo 'crunchyboy-live' >>"$root/root/.zlogin"

# archiso resets file modes unless told otherwise.
perms=''
for f in /usr/local/bin/crunchyboy-{install,live,autotest} /opt/crunchyboy/chroot-setup \
         /opt/crunchyboy/rootfs/usr/local/bin/crunchyboy-rollback; do
    perms+="  [\"$f\"]=\"0:0:755\"\n"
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
