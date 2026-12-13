#!/usr/bin/env python3
"""The tour's page on GitHub Pages (/tour/): the playthroughs (#1855) and the latest build's tour video to watch on a phone,
and links to the few before it on the "tour" release. Only the newest film goes on Pages, as
latest.mp4 (#1458: the site has to stay under GitHub's 1 GB; every film kept made it 2 GB).

    python3 tools/tour_page.py site/tour --repo=OWNER/NAME [--settings="what the render left out"] [--root]

With --root it also writes the site's root index.html (the folder above): links to the tour and to the
latest Release, since Pages holds only this page (#1658: no web build).

With --repo it lists the release's films (gh api) and downloads only the newest. Without it, it
works on the build-<N>.mp4 files already in the folder (tests, a local run).
"""
import html
import json
import os
import re
import shutil
import subprocess
import sys

KEEP = 8
# The tour moved from the old test street to the valley after build 7000 (#1753, 2026-12-09): the films
# before are the old map, never shown (Sean, 2026-12-12: the page showed the old map for days).
FIRST_VALLEY_BUILD = 7001
FILM = re.compile(r"build-(\d+)\.mp4")
# The playthrough films (#1855, tools/playthrough.py): the newest on the page, first; the newest
# PLAYS_ON_PAGES play there (in plays/), the rest link to the `playthrough` release.
PLAYS_LISTED = 12
PLAYS_ON_PAGES = 4
PLAY = re.compile(r"play-(\d+)-([a-z0-9_]+)-(\d+)\.json")


def _download(repo, asset_id, path):
    with open(path, "wb") as out:
        ok = subprocess.run(["gh", "api", f"repos/{repo}/releases/assets/{asset_id}",
                             "-H", "Accept: application/octet-stream"], stdout=out).returncode == 0
    if not ok and os.path.exists(path):
        os.remove(path)
    return ok


def playthroughs(folder, repo):
    """The playthroughs, newest first: [summary dicts with `src` (on the page or the release) and `vtt`]."""
    plays = os.path.join(folder, "plays")
    os.makedirs(plays, exist_ok=True)
    if repo:
        try:
            out = subprocess.run(["gh", "api", f"repos/{repo}/releases/tags/playthrough", "--jq",
                                  "[.assets[] | [.name, .id]]"], check=True, capture_output=True, text=True).stdout
            assets = dict(json.loads(out))
        except (OSError, subprocess.CalledProcessError, ValueError):
            assets = {}   # no playthrough yet
        names = sorted((n for n in assets if PLAY.fullmatch(n)), key=_play_key)[:PLAYS_LISTED]
        for i, n in enumerate(names):
            _download(repo, assets[n], os.path.join(plays, n))
            stem = n[:-5]
            if i < PLAYS_ON_PAGES:
                for ext in (".mp4", ".vtt"):
                    if stem + ext in assets:
                        _download(repo, assets[stem + ext], os.path.join(plays, stem + ext))
    found = sorted((n for n in os.listdir(plays) if PLAY.fullmatch(n)), key=_play_key)[:PLAYS_LISTED]
    base = f"https://github.com/{repo}/releases/download/playthrough/" if repo else ""
    out = []
    for n in found:
        try:
            s = json.load(open(os.path.join(plays, n)))
        except ValueError:
            continue
        stem = n[:-5]
        here = os.path.exists(os.path.join(plays, stem + ".mp4"))
        s["src"] = f"plays/{stem}.mp4" if here else (base + stem + ".mp4" if s.get("film") else "")
        s["on_page"] = here
        s["vtt"] = f"plays/{stem}.vtt" if here and os.path.exists(os.path.join(plays, stem + ".vtt")) else ""
        out.append(s)
    return out


def _play_key(name):
    m = PLAY.fullmatch(name)
    return (-int(m.group(1)), int(m.group(3))) if m else (0, 0)


def plays_html(plays):
    if not plays:
        return ""
    rows = []
    for s in plays:
        head = (f'<p class="pt"><b>{html.escape(s.get("chunk", ""))}</b>, run {html.escape(str(s.get("run", "")))}: '
                f'{html.escape(s.get("title", ""))} <span class="when">({html.escape(str(s.get("when", ""))[:10])}'
                + (f', ${float(s["cost_pod"]):.2f} the pod' if s.get("cost_pod") is not None else "") + ")</span></p>")
        if s.get("on_page"):
            track = (f'<track kind="captions" src="{s["vtt"]}" srclang="en" label="The bot\'s notes">'
                     if s.get("vtt") and not s.get("captions_burned") else "")
            film = f'<video src="{s["src"]}" controls playsinline preload="metadata">{track}</video>'
        elif s.get("src"):
            film = f'<p><a href="{html.escape(s["src"])}">The film</a> (on the release)</p>'
        else:
            film = ""
        notes = "".join(f'<li>{int(n["t"]) // 60}:{int(n["t"]) % 60:02d} {html.escape(n["text"])}</li>'
                        for n in s.get("notes", []))
        notes = f'<details><summary>The bot\'s notes ({len(s.get("notes", []))})</summary><ul>{notes}</ul></details>' \
            if notes else ""
        rows.append(f'<div class="play">{head}{film}<p class="cap">{html.escape(s.get("line", ""))}</p>{notes}</div>')
    return ('<h2 id="plays" style="font-size:19px">Playthroughs</h2>\n<p class="note">The bot plays a chunk with a '
            "player's keys; the yellow captions are where a player would be lost. Newest first.</p>\n"
            + "\n".join(rows))


def release_films(repo):
    """The tour release's films, [(build, name, asset id)], from the REST API (no download)."""
    try:
        out = subprocess.run(["gh", "api", f"repos/{repo}/releases/tags/tour", "--jq", "[.assets[] | [.name, .id]]"],
                             check=True, capture_output=True, text=True).stdout
    except (OSError, subprocess.CalledProcessError) as e:
        print(f"::warning::tour page: the tour release couldn't be listed ({e}); no films")
        return []
    return [(int(m.group(1)), n, i) for n, i in json.loads(out) if (m := FILM.fullmatch(n))]


def main(argv):
    if not argv:
        print(__doc__)
        return 1
    folder = argv[0]
    settings = next((a.split("=", 1)[1] for a in argv[1:] if a.startswith("--settings=")), "")
    repo = next((a.split("=", 1)[1] for a in argv[1:] if a.startswith("--repo=")), "")
    os.makedirs(folder, exist_ok=True)
    local = [(int(m.group(1)), f, 0) for f in os.listdir(folder) if (m := FILM.fullmatch(f))]
    films = {n: (n, f, i) for n, f, i in (release_films(repo) if repo else [])}
    films.update({v[0]: v for v in local})
    videos = sorted((v for v in films.values() if v[0] >= FIRST_VALLEY_BUILD), reverse=True)[:KEEP]
    base = f"https://github.com/{repo}/releases/download/tour/" if repo else ""
    if videos and repo and videos[0] not in local:
        with open(os.path.join(folder, videos[0][1]), "wb") as out:
            got = subprocess.run(["gh", "api", f"repos/{repo}/releases/assets/{videos[0][2]}",
                                  "-H", "Accept: application/octet-stream"], stdout=out).returncode
        if got != 0:
            os.remove(os.path.join(folder, videos[0][1]))
            print(f"::warning::tour page: {videos[0][1]} didn't download; no films")
            videos = []
    if videos:
        shutil.copyfile(os.path.join(folder, videos[0][1]), os.path.join(folder, "latest.mp4"))
    # On Pages only latest.mp4: the older films are links to the release. Locally they stay as files.
    drop = [v[1] for v in local + videos[:1]] if repo else [v[1] for v in local if v not in videos]
    for f in drop:
        if os.path.exists(os.path.join(folder, f)):
            os.remove(os.path.join(folder, f))
    rows = "\n".join(
        f'<li><a href="{base}{f}">Build {n}</a></li>' for n, f, _ in videos[1:])
    latest = (f'<video src="latest.mp4" controls playsinline preload="metadata"></video>'
              f'<p class="cap">Build {videos[0][0]}</p>') if videos else "<p>No valley tour yet: the camera tour is too slow to draw on the free runners since it moved to the valley.</p>"
    note = f'<p class="note">{html.escape(settings)}</p>' if settings else ""
    plays = plays_html(playthroughs(folder, repo))
    page = f"""<!doctype html>
<html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Salt Creek: playthroughs and the tour</title>
<style>
body {{ margin: 0; padding: 16px; background: #15100c; color: #ead9bf; font: 16px/1.4 Georgia, serif; }}
h1 {{ font-size: 22px; margin: 0 0 12px; }}
video {{ width: 100%; max-width: 1280px; background: #000; border-radius: 4px; }}
.cap {{ margin: 6px 0 16px; color: #c9a97a; }}
.pt {{ margin: 18px 0 6px; }}
.when {{ color: #9c8a70; font-size: 13px; }}
details {{ margin: -8px 0 16px; font-size: 14px; }}
.note {{ font-size: 13px; color: #9c8a70; }}
a {{ color: #e8b56a; }}
ul {{ padding-left: 20px; }}
</style></head><body>
<h1>Salt Creek</h1>
{plays}
<h2 style="font-size:19px">The tour</h2>
{latest}
{note}
<h2 style="font-size:17px">Earlier builds</h2>
<ul>{rows or "<li>none yet</li>"}</ul>
<p><a href="../">Salt Creek</a></p>
</body></html>
"""
    with open(os.path.join(folder, "index.html"), "w") as f:
        f.write(page)
    if "--root" in argv[1:]:
        write_root(os.path.dirname(os.path.abspath(folder)), repo)
    print(f"tour page: {len(videos)} videos")
    return 0


def write_root(site, repo):
    """The site's front page: the tour, and the latest Release to download (#1658)."""
    release = f"https://github.com/{repo}/releases/latest" if repo else "#"
    page = f"""<!doctype html>
<html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Salt Creek</title>
<style>
body {{ margin: 0; padding: 16px; background: #15100c; color: #ead9bf; font: 18px/1.5 Georgia, serif; }}
h1 {{ font-size: 24px; margin: 0 0 12px; }}
a {{ color: #e8b56a; }}
</style></head><body>
<h1>Salt Creek</h1>
<ul>
<li><a href="tour/#plays">Playthroughs</a>: the bot playing a chunk, filmed on demand (#1855).</li>
<li><a href="tour/">The tour</a>: the latest build's camera tour, to watch on a phone.</li>
<li><a href="{html.escape(release)}">The latest build</a>: Windows and Linux downloads.</li>
</ul>
</body></html>
"""
    with open(os.path.join(site, "index.html"), "w") as f:
        f.write(page)


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
