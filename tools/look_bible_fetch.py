#!/usr/bin/env python3
"""The look bible's pictures (#1746): every entry in docs/concept/look-bible/refs.json not yet in that
folder, fetched from Wikimedia Commons (public domain only: each entry's page and licence are in
refs.json and the folder's README). The workspace can't reach upload.wikimedia.org, so
.github/workflows/look_bible.yml runs this and commits the pictures back.

    python3 tools/look_bible_fetch.py [--dir=docs/concept/look-bible]
"""
import json
import pathlib
import sys
import time
import urllib.error
import urllib.request

UA = "SaltCreekLookBible/1.0 (reference fetch; public-domain files only)"


def main() -> int:
    folder = pathlib.Path("docs/concept/look-bible")
    for a in sys.argv[1:]:
        if a.startswith("--dir="):
            folder = pathlib.Path(a[6:])
    refs = json.loads((folder / "refs.json").read_text())
    failed = 0
    for key, r in refs.items():
        lic = r.get("licence", "").lower()
        if "public domain" not in lic and "no restrictions" not in lic and "cc0" not in lic:
            print(f"{key}: licence {r.get('licence')!r} is not public domain: skipped")
            continue
        out = folder / f"{key}.jpg"
        if out.exists():
            continue
        for attempt in range(5):
            try:
                req = urllib.request.Request(r["image"], headers={"User-Agent": UA})
                data = urllib.request.urlopen(req, timeout=60).read()
                out.write_bytes(data)
                print(f"{key}: {len(data)} bytes")
                break
            except urllib.error.HTTPError as e:
                wait = int(e.headers.get("retry-after", "15")) + 5 if e.code == 429 else 10
                print(f"{key}: HTTP {e.code}, retry in {wait} s")
                time.sleep(wait)
        else:
            print(f"{key}: FAILED")
            failed += 1
        time.sleep(2)
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
