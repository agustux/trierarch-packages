#!/usr/bin/env bash
# Fetches the pinned Termux "arm" packages for the armeabi-v7a PipeWire runtime.
# The reference source has no 32-bit bundle; build-termux-bundle.sh assembles one.
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
DEST="$ROOT_DIR/sources/termux-armeabi-v7a"
BASE_URL="https://packages.termux.dev/apt/termux-main/pool/main"

# name|pool path|sha256
PACKAGES=(
    "pipewire|p/pipewire/pipewire_1.4.9-3_arm.deb|3204f6d5049386b7428d4fb16a2eb63a93c8b92d2c82b10950e6b0ed65acf0a4"
    "glib|g/glib/glib_2.90.3_arm.deb|29f57db35ed7a0fcced372382a831970480da776f1a83a62b9e8537dae6d2b50"
    "libffi|libf/libffi/libffi_3.8.3_arm.deb|c1a1bf4fc6e4bc1423f04cccc0d88d2b21d8f96b8b2669288caa3ac0a9a0e2db"
    "libiconv|libi/libiconv/libiconv_1.19.1_arm.deb|d0c21741ba47c89d8a86c23cf434376b116d4c0c27834cf35cbe4e35f7523132"
    "libandroid-support|liba/libandroid-support/libandroid-support_29-1_arm.deb|67150f1cb050d4852cb21d2b138676c68920b2ec7f059795b287b75cf2cf6cb6"
    "lua54|l/lua54/lua54_5.4.9_arm.deb|9bda7fdfc4cd542b31ea8c008db5662c5ddcc44b4696bc0d049150eabe94442c"
    "pcre2|p/pcre2/pcre2_10.50_arm.deb|393992af65b4837ce4e49982936e6a9d23d091747fda0e2eac6e13b8b9d496f1"
    "zlib|z/zlib/zlib_1.4_arm.deb|a04f6ce4f36749b49a7ee0432e6fe3f235bdde95ed53f6b9f86138d58fbdc816"
)

for tool in ar curl sha256sum tar; do
    command -v "$tool" >/dev/null 2>&1 || { echo "Missing required tool: $tool" >&2; exit 1; }
done
[[ ! -e "$DEST" ]] || {
    echo "Refusing to overwrite existing sources: $DEST" >&2
    exit 1
}

work_dir="$(mktemp -d)"
trap 'rm -rf "$work_dir"' EXIT
mkdir -p "$DEST/archives" "$DEST/root"

for entry in "${PACKAGES[@]}"; do
    IFS='|' read -r name path sha256 <<< "$entry"
    archive="$DEST/archives/$name.deb"
    curl --fail --location --retry 2 --output "$archive" "$BASE_URL/$path"
    printf '%s  %s\n' "$sha256" "$archive" | sha256sum --check --status || {
        echo "Checksum mismatch for $name" >&2
        exit 1
    }
    rm -rf "$work_dir/pkg"
    mkdir -p "$work_dir/pkg"
    (cd "$work_dir/pkg" && ar x "$archive" && tar --extract --file data.tar.* )
    cp -a "$work_dir/pkg/data/data/com.termux/files/usr/." "$DEST/root/"
done

echo "Prepared Termux armeabi-v7a packages at $DEST"
