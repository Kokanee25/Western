"""Verify the Salt Creek archive or restore the portable files to a new folder."""
import argparse
import base64
import gzip
import hashlib
import io
import json
from pathlib import Path
import re
import zipfile

ARCHIVE = Path(__file__).resolve().parents[2] / "docs/screenshots/occidental/offline"


def embedded(match):
    data = (ARCHIVE / match[1].decode()).read_bytes()
    return b'"data:image/png;base64,' + base64.b64encode(data) + b'"'


def restore(name, manifest):
    if name.endswith(".html"):
        # Browsable in place with relative URLs, portable with embedded PNGs.
        source = (ARCHIVE / name).read_bytes()
        return re.sub(rb'"((?:originals|\.\.)/[a-z0-9_-]+\.png)"', embedded, source)
    if name.endswith(".zip"):
        out = io.BytesIO()
        with zipfile.ZipFile(out, "w") as archive:
            for member, source, stamp, attrs, method in manifest["zips"][name]:
                info = zipfile.ZipInfo(member, tuple(stamp))
                info.create_system = 3
                info.external_attr = attrs
                archive.writestr(info, (ARCHIVE / source).read_bytes(), compress_type=method)
        return out.getvalue()
    path = ARCHIVE / manifest["files"][name]
    data = path.read_bytes()
    return gzip.decompress(data) if path.suffix == ".gz" else data


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, help="Create this folder and write the verified files")
    args = parser.parse_args()
    manifest = json.loads((ARCHIVE / "files.json").read_text(encoding="utf-8"))
    if args.out:
        if args.out.exists():
            parser.error("Choose a new output folder to keep existing files safe")
        args.out.mkdir(parents=True)
    failed = []
    for name, expected in manifest["sha256"].items():
        data = restore(name, manifest)
        if hashlib.sha256(data).hexdigest() != expected:
            failed.append(name)
            continue
        if args.out:
            (args.out / name).write_bytes(data)
    if failed:
        raise SystemExit("Checksum mismatch for " + ", ".join(failed))
    print(f"Verified {len(manifest['sha256'])} original files")


if __name__ == "__main__":
    main()
