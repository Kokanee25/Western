#!/usr/bin/env python3
"""#1897 (Sean: "the walker reaching every room in the game"; "a film for the record, shot in the valley"): the player's
walk through the dressed undertaker's, in the valley, as dev-bridge command files.

Writes build/walk/u_check.txt (the walk alone, each leg answered `arrived` or not: run headless) and build/walk/u_film.txt
(the same walk with looks and pauses: the film). Legs in the building's space (x from its east (yard) corner westward, z
back from the front wall), turned into the valley's by the lot (world x = 118.222 - x, z = -10.05 - z). Walk legs are
straight: a waypoint at every door. Reads the replies with --check FILE (the bridge's output) and prints each room
reached or not.

    python3 experiments/building_lab/undertaker/replan/walker.py
    python3 tools/bridge.py run build/walk/u_check.txt --headless --game-args=--world=valley > build/walk/u_check.log
    python3 experiments/building_lab/undertaker/replan/walker.py --check build/walk/u_check.log
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[4]
OX, OZ = 118.222, -10.05
FLOOR_Y = 0.75     # the ground floor's top, world
CELLAR_Y = -1.92   # the cellar's flags, world
YARD_Y = 0.35


def w(x, z):
    return round(OX - x, 3), round(OZ - z, 3)


# (room it reaches, [(x, z), ...] walked, (look x, y over its floor, z) or None, pause s, the floor's y for the look)
ROUTE = [
    ("the street", [], (6.0, 2.2, 0.5), 2.0, FLOOR_Y),
    ("the showroom", [(6.95, 1.5)], (10.25, 1.0, 1.2), 2.0, FLOOR_Y),
    ("the showroom's range", [(7.0, 2.6)], (10.3, 0.8, 3.4), 1.5, FLOOR_Y),
    ("the viewing room", [(5.2, 2.6), (3.75, 2.6), (3.75, 3.8)], (2.25, 0.6, 2.6), 2.5, FLOOR_Y),
    ("the viewing room's door", [(3.75, 2.6), (5.2, 2.6)], None, 0.0, FLOOR_Y),
    ("the workroom", [(6.6, 2.6), (6.6, 5.7), (6.6, 6.8), (4.5, 8.6)], (1.0, 1.0, 7.8), 2.0, FLOOR_Y),
    ("his room", [(4.3, 11.0), (4.3, 12.6)], (2.0, 0.8, 14.4), 1.5, FLOOR_Y),
    ("the body room", [(4.3, 11.0), (5.5, 8.6), (6.9, 7.1), (8.5, 7.1)], (9.34, 1.0, 9.35), 2.0, FLOOR_Y),
    ("the stock room", [(10.35, 7.1), (10.35, 11.3), (10.0, 11.3), (10.0, 12.6)], (10.6, 1.0, 14.35), 1.5, FLOOR_Y),
    ("the stair's head", [(10.0, 11.3), (10.35, 11.3), (10.35, 7.4), (11.34, 7.4), (11.34, 7.9)], (11.34, -1.0, 10.5), 1.0, FLOOR_Y),
    ("the cellar", [(11.34, 11.2), (9.4, 11.2), (9.4, 13.3)], (6.12, 0.9, 12.15), 3.0, CELLAR_Y),
    ("the bulkhead", [(4.6, 13.3), (0.8, 13.3)], (-2.0, 1.6, 13.3), 1.0, CELLAR_Y),
    ("the yard", [(-0.6, 13.3), (-3.6, 13.3), (-3.6, 11.0), (-6.5, 9.4)], (-6.96, 1.4, 14.5), 2.5, YARD_Y),
    ("the yard side of the house", [], (-1.2, 0.6, 12.2), 2.0, YARD_Y),
    ("the side door", [(-4.98, 10.36), (0.8, 10.36)], None, 0.0, FLOOR_Y),
    ("the body room, again", [(3.0, 9.6), (6.9, 7.1), (8.7, 7.1)], None, 0.0, FLOOR_Y),
    ("out to the street", [(8.7, 6.8), (8.7, 5.6), (8.0, 2.0), (6.95, 1.0), (6.95, -0.6)], (6.95, 2.0, -6.0), 1.5, FLOOR_Y),
]


def write():
    out = ROOT / "build/walk"
    out.mkdir(parents=True, exist_ok=True)
    check = ["# #1897: the walker through the dressed undertaker's, every room (walker.py)", "time 15",
             "goto 111.272 0.4 -3.5 0"]
    film = ["# #1897: a film for the record, the dressed undertaker's in the valley (walker.py)", "time 15",
            "goto 111.272 0.4 -3.5 0", "wait 1.5"]
    shots = ["# #1897: a picture in every room, for the blind review (walker.py)", "time 15", "goto 111.272 0.4 -3.5 0", "wait 2"]
    n = 0
    for room, legs, look, pause, fy in ROUTE:
        check.append("# " + room)
        film.append("# " + room)
        for x, z in legs:
            check.append("walk %.3f %.3f" % w(x, z))
            film.append("walk %.3f %.3f" % w(x, z))
        if legs and look:
            # (the pictures put him there: the walk is the headless check's; drawn on lavapipe a frame is ~1 s, and
            # his walk overshoots at that step)
            gx, gz = w(*legs[-1])
            shots.append("goto %.3f %.3f %.3f" % (gx, fy + 0.05, gz))
        if look:
            lx, lz = w(look[0], look[2])
            film.append("look %.3f %.3f %.3f" % (lx, fy + look[1], lz))
            film.append("wait %.1f" % pause)
            n += 1
            shots += ["look %.3f %.3f %.3f" % (lx, fy + look[1], lz), "wait 1.5",
                      "screenshot %s/u_%02d_%s.png" % (out, n, room.replace("the ", "").replace(" ", "_").replace("'", "").replace(",", ""))]
    check.append("read player")
    (out / "u_check.txt").write_text("\n".join(check) + "\n")
    (out / "u_film.txt").write_text("\n".join(film) + "\n")
    (out / "u_shots.txt").write_text("\n".join(shots) + "\n")
    print("wrote build/walk/u_check.txt (%d walks) and u_film.txt" % sum(len(r[1]) for r in ROUTE))


def check(log):
    replies = [json.loads(l) for l in Path(log).read_text().splitlines() if l.startswith("{")]
    walks = [r for r in replies if "arrived" in r]
    i = 0
    ok = True
    for room, legs, *_ in ROUTE:
        got = walks[i:i + len(legs)]
        i += len(legs)
        bad = [(legs[k], g.get("at")) for k, g in enumerate(got) if not g.get("arrived")]
        if len(got) < len(legs):
            bad.append(("no answer", None))
        ok = ok and not bad
        print("%-26s %s" % (room, "reached" if not bad else "NOT: %s" % bad))
    print("every room reached" if ok else "NOT every room reached")
    return 0 if ok else 1


if __name__ == "__main__":
    if "--check" in sys.argv:
        sys.exit(check(sys.argv[sys.argv.index("--check") + 1]))
    write()
