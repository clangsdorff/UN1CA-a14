# SPDX-License-Identifier: GPL-3.0-or-later
# Reads inodes, xattrs and data block ranges of an EROFS image

import mmap
import stat
import struct

# On-disk layout: include/erofs_fs.h in erofs-utils
SUPER = 1024
MAGIC = 0xe0f5e1e2
FLAT_PLAIN, COMPRESSED_FULL, FLAT_INLINE, COMPRESSED_COMPACT, CHUNK_BASED = range(5)
ADVISE_COMPACTED_2B = 0x0001
XATTR_PREFIX = {1: "user.", 2: "system.posix_acl_access", 3: "system.posix_acl_default",
                4: "trusted.", 6: "security."}


class Inode:
    def __init__(self, image, nid):
        self.image = image
        self.nid = nid
        self.pos = pos = image.meta + nid * 32
        data = image.data
        fmt, icount, self.mode = struct.unpack_from("<HHH", data, pos)
        if fmt & 1:
            self.size, self.blocks, _, self.uid, self.gid = struct.unpack_from("<QIIII", data, pos + 8)
            self.header = 64
        else:
            self.size, = struct.unpack_from("<I", data, pos + 8)
            self.blocks, _, self.uid, self.gid = struct.unpack_from("<IIHH", data, pos + 16)
            self.header = 32
        self.layout = fmt >> 1 & 7
        self.xattr_size = 12 + 4 * (icount - 1) if icount else 0

    def _entry(self, pos):
        name_len, index, value_len = struct.unpack_from("<BBH", self.image.data, pos)
        end = pos + 4 + name_len
        if index not in XATTR_PREFIX:
            raise ValueError("Unsupported xattr prefix %d" % index)
        name = XATTR_PREFIX[index] + self.image.data[pos + 4:end].decode()
        return name, self.image.data[end:end + value_len], (4 + name_len + value_len + 3) & ~3

    def xattrs(self):
        result = {}
        if not self.xattr_size:
            return result
        start = self.pos + self.header
        shared = self.image.data[start + 4]
        for i in range(shared):
            index, = struct.unpack_from("<I", self.image.data, start + 12 + 4 * i)
            name, value, _ = self._entry(self.image.shared + 4 * index)
            result[name] = value
        off = start + 12 + 4 * shared
        while off < start + self.xattr_size:
            name, value, length = self._entry(off)
            result[name] = value
            off += length
        return result

    def read(self):
        if self.layout == FLAT_PLAIN:
            start = self.blocks << self.image.block_bits
            return self.image.data[start:start + self.size]
        if self.layout != FLAT_INLINE:
            raise ValueError("Compressed directory or symlink: nid %d" % self.nid)
        inline = self.size & (1 << self.image.block_bits) - 1
        start = self.blocks << self.image.block_bits
        tail = self.pos + self.header + self.xattr_size
        return self.image.data[start:start + self.size - inline] + self.image.data[tail:tail + inline]

    # mkfs.erofs writes the data of a file as a single run, tail-end excluded
    def data_blocks(self):
        block = 1 << self.image.block_bits
        if self.layout == FLAT_PLAIN:
            return self.blocks, (self.size + block - 1) // block
        if self.layout == FLAT_INLINE:
            return self.blocks, self.size // block
        if self.layout == CHUNK_BASED:
            raise ValueError("Chunk-based file: nid %d" % self.nid)
        header = (self.pos + self.header + self.xattr_size + 7) & ~7
        if self.layout == COMPRESSED_FULL:
            return struct.unpack_from("<I", self.image.data, header + 8 + 8 + 4)[0], self.blocks
        advise, = struct.unpack_from("<H", self.image.data, header + 4)
        index = header + 8
        # Each pack ends with the block address preceding its first cluster
        initial = (32 - index % 32) // 4 & 7
        compact = advise & ADVISE_COMPACTED_2B and not initial and (self.size + block - 1) // block >= 16
        return struct.unpack_from("<I", self.image.data, index + (28 if compact else 4))[0] + 1, self.blocks


class Image:
    def __init__(self, path):
        with open(path, "rb") as f:
            self.data = mmap.mmap(f.fileno(), 0, access=mmap.ACCESS_READ)
        if struct.unpack_from("<I", self.data, SUPER)[0] != MAGIC:
            raise ValueError("Not an EROFS image: " + path)
        self.block_bits = self.data[SUPER + 12]
        root, = struct.unpack_from("<H", self.data, SUPER + 14)
        meta, shared = struct.unpack_from("<II", self.data, SUPER + 40)
        self.meta = meta << self.block_bits
        self.shared = shared << self.block_bits
        self.root = Inode(self, root)

    def _names(self, directory):
        data = directory.read()
        block = 1 << self.block_bits
        for start in range(0, len(data), block):
            chunk = data[start:start + block]
            count = struct.unpack_from("<H", chunk, 8)[0] // 12
            offsets = [struct.unpack_from("<QH", chunk, 12 * i) for i in range(count)]
            for i, (nid, off) in enumerate(offsets):
                end = offsets[i + 1][1] if i + 1 < count else len(chunk)
                name = chunk[off:end].split(b"\0", 1)[0]
                if name not in (b".", b".."):
                    yield name.decode("utf-8", "surrogateescape"), nid

    # Yields (path, inode), the root path being an empty string
    def walk(self):
        stack = [("", self.root)]
        while stack:
            path, inode = stack.pop()
            yield path, inode
            if stat.S_ISDIR(inode.mode):
                stack += [(path + "/" + name, Inode(self, nid)) for name, nid in self._names(inode)]
