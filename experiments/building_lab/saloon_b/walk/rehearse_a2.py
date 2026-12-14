#!/usr/bin/env python3
"""#1917: saloon B's moments rehearsed in plan as built to A2 (rehearse_now.py's, #1880, on the A2 spec), with the player's capsule (0.6 m) and the
spec's own walls, furniture and dressing (plan_draw.py's grid). Numbers, not eyes: a route is walkable when no point of it
is inside the padded obstacles; a sightline is seen when it passes through the well (the only opening between floors).

    python3 experiments/building_lab/saloon_b/walk/rehearse_a2.py   # -> walk/rehearse_a2.txt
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



def no_walls_grid(level):
    """Where sight stops on a floor: walls and posts only (tables, chairs and the bar's top are under an eye)."""
    e = dict(d)
    e["furniture"] = []
    e["dressing"] = {"batches": {}}
    P.CAP = 0.0
    return P.blocked_grid(e, level)


def sight_2d(G, a, b):
    B, X, Z, m = G
    n = int(math.hypot(b[0] - a[0], b[1] - a[1]) / 0.05) + 1
    for k in range(1, n):
        x, z = a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n
        on_stage = STAGE[0] - 0.15 <= x <= STAGE[2] + 0.15 and STAGE[1] - 0.15 <= z <= STAGE[3]  # (the grid's cells round its edge out)
        if B[int((x + m) / P.CELL), int((z + m) / P.CELL)] and not on_stage:
            return False
    return True


def fur(fid):
    for f in d["furniture"]:
        if f.get("id") == fid:
            return f["at"]
    return d["furniture"][0]["at"]


say("Saloon B's moments rehearsed in plan, as built to A2 (#1917). Coordinates: the spec's (x from the yard wall, z from Main Street).")
say()
pts = [p for p in bar_room_points() if not (STAGE[0] - 0.3 < p[0] < STAGE[2] + 0.3 and p[1] > STAGE[1] - 0.3)]
G0 = no_walls_grid("ground")
# 1. Night 1
table = fur("no_law_table")
cody = [(11.75, -0.9), (table[0] + 1.1, table[1] - 0.9)]
bad = route_ok("ground", cody)
say("1. Night 1, Cody's entrance: corner door -> No Law's table (%.2f, %.2f): %s; widest body: %.2f m" % (*table, "clear" if not bad else "BLOCKED", widest("ground", cody)))
B, X, Z, m = grid("ground", 0.0)
for dx, dz, name in [(0.78, 0, "side street's side"), (0, 0.78, "back"), (-0.78, 0, "bar's side"), (0, -0.78, "front")]:
    hit = None
    for s in np.arange(0.35, 1.6, 0.05):
        x, z = table[0] + dx + dx / 0.78 * s, table[1] + dz + dz / 0.78 * s
        if B[int((x + m) / P.CELL), int((z + m) / P.CELL)]:
            hit = s
            break
    say("   the chair on the %s: %s free behind it" % (name, ">1.6 m" if hit is None else "%.2f m" % hit))
st_open = [s for s in d["stairs"] if s["id"] == "open"][0]
foot = (st_open["head"][0] + st_open["width"] / 2, st_open["head"][1] - (st_open["risers"] - 1) * st_open["going"])
say("   the open stair's foot (%.2f, %.2f): %.2f m from the table's middle." % (*foot, math.hypot(foot[0] - table[0], foot[1] - table[1])))
say()
# 2. The stage
sc = ((STAGE[0] + STAGE[2]) / 2, (STAGE[1] + STAGE[3]) / 2)
seen = [p for p in pts if sight_2d(G0, p, sc)]
say("2. The act on the stage (%.1f x %.1f m, %.0f x %.0f ft, %.2f m high, on the bar room's back wall): its middle seen from %d of %d standing points in the bar room (%.0f%%, at least: a plan has no heights, so the bar and the chairs count as blocking; the girder post at (4.54, 10.06) is the most of the rest)."
    % (STAGE[2] - STAGE[0], STAGE[3] - STAGE[1], (STAGE[2] - STAGE[0]) / 0.3048, (STAGE[3] - STAGE[1]) / 0.3048, d["stage"].get("height", 0.76), len(seen), len(pts), 100.0 * len(seen) / len(pts)))
gal = [(12.09, z) for z in np.arange(5.8, 12.2, 0.4)]
head_y = 0.76 + 1.6
gseen = any(seen_through_well(sc[0], sc[1], head_y, gx, gz, UP + 1.5) for gx, gz in gal)
gpts = sum(1 for gx, gz in gal if seen_through_well(sc[0], sc[1], head_y, gx, gz, UP + 1.5))
say("   from the gallery's rail (eye %.1f m): the act's head seen from %d of %d places along it." % (UP + 1.5, gpts, len(gal)))
bad = route_ok("ground", [(10.72, 21.3), (10.4, 15.0), (8.6, 15.0), (6.75, 14.7), (6.7, 12.9)])
say("   the acts' way in: the stair hall's back door -> the change room's door -> the change steps -> the stage: %s" % ("clear" if not bad else "BLOCKED at %s" % bad[:3]))
say()
# 3. The barkeep's round
ba = [u["at"] for u in d["use_points"] if u["id"] == "barman_a"][0]
bb = [u["at"] for u in d["use_points"] if u["id"] == "barman_b"][0]
rnd = [(ba[0], ba[2])] + [(f["at"][0] - 1.05, f["at"][1] - 1.05) for f in d["furniture"] if f.get("level", "ground") == "ground"] + [(bb[0], bb[2])]
bad = route_ok("ground", rnd)
say("3. The barkeep's round (out from behind the bar, to each table on the floor, back): %s; the widest body that makes every leg: %.2f m"
    % ("clear" if not bad else "BLOCKED at %s" % bad[:4], widest("ground", rnd)))
say("   the aisle behind the bar: %.2f m across (the work boards' front x 1.57 to the back bar's)." % widest("ground", [(1.12, 4.4), (1.12, 9.9)]))
say()
# 4. A fight seen from the gallery
cover = sum(1 for (x, z) in pts if any(seen_through_well(x, z, 1.2, gx, gz, UP + 1.5) for gx, gz in gal))
say("4. A fight: from the gallery's rail the bar room's floor seen at chest height: %d of %d points (%.0f%%)." % (cover, len(pts), 100.0 * cover / len(pts)))
say()
# 5. Thrown down the open stair
seen = [p for p in pts if sight_2d(G0, p, foot)]
say("5. A man thrown down the open stair lands at its foot (%.2f, %.2f), among the tables: seen from %d of %d standing points in the bar room (%.0f%%)."
    % (*foot, len(seen), len(pts), 100.0 * len(seen) / len(pts)))
say()
# 6. The band
band = [u for u in d["use_points"] if u["id"] in ("fiddler", "band_2", "band_3", "stage_act")]
say("6. The band on the stage: %s." % ", ".join("%s (%.2f, %.2f)" % (u["id"], u["at"][0], u["at"][2]) for u in band))
say()
# 7. Carrying Earl out
carry = [(table[0] + 1.05, table[1] - 1.05), (11.75, -0.9)]
bad = route_ok("ground", carry, cap=0.45)
say("7. Carrying Earl out (two men and the body, 0.9 m across): No Law's table -> the corner doors: %s; widest body: %.2f m"
    % ("clear" if not bad else "TOO TIGHT", widest("ground", carry)))
say()
# 8. Upstairs
say("8. Upstairs: the rooms' doors swing into the rooms; the card room over the corner.")
for name, route in [("the open stair's head -> the hall -> room 6", [(10.85, 12.8), (10.9, 14.3), (1.7, 14.3), (1.7, 18.0)]),
                    ("the open stair's head -> the gallery -> the card room", [(10.85, 12.8), (12.1, 9.0), (12.09, 5.0), (9.3, 3.6)]),
                    ("the hall -> the dance hall by its door at x 6.7", [(10.9, 14.3), (6.7, 14.3), (6.3, 10.0)]),
                    ("the hall -> the landing door", [(10.9, 14.3), (0.6, 14.33)])]:
    bad = route_ok("upper", route)
    say("   %s: %s" % (name, "clear" if not bad else "BLOCKED at %s" % bad[:3]))
(HERE / "rehearse_a2.txt").write_text("\n".join(out) + "\n")
print("\n".join(out))
