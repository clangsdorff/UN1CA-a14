#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# Extracts an EROFS image with fsck.erofs, for hosts without FUSE

import os
import stat
import subprocess
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.realpath(__file__)), "../../external/macos"))
import erofs

image, out, mount, fs_config, file_context = sys.argv[1:]

subprocess.run(["fsck.erofs", "--extract=" + out, "--overwrite", "--no-preserve", "--no-xattrs", image],
               check=True, stdout=subprocess.DEVNULL)

with open(fs_config, "w", errors="surrogateescape") as config, \
        open(file_context, "w", errors="surrogateescape") as context:
    for path, inode in erofs.Image(image).walk():
        if not os.path.lexists(out + path):
            sys.exit("Missing file after extraction: " + path)
        label = inode.xattrs().get("security.selinux")
        if label is None:
            sys.exit("Missing SELinux label: " + (path or "/"))
        mode = stat.S_IMODE(inode.mode)
        if not stat.S_ISLNK(inode.mode):
            os.chmod(out + path, mode & 0o777 | stat.S_IRUSR | stat.S_IWUSR)
        config.write("%s %d %d %o capabilities=0x0\n" % (mount + path, inode.uid, inode.gid, mode))
        context.write("%s %s\n" % (mount + path, label.rstrip(b"\0").decode()))
