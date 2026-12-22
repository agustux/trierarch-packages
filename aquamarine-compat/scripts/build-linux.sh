#!/bin/sh
# Builds the guest (glibc) aquamarine-compat libraries.
#   TRIERARCH_ARCH=arm64|armhf (default arm64), CC=<compiler command>
#   arm64: dist/linux/aarch64/   armhf: dist/linux/armhf/
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
package_dir=$(CDPATH= cd -- "$script_dir/.." && pwd)
guest_toolchain_dir="$package_dir/../scripts"
. "$guest_toolchain_dir/guest-toolchain.sh"

cc="$guest_cc"
if [ "$guest_arch" = arm64 ] && [ -z "${CC:-}" ]; then
    cc=aarch64-linux-gnu-gcc
fi

make -C "$package_dir" DIST_ARCH="$guest_dist_arch" CC="$cc" all
