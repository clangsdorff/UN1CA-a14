# SPDX-License-Identifier: GPL-3.0-or-later
# Looks up owner, mode and SELinux label in fs_config/file_contexts and lists the files to pack

import os
import re
import sys


class Metadata:
    def __init__(self, mount_point, fs_config, file_contexts):
        self.prefix = mount_point.strip("/")
        self.config = {}
        with open(fs_config, errors="surrogateescape") as f:
            for line in f:
                path, uid, gid, mode, caps = line.rstrip("\n").rsplit(" ", 4)
                self.config[path] = int(uid), int(gid), int(mode, 8), int(caps.split("=")[1], 16)
        self.labels = {}
        self.patterns = []
        with open(file_contexts, errors="surrogateescape") as f:
            for line in f:
                fields = line.split()
                if not fields or fields[0].startswith("#"):
                    continue
                self.labels[re.sub(r"\\(.)", r"\1", fields[0])] = fields[-1]
                if re.search(r"(?<!\\)[*+?|([^$]", fields[0]):
                    self.patterns.insert(0, (re.compile(fields[0]), fields[-1]))

    def owner(self, path):
        name = (self.prefix + path).lstrip("/")
        return self.config.get(name) or (self.config.get("") if not path else None)

    def label(self, path):
        name = "/" + (self.prefix + path).lstrip("/")
        if name in self.labels:
            return self.labels[name]
        return next((label for pattern, label in self.patterns if pattern.fullmatch(name)), None)

    # Returns (path, uid, gid, mode, capabilities, label) with parents first, the root path being empty
    def files(self, source):
        paths = [""]
        for root, dirs, files in os.walk(source):
            paths += [os.path.join(root, name)[len(source):] for name in dirs + files]
        result = []
        for path in sorted(paths):
            owner = self.owner(path)
            if owner is None and os.path.basename(path).startswith((".DS_Store", "._")):
                continue
            label = self.label(path)
            if owner is None or label is None:
                sys.exit("No %s entry for %s" % ("fs_config" if owner is None else "file_contexts", path or "/"))
            result.append((path,) + owner + (label,))
        return result


# struct vfs_cap_data in linux/capability.h, version 2 with the effective bit set
def capability(caps):
    return b"".join(value.to_bytes(4, "little") for value in (0x02000001, caps & 0xffffffff, 0, caps >> 32, 0))
