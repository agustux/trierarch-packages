#!/usr/bin/env bash
# Assembles the armeabi-v7a PipeWire runtime from fetch-termux.sh output in the
# arm64 reference bundle layout, and builds the AAudio sink for armv7.
#   build/termux-armeabi-v7a/bundle/libs/*.so
#   build/termux-armeabi-v7a/bundle/wireplumber-share.tar
# Needs patchelf (or pip), cargo w/ armv7-linux-androideabi, libclang, the NDK
# and the reference sink source from fetch.sh.
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="$ROOT_DIR/sources/termux-armeabi-v7a/root"
REFERENCE_DIR="${PIPEWIRE_REFERENCE_SOURCE_DIR:-$ROOT_DIR/sources/pipewire-standalone-aaudio-reference}"
WORK="$ROOT_DIR/build/termux-armeabi-v7a"
BUNDLE="$WORK/bundle"
LIBS="$BUNDLE/libs"
API="${API:-30}"
TARGET="armv7-linux-androideabi"
CLANG_TRIPLE="armv7a-linux-androideabi"

[[ -d "$SRC/lib" ]] || { echo "Run scripts/fetch-termux.sh first" >&2; exit 1; }
SINK_SOURCE="$REFERENCE_DIR/src/bin/localdesktop_pipewire_aaudio_sink.rs"
[[ -f "$SINK_SOURCE" ]] || { echo "Run scripts/fetch.sh first (sink source missing)" >&2; exit 1; }

ndk="${ANDROID_NDK_HOME:-${ANDROID_NDK_ROOT:-}}"
if [[ -z "$ndk" ]]; then
    ndk="$(find "${ANDROID_HOME:-$HOME/Android/Sdk}/ndk" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sort -V | tail -1 || true)"
fi
[[ -d "$ndk" ]] || { echo "Android NDK not found; set ANDROID_NDK_HOME." >&2; exit 1; }
toolchain="$ndk/toolchains/llvm/prebuilt/linux-x86_64"

rm -rf "$WORK"
mkdir -p "$LIBS"

patchelf_bin="$(command -v patchelf || true)"
if [[ -z "$patchelf_bin" ]]; then
    python3 -m venv "$WORK/venv"
    "$WORK/venv/bin/pip" install --quiet "patchelf==0.19.3.0"
    patchelf_bin="$WORK/venv/bin/patchelf"
fi

copy_lib() { # <source> <flat name>
    cp -L "$1" "$LIBS/$2"
    chmod 755 "$LIBS/$2"
}

# Executables are packaged as lib*_exec.so so Android extracts them.
copy_lib "$SRC/bin/pipewire" libpipewire_exec.so
copy_lib "$SRC/bin/pipewire-pulse" libpipewire_pulse_exec.so
copy_lib "$SRC/bin/wireplumber" libwireplumber_exec.so

copy_lib "$SRC/lib/libpipewire-0.3.so" libpipewire-0.3.so
copy_lib "$SRC/lib/libwireplumber-0.5.so" libwireplumber-0.5.so
for module in access adapter client-device client-node link-factory metadata \
    profiler protocol-native protocol-pulse rt session-manager \
    spa-device-factory spa-node-factory; do
    copy_lib "$SRC/lib/pipewire-0.3/libpipewire-module-$module.so" "libpipewire-module-$module.so"
done
for module in "$SRC"/lib/wireplumber-0.5/libwireplumber-module-*.so; do
    copy_lib "$module" "$(basename "$module")"
done
copy_lib "$SRC/lib/spa-0.2/support/libspa-support.so" libspa-support.so
copy_lib "$SRC/lib/spa-0.2/audioconvert/libspa-audioconvert.so" libspa-audioconvert.so
copy_lib "$SRC/lib/spa-0.2/audiomixer/libspa-audiomixer.so" libspa-audiomixer.so

for dependency in libandroid-support.so libffi.so libgio-2.0.so libglib-2.0.so \
    libgmodule-2.0.so libgobject-2.0.so libiconv.so liblua5.4.so libpcre2-8.so libz.so; do
    copy_lib "$SRC/lib/$dependency" "$dependency"
done

# Android's package extractor only ships plain "*.so" names: flatten versioned
# NEEDED entries and SONAMEs (libglib-2.0.so.0 -> libglib-2.0.so).
for file in "$LIBS"/*.so; do
    while IFS= read -r needed; do
        [[ "$needed" == *.so.* ]] || continue
        "$patchelf_bin" --replace-needed "$needed" "${needed%%.so.*}.so" "$file"
    done < <("$patchelf_bin" --print-needed "$file")
    soname="$("$patchelf_bin" --print-soname "$file" 2>/dev/null || true)"
    if [[ "$soname" == *.so.* ]]; then
        "$patchelf_bin" --set-soname "${soname%%.so.*}.so" "$file"
    fi
done

# Every NEEDED entry must resolve inside the bundle or to the Android system.
missing=0
while IFS= read -r file; do
    while IFS= read -r needed; do
        case "$needed" in libc.so|libm.so|libdl.so|liblog.so|libandroid.so|libaaudio.so) continue ;; esac
        [[ -f "$LIBS/$needed" ]] || { echo "Unresolved NEEDED $needed in $(basename "$file")" >&2; missing=1; }
    done < <("$patchelf_bin" --print-needed "$file")
done < <(find "$LIBS" -name '*.so')
[[ "$missing" -eq 0 ]] || exit 1

tar --create --file "$BUNDLE/wireplumber-share.tar" -C "$SRC/share" wireplumber

# ---- AAudio sink -----------------------------------------------------------
# The reference builds the sink inside its app crate; build the one file standalone.
sink_project="$WORK/aaudio-sink"
mkdir -p "$sink_project/src"
cp "$SINK_SOURCE" "$sink_project/src/main.rs"
# Pinned dependency graph (regenerate deliberately w/ `cargo update`).
cp "$ROOT_DIR/scripts/aaudio-sink.Cargo.lock" "$sink_project/Cargo.lock"
cat > "$sink_project/Cargo.toml" <<'TOML'
[package]
name = "trierarch_pipewire_aaudio_sink"
version = "0.0.0"
edition = "2021"

[features]
default = []

[dependencies]
pipewire = { version = "=0.10.0", features = ["v1_0_0"] }
libloading = "0.8"

[profile.release]
strip = true
opt-level = "z"
lto = true
codegen-units = 1
TOML

cc="$toolchain/bin/${CLANG_TRIPLE}${API}-clang"
export CARGO_TARGET_ARMV7_LINUX_ANDROIDEABI_LINKER="$cc"
# 16 KB page-size compatibility, as in the reference script.
export CARGO_TARGET_ARMV7_LINUX_ANDROIDEABI_RUSTFLAGS="-C link-arg=-Wl,-z,max-page-size=16384"
export CC_armv7_linux_androideabi="$cc"
export AR_armv7_linux_androideabi="$toolchain/bin/llvm-ar"
export BINDGEN_EXTRA_CLANG_ARGS="--target=${CLANG_TRIPLE}${API} --sysroot=$toolchain/sysroot -I$SRC/include/pipewire-0.3 -I$SRC/include/spa-0.2"
export SYSTEM_DEPS_LIBPIPEWIRE_NO_PKG_CONFIG=1
export SYSTEM_DEPS_LIBPIPEWIRE_LIB=pipewire-0.3
export SYSTEM_DEPS_LIBPIPEWIRE_SEARCH_NATIVE="$SRC/lib"
export SYSTEM_DEPS_LIBPIPEWIRE_INCLUDE="$SRC/include/pipewire-0.3:$SRC/include/spa-0.2"
export SYSTEM_DEPS_LIBSPA_NO_PKG_CONFIG=1
export SYSTEM_DEPS_LIBSPA_LIB=pipewire-0.3
export SYSTEM_DEPS_LIBSPA_SEARCH_NATIVE="$SRC/lib"
export SYSTEM_DEPS_LIBSPA_INCLUDE="$SRC/include/spa-0.2"

cargo build --locked --manifest-path "$sink_project/Cargo.toml" --release --target "$TARGET"
cp "$sink_project/target/$TARGET/release/trierarch_pipewire_aaudio_sink" \
    "$LIBS/liblocaldesktop_pipewire_aaudio_sink.so"

echo "Assembled armeabi-v7a PipeWire bundle at $BUNDLE"
