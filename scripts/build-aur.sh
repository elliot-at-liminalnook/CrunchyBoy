#!/usr/bin/env bash
# Build the AUR packages listed in packages/aur.txt, each at the exact commit
# recorded there. Must run as a normal user (makepkg refuses root).
#
# usage: build-aur.sh <output-dir>
set -euo pipefail

here=$(cd "$(dirname "$0")/.." && pwd)
out=$(realpath -m "$1")
mkdir -p "$out"
work=$(mktemp -d)

# 1Password signs its releases; the PKGBUILD pins the key fingerprint, we
# only need the key itself, from 1Password's own server.
curl -fsSL https://downloads.1password.com/linux/keys/1password.asc | gpg --import

while read -r name commit; do
    git clone -q "https://aur.archlinux.org/$name.git" "$work/$name"
    git -C "$work/$name" -c advice.detachedHead=false checkout -q "$commit"
    # -d: these are repackaged vendor binaries with no build step, so their
    # runtime dependencies are not needed here (the installer resolves them).
    (cd "$work/$name" && PKGDEST=$out PKGEXT=.pkg.tar.zst makepkg -d --noconfirm)
done < <(grep -vE '^\s*(#|$)' "$here/packages/aur.txt")
ls -1 "$out"
