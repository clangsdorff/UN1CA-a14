#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later

# [
source "$SRC_DIR/scripts/utils/log_utils.sh" || exit 1

TOOLS=(
    "aapt2" "apktool" "avbtool" "e2fsdroid" "fec" "img2simg" "lpdump" "lpmake" "lpunpack"
    "debugfs" "mkbootfs" "mkbootimg" "mke2fs" "mkfs.erofs" "mkuserimg_mke2fs" "signapk" "tune2fs"
    "unpack_bootimg" "zipalign"
    "gki/generate_gki_certificate.py" "img2sdat" "../ota_metadata.proto" "../venv/bin/samloader"
)

# <file under the MacPorts prefix>:<port>
PORTS=(
    "bin/bash:bash" "libexec/gnubin/stat:coreutils" "libexec/gnubin/find:findutils"
    "libexec/gnubin/grep:grep" "libexec/gnubin/sed:gsed" "libexec/gnubin/awk:gawk"
    "libexec/gnubin/cpio:cpio" "bin/rsync:rsync" "bin/7zz:7zip" "bin/brotli:brotli"
    "bin/lz4:lz4" "bin/zstd:zstd" "bin/jq:jq"
    "bin/protoc:protobuf3-cpp" "bin/mkfs.erofs:erofs-utils"
    "bin/simg2img:simg2img" "libexec/apktool-cli.jar:apktool"
    "lib/libarchive.13.dylib:libarchive" "lib/libcom_err.1.1.dylib:libcomerr"
    "lib/libintl.8.dylib:gettext-runtime"
)

# e2fsprogs needs ossp-uuid, which conflicts with the libuuid port used by erofs-utils
ARCHIVES=("e2fsprogs/e2fsprogs-1.47.4_0" "ossp-uuid/ossp-uuid-1.6.2_13+perl5_34")

CHECK_PORTS()
{
    local MISSING=()
    for p in "${PORTS[@]}"; do
        [ -e "$MACPORTS_PREFIX/${p%%:*}" ] || MISSING+=("${p##*:}")
    done
    java -version &> /dev/null || MISSING+=("openjdk21")

    if [ "${#MISSING[@]}" -ne 0 ]; then
        LOGE "Missing ports, install them with: sudo port install ${MISSING[*]}"
        return 1
    fi
}

CHECK_TOOLS()
{
    for t in "${TOOLS[@]}"; do
        [ -e "$TOOLS_DIR/bin/$t" ] || return 1
    done
}

# FETCH_AOSP_FILE <project> <submodule> <file> <output>
# Downloads a single file at the revision pinned by the android-tools submodule.
FETCH_AOSP_FILE()
{
    local REVISION
    REVISION="$(git -C "$SRC_DIR/external/android-tools" ls-tree HEAD "vendor/$2" | cut -f 1 | cut -d " " -f 3)"

    mkdir -p "$(dirname "$4")"
    curl -sSfL --retry 3 "https://android.googlesource.com/$1/+/$REVISION/$3?format=TEXT" | base64 -d > "$4.tmp" && \
        chmod 755 "$4.tmp" && mv -f "$4.tmp" "$4"
}

FIND_BUILD_TOOLS()
{
    local SDK
    for SDK in "$ANDROID_HOME" "$ANDROID_SDK_ROOT" "$HOME/Library/Android/sdk"; do
        [ -d "$SDK/build-tools" ] || continue
        find "$SDK/build-tools" -mindepth 2 -maxdepth 2 -name "zipalign" -exec dirname {} \; | sort -V | tail -n 1
        return 0
    done
}
# Installs the MacPorts archives in ARCHIVES under $TOOLS_DIR/ports, outside of the MacPorts registry.
INSTALL_ARCHIVES()
{
    local DIR="$TOOLS_DIR/ports"
    local ARCHIVE
    local URL

    rm -rf "$DIR"
    mkdir -p "$DIR"
    for a in "${ARCHIVES[@]}"; do
        ARCHIVE="$DIR/${a##*/}.tbz2"
        URL="https://packages.macports.org/$a.darwin_$(uname -r | cut -d "." -f 1).$(uname -m).tbz2"

        if ! curl -sSfL --retry 3 -o "$ARCHIVE" "$URL" || ! curl -sSfL --retry 3 -o "$ARCHIVE.rmd160" "$URL.rmd160"; then
            LOGE "Failed to download $URL, check ARCHIVES in external/macos/make.sh"
            return 1
        fi
        if ! openssl dgst -ripemd160 -verify "$MACPORTS_PREFIX/share/macports/macports-pubkey.pem" \
                -signature "$ARCHIVE.rmd160" "$ARCHIVE" > /dev/null; then
            LOGE "Signature not valid: $URL"
            return 1
        fi
        tar xf "$ARCHIVE" -C "$DIR" --strip-components 3 "./opt/local/*"
        rm -f "$ARCHIVE" "$ARCHIVE.rmd160"
    done

    for f in "$DIR/lib/"*.dylib "$DIR/sbin/"{debugfs,e2fsck,mke2fs,resize2fs,tune2fs}; do
        [ -L "$f" ] && continue
        chmod u+w "$f"
        for l in $(otool -L "$f" | sed -n "s|^\t/opt/local/lib/\([^ ]*\) .*|\1|p"); do
            [ ! -e "$DIR/lib/$l" ] || install_name_tool -change "/opt/local/lib/$l" "$DIR/lib/$l" "$f" 2> /dev/null
        done
        codesign -f -s - "$f" 2> /dev/null
        [[ "$f" == *".dylib" ]] || ln -sf "$f" "$TOOLS_DIR/bin/${f##*/}"
    done
}
# ]

if [[ "$1" == "--check-tools" ]]; then
    CHECK_PORTS && CHECK_TOOLS
    exit $?
elif [ "$1" ]; then
    echo "Usage: build_dependencies" >&2
    echo "This script does not accept any arguments." >&2
    exit 1
fi

set -eo pipefail

CHECK_PORTS

BUILD_TOOLS="$(FIND_BUILD_TOOLS)"
if [ ! "$BUILD_TOOLS" ]; then
    LOGE "Android SDK build-tools not found, install them or set ANDROID_HOME"
    exit 1
fi

mkdir -p "$TOOLS_DIR/bin"

LOG "- Fetching submodules..."
git -C "$SRC_DIR" submodule --quiet update --init --depth 1 external/android-tools external/img2sdat external/samloader

LOG "- Fetching AOSP scripts..."
FETCH_AOSP_FILE "platform/external/avb" "avb" "avbtool.py" "$TOOLS_DIR/bin/avbtool"
FETCH_AOSP_FILE "platform/system/tools/mkbootimg" "mkbootimg" "mkbootimg.py" "$TOOLS_DIR/bin/mkbootimg"
FETCH_AOSP_FILE "platform/system/tools/mkbootimg" "mkbootimg" "unpack_bootimg.py" "$TOOLS_DIR/bin/unpack_bootimg"
FETCH_AOSP_FILE "platform/system/tools/mkbootimg" "mkbootimg" "gki/generate_gki_certificate.py" \
    "$TOOLS_DIR/bin/gki/generate_gki_certificate.py"
FETCH_AOSP_FILE "platform/build" "build" "tools/releasetools/ota_metadata.proto" "$TOOLS_DIR/ota_metadata.proto"

LOG "- Installing e2fsprogs..."
INSTALL_ARCHIVES

LOG "- Installing tools..."
for t in aapt2 apktool e2fsdroid fec img2simg mkbootfs mkfs.erofs signapk; do
    ln -sf "$SRC_DIR/external/macos/$t" "$TOOLS_DIR/bin/$t"
done
for t in lpdump lpmake lpunpack; do
    ln -sf "$SRC_DIR/external/macos/lptools" "$TOOLS_DIR/bin/$t"
done
ln -sf "$BUILD_TOOLS/zipalign" "$TOOLS_DIR/bin/zipalign"
unzip -o -q -j "$MACPORTS_PREFIX/libexec/apktool-cli.jar" "prebuilt/macosx/aapt2" -d "$TOOLS_DIR"
chmod 755 "$TOOLS_DIR/aapt2"
cp -a "$SRC_DIR/external/ext4_utils/"* "$TOOLS_DIR/bin"
ln -sf "mkuserimg_mke2fs.py" "$TOOLS_DIR/bin/mkuserimg_mke2fs"
find "$SRC_DIR/external/img2sdat" -maxdepth 1 -type f -perm -100 -exec cp -a {} "$TOOLS_DIR/bin" \;

LOG "- Installing samloader..."
python3 -m venv "$TOOLS_DIR/venv"
"$TOOLS_DIR/venv/bin/pip3" install --quiet --disable-pip-version-check "$SRC_DIR/external/samloader"
