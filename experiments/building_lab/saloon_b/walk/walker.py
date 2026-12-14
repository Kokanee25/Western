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
S = G + 0.76                            # the stage's top (A2: on the ground floor)


def w(x, z):
    return round(OX - x, 3), round(OZ - z, 3)


# (where it reaches, the floor's world y, [(x, z) walked], (look x, look height over the floor, z) or None)
# #1917: plan A2 as built (the stage on the bar room's back wall, the change room, the open stair; legs from the plan's
# grid paths, experiments/building_lab/saloon_b/walk/plan_draw.py). The walk as built before A2 is in git (#1880).
ROUTE = [
    ('the walk at the corner', G, [], (11.2, 1.6, 1.3)),
    ('in at the corner doors', G, [(11.30, 1.20), (10.30, 2.40)], (6.0, 1.5, 8.0)),
    ("the bar room's middle", G, [(8.18, 4.88), (7.60, 5.00)], (2.5, 1.3, 6.0)),
    ("at the bar (a drinker's place)", G, [(7.73, 5.12), (7.73, 5.88), (7.68, 5.93), (7.38, 5.98), (7.33, 6.03), (7.28, 6.38), (6.43, 7.23), (4.23, 7.18), (4.13, 7.08), (3.39, 5.50)], (2.3, 1.1, 5.5)),
    ("round the bar's front end", G, [(3.33, 3.83), (3.28, 3.78), (1.12, 2.00)], (1.12, 1.2, 8.0)),
    ('behind the bar to its back end', G, [(1.12, 8.00), (1.30, 12.60)], (1.37, 1.2, 14.0)),
    ('the store room by its door', G, [(1.37, 14.40), (2.00, 16.50)], (4.0, 0.8, 17.0)),
    ("out the store's back door", Y, [(3.00, 21.20), (3.00, 22.60), (3.00, 23.40), (3.00, 24.30)], (3.0, 1.5, 21.0)),
    ('back in, through to the kitchen', G, [(3.00, 23.50), (3.00, 22.60), (3.00, 21.20), (4.98, 20.57), (7.93, 20.57), (8.00, 20.70)], (8.0, 1.0, 21.5)),
    ('the change room', G, [(9.33, 19.88), (9.45, 19.00), (8.48, 17.07), (8.00, 16.00)], (7.0, 1.4, 18.4)),
    ('up the change steps onto the stage', S, [(6.70, 14.80), (6.70, 13.60), (6.70, 12.90)], (4.8, 1.4, 11.5)),
    ('across the stage', S, [(4.80, 11.90)], (4.8, 1.5, 2.0)),
    ("down the stage's front steps", G, [(3.50, 11.30), (3.50, 9.70)], (3.5, 1.5, 4.0)),
    ('the piano corner', G, [(4.18, 10.48), (7.48, 10.53), (7.53, 10.58), (7.78, 11.38)], (9.8, 1.0, 13.0)),
    ('up the open stair to the link', U, [(7.78, 9.18), (9.30, 9.10), (10.00, 7.90), (10.05, 6.60), (10.85, 6.40), (10.85, 7.20), (10.85, 12.00), (10.85, 12.80)], (5.0, 1.5, 8.0)),
    ('the gallery', U, [(11.83, 12.58), (11.88, 12.53), (12.10, 9.00), (12.10, 6.20)], (9.4, -3.2, 7.3)),
    ('the card room', U, [(12.09, 5.00), (10.00, 4.75)], (8.6, 1.0, 2.0)),
    ('out on the street balcony', U, [(11.03, 4.33), (11.73, 3.38), (11.68, 0.88), (11.58, 0.80), (11.58, -1.00)], (11.58, 1.0, -8.0)),
    ('back through the gallery to the dance hall', U, [(11.58, 0.80), (12.09, 5.00), (12.10, 9.00), (11.88, 12.53), (11.83, 12.58), (9.00, 12.85), (7.70, 12.85), (6.70, 12.85), (5.60, 11.60), (5.00, 9.00)], (4.0, 1.0, 12.0)),
    ("the dance hall's back door to the upper hall", U, [(6.70, 12.40, "E"), (6.70, 13.00), (6.70, 14.30)], (1.0, 1.5, 14.3)),
    ('room 6', U, [(1.68, 14.30), (1.70, 18.00)], (1.0, 1.0, 20.5)),
    ('room 5', U, [(1.68, 15.60), (1.68, 14.30), (4.35, 14.30), (4.35, 15.70), (4.30, 18.50)], (3.7, 0.8, 20.9)),
    ('room 4', U, [(4.35, 15.60), (4.35, 14.30), (7.24, 14.30), (7.24, 15.70), (7.20, 18.50)], (6.5, 0.8, 20.9)),
    ('the office', U, [(7.24, 15.60), (7.24, 14.30), (10.13, 14.30), (10.13, 15.70), (10.10, 18.00)], (10.1, 0.8, 21.4)),
    ('out to the landing', U, [(10.13, 15.60), (10.13, 14.30), (0.90, 14.33), (0.50, 14.33), (-0.60, 14.33)], (-0.6, 1.0, 20.0)),
    ('down the outside stair to the yard', Y, [(-0.63, 15.70), (-0.63, 22.40)], (-0.63, 3.0, 15.0)),
    ("in at the stair hall's back door", G, [(3.00, 24.60), (10.72, 24.60), (10.72, 23.90), (10.72, 23.00, "E"), (10.72, 22.40), (10.72, 21.30)], (11.0, 1.4, 15.0)),
    ("the change room's door from the stair hall", G, [(10.90, 15.00), (8.60, 15.00)], (10.9, 1.4, 15.0)),
    ("out the side street's door", G, [(10.98, 14.82), (11.40, 14.40), (11.60, 14.40, "E"), (12.60, 14.40), (13.50, 14.40)], (14.5, 1.0, 14.4)),
    ("back in to the hall stair's foot", G, [(12.20, 14.40), (11.33, 14.97), (11.33, 20.57), (11.38, 20.62), (12.16, 21.00)], (12.16, 3.0, 15.0)),
    ('up the hall stair to the upper hall', U, [(12.16, 20.60), (12.16, 16.00), (12.16, 14.70), (11.00, 14.30)], (2.0, 1.5, 14.3)),
    ('down the open stair to the bar room', G, [(10.85, 12.80), (10.85, 12.00), (10.85, 6.40)], (6.0, 1.3, 4.0)),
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
                gx, gz = w(*legs[-1][:2])
                prev = (gx, fy + 0.05, gz)
            for k, leg in enumerate(legs):
                check.append("walk %.3f %.3f" % w(*leg[:2]))
                if len(leg) > 2 and leg[2] == "E" and k + 1 < len(legs):
                    # A shut door that opens toward you: opened with E from a step back, as a player does
                    # (walked into, `walk` opens it on contact and its leaf swings into the walker).
                    nx, nz = w(*legs[k + 1][:2])
                    check += ["look %.3f %.3f %.3f" % (nx, fy + 1.0, nz), "key E", "wait 1.5"]
            check.append("read player")
            if legs:
                gx, gz = w(*legs[-1][:2])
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
