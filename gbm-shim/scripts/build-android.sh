#!/usr/bin/env bash
# Guest (glibc) library despite the name. TRIERARCH_ARCH=arm64|armhf (default arm64).
set -euo pipefail

package_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
guest_toolchain_dir="$package_dir/../scripts"
# shellcheck source=../../scripts/guest-toolchain.sh
. "$guest_toolchain_dir/guest-toolchain.sh"

if [[ "$guest_arch" == armhf ]]; then
    output_dir="$package_dir/dist/android/armeabi-v7a"
else
    output_dir="$package_dir/dist/android/arm64-v8a"
fi

mkdir -p "$output_dir"
# shellcheck disable=SC2086 # $guest_cc is a command line with options
$guest_cc ${CFLAGS:--O2 -fPIC -Wall -Wextra} -shared \
    -o "$output_dir/libgbm-shim.so" "$package_dir/gbm_shim.c" -ldl
if [[ "$guest_arch" == armhf ]]; then
    mkdir -p "$package_dir/dist/linux/armhf"
    cp "$output_dir/libgbm-shim.so" "$package_dir/dist/linux/armhf/libgbm-shim.so"
fi
echo "Guest GBM shim written to $output_dir"
