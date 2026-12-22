#!/bin/sh
# Fetches a Debian Bookworm sysroot (glibc, libgcc, Wayland, GBM) for guest builds.
#
#   fetch-debian-sysroot.sh <armhf|arm64> [dest]
#
# Default destination: <repo>/.sysroot/debian-bookworm-<arch>. Packages are
# resolved from the Bookworm Packages index, checked against its SHA256 and
# unpacked with ar and tar. .deb files are cached in <repo>/.sysroot-cache/<arch>.
# The index is trusted through HTTPS only (no GPG check).
# TRIERARCH_SYSROOT_PACKAGES replaces the package list.
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_dir=$(CDPATH= cd -- "$script_dir/.." && pwd)
arch="${1:-}"
case "$arch" in
    armhf | arm64) ;;
    *) printf '%s\n' "usage: $0 <armhf|arm64> [destination]" >&2; exit 2 ;;
esac
destination="${2:-$repo_dir/.sysroot/debian-bookworm-$arch}"
cache="$repo_dir/.sysroot-cache/$arch"
mirror="${TRIERARCH_DEBIAN_MIRROR:-https://deb.debian.org/debian}"
suite=bookworm

case "$arch" in
    armhf) multiarch=arm-linux-gnueabihf ;;
    arm64) multiarch=aarch64-linux-gnu ;;
esac

packages="${TRIERARCH_SYSROOT_PACKAGES:-libc6 libc6-dev linux-libc-dev libgcc-12-dev libgcc-s1 gcc-12-base \
libwayland-dev libwayland-client0 libwayland-server0 libffi8 libgbm-dev}"

for tool in curl ar tar xz awk sha256sum; do
    command -v "$tool" >/dev/null 2>&1 || { printf '%s\n' "$tool is required." >&2; exit 127; }
done

stamp="$destination/.trierarch-sysroot-stamp"
wanted="$suite $arch $packages"
if [ -f "$stamp" ] && [ "$(cat "$stamp")" = "$wanted" ] &&
    [ -f "$destination/usr/include/wayland-client.h" ]; then
    printf '%s\n' "Debian $suite $arch sysroot already prepared at $destination"
    exit 0
fi

mkdir -p "$cache" "$destination"
index="$cache/Packages"
# Refresh the index daily: point releases remove old .deb files.
if [ ! -s "$index" ] || [ -z "$(find "$index" -mtime -1 2>/dev/null)" ]; then
    curl --proto '=https' --fail --silent --show-error --location --retry 3 \
        --output "$index.xz.tmp" "$mirror/dists/$suite/main/binary-$arch/Packages.xz"
    xz -dc "$index.xz.tmp" > "$index.tmp"
    rm -f "$index.xz.tmp"
    mv "$index.tmp" "$index"
fi

unpack() {
    deb="$1"
    work=$(mktemp -d)
    (cd "$work" && ar x "$deb")
    data=$(ls "$work"/data.tar.* | head -n 1)
    case "$data" in
        *.xz) tar -xJf "$data" -C "$destination" ;;
        *.gz) tar -xzf "$data" -C "$destination" ;;
        *.zst) tar --zstd -xf "$data" -C "$destination" ;;
        *) printf '%s\n' "Unsupported package payload: $data" >&2; rm -rf "$work"; exit 1 ;;
    esac
    rm -rf "$work"
}

for package in $packages; do
    entry=$(awk -v name="$package" '
        $1 == "Package:" { if (current == name && path != "") exit; current = $2; path = ""; sha = "" }
        current == name && $1 == "Filename:" { path = $2 }
        current == name && $1 == "SHA256:" { sha = $2 }
        END { if (current == name && path != "" && sha != "") print path, sha }
    ' "$index")
    path=${entry% *}
    sha256=${entry#* }
    [ -n "$entry" ] || { printf '%s\n' "Package $package not found in $suite/$arch index" >&2; exit 1; }
    case "$path" in
        pool/*.deb) ;;
        *) printf '%s\n' "Unexpected Filename for $package: $path" >&2; exit 1 ;;
    esac
    archive="$cache/$(basename "$path")"
    if [ ! -f "$archive" ] || ! printf '%s  %s\n' "$sha256" "$archive" | sha256sum -c --status; then
        curl --proto '=https' --fail --silent --show-error --location --retry 3 \
            --output "$archive.tmp" "$mirror/$path"
        printf '%s  %s\n' "$sha256" "$archive.tmp" | sha256sum -c --status || {
            rm -f "$archive.tmp"
            printf '%s\n' "SHA256 mismatch for $path" >&2
            exit 1
        }
        mv "$archive.tmp" "$archive"
    fi
    unpack "$archive"
done

test -f "$destination/usr/include/wayland-client.h"
test -f "$destination/usr/lib/$multiarch/libwayland-client.so"
printf '%s\n' "$wanted" > "$stamp"
printf '%s\n' "Prepared Debian $suite $arch sysroot at $destination"
