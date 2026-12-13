#!/usr/bin/env python3
"""Films and videos for Sean are shot in the valley, never the old street or a lab's ground (Sean,
2026-12-12; #1882). The gun-carry film (#1885) went out on the old map: `gpu_render.py film FILE` started
the bridge with no world, and `bridge.py start` is the old town unless told otherwise. Every film tool
asks this first and stops with the reason (tools/gpu_render.py's film and filmed run jobs,
tools/lab_film.py), and tests/test_old_street_guard.gd holds every experiments/*/film.txt to it.

    python3 tools/film_world.py check FILE [--game-args=A,B]   # a request or a bridge command file: ok, or why not
    python3 tools/film_world.py films                         # every experiments/**/film.txt: ok, or why not (JSON)

What counts:
  - a `@start` (tools/bridge.py start) in the valley: `--world=valley`, or a story `--mission=` (but the
    farmhouse's, which is in both) with no `--world=` (bridge.py's own rule, Settings.world_for);
  - a bridge command file filmed by `gpu_render.py film` (no `@start` of its own) is given `--world=valley`
    when no --game-args say otherwise, and must say `# film: valley` once someone has walked it there
    (its goto/walk points are the valley's: the old street's were in the same numbers);
  - no lab's own ground: no `*_lab` bridge command (masonry_lab, train_lab, trestle_lab build a lab's set)
    and no `@godot ... -s res://experiments/...` script in a filmed request.
"""
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RULE = "Films and videos for Sean are shot in the valley, never the old street or a lab's ground (Sean, 2026-12-12)"
DECLARED = re.compile(r"^#\s*film:\s*valley\b", re.I)


def game_args_valley(game_args):
    """None if these game args start the valley, else why not."""
    ga = [a for a in (game_args or "").split(",") if a]
    worlds = [a[len("--world="):] for a in ga if a.startswith("--world=")]
    if worlds:
        return None if worlds[-1] == "valley" else f"--world={worlds[-1]} is not the valley"
    if any(a.startswith("--mission=") and a != "--mission=farmhouse" for a in ga):
        return None
    return "no --world=valley (tools/bridge.py starts the old town without it)"


def _opt(words, name):
    for w in words:
        if w.startswith(f"--{name}="):
            return w.split("=", 1)[1]
    return None


def is_film(lines):
    """A request that films: frames encoded, or a game started under the movie writer."""
    return any(l.strip().startswith("@encode") or (l.strip().startswith("@start") and "--movie=" in l)
               for l in lines)


def check_lines(lines, film_mode_args=None):
    """Why these lines can't be filmed (empty: they can). film_mode_args: the --game-args a
    `gpu_render.py film` job starts them with (its own @start), or None for a request with its own."""
    why = []
    starts = 0
    for n, raw in enumerate(lines, 1):
        l = raw.strip()
        if not l or l.startswith("#"):
            continue
        w = l.split()
        if w[0] == "@start":
            starts += 1
            bad = game_args_valley(_opt(w[1:], "game-args"))
            if bad:
                why.append(f"line {n}: @start: {bad}")
        elif w[0] == "@godot" and re.search(r"-s\s+(res://)?experiments/", l):
            why.append(f"line {n}: @godot runs a lab's script (its own ground, not the valley)")
        elif not w[0].startswith("@") and w[0].endswith("_lab"):
            why.append(f"line {n}: `{w[0]}` builds a lab's set (not the valley)")
    if film_mode_args is not None:
        if starts:
            why.append("a film's command file has its own @start: send it with `run`")
        bad = game_args_valley(film_mode_args)
        if bad:
            why.append(f"--game-args: {bad}")
        if not any(DECLARED.match(l.strip()) for l in lines):
            why.append("no `# film: valley` line: walk its points in the valley, then say so in the file")
    return why


def check_file(path, film_mode_args=None):
    return check_lines(open(path).read().splitlines(), film_mode_args)


def refuse(why, what):
    """Stops a film tool with the rule and each reason."""
    sys.exit(f"{what}: refused: {RULE}.\n  " + "\n  ".join(why))


def films():
    """Every experiments/**/film.txt and whether `gpu_render.py film` would take it as it stands."""
    out = {}
    for d, _, fs in os.walk(os.path.join(ROOT, "experiments")):
        if "film.txt" in fs:
            p = os.path.join(d, "film.txt")
            out[os.path.relpath(p, ROOT)] = check_file(p, film_mode_args="--world=valley")
    return dict(sorted(out.items()))


def main(argv):
    if len(argv) >= 2 and argv[0] == "check":
        ga = next((a.split("=", 1)[1] for a in argv[2:] if a.startswith("--game-args=")), None)
        lines = open(argv[1]).read().splitlines()
        film_mode = not any(l.strip().startswith("@") for l in lines)
        why = check_lines(lines, (ga or "--world=valley") if film_mode else None)
        print(json.dumps({"ok": not why, "why": why}))
        return 0 if not why else 1
    if argv[:1] == ["films"]:
        print(json.dumps(films()))
        return 0
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
