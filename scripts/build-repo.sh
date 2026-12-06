#!/usr/bin/env bash
# Download every target-system package (and all dependencies) into a local
# pacman repository that ships on the ISO, so installation needs no network.
#
# usage: build-repo.sh <output-dir> [dir-with-built-aur-packages]
set -euo pipefail

here=$(cd "$(dirname "$0")/.." && pwd)
out=$(realpath -m "$1")
aur_dir=${2:-}

mkdir -p "$out"
mapfile -t pkgs < <(grep -vE '^\s*(#|$)' "$here/packages/official.txt")

# Dependencies of the AUR packages that come from the official repositories.
if [[ -n $aur_dir ]]; then
    for f in "$aur_dir"/*.pkg.tar.zst; do
        cp -u "$f" "$out/"
        while read -r dep; do pkgs+=("$dep"); done < <(
            bsdtar -xOf "$f" .PKGINFO | sed -n 's/^depend = //p'
        )
    done
fi

# A throwaway, empty package database makes pacman resolve and download the
# complete dependency closure rather than only what this machine lacks.
db=$(mktemp -d)
chmod 755 "$db" # pacman downloads as the unprivileged "alpm" user
trap 'rm -rf "$db"' EXIT
pacman -Syw --noconfirm --dbpath "$db" --cachedir "$out" "${pkgs[@]}"

rm -f "$out"/crunchyboy.db* "$out"/crunchyboy.files*
repo-add -q "$out/crunchyboy.db.tar.gz" "$out"/*.pkg.tar.zst
echo "repo: $(find "$out" -name '*.pkg.tar.zst' | wc -l) packages, $(du -sh "$out" | cut -f1)"
