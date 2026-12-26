#!/usr/bin/env python3
"""Read vbmeta size and public-key bounds from an AVB0 image header."""

import struct
import sys
from pathlib import Path


HEADER_SIZE = 256


def read_vbmeta_info(path: Path) -> tuple[int, int, int]:
    data = path.read_bytes()
    if len(data) < HEADER_SIZE:
        raise ValueError(f"image is shorter than an AVB header ({len(data)} bytes)")
    if data[:4] != b"AVB0":
        raise ValueError("missing AVB0 magic")

    auth_size = struct.unpack_from(">Q", data, 12)[0]
    aux_size = struct.unpack_from(">Q", data, 20)[0]
    key_offset = struct.unpack_from(">Q", data, 64)[0]
    key_size = struct.unpack_from(">Q", data, 72)[0]
    image_size = HEADER_SIZE + auth_size + aux_size
    public_key_offset = HEADER_SIZE + auth_size + key_offset

    if image_size > len(data):
        raise ValueError(f"header declares {image_size} bytes, image has {len(data)}")
    if key_size == 0 or key_offset + key_size > aux_size:
        raise ValueError("public-key bounds fall outside the auxiliary block")
    if public_key_offset + key_size > image_size:
        raise ValueError("public-key bounds fall outside the vbmeta image")

    return image_size, public_key_offset, key_size


def main() -> int:
    if len(sys.argv) != 2:
        print(f"Usage: {Path(sys.argv[0]).name} <vbmeta.img>", file=sys.stderr)
        return 2
    try:
        print(*read_vbmeta_info(Path(sys.argv[1])))
    except (OSError, ValueError, struct.error) as exc:
        print(f"{sys.argv[1]}: {exc}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
