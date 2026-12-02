#!/usr/bin/env python3
"""The Pages site's size against its alarm (#1458): GitHub refuses a Pages upload over 1 GB, and the
web build crept to 1.42 GB without anyone seeing it. Run on the site's folder before or after
actions/upload-pages-artifact; fails over LIMIT_MB on disk, well before GitHub does, printing
what's biggest so the next session knows what to cut.

    python3 tools/pages_size.py build/web [--limit-mb=900]

The limit is on disk: the upload is zipped to about 0.87 of it (build 6005: 861 MB on disk, 750 MB
uploaded), so 900 MB here is about 785 MB uploaded. (An artifact's own size isn't readable from the
API until its run ends, so the check can't ask for it.)
What to cut: the Web preset's exclude_filter in export_presets.cfg (lab output, unused scans),
tools/tour_page.py (only the latest film goes on Pages). docs/layout/ci.md, "The Pages size".
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pck_sizes  # noqa: E402

LIMIT_MB = 900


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
    print(f"pages: alarm at {limit:.0f} MB on disk, about {limit * 0.87:.0f} MB uploaded (GitHub refuses 1 GB)")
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
