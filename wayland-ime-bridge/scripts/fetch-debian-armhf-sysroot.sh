#!/bin/sh
# armhf counterpart of fetch-debian-arm64-sysroot.sh. Fetches the shared
# <repo>/.sysroot/debian-bookworm-armhf used by scripts/build-linux.sh.
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
exec sh "$script_dir/../../scripts/fetch-debian-sysroot.sh" armhf ${TRIERARCH_GUEST_SYSROOT:+"$TRIERARCH_GUEST_SYSROOT"}
