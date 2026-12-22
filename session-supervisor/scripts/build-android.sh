#!/usr/bin/env bash
# build-android.sh [arm64-v8a|armeabi-v7a]. armv7 output: dist/android/armeabi-v7a/.
set -euo pipefail
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
project_dir="$(cd "$script_dir/.." && pwd)"
ndk="${ANDROID_NDK_HOME:-${ANDROID_NDK_ROOT:-}}"
if [[ -z "$ndk" ]]; then
    ndk="$(find "${ANDROID_HOME:-$HOME/Android/Sdk}/ndk" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sort -V | tail -1)"
fi
[[ -d "$ndk" ]] || { echo "Android NDK not found" >&2; exit 1; }
requested_abi="${1:-${TRIERARCH_ARCH:-${TRIERARCH_ABI:-${ABI:-arm64}}}}"
case "$requested_abi" in
    arm64 | aarch64 | arm64-v8a)
        triple="aarch64-linux-android24"
        output="$project_dir/dist/trierarch-droidspaces-supervisor"
        ;;
    armhf | arm | armv7 | armv7l | armeabi-v7a)
        triple="armv7a-linux-androideabi24"
        output="$project_dir/dist/android/armeabi-v7a/trierarch-droidspaces-supervisor"
        ;;
    *) echo "Unsupported ABI: $requested_abi" >&2; exit 2 ;;
esac
clang="$ndk/toolchains/llvm/prebuilt/linux-x86_64/bin/$triple-clang"
[[ -x "$clang" ]] || { echo "NDK clang not found: $clang" >&2; exit 1; }
mkdir -p "$(dirname "$output")"
"$clang" -std=c11 -O2 -Wall -Wextra -Werror \
    "$project_dir/src/main.c" \
    -o "$output"
