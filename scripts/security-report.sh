#!/usr/bin/env bash
# Security checks on what is about to go onto the ISO. Run as root in the
# Arch build container, after the package repository has been built.
#
#   advisories.txt  open Arch security advisories affecting the exact package
#                   versions being shipped (report only: a rolling distro
#                   nearly always has a few awaiting upstream fixes)
#   malware.txt     ClamAV scan of the vendor binaries repackaged from the AUR
#                   (fails the build on a detection)
#   packages.tsv    name, version and SHA-256 of every package, for diffing
#                   one build against another
#
# usage: security-report.sh <package-repo-dir> <aur-packages-dir> <output-dir>
set -euo pipefail

repo=$(realpath "$1") aur=$(realpath "$2") out=$(realpath -m "$3")
mkdir -p "$out"
pacman -S --noconfirm --needed arch-audit clamav >/dev/null

# --- package manifest
for f in "$repo"/*.pkg.tar.zst; do
    info=$(bsdtar -xOf "$f" .PKGINFO)
    printf '%s\t%s\t%s\n' "$(sed -n 's/^pkgname = //p' <<<"$info")" \
        "$(sed -n 's/^pkgver = //p' <<<"$info")" "$(sha256sum "$f" | cut -d' ' -f1)"
done | sort >"$out/packages.tsv"

# --- advisories: register the shipped versions in a scratch package database
# (no files are installed) and let arch-audit compare it to Arch's tracker.
scratch=$(mktemp -d)
mkdir -p "$scratch/var/lib/pacman"
pacman -U --dbonly -dd --noconfirm --root "$scratch" --dbpath "$scratch/var/lib/pacman" \
    "$repo"/*.pkg.tar.zst >/dev/null
arch-audit --dbpath "$scratch/var/lib/pacman" --color never --show-cve >"$out/advisories.txt" 2>&1 || true
rm -rf "$scratch"

# --- malware scan of the repackaged vendor binaries
freshclam --quiet
unpacked=$(mktemp -d)
for f in "$aur"/*.pkg.tar.zst; do
    mkdir "$unpacked/$(basename "$f" .pkg.tar.zst)"
    bsdtar -xf "$f" -C "$unpacked/$(basename "$f" .pkg.tar.zst)"
done
status=0
clamscan --recursive --infected --no-summary "$unpacked" >"$out/malware.txt" 2>&1 || status=$?
rm -rf "$unpacked"
# clamscan: 0 = clean, 1 = something found, 2 = scan error
if ((status == 0)); then echo "clean: $(find "$aur" -name '*.pkg.tar.zst' | wc -l) AUR packages scanned" >>"$out/malware.txt"; fi

echo "packages: $(wc -l <"$out/packages.tsv")"
echo "advisories: $(grep -c . "$out/advisories.txt" || true) lines"
cat "$out/malware.txt"
exit "$status"
