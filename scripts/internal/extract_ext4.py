#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# Extracts an ext4 image with debugfs, for hosts without root permissions

import os
import re
import subprocess
import sys
import tempfile

image, out, mount, fs_config, file_context = sys.argv[1:]


def debugfs(commands):
    with tempfile.NamedTemporaryFile("w") as f:
        f.write("".join(c + "\n" for c in commands))
        f.flush()
        return subprocess.run(["debugfs", "-f", f.name, image], check=True,
                              capture_output=True, text=True, errors="surrogateescape").stdout


def ls(path):
    # /inode/mode/uid/gid/name/size/
    for line in debugfs(['ls -p "%s"' % path]).splitlines():
        fields = line.split("/")
        if len(fields) >= 7 and fields[0] == "" and fields[1] != "0":
            yield fields[5], int(fields[2], 8), int(fields[3]), int(fields[4])


entries = []


def walk(path):
    for name, mode, uid, gid in ls(path):
        if name == "..":
            continue
        if name == ".":
            if path == "/":
                entries.append(("/", mode, uid, gid))
            continue
        child = path.rstrip("/") + "/" + name
        entries.append((child, mode, uid, gid))
        if mode & 0o170000 == 0o040000:
            walk(child)


walk("/")
debugfs(['rdump / "%s"' % out])

for path, mode, _, _ in entries:
    if not os.path.lexists(out + path.rstrip("/")):
        sys.exit("Missing file after extraction: " + path)

labels = {}
current = None
for line in debugfs(['ea_list "%s"' % e[0] for e in entries]).splitlines():
    if line.startswith("debugfs: ea_list "):
        current = line[len('debugfs: ea_list "'):-1]
    match = re.match(r'\s*security\.selinux \(\d+\) = "(.*?)(\\000)?"$', line)
    if match:
        labels[current] = match.group(1)

with open(fs_config, "w", errors="surrogateescape") as config, \
        open(file_context, "w", errors="surrogateescape") as context:
    for path, mode, uid, gid in entries:
        name = mount + path.rstrip("/")
        config.write("%s %d %d %o capabilities=0x0\n" % (name, uid, gid, mode & 0o7777))
        if path not in labels:
            sys.exit("Missing SELinux label: " + path)
        context.write("%s %s\n" % (name, labels[path]))
