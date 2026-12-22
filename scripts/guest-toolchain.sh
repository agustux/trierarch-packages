# Guest (glibc) toolchain selection. Source it after setting guest_toolchain_dir
# to this directory.
#
# In:  TRIERARCH_ARCH  arm64 (default) | armhf; falls back to
#                      TRIERARCH_GUEST_ARCH, TRIERARCH_ABI, ABI
#      CC              compiler command, may hold several words
#      TRIERARCH_GUEST_SYSROOT  armhf sysroot override
# Out: guest_arch (arm64|armhf), guest_dist_arch (aarch64|armhf),
#      guest_multiarch, guest_sysroot (armhf only), guest_cc
#
# arm64 uses CC (default cc). armhf w/o CC uses clang --target=arm-linux-gnueabihf,
# lld and the Debian Bookworm armhf sysroot, fetched on demand.

guest_arch_request="${TRIERARCH_ARCH:-${TRIERARCH_GUEST_ARCH:-${TRIERARCH_ABI:-${ABI:-arm64}}}}"
case "$guest_arch_request" in
    arm64 | aarch64 | arm64-v8a) guest_arch=arm64; guest_dist_arch=aarch64; guest_multiarch=aarch64-linux-gnu ;;
    armhf | arm | armv7 | armv7l | armeabi-v7a) guest_arch=armhf; guest_dist_arch=armhf; guest_multiarch=arm-linux-gnueabihf ;;
    *) printf '%s\n' "Unsupported guest architecture: $guest_arch_request" >&2; exit 2 ;;
esac

guest_sysroot=
if [ "$guest_arch" = armhf ]; then
    # One sysroot for all packages: see fetch-debian-sysroot.sh.
    guest_sysroot="${TRIERARCH_GUEST_SYSROOT:-$(CDPATH= cd -- "$guest_toolchain_dir/.." && pwd)/.sysroot/debian-bookworm-armhf}"
    if [ -z "${CC:-}" ]; then
        command -v clang >/dev/null 2>&1 || { printf '%s\n' "clang not found (needed for armhf)" >&2; exit 1; }
        guest_linker=
        if command -v ld.lld >/dev/null 2>&1; then
            guest_linker=-fuse-ld=lld
        else
            ndk="${ANDROID_NDK_HOME:-${ANDROID_NDK_ROOT:-}}"
            [ -n "$ndk" ] || ndk=$(find "${ANDROID_HOME:-$HOME/Android/Sdk}/ndk" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sort -V | tail -1)
            if [ -n "$ndk" ] && [ -x "$ndk/toolchains/llvm/prebuilt/linux-x86_64/bin/ld.lld" ]; then
                guest_linker="--ld-path=$ndk/toolchains/llvm/prebuilt/linux-x86_64/bin/ld.lld"
            fi
        fi
        [ -n "$guest_linker" ] || {
            printf '%s\n' "No ARM linker found: install lld or set CC." >&2
            exit 1
        }
        guest_cc="clang --target=arm-linux-gnueabihf -march=armv7-a -mfpu=vfpv3-d16 -mfloat-abi=hard -mthumb --sysroot=$guest_sysroot $guest_linker"
    else
        guest_cc="$CC"
    fi
    # Fetch the sysroot unless CC uses another toolchain.
    case "$guest_cc" in
        *"$guest_sysroot"*) guest_uses_sysroot=1 ;;
        *) guest_uses_sysroot= ;;
    esac
    if [ -n "$guest_uses_sysroot" ] && [ ! -f "$guest_sysroot/usr/include/wayland-client.h" ]; then
        sh "$guest_toolchain_dir/fetch-debian-sysroot.sh" armhf "$guest_sysroot" >&2
    fi
else
    guest_cc="${CC:-cc}"
fi
