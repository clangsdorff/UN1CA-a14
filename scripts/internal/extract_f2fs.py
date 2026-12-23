#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# Extracts a read-only f2fs image (compressed or not), for hosts without root permissions

import ctypes
import mmap
import os
import stat
import struct
import sys

# On-disk layout: include/f2fs_fs.h in f2fs-tools
BLOCK = 4096
ADDRS_PER_INODE = 923
ADDRS_PER_BLOCK = 1018
NAT_PER_BLOCK = BLOCK // 9
NULL_ADDR, NEW_ADDR, COMPRESS_ADDR = 0, 0xffffffff, 0xfffffffe
INLINE_XATTR, INLINE_DATA, INLINE_DENTRY, EXTRA_ATTR = 0x01, 0x02, 0x04, 0x20
COMPR_FL = 0x04
COMPRESS_HEADER = 24

image, out, mount, fs_config, file_context = sys.argv[1:]

with open(image, "rb") as f:
    data = mmap.mmap(f.fileno(), 0, access=mmap.ACCESS_READ)


def u16(buf, off):
    return struct.unpack_from("<H", buf, off)[0]


def u32(buf, off):
    return struct.unpack_from("<I", buf, off)[0]


def u64(buf, off):
    return struct.unpack_from("<Q", buf, off)[0]


def block(addr):
    return data[addr * BLOCK:(addr + 1) * BLOCK]


if u32(data, 1024) != 0xf2f52010:
    sys.exit("Not an f2fs image: " + image)

log_blocks_per_seg = u32(data, 1024 + 20)
blocks_per_seg = 1 << log_blocks_per_seg
cp_blkaddr = u32(data, 1024 + 76)
nat_blkaddr = u32(data, 1024 + 84)
root_ino = u32(data, 1024 + 96)
cp_payload = u32(data, 1024 + 1664)


def checkpoint(start):
    head = block(start)
    total = u32(head, 136)
    if total < 2 or total > blocks_per_seg or u64(block(start + total - 1), 0) != u64(head, 0):
        return -1, start
    return u64(head, 0), start


version, cp_start = max(checkpoint(cp_blkaddr), checkpoint(cp_blkaddr + blocks_per_seg))
if version < 0:
    sys.exit("No valid checkpoint in " + image)

cp = data[cp_start * BLOCK:(cp_start + 1 + cp_payload) * BLOCK]
flags = u32(cp, 132)
if flags & 0x400:
    bitmap = 192 + (4 if u32(cp, 164) == 192 else 0)
elif cp_payload:
    bitmap = 192
else:
    bitmap = 192 + u32(cp, 156)

# Recent NAT updates live in the hot data summary journal
summary = block(cp_start + u32(cp, 140))
journal_off = 0 if flags & 0x04 else 3584
journal = {}
for i in range(u16(summary, journal_off)):
    off = journal_off + 2 + i * 13
    journal[u32(summary, off)] = u32(summary, off + 9)


def node(nid):
    if nid in journal:
        return block(journal[nid])
    index = nid // NAT_PER_BLOCK
    addr = nat_blkaddr + ((index >> log_blocks_per_seg) << log_blocks_per_seg << 1) + (index & (blocks_per_seg - 1))
    if cp[bitmap + index // 8] & (0x80 >> (index % 8)):
        addr += blocks_per_seg
    addr = u32(block(addr), (nid % NAT_PER_BLOCK) * 9 + 5)
    if addr == NULL_ADDR:
        sys.exit("Missing node %d" % nid)
    return block(addr)


class Inode:
    def __init__(self, ino):
        self.raw = raw = node(ino)
        self.mode = u16(raw, 0)
        self.inline = raw[3]
        self.uid = u32(raw, 4)
        self.gid = u32(raw, 8)
        self.size = u64(raw, 16)
        self.mtime = u64(raw, 48)
        self.compressed = bool(u32(raw, 80) & COMPR_FL)
        self.extra = u16(raw, 360) // 4 if self.inline & EXTRA_ATTR else 0
        self.xattr_addrs = 50 if self.inline & (INLINE_XATTR | INLINE_DENTRY) else 0
        self.algorithm = raw[392]
        self.cluster = 1 << raw[393] if self.compressed else 1

    def inline_area(self):
        start = 360 + 4 * (self.extra + 1)
        return self.raw[start:start + 4 * (ADDRS_PER_INODE - self.xattr_addrs - self.extra - 1)]

    def xattr(self, index, name):
        start = 360 + 4 * (ADDRS_PER_INODE - self.xattr_addrs)
        buf = self.raw[start:start + 4 * self.xattr_addrs]
        if u32(self.raw, 76):
            buf += node(u32(self.raw, 76))[:BLOCK - 24]
        off = 24
        while off + 4 <= len(buf) and u32(buf, off):
            entry_index, name_len, value_size = struct.unpack_from("<BBH", buf, off)
            value = off + 4 + name_len
            if entry_index == index and buf[off + 4:value] == name:
                return buf[value:value + value_size]
            off += (4 + name_len + value_size + 3) & ~3
        return None

    def addresses(self):
        remaining = (self.size + BLOCK - 1) // BLOCK
        # Clusters never span nodes, so compressed files round the slot count down
        inode_slots = ADDRS_PER_INODE - self.extra - self.xattr_addrs
        inode_slots -= inode_slots % self.cluster
        node_slots = ADDRS_PER_BLOCK - ADDRS_PER_BLOCK % self.cluster
        start = 360 + 4 * self.extra
        result = list(struct.unpack_from("<%dI" % inode_slots, self.raw, start))

        def walk(nid, depth):
            nonlocal result
            if len(result) >= remaining:
                return
            if not nid:
                result += [NULL_ADDR] * (node_slots * ADDRS_PER_BLOCK ** depth)
            elif depth == 0:
                result += struct.unpack_from("<%dI" % node_slots, node(nid), 0)
            else:
                for child in struct.unpack_from("<%dI" % ADDRS_PER_BLOCK, node(nid), 0):
                    walk(child, depth - 1)

        for i, depth in enumerate((0, 0, 1, 1, 2)):
            walk(u32(self.raw, 360 + 4 * ADDRS_PER_INODE + 4 * i), depth)
        if len(result) < remaining:
            sys.exit("Block map is shorter than the file")
        return result

    def chunks(self):
        if self.inline & INLINE_DATA:
            yield self.inline_area()[:self.size]
            return
        addrs = self.addresses()
        left = self.size
        i = 0
        while left > 0:
            if self.compressed and addrs[i] == COMPRESS_ADDR:
                buf = b"".join(block(a) for a in addrs[i + 1:i + self.cluster] if a not in (NULL_ADDR, NEW_ADDR))
                chunk = decompress(self.algorithm, buf[COMPRESS_HEADER:COMPRESS_HEADER + u32(buf, 0)],
                                   self.cluster * BLOCK)
                i += self.cluster
            else:
                chunk = bytes(BLOCK) if addrs[i] in (NULL_ADDR, NEW_ADDR) else block(addrs[i])
                i += 1
            chunk = chunk[:left]
            left -= len(chunk)
            yield chunk


libraries = {}


def library(name, version):
    path = "lib%s.so.%d" % (name, version)
    if sys.platform == "darwin":
        path = "%s/lib/lib%s.%d.dylib" % (os.environ.get("MACPORTS_PREFIX", "/opt/local"), name, version)
    return libraries.setdefault(name, ctypes.CDLL(path))


def decompress(algorithm, src, size):
    dst = ctypes.create_string_buffer(size)
    if algorithm == 1:
        lib = library("lz4", 1)
        length = lib.LZ4_decompress_safe(src, dst, len(src), size)
    elif algorithm == 2:
        lib = library("zstd", 1)
        lib.ZSTD_decompress.restype = ctypes.c_ssize_t
        length = lib.ZSTD_decompress(dst, ctypes.c_size_t(size), src, ctypes.c_size_t(len(src)))
    else:
        sys.exit("Unsupported compression algorithm %d" % algorithm)
    if length != size:
        sys.exit("Failed to decompress cluster")
    return dst.raw


def dentries(area, count):
    bitmap_size = (count + 7) // 8
    entries = len(area) - 19 * count
    names = entries + 11 * count
    i = 0
    while i < count:
        if not area[i // 8] >> (i % 8) & 1:
            i += 1
            continue
        _, ino, name_len, _ = struct.unpack_from("<IIHB", area, entries + 11 * i)
        name = area[names + 8 * i:names + 8 * i + name_len]
        if not name_len or bitmap_size > entries:
            sys.exit("Corrupted directory")
        i += (name_len + 7) // 8
        if name not in (b".", b".."):
            yield os.fsdecode(name), ino


def listdir(inode):
    if inode.inline & INLINE_DENTRY:
        area = inode.inline_area()
        yield from dentries(area, len(area) * 8 // (19 * 8 + 1))
        return
    for addr in inode.addresses()[:inode.size // BLOCK]:
        if addr not in (NULL_ADDR, NEW_ADDR):
            yield from dentries(block(addr), BLOCK * 8 // (19 * 8 + 1))


entries = []
links = {}
directories = []


def extract(ino, path):
    inode = Inode(ino)
    label = inode.xattr(6, b"selinux")
    if label is None:
        sys.exit("Missing SELinux label: " + (path or "/"))
    entries.append((path, inode.mode, inode.uid, inode.gid, label.rstrip(b"\0").decode()))
    target = out + path

    if stat.S_ISDIR(inode.mode):
        os.makedirs(target, exist_ok=True)
        directories.append((target, inode))
        for name, child in listdir(inode):
            extract(child, path + "/" + name)
        return

    if ino in links:
        os.link(links[ino], target)
        return
    links[ino] = target

    if stat.S_ISLNK(inode.mode):
        os.symlink(os.fsdecode(b"".join(inode.chunks())), target)
    elif stat.S_ISREG(inode.mode):
        with open(target, "wb") as f:
            for chunk in inode.chunks():
                f.write(chunk)
        os.chmod(target, stat.S_IMODE(inode.mode) & 0o777)
        os.utime(target, (inode.mtime, inode.mtime))


extract(root_ino, "")

for target, inode in reversed(directories):
    os.chmod(target, stat.S_IMODE(inode.mode) & 0o777)
    os.utime(target, (inode.mtime, inode.mtime))

with open(fs_config, "w", errors="surrogateescape") as config, \
        open(file_context, "w", errors="surrogateescape") as context:
    for path, mode, uid, gid, label in entries:
        config.write("%s %d %d %o capabilities=0x0\n" % (mount + path, uid, gid, stat.S_IMODE(mode)))
        context.write("%s %s\n" % (mount + path, label))
