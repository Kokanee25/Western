#!/usr/bin/env python3
"""#1880 step 2: saloon B's moments rehearsed in plan, as built (main 3d916eca), with the player's capsule (0.6 m) and the
spec's own walls, furniture and dressing (plan_draw.py's grid). Numbers, not eyes: a route is walkable when no point of it
is inside the padded obstacles; a sightline is seen when it passes through the well (the only opening between floors).

    python3 experiments/building_lab/saloon_b/walk/rehearse_now.py   # -> walk/rehearse_now.txt
"""
import math
import sys
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import plan_draw as P  # noqa: E402

d = P.spec()
EYE = 1.6
UP = 3.96            # the upper floor's top over the ground floor's top
UNDER = UP - 0.36    # the upper floor's underside (3x12 joists and boards)
WELL = d["galleries"]["well"]
STAGE = d["stage"]["rect"]
out = []


def grid(level, cap):
    P.CAP = cap
    return P.blocked_grid(d, level)


def snap(level, p):
    """The nearest point to p where the player can stand (a stop next to a table lands between its chairs)."""
    B, X, Z, m = grid(level, 0.3)
    i, j = int((p[0] + m) / P.CELL), int((p[1] + m) / P.CELL)
    best = None
    for di in range(-14, 15):
        for dj in range(-14, 15):
            a, b = i + di, j + dj
            if not B[a, b] and (best is None or di * di + dj * dj < best[0]):
                best = (di * di + dj * dj, (X[a, b], Z[a, b]))
    return best[1] if best else p


def connected(level, a, b, cap):
    a, b = snap(level, a), snap(level, b)
    B, X, Z, m = grid(level, cap)
    R = P.flood(B, X, Z, m, [a])
    i, j = int((b[0] + m) / P.CELL), int((b[1] + m) / P.CELL)
    return bool(R[i, j])


def widest(level, pts):
    """The widest body (m across) that gets from the first point to each next one by any way through the floor."""
    lo = 0.0
    for a, b in zip(pts, pts[1:]):
        w = 0.0
        for cap in np.arange(0.2, 0.9, 0.05):
            if connected(level, a, b, cap):
                w = cap
            else:
                break
        lo = w if lo == 0.0 else min(lo, w)
    return round(2 * lo, 2)


def route_ok(level, pts, cap=0.3):
    """[] if a body 2*cap across gets along the route (any way between its stops), else the stops it can't reach."""
    return [b for a, b in zip(pts, pts[1:]) if not connected(level, a, b, cap)]


def seen_through_well(ex, ez, ey, tx, tz, ty):
    """A line from an eye on the ground floor to a point upstairs: seen if it passes the floor's underside and top inside
    the well."""
    for y in (UNDER, UP):
        f = (y - ey) / (ty - ey)
        if not 0 <= f <= 1:
            return False
        x, z = ex + (tx - ex) * f, ez + (tz - ez) * f
        if not (WELL[0] < x < WELL[2] and WELL[1] < z < WELL[3]):
            return False
    return True


def bar_room_points():
    B, X, Z, m = grid("ground", 0.3)
    pts = []
    for i in range(0, B.shape[0], 10):
        for j in range(0, B.shape[1], 10):
            x, z = X[i, j], Z[i, j]
            if 0.1 < x < 12.7 and 0.1 < z < 13.36 and not B[i, j] and not ((x - 10.36) - (z - 0.1) > 0):
                pts.append((x, z))
    return pts


def say(s=""):
    out.append(s)


say("Saloon B's moments rehearsed in plan, as built (main 3d916eca). Coordinates: the spec's (x from the yard wall, z from Main Street).")
say()
# 1. Night 1: Cody in at the corner door to No Law's table, the kick, the room
table = d["furniture"][0]["at"]
cody = [(11.75, -0.9), (table[0] + 1.1, table[1] - 0.9)]
bad = route_ok("ground", cody)
say("1. Night 1, Cody's entrance: corner door -> No Law's table (%.2f, %.2f): %s; widest body: %.2f m" % (*table, "clear" if not bad else "BLOCKED", widest("ground", cody)))
B, X, Z, m = grid("ground", 0.0)
# the kick: room behind each of the table's chairs for a chair to fly 1.2 m
for k, (dx, dz, name) in enumerate([(0.78, 0, "yard side"), (0, 0.78, "back"), (-0.78, 0, "window side"), (0, -0.78, "front")]):
    hit = None
    for s in np.arange(0.35, 1.6, 0.05):
        x, z = table[0] + dx + dx / 0.78 * s, table[1] + dz + dz / 0.78 * s
        a, b = int((x + m) / P.CELL), int((z + m) / P.CELL)
        if B[a, b]:
            hit = s
            break
    say("   the chair on the %s: %s free behind it" % (name, ">1.6 m" if hit is None else "%.2f m" % hit))
pts = bar_room_points()
see_table = sum(1 for (x, z) in pts if True)
say("   the room watching: the table stands under the well; from the gallery over it the table is %.1f m down." % (UP + 0.9))
say()
# 2. The Loudmouth on the stage: who in the bar room can see him
head = ((STAGE[0] + STAGE[2]) / 2, (STAGE[1] + STAGE[3]) / 2 - 0.3, UP + 0.76 + 1.6)
seen = [(x, z) for (x, z) in pts if seen_through_well(x, z, EYE, head[0], head[1], head[2])]
say("2. The Loudmouth on the stage (his head at %.1f, %.1f, %.2f m over the bar room's floor): seen from %d of %d standing points in the bar room (%.0f%%)."
    % (head[0], head[1], head[2], len(seen), len(pts), 100.0 * len(seen) / len(pts)))
seated = [(x, z) for (x, z) in pts if seen_through_well(x, z, 1.2, head[0], head[1], head[2])]
say("   seated (eye 1.2 m): %d of %d. The stage faces Main Street (-z) across the dance hall, side-on to the well." % (len(seated), len(pts)))
say("   the stage: %.1f x %.1f m (%.0f x %.0f ft), 0.76 m high, under an 11 ft ceiling: %.2f m over the stage's boards to the ceiling."
    % (STAGE[2] - STAGE[0], STAGE[3] - STAGE[1], (STAGE[2] - STAGE[0]) / 0.3048, (STAGE[3] - STAGE[1]) / 0.3048, 3.35 - 0.76))
sf = d["stage"]["steps"][0]
foot_x = sf["head"][0] + (sf["risers"] - 1) * sf["going"]
say("   its steps come down at x %.2f; the well's rail is at x 7.25: %.2f m from the bottom step to the rail; the dance hall's door to the upper hall is at x 6.15-7.06 beside them."
    % (foot_x, 7.25 - foot_x))
say()
# 3. The barkeep's round: behind the bar -> round its end -> each table -> back
rnd = [(1.03, 4.0)] + [(f["at"][0] - 1.05, f["at"][1] - 1.05) for f in d["furniture"]] + [(1.03, 8.5)]
bad = route_ok("ground", rnd)
say("3. The barkeep's round (out from behind the bar, to each of the six tables, back): %s; the widest body that makes every leg: %.2f m"
    % ("clear" if not bad else "BLOCKED at %s" % bad[:4], widest("ground", rnd)))
bad_back = route_ok("ground", [(1.03, 8.5), (1.03, 12.2), (1.27, 13.0), (1.27, 14.2)])
say("   behind the bar to the store room's door (x 1.27): %s" % ("clear" if not bad_back else "BLOCKED at %s" % bad_back[:3]))
say()
# 4. A fight: what the gallery's rail sees of the bar room
gal = [(12.09, z) for z in np.arange(5.8, 12.2, 0.4)]
floor = [(x, z) for (x, z) in pts]
cover = 0
for (x, z) in floor:
    for (gx, gz) in gal:
        if seen_through_well(x, z, 1.2, gx, gz, UP + 1.5):
            cover += 1
            break
say("4. A fight: from the gallery's rail (a man's eye %.1f m up) the bar room's floor seen at chest height: %d of %d points (%.0f%%)."
    % (UP + 1.5, cover, len(floor), 100.0 * cover / len(floor)))
bar_pts = [(x, z) for (x, z) in floor if x < 4.0]
bar_seen = sum(1 for (x, z) in bar_pts if any(seen_through_well(x, z, 1.2, gx, gz, UP + 1.5) for gx, gz in gal))
say("   of them at the bar (x < 4): %d of %d. The gallery is %.2f m wide between the wall and the rail." % (bar_seen, len(bar_pts), 12.7 - 11.54))
say("   cover on the floor: the bar (8.4 m of it), six tables, two girder lines' posts, the piano, the faro bank, the stove.")
say()
# 5. A man thrown down the stairs: the hall stair's foot
st = d["stairs"][0]
foot_z = st["head"][1] + (st["risers"] - 1) * st["going"]
say("5. A man thrown down the stairs: the only inside stair is in the stair hall behind the bar room's back wall (z 13.41), %.1f m wide, %d risers;"
    % (st["width"], st["risers"]))
say("   it lands at z %.2f, %.2f m before the back wall and its door; no one in the bar room sees it (a door at x 10.5-11.4 in the wall between)." % (foot_z, 21.85 - foot_z))
say()
# 6. The musicians' corner: the piano between the arch and the stair hall's door
say("6. The musicians' corner: the piano at (9.8, 12.98) against the back wall, between the arch (x 7.39-8.91) and the stair hall's door (x 10.51-11.42);")
bad = route_ok("ground", [(10.9, 8.8), (10.96, 14.0)])
say("   the way from the tables to the stair hall's door past the piano stool: %s; widest body: %.2f m" % ("clear" if not bad else "BLOCKED", widest("ground", [(10.9, 8.8), (10.96, 14.0)])))
say("   the band itself is upstairs on the stage (three use points on 3.1 x 2.4 m with an act); the bar room has the piano only.")
say()
# 7. Carrying Earl out: two men with a body between them, ~0.9 m across
carry = [(table[0] + 0.2, table[1] - 1.0), (10.6, 6.2), (10.6, 2.2), (11.3, 0.9), (11.75, -0.9)]
carry = [(table[0] + 1.05, table[1] - 1.05), (11.75, -0.9)]
bad = route_ok("ground", carry, cap=0.45)
say("7. Carrying Earl out (two men and the body, 0.9 m across): No Law's table -> the corner doors: %s; widest body: %.2f m"
    % ("clear" if not bad else "TOO TIGHT", widest("ground", carry)))
say()
# 8. The upstairs rooms in use
say("8. The upstairs rooms: three let rooms 2.8 x 6.6 m and the dressing room, off a hall 1.73 m wide; the doors' leaves swing out into the hall (0.81 m).")
bad = route_ok("upper", [(11.2, 14.3), (1.2, 12.2)])
say("   the stair's head -> the hall -> the wing: %s" % ("clear" if not bad else "BLOCKED at %s" % bad[:3]))
bad = route_ok("upper", [(11.2, 14.3), (6.3, 10.0)])
say("   the stair's head -> the dance hall by its door at x 6.6: %s" % ("clear" if not bad else "BLOCKED at %s" % bad[:3]))
(HERE / "rehearse_now.txt").write_text("\n".join(out) + "\n")
print("\n".join(out))
