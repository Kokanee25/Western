#!/usr/bin/env python3
"""The Pages site's size against its alarm (#1458): GitHub refuses a Pages upload over 1 GB, and the
web build crept to 1.42 GB without anyone seeing it. Run after actions/upload-pages-artifact; it
reads the uploaded artifact's size (what deploy-pages checks) and fails at LIMIT_MB, well before
GitHub does, printing what's biggest so the next session knows what to cut.

    python3 tools/pages_size.py build/web [--artifact=ID --repo=OWNER/NAME] [--limit-mb=800]

Without --artifact it checks the folder's size on disk instead (the upload is zipped: about 0.9 of it).
What to cut: the Web preset's exclude_filter in export_presets.cfg (lab output, unused scans),
tools/tour_page.py (only the latest film goes on Pages). docs/layout/ci.md, "The Pages size".
"""
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pck_sizes  # noqa: E402

LIMIT_MB = 800


def folder_files(folder):
    for root, _, names in os.walk(folder):
        for n in names:
            p = os.path.join(root, n)
            yield os.path.relpath(p, folder), os.path.getsize(p)


def main(argv):
    if not argv:
        print(__doc__)
        return 1
    folder = argv[0]
    opt = {a.split("=", 1)[0]: a.split("=", 1)[1] for a in argv[1:] if "=" in a}
    limit = float(opt.get("--limit-mb", LIMIT_MB))
    files = sorted(folder_files(folder), key=lambda r: -r[1])
    on_disk = sum(s for _, s in files) / 1e6
    print(f"pages: {folder} holds {on_disk:.1f} MB in {len(files)} files")
    size, what = on_disk, "on disk"
    if "--artifact" in opt:
        out = subprocess.run(["gh", "api", f"repos/{opt['--repo']}/actions/artifacts/{opt['--artifact']}",
                              "--jq", ".size_in_bytes"], check=True, capture_output=True, text=True).stdout
        size, what = int(out) / 1e6, "uploaded"
    print(f"pages: {size:.1f} MB {what}, alarm at {limit:.0f} MB (GitHub refuses 1 GB)")
    if size <= limit:
        return 0
    print(f"::error::The Pages site is {size:.0f} MB {what}, over the {limit:.0f} MB alarm "
          f"(GitHub refuses 1 GB). Biggest files:")
    for name, s in files[:10]:
        print(f"{s / 1e6:9.1f} MB  {name}")
    for name, _ in files:
        if name.endswith(".pck"):
            print(f"In {name}, by source folder:")
            print("\n".join(pck_sizes.summary(os.path.join(folder, name), depth=3, top=25)))
    return 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
