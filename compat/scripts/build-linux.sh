#!/usr/bin/env bash
# TRIERARCH_ARCH=arm64|armhf (default arm64).
set -euo pipefail

package_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source_file="$package_dir/src/libtrierarch-udev-compat.c"
guest_toolchain_dir="$package_dir/../scripts"
# shellcheck source=../../scripts/guest-toolchain.sh
. "$guest_toolchain_dir/guest-toolchain.sh"
compiler="$guest_cc"
[[ "$guest_arch" == armhf ]] || compiler="${CC:-gcc}"

command -v "${compiler%% *}" >/dev/null 2>&1 || {
    echo "C compiler not found: ${compiler%% *}" >&2
    exit 1
}

if [[ "$guest_arch" == armhf ]]; then
    target_arch="armhf"
else
    target_machine="$($compiler -dumpmachine 2>/dev/null || uname -m)"
    case "$target_machine" in
        aarch64* | arm64*) target_arch="aarch64" ;;
        arm*) target_arch="armhf" ;;
        x86_64*) target_arch="x86_64" ;;
        *) target_arch="$target_machine" ;;
    esac
fi
out_dir="$package_dir/dist/linux/$target_arch"

mkdir -p "$out_dir"
# shellcheck disable=SC2086 # $compiler is a command line with options
$compiler \
    -shared -fPIC -O2 -Wall -Wextra -Werror \
    -o "$out_dir/libtrierarch-udev-compat.so" \
    "$source_file" \
    -ldl -pthread

echo "Linux guest compatibility library written to $out_dir/libtrierarch-udev-compat.so"
