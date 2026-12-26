#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""List the contents of a work dir, to compare the builds of two hosts."""

import hashlib
import os
import sys
import zipfile
from concurrent.futures import ThreadPoolExecutor


def describe(work_dir, apktool_dir, rel):
    path = os.path.join(work_dir, rel)
    if os.path.islink(path):
        return [f"link\t{os.readlink(path)}\t{rel}"]
    digest = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            digest.update(chunk)
    lines = [f"file\t{digest.hexdigest()}\t{rel}"]
    # The signature changes the hash of the rebuilt packages, so list their entries too
    decoded = rel.replace("system/system/system_ext/", "system_ext/", 1).replace("system/system/", "system/", 1)
    if os.path.isdir(os.path.join(apktool_dir, decoded)):
        with zipfile.ZipFile(path) as z:
            for entry in sorted(z.infolist(), key=lambda e: e.filename):
                lines.append(f"entry\t{entry.CRC:08x}\t{rel}!{entry.filename}")
    return lines


def main():
    work_dir, apktool_dir = sys.argv[1:3]
    paths = []
    for root, dirs, files in os.walk(work_dir):
        links = [d for d in dirs if os.path.islink(os.path.join(root, d))]
        paths += [os.path.relpath(os.path.join(root, name), work_dir) for name in files + links]
    with ThreadPoolExecutor(os.cpu_count()) as pool:
        for lines in pool.map(lambda rel: describe(work_dir, apktool_dir, rel), sorted(paths)):
            print("\n".join(lines))


if __name__ == "__main__":
    main()
