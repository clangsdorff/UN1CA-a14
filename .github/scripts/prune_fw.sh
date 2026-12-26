#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Drops what make_rom never reads from an extracted firmware, so it fits in the cache.
set -euo pipefail

SRC_DIR="$(cd "$(dirname "$0")/../.." && pwd)"

# Every app folder named by a build script
apps()
{
    cd "$SRC_DIR"
    grep -rhoIE --exclude=debloat.sh 'app/[A-Za-z0-9_.+-]+' platform scripts target unica | cut -d "/" -f 2 | LC_ALL=C sort -u
}

# keep <folder> <name>...
keep()
{
    local DIR="$1"; shift
    local ARGS=()
    local n
    for n in "$@"; do
        ARGS+=(! -name "$n")
    done
    if [ -d "$DIR" ]; then
        find "$DIR" -mindepth 1 -maxdepth 1 "${ARGS[@]}" -exec rm -rf {} +
    fi
}

case "${1:-}" in
    "apps")
        apps
        ;;
    "source")
        keep "${2:?}/vendor" "etc" "saiv" "build.prop"
        rm -rf "$2/kernel" "$2/vendor_dlkm"
        ;;
    "target")
        keep "${2:?}/product" "etc"
        APPS=()
        while IFS= read -r a; do
            APPS+=("$a")
        done < <(apps)
        keep "$2/system/system/app" "${APPS[@]}"
        keep "$2/system/system/priv-app" "${APPS[@]}"
        ;;
    *)
        echo "Usage: prune_fw.sh apps|source <dir>|target <dir>" >&2
        exit 1
        ;;
esac
