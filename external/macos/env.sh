# SPDX-License-Identifier: GPL-3.0-or-later
# macOS compatibility layer, sourced by buildenv.sh and external/macos/make.sh

export MACPORTS_PREFIX="${MACPORTS_PREFIX:-/opt/local}"

UNICA_PATH="$TOOLS_DIR/bin:$MACPORTS_PREFIX/libexec/gnubin:$MACPORTS_PREFIX/bin:$MACPORTS_PREFIX/sbin"
if [[ "$PATH" != "$UNICA_PATH:"* ]]; then
    export PATH="$UNICA_PATH:$PATH"
fi
unset UNICA_PATH

# Both MacPorts and Java follow the system language otherwise
export LC_ALL="en_US.UTF-8"
export JAVA_TOOL_OPTIONS="-Duser.language=en -Duser.country=US"

export COPYFILE_DISABLE=1

mkdir -p "$OUT_DIR/.case_test"
if [ -d "$OUT_DIR/.CASE_TEST" ]; then
    rmdir "$OUT_DIR/.case_test"
    echo "A case-sensitive volume is required: $OUT_DIR" >&2
    return 1
fi
rmdir "$OUT_DIR/.case_test"
