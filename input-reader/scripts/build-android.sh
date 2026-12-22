#!/usr/bin/env bash
set -euo pipefail
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
project_dir="$(cd "$script_dir/.." && pwd)"
ndk="${ANDROID_NDK_HOME:-${ANDROID_NDK_ROOT:-}}"
if [[ -z "$ndk" ]]; then
    ndk="$(find "${ANDROID_HOME:-$HOME/Android/Sdk}/ndk" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sort -V | tail -1)"
fi
[[ -d "$ndk" ]] || { echo "Android NDK not found" >&2; exit 1; }
abi="${1:-${ABI:-arm64-v8a}}"
case "$abi" in
    arm64-v8a) triple="aarch64-linux-android24" ;;
    armeabi-v7a) triple="armv7a-linux-androideabi24" ;;
    *) echo "Unsupported ABI: $abi" >&2; exit 1 ;;
esac
clang="$ndk/toolchains/llvm/prebuilt/linux-x86_64/bin/${triple}-clang"
[[ -x "$clang" ]] || { echo "NDK clang not found: $clang" >&2; exit 1; }
mkdir -p "$project_dir/dist/android/$abi"
"$clang" -std=c11 -O2 -Wall -Wextra -Werror -pthread \
    "$project_dir/src/main.c" \
    -o "$project_dir/dist/android/$abi/trierarch-input-reader"
