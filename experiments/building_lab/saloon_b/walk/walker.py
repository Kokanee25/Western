#!/usr/bin/env python3
"""#1880 step 1: the walker through saloon B as built, in the valley (region `saloon`), as dev-bridge command files.

Each leg is walked with the player's own body (`walk X Z`: answers `arrived` or where it stopped); a room counts reached
when every leg into it arrives. Legs are in the building's space (spec config/buildings/saloon_b.json: x from the yard
wall west to the side street, z back from Main Street), turned into the valley's by its lot (world x = 20.4 - x,
z = -10.05 - z). Shots: a picture at each stop for the report (drawn, lavapipe).

    python3 experiments/building_lab/saloon_b/walk/walker.py              # -> build/walk/sb_check.txt, sb_shots.txt
    VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json python3 tools/bridge.py start --game-args=--world=valley,--region=saloon,--real
    python3 tools/bridge.py "$(cat build/walk/sb_check.txt)" ...   (or: run FILE)
    python3 experiments/building_lab/saloon_b/walk/walker.py --check build/walk/sb_check.log
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[4]
OX, OZ = 20.4, -10.05
G, U, C, Y = 1.10, 5.06, -1.77, 0.15   # world y of the ground floor, the upper floor, the cellar, the yard


def w(x, z):
    return round(OX - x, 3), round(OZ - z, 3)


# (where it reaches, the floor's world y, [(x, z) walked], (look x, look height over the floor, z) or None)
ROUTE = [
    ("the walk at the corner", G, [], (11.2, 1.6, 1.3)),
    ("in at the corner doors", G, [(11.3, 1.2), (10.3, 2.4)], (6.0, 1.5, 8.0)),
    ("the bar room's middle", G, [(7.6, 5.5)], (2.5, 1.3, 6.0)),
    ("at the bar (a drinker's place)", G, [(3.45, 5.2)], (2.3, 1.1, 5.2)),
    ("round the bar's front end", G, [(3.4, 1.4), (1.15, 1.4)], (1.15, 1.2, 8.0)),
    ("behind the bar to its back end", G, [(1.15, 6.0), (1.15, 12.4)], (1.27, 1.2, 14.0)),
    ("the store room by its door", G, [(1.27, 13.0), (1.27, 14.4), (1.8, 16.0)], (4.0, 0.8, 17.0)),
    ("out the store's back door", Y, [(3.0, 20.9), (3.0, 22.3), (3.0, 24.6)], (3.0, 1.5, 21.0)),
    ("back in, through to the kitchen", G, [(3.0, 22.3), (3.0, 20.6), (5.5, 20.6), (6.8, 20.6), (8.0, 20.7)], (8.0, 1.0, 21.5)),
    ("the gaming room", G, [(9.45, 20.0), (9.45, 19.0), (8.6, 16.0)], (7.0, 1.4, 18.4)),
    ("through the arch to the piano", G, [(8.15, 14.2), (8.15, 12.6), (10.2, 11.8)], (9.8, 1.0, 13.0)),
    ("the stair hall", G, [(10.96, 12.6), (10.96, 14.2), (10.9, 16.5)], (12.2, 1.5, 18.0)),
    ("out the side street's door", G, [(11.6, 14.4), (12.4, 14.4), (13.5, 14.4)], (14.5, 1.0, 14.4)),
    ("back in to the stair's foot", G, [(12.2, 14.4), (11.0, 14.4), (10.9, 20.9), (12.16, 21.0)], (12.16, 3.0, 15.0)),
    ("up the stair to the upper hall", U, [(12.16, 14.7), (11.0, 14.3)], (2.0, 1.5, 14.3)),
    ("the dance hall by its door", U, [(6.6, 14.3), (6.6, 12.7), (5.0, 7.0)], (4.0, 1.5, 12.0)),
    ("the stage's steps and the stage", U, [(6.6, 11.75), (4.0, 11.9)], (4.0, 1.4, 2.0)),
    ("the wing's steps, the wing", U, [(2.0, 11.9), (1.3, 12.3)], (1.58, 1.4, 13.6)),
    ("the wing's door to the hall", U, [(1.58, 13.0), (1.58, 14.3)], (1.58, 1.4, 17.0)),
    ("the dressing room (room 6)", U, [(1.58, 15.8), (1.5, 18.0)], (1.0, 1.2, 20.3)),
    ("room 5", U, [(1.58, 15.8), (1.58, 14.3), (4.25, 14.3), (4.25, 15.8), (4.2, 18.5)], (3.7, 0.8, 20.9)),
    ("room 4", U, [(4.25, 15.8), (4.25, 14.3), (7.14, 14.3), (7.14, 15.8), (7.1, 18.5)], (6.5, 0.8, 20.9)),
    ("room 3", U, [(7.14, 15.8), (7.14, 14.3), (10.03, 14.3), (10.03, 15.8), (10.0, 18.5)], (9.6, 0.8, 20.9)),
    ("the link over the well's back", U, [(10.03, 15.8), (10.03, 14.3), (10.5, 12.8)], (9.4, -2.5, 8.0)),
    ("the gallery", U, [(12.1, 12.6), (12.1, 9.0), (12.1, 6.2)], (9.4, -3.2, 7.3)),
    ("the office", U, [(12.09, 5.0), (11.0, 3.0)], (10.2, 1.0, 0.5)),
    ("out on the street balcony", U, [(11.58, 1.0), (11.58, -1.0)], (11.58, 1.0, -8.0)),
    ("back through the office, the hall, out to the landing", U,
     [(11.58, 1.0), (11.0, 3.0), (12.09, 5.0), (12.1, 6.2), (12.1, 12.6), (10.5, 13.0), (8.0, 14.3), (0.6, 14.33), (-0.6, 14.33)],
     (-0.6, 1.0, 20.0)),
    ("down the outside stair to the yard", Y, [(-0.63, 15.7), (-0.63, 22.4)], (-0.63, 3.0, 15.0)),
]
# The cellar: the trap's stair, tried apart (its head is at the trap's end against the bar room's back wall).
CELLAR = [
    ("the store room beside the trap", G, [(2.5, 14.7)], (3.6, -0.5, 14.6)),
    ("onto the trap's stair from its side", C, [(3.6, 14.2), (3.6, 17.5)], (2.0, 1.2, 10.0)),
]


def write():
    out = ROOT / "build/walk"
    out.mkdir(parents=True, exist_ok=True)
    sx, sz = w(11.9, -1.05)
    check = ["# #1880: the walker through saloon B (walker.py)", "time 14", "wait 3", "goto %.3f %.3f %.3f 0" % (sx, G, sz)]
    shots = list(check)
    n = 0
    prev = None   # where the last room's walk should have ended: each room starts there (goto), so one stop fails one room
    for part in (ROUTE, [("-", G, [], None)], CELLAR):
        for room, fy, legs, look in part:
            if room == "-":
                gx, gz = w(2.5, 14.7)
                check += ["# the cellar, apart", "goto %.3f %.3f %.3f 0" % (gx, G, gz)]
                shots += ["goto %.3f %.3f %.3f 0" % (gx, G, gz)]
                prev = None
                continue
            check.append("# " + room)
            if prev:
                check.append("goto %.3f %.3f %.3f" % prev)
            if legs:
                gx, gz = w(*legs[-1])
                prev = (gx, fy + 0.05, gz)
            for x, z in legs:
                check.append("walk %.3f %.3f" % w(x, z))
            check.append("read player")
            if legs:
                gx, gz = w(*legs[-1])
                shots.append("goto %.3f %.3f %.3f" % (gx, fy + 0.05, gz))
            if look:
                lx, lz = w(look[0], look[2])
                n += 1
                shots += ["look %.3f %.3f %.3f" % (lx, fy + look[1], lz), "wait 1",
                          "screenshot %s/sb_%02d.png" % (out, n)]
    (out / "sb_check.txt").write_text("\n".join(check) + "\n")
    (out / "sb_shots.txt").write_text("\n".join(shots) + "\n")
    print("wrote build/walk/sb_check.txt (%d walks), sb_shots.txt (%d pictures)" % (sum(1 for l in check if l.startswith("walk")), n))


def check(log):
    replies = [json.loads(l) for l in Path(log).read_text().splitlines() if l.startswith("{")]
    walks = [r for r in replies if r.get("cmd", "").startswith("walk")]
    players = [r for r in replies if r.get("cmd") == "read player"]
    i = 0
    lines = []
    for k, (room, fy, legs, look) in enumerate(ROUTE + CELLAR):
        got = walks[i:i + len(legs)]
        i += len(legs)
        at = players[k]["player"]["at"] if k < len(players) else None
        bad = []
        for j, g in enumerate(got):
            if not g.get("arrived"):
                bad.append("leg %d to %s stopped at %s" % (j + 1, legs[j], g.get("at")))
        if len(got) < len(legs):
            bad.append("no answer")
        lines.append("%-48s %s  (ends at %s)" % (room, "reached" if not bad else "NOT: " + "; ".join(bad), at))
    print("\n".join(lines))
    return lines


if __name__ == "__main__":
    if "--check" in sys.argv:
        check(sys.argv[sys.argv.index("--check") + 1])
    else:
        write()
