#!/usr/bin/env python3
"""Fetch gun sounds from OpenGameArt.org where the workspace can't reach it (#1350; run by
.github/workflows/sounds.yml on claude/sound-gun* branches, beside fetch.py's Freesound searches).

OpenGameArt has no API: its public search and art pages are read as a visitor would, slowly (a
request every REQ_GAP seconds, one at a time, an honest User-Agent), and only where its robots.txt
allows (checked first; a refused path is skipped and logged). Only pages whose licences include
CC0 or CC-BY (any version) are kept: OGA-BY, GPL and CC-BY-SA alone are not (the repo takes CC0 and
CC-BY only, CLAUDE.md). Each kept file's record: page, title, author, the page's licences, the file's
url, the query that found it. Zips are opened and only their sound files kept.

Out (--out): oga_pool.json and oga/<n>_<name>; oga_debug/ the first search page and art page as
fetched (to fix the parsing if the site's markup has changed). The workflow seals them with the
Freesound pool (tools/sounds/pool_key.sh).

    python3 tools/sounds/fetch_oga.py --out=build/sounds [--queries=tools/sounds/queries_guns.json]
"""
import argparse
import html
import io
import json
import pathlib
import re
import sys
import time
import urllib.parse
import urllib.request
import urllib.robotparser
import zipfile

SITE = "https://opengameart.org"
UA = "SaltCreek-sound-fetch/0.3 (github.com/Kokanee25/Western; CC0/CC-BY game sounds)"
REQ_GAP = 1.5
SOUND_EXT = (".wav", ".ogg", ".flac", ".mp3", ".aif", ".aiff")
MAX_FILE = 40 * 1024 * 1024      # a download bigger than this is skipped
MAX_TOTAL = 90 * 1024 * 1024     # the pool's sound files in all (it goes to git as one blob)
HERE = pathlib.Path(__file__).resolve().parent
_last = [0.0]


def get(url: str, timeout=60) -> bytes:
    wait = _last[0] + REQ_GAP - time.time()
    if wait > 0:
        time.sleep(wait)
    _last[0] = time.time()
    req = urllib.request.Request(url, headers={"User-Agent": UA})
    with urllib.request.urlopen(req, timeout=timeout) as r:
        return r.read(MAX_FILE + 1)


def licences(page: str) -> list:
    """The licence names on an art page: its licences field (Drupal's field-art-licenses) read for
    the names OGA uses (CC0, CC-BY 3.0, CC-BY-SA 4.0, OGA-BY 3.0, GPL 2.0, ...) and for Creative
    Commons links; with no such field, the Creative Commons links anywhere on the page."""
    i = page.find("field-art-licenses")
    block = page[i:i + 6000] if i >= 0 else ""
    names = [re.sub(r"\s+", " ", n).strip() for n in
             re.findall(r"\b(CC0|CC-BY(?:-SA)?(?: [0-9.]+)?|OGA-BY(?: [0-9.]+)?|L?GPL(?: [0-9.]+)?)\b", block)]
    for a, b in re.findall(r'creativecommons\.org/(publicdomain/zero|licenses/by(?:-sa)?)/([0-9.]+)?', block or page):
        names.append("CC0" if a.startswith("publicdomain") else
                     ("CC-BY-SA" if a.endswith("sa") else "CC-BY") + (f" {b}" if b else ""))
    seen = []
    for n in names:
        if n not in seen:
            seen.append(n)
    return seen


def usable(lics: list) -> str:
    """The licence we take the page under: CC0 first, then plain CC-BY; '' if neither."""
    for n in lics:
        if n.upper().replace(" ", "") == "CC0":
            return n
    for n in lics:
        u = n.upper()
        if u.startswith("CC-BY") and "SA" not in u.replace("CC-BY", "") and "OGA" not in u:
            return n
    return ""


def field(page: str, name: str) -> str:
    m = re.search(rf'field-name-{name}(.*?)</div>\s*</div>', page, re.S)
    return m.group(1) if m else ""


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default="build/sounds")
    ap.add_argument("--queries", default=str(HERE / "queries_guns.json"))
    a = ap.parse_args()
    out = pathlib.Path(a.out)
    (out / "oga").mkdir(parents=True, exist_ok=True)
    (out / "oga_debug").mkdir(exist_ok=True)
    spec = json.loads(pathlib.Path(a.queries).read_text()).get("opengameart", {})
    queries, per_query = spec.get("queries", []), spec.get("pages_per_query", 8)
    robots = urllib.robotparser.RobotFileParser()
    try:
        robots.parse(get(SITE + "/robots.txt").decode("utf-8", "replace").splitlines())
    except Exception as e:
        print(f"robots.txt unreadable ({e}): stopping, nothing fetched")
        (out / "oga_pool.json").write_text(json.dumps({"error": f"robots.txt: {e}"}))
        return 0
    allowed = lambda u: robots.can_fetch(UA, u)
    pool, seen, total, n = [], set(), 0, 0
    debug_art = 0
    for q in queries:
        # Art type 13 is "Sound Effect" on OGA's advanced search.
        url = f"{SITE}/art-search-advanced?" + urllib.parse.urlencode(
            {"keys": q, "field_art_type_tid[]": "13", "sort_by": "count", "sort_order": "DESC"})
        if not allowed(url):
            print(f"robots.txt refuses the search ({url}): trying the plain search")
            url = f"{SITE}/art-search?" + urllib.parse.urlencode({"keys": q})
            if not allowed(url):
                print(f"robots.txt refuses {url}: skipped")
                continue
        try:
            page = get(url).decode("utf-8", "replace")
        except Exception as e:
            print(f"search failed: '{q}': {e}")
            continue
        if q == queries[0]:
            (out / "oga_debug" / "search.html").write_text(page)
        links = []
        for slug in re.findall(r'href="(/content/[a-z0-9\-_%]+)"', page):
            if slug not in links:
                links.append(slug)
        print(f"'{q}': {len(links)} pages found")
        for slug in links[:per_query]:
            if slug in seen or slug in ("/content/faq", "/content/blog"):
                continue
            seen.add(slug)
            art_url = SITE + slug
            if not allowed(art_url):
                print(f"  robots.txt refuses {slug}")
                continue
            try:
                art = get(art_url).decode("utf-8", "replace")
            except Exception as e:
                print(f"  page failed: {slug}: {e}")
                continue
            lics = licences(art)
            if not lics and debug_art < 3:  # keep a few unread pages to fix the reader by
                (out / "oga_debug" / f"art_{slug.rsplit('/', 1)[1]}.html").write_text(art)
                debug_art += 1
            lic = usable(lics)
            t = re.search(r"<title>(.*?)\s*\|\s*OpenGameArt", art, re.S)
            title = html.unescape(t.group(1)).strip() if t else slug
            au = re.search(r'href="/users/([^"]+)"[^>]*>([^<]+)<', field(art, "author-submitter") or art)
            author = html.unescape(au.group(2)).strip() if au else ""
            if not lic:
                print(f"  {slug}: licences {lics or '?'}: not CC0/CC-BY, skipped")
                continue
            files = []
            for f in re.findall(r'href="((?:https?://opengameart\.org)?/sites/default/files/[^"]+)"', art):
                f = f if f.startswith("http") else SITE + f
                if f not in files and f.lower().endswith(SOUND_EXT + (".zip",)):
                    files.append(f)
            for f in files:
                if total > MAX_TOTAL:
                    break
                if not allowed(f):
                    print(f"  robots.txt refuses {f}")
                    continue
                try:
                    data = get(f, timeout=120)
                except Exception as e:
                    print(f"  download failed: {f}: {e}")
                    continue
                if len(data) > MAX_FILE:
                    print(f"  {f}: over {MAX_FILE >> 20} MB, skipped")
                    continue
                members = []
                if f.lower().endswith(".zip"):
                    try:
                        z = zipfile.ZipFile(io.BytesIO(data))
                        members = [(m, z.read(m)) for m in z.namelist()
                                   if m.lower().endswith(SOUND_EXT) and not m.startswith("__MACOSX")]
                    except Exception as e:
                        print(f"  bad zip {f}: {e}")
                        continue
                else:
                    members = [(urllib.parse.unquote(f.rsplit("/", 1)[1]), data)]
                for name, blob in members:
                    if total + len(blob) > MAX_TOTAL:
                        break
                    n += 1
                    safe = re.sub(r"[^A-Za-z0-9._-]+", "_", pathlib.PurePath(name).name)[-80:]
                    dest = f"oga/{n:03d}_{safe}"
                    (out / dest).write_bytes(blob)
                    total += len(blob)
                    pool.append({"file": dest, "member": name, "url": f, "page": art_url, "title": title,
                                 "author": author, "licence": lic, "licences": lics, "query": q})
            print(f"  {slug}: {lic}, {len(files)} files; pool {n} sounds, {total >> 20} MB")
    (out / "oga_pool.json").write_text(json.dumps(pool, indent=1))
    print(f"opengameart: {n} sounds, {total >> 20} MB")
    return 0


if __name__ == "__main__":
    sys.exit(main())
