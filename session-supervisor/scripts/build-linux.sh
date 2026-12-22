#!/bin/sh
# TRIERARCH_ARCH=arm64|armhf (default arm64). armhf output: dist/linux/armhf/.
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
project_dir=$(CDPATH= cd -- "$script_dir/.." && pwd)
build_dir="$project_dir/build"
dist_dir="$project_dir/dist"
guest_toolchain_dir="$project_dir/../scripts"
. "$guest_toolchain_dir/guest-toolchain.sh"
[ "$guest_arch" = armhf ] && dist_dir="$dist_dir/linux/armhf"

mkdir -p "$build_dir" "$dist_dir"
# shellcheck disable=SC2086 # guest_cc is a cmd line with options
$guest_cc -std=c11 -Wall -Wextra -Werror \
  "$project_dir/src/main.c" \
  -o "$dist_dir/trierarch-session-supervisor"
