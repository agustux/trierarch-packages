#!/bin/sh
# TRIERARCH_ARCH=arm64|armhf (default arm64). armhf output: dist/linux/armhf/.
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
project_dir=$(CDPATH= cd -- "$script_dir/.." && pwd)
dist_dir="$project_dir/dist"
guest_toolchain_dir="$project_dir/../scripts"
. "$guest_toolchain_dir/guest-toolchain.sh"
[ "$guest_arch" = armhf ] && dist_dir="$dist_dir/linux/armhf"

mkdir -p "$dist_dir"
# shellcheck disable=SC2086 # guest_cc is a command line with options
$guest_cc -std=c11 -Wall -Wextra -Werror \
  -I"$project_dir/include" \
  "$project_dir/src/main.c" \
  -o "$dist_dir/trierarch-dmabuf-device-report"
