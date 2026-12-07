#!/usr/bin/env python3
"""What a Godot .pck holds, biggest first, summed by folder (#1458; any pack, the web build's is gone, #1658).

    python3 tools/pck_sizes.py build/linux/SaltCreek.pck [--depth=3] [--top=30] [--files]

Imported files (.godot/imported/<name>-<hash>.ctex...) are counted under their source's path, found
from the project's .import files when run in the project (the folder holding project.godot).

Reads the pack's directory as Godot 4 writes it (pack format 2 and 3: the header, then the file
table at the start or at the offset the header gives); written from the format as described in
Godot's docs, not from its code. Prints `total <MB>` first, then the heaviest folders.
"""
import glob
import os
import re
import struct
import sys
from collections import defaultdict


def entries(path):
    with open(path, "rb") as f:
        if f.read(4) != b"GDPC":
            raise SystemExit(f"{path}: not a Godot pack")
        version, _maj, _min, _pat = struct.unpack("<4I", f.read(16))
        flags, file_base = 0, 0
        if version >= 2:
            flags, file_base = struct.unpack("<IQ", f.read(12))
        if version >= 3:
            (dir_offset,) = struct.unpack("<Q", f.read(8))
            f.seek(dir_offset)
        else:
            f.read(16 * 4)
        if flags & 1:
            raise SystemExit(f"{path}: the directory is encrypted")
        (count,) = struct.unpack("<I", f.read(4))
        for _ in range(count):
            (n,) = struct.unpack("<I", f.read(4))
            name = f.read(n).rstrip(b"\0").decode("utf-8", "replace")
            _ofs, size = struct.unpack("<QQ", f.read(16))
            f.read(16)  # md5
            if version >= 2:
                f.read(4)  # flags
            yield name.removeprefix("res://"), size


def sources(root="."):
    """{imported path: its source path}, from the project's .import files."""
    owner = {}
    for imp in glob.glob(os.path.join(root, "**", "*.import"), recursive=True):
        with open(imp, errors="replace") as f:
            for dest in re.findall(r'res://(\.godot/imported/[^"]+)', f.read()):
                owner[dest] = os.path.relpath(imp, root)[: -len(".import")]
    return owner


def summary(pck, depth=3, top=30, by_file=False):
    """The pack's total and its heaviest folders (or files), as printable lines."""
    owner = sources() if os.path.exists("project.godot") else {}
    files = [(owner.get(n, n), s) for n, s in entries(pck)]
    total = sum(s for _, s in files)
    sums = defaultdict(int)
    for name, size in files:
        sums[name if by_file else "/".join(name.split("/")[:depth])] += size
    rows = sorted(sums.items(), key=lambda r: -r[1])[:top]
    return [f"total {total / 1e6:.1f} MB in {len(files)} files"] + [f"{s / 1e6:9.1f} MB  {n}" for n, s in rows]


def main(argv):
    if not argv:
        print(__doc__)
        return 1
    depth = int(next((a.split("=")[1] for a in argv if a.startswith("--depth=")), 3))
    top = int(next((a.split("=")[1] for a in argv if a.startswith("--top=")), 30))
    print("\n".join(summary(argv[0], depth, top, "--files" in argv)))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
