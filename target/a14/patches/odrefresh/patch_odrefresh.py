#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# Extracts odrefresh from an ART APEX, makes it compile the boot image with
# the speed filter, raises its timeouts and prints the APEX version

import io
import os
import subprocess
import sys
import tempfile
import zipfile

apex, out = sys.argv[1:]

PATCHES = [
    # kPrimaryCompilerFilter
    (b"Missing BootClasspath components.\0" b"speed-profile\0",
     b"Missing BootClasspath components.\0" b"speed\0\0\0\0\0\0\0\0\0"),
    # add x9, x9, #0x7fd; mov w8, #(13 << 1); ldr x10, [x9]; ldur x9, [x9, #5]
    (bytes.fromhex("29f51f91 48038052 2a0140f9 295140f8"),
     bytes.fromhex("29f51f91 48018052 2a0140f9 295140f8")),
    # kMaxChildProcessSeconds: 120 -> 480
    (bytes.fromhex("090f8052 01048052 bf7f3da9"),
     bytes.fromhex("093c8052 01048052 bf7f3da9")),
    # kMaximumExecutionSeconds: 480 -> 960, kMaxChildProcessSeconds: 120 -> 480
    (bytes.fromhex("08810791 08fda88a 1fe101f1 15b1899a"),
     bytes.fromhex("08010f91 08fda88a 1f8107f1 15b1899a")),
]


def varint(data, pos):
    value = shift = 0
    while True:
        byte = data[pos]
        pos += 1
        value |= (byte & 0x7F) << shift
        shift += 7
        if byte < 0x80:
            return value, pos


def apex_version(manifest):
    pos = 0
    while pos < len(manifest):
        key, pos = varint(manifest, pos)
        value, pos = varint(manifest, pos)
        if key == 0x10:
            return value
        if key & 7 == 2:
            pos += value
    sys.exit("Version not found in the APEX manifest")


with zipfile.ZipFile(apex) as z:
    if "original_apex" in z.namelist():
        z = zipfile.ZipFile(io.BytesIO(z.read("original_apex")))
    version = apex_version(z.read("apex_manifest.pb"))
    with tempfile.TemporaryDirectory() as tmp:
        image = z.extract("apex_payload.img", tmp)
        binary = os.path.join(tmp, "odrefresh")
        subprocess.run(["debugfs", "-R", 'dump /bin/odrefresh "%s"' % binary, image],
                       check=True, capture_output=True)
        with open(binary, "rb") as f:
            data = f.read()

for old, new in PATCHES:
    if data.count(old) != 1:
        sys.exit("Expected 1 match in odrefresh, found %d: %s" % (data.count(old), old.hex()))
    data = data.replace(old, new)

with open(out, "wb") as f:
    f.write(data)
print(version)
