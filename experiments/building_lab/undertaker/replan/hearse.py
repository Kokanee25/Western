#!/usr/bin/env python3
"""#1857 (Sean on #1864): does the narrower hearse shed still take the hearse, and a team turning in from the yard?

A swept-path check in plan, in the building's space (x along the front from the yard's corner westward, so the yard is
x < 0; z back from the front wall; the street in front, z < 0). The team and the box hearse as a horse-drawn pair: the
team's middle follows the driven line, the hearse's front axle (its fifth wheel) trails the team on the tongue, its hind
axle trails the front axle (the off-tracking of a trailer). Every pose's outline is tested against what stands in the
yard: the front fence and the gate's posts, the side ramp and the bulkhead's areaway at the house, the shed's walls and
doors, the side fence on the next lot's line, and the boardwalk's end steps by the street. Sizes from the spec
(config/buildings/undertaker.json) and the hearse kit prop (assets/props/kit/hearse.json; its team as
src/art/valley_street_dressing.gd lays one: two horses abreast, 2.5 m long, 1.66 wide).

Two ways in (from the town past his front, and from the valley's end of the street), each at a team's tightest
turn, 5.0 m on the leaders' middle: the hearse runs straight up the yard to the shed door, where the team is
unhitched and the hearse run in by hand (the period's way; Habenstein and Lamers 1955).

Writes hearse.png (the swept paths) and prints each way's least clearance. Pure Python (PIL)."""
from __future__ import annotations

import json
import math
from pathlib import Path

from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[3]
SPEC = json.loads((ROOT / "config/buildings/undertaker.json").read_text())
KIT = json.loads((ROOT / "assets/props/kit/hearse.json").read_text())

# --- the hearse (kit prop: its tongue toward -x) and the team ------------------------------------------------------
xs, ws = [], []
for m in KIT["members"]:
    c, s = m.get("at"), m.get("size")
    if c and s:
        xs += [c[0] - s[0] / 2, c[0] + s[0] / 2]
        ws += [abs(c[2]) + s[2] / 2]
FRONT_AX = next(m["at"][0] for m in KIT["members"] if m.get("id") == "front_axle")
HIND_AX = next(m["at"][0] for m in KIT["members"] if m.get("id") == "hind_axle")
TONGUE_TIP = min(xs)
TAIL = max(xs)
HALF_W = max(ws)  # over the hubs
WHEELBASE = HIND_AX - FRONT_AX
TEAM_LEN, TEAM_HALF_W = 2.5, 0.83
TEAM_REAR = TONGUE_TIP + 1.9  # TEAM_OVERLAP: the horses' rumps this far back along the tongue
TEAM_MID = TEAM_REAR - TEAM_LEN / 2
TONGUE = FRONT_AX - TEAM_MID  # the team's middle to the fifth wheel
BODY_FRONT = -1.9  # the driver's box over the front axle (the deck forward of it is the box's step)

# --- the yard ------------------------------------------------------------------------------------------------------
yard = SPEC["yard"] if "yard" in SPEC else None
LOT_EAST = -9.778
gate = SPEC["lot"]["yard_front"]["gate"]
shed = next(o for o in SPEC["outbuildings"] if o["id"] == "hearse_shed")
ramp = SPEC["side_ramp"]
bk = SPEC["bulkhead"]


def rect_segments(x0, z0, x1, z1):
    return [((x0, z0), (x1, z0)), ((x1, z0), (x1, z1)), ((x1, z1), (x0, z1)), ((x0, z1), (x0, z0))]


GATE = gate
SX0, SZ0, SX1, SZ1 = shed["rect"]
DOOR_C, DOOR_W = shed["door"]["at"], shed["door"]["width"]
# What a wheel or a horse can't go through: [name, segments].
OBST = [
    ["the front fence (east of the gate)", [((LOT_EAST, 0.0), (GATE[0] - 0.08, 0.0))]],
    ["the front fence (west of the gate)", [((GATE[1] + 0.08, 0.0), (0.0, 0.0))]],
    ["the gate's posts", rect_segments(GATE[0] - 0.16, -0.08, GATE[0], 0.08) + rect_segments(GATE[1], -0.08, GATE[1] + 0.16, 0.08)],
    ["the side fence", [((LOT_EAST + 0.1, 0.0), (LOT_EAST + 0.1, 18.0))]],
    ["the side ramp", rect_segments(-float(ramp["run"]), ramp["at"] - ramp["width"] / 2, 0.0, ramp["at"] + ramp["width"] / 2)],
    ["the bulkhead", rect_segments(-float(bk["out"]) - bk["cheek"], bk["z"][0] - bk["cheek"], 0.0, bk["z"][1] + bk["cheek"])],
    ["the shed (east of its door)", [((SX0, SZ0), (DOOR_C - DOOR_W / 2, SZ0)), ((SX0, SZ0), (SX0, SZ1))]],
    ["the shed (west of its door)", [((DOOR_C + DOOR_W / 2, SZ0), (SX1, SZ0)), ((SX1, SZ0), (SX1, SZ1))]],
    ["the walk's end steps", rect_segments(0.0 - 1.8, -2.4, 0.0, 0.0)],
    ["the house's front corner", rect_segments(0.0, -2.4, 3.0, 0.0)],
]


def seg_dist(p, a, b):
    ax, az = a
    bx, bz = b
    px, pz = p
    dx, dz = bx - ax, bz - az
    L2 = dx * dx + dz * dz
    t = 0.0 if L2 == 0 else max(0.0, min(1.0, ((px - ax) * dx + (pz - az) * dz) / L2))
    return math.hypot(px - (ax + t * dx), pz - (az + t * dz))


def segs_cross(a, b, c, d):
    def orient(p, q, r):
        return (q[0] - p[0]) * (r[1] - p[1]) - (q[1] - p[1]) * (r[0] - p[0])
    o1, o2, o3, o4 = orient(a, b, c), orient(a, b, d), orient(c, d, a), orient(c, d, b)
    return (o1 > 0) != (o2 > 0) and (o3 > 0) != (o4 > 0)


def box(cx, cz, hx, hz, back, front, half):
    """An outline along heading (hx, hz) from `back` to `front` (signed along it from the centre) and `half` across."""
    nx, nz = -hz, hx
    pts = []
    for a, s in [(front, half), (front, -half), (back, -half), (back, half)]:
        pts.append((cx + hx * a + nx * s, cz + hz * a + nz * s))
    return pts


def clearance(poly, each=None):
    """Least distance from the outline to any obstacle (negative: through it) and that obstacle's name; `each`
    (a dict) keeps the least to every obstacle."""
    best, who = 1e9, ""
    edges = list(zip(poly, poly[1:] + poly[:1]))
    for name, segs in OBST:
        for a, b in segs:
            hit = any(segs_cross(p, q, a, b) for p, q in edges)
            dmin = min(min(seg_dist(p, a, b) for p in poly), min(seg_dist(a, p, q) for p, q in edges), min(seg_dist(b, p, q) for p, q in edges))
            d = -dmin if hit else dmin
            if each is not None and d < each.get(name, 1e9):
                each[name] = d
            if d < best:
                best, who = d, name
    return best, who


def drive(path):
    """The team's middle along `path` (points 5 cm apart); the fifth wheel and the hind axle trailing it."""
    t0 = path[0]
    h0 = (path[1][0] - t0[0], path[1][1] - t0[1])
    n0 = math.hypot(*h0)
    h0 = (h0[0] / n0, h0[1] / n0)
    f = (t0[0] - h0[0] * TONGUE, t0[1] - h0[1] * TONGUE)
    r = (f[0] - h0[0] * WHEELBASE, f[1] - h0[1] * WHEELBASE)
    poses = []
    for i in range(1, len(path)):
        t = path[i]
        th = (t[0] - path[i - 1][0], t[1] - path[i - 1][1])
        tn = math.hypot(*th) or 1.0
        th = (th[0] / tn, th[1] / tn)
        # each trailing point pulled toward its leader, kept at its distance (a tractrix)
        v = (t[0] - f[0], t[1] - f[1])
        vn = math.hypot(*v)
        f = (t[0] - v[0] / vn * TONGUE, t[1] - v[1] / vn * TONGUE)
        v = (f[0] - r[0], f[1] - r[1])
        vn = math.hypot(*v)
        hh = (v[0] / vn, v[1] / vn)
        r = (f[0] - hh[0] * WHEELBASE, f[1] - hh[1] * WHEELBASE)
        team = box(t[0], t[1], th[0], th[1], -TEAM_LEN / 2, TEAM_LEN / 2, TEAM_HALF_W)
        # the hearse's body in its own frame: front axle at FRONT_AX, along -x toward the team
        mid = ((f[0] + r[0]) / 2, (f[1] + r[1]) / 2)
        half_wb = WHEELBASE / 2
        hearse = box(mid[0], mid[1], hh[0], hh[1], -(TAIL - (FRONT_AX + HIND_AX) / 2), -(BODY_FRONT - (FRONT_AX + HIND_AX) / 2), HALF_W)
        poses.append((team, hearse, t, f, r))
    return poses


def line(a, b, step=0.05):
    n = max(1, int(math.hypot(b[0] - a[0], b[1] - a[1]) / step))
    return [(a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n) for k in range(n)]


def arc(c, R, a0, a1, step=0.05):
    n = max(2, int(abs(a1 - a0) * R / step))
    return [(c[0] + R * math.cos(a0 + (a1 - a0) * k / n), c[1] + R * math.sin(a0 + (a1 - a0) * k / n)) for k in range(n + 1)]


GX = (GATE[0] + GATE[1]) / 2
STOP_Z = SZ0 - 1.2  # the leaders' noses short of the shed's door: unhitched there
R = 5.0


def way(side):
    """side +1: from the town (x > 0, past his front) heading -x; -1: from the street's end (x < LOT_EAST) heading +x."""
    lane_z = -2.4 - 3.5  # in the street, clear of the walk's edge
    c = (GX + side * R, lane_z + R) if False else (GX + side * R, lane_z)
    start = (GX + side * (R + 14.0), lane_z - R)
    p = line(start, (GX + side * R, lane_z - R))
    # a quarter turn onto the gate's line, then straight up the yard
    a0 = -math.pi / 2
    a1 = -math.pi if side > 0 else 0.0
    p += arc((GX + side * R, lane_z), R, a0, a1)
    p += line((GX, lane_z), (GX, STOP_Z))
    return p


def main():
    out = []
    img = Image.new("RGB", (900, 900), "white")
    dr = Image.new("RGBA", img.size, (0, 0, 0, 0))
    g = ImageDraw.Draw(img)
    o = ImageDraw.Draw(dr)
    S = 26.0
    OX, OZ = 560, 300

    def P(x, z):
        return (OX + x * S, OZ + z * S)
    # the house and its yard
    g.rectangle([P(0, 0), P(12.192, 15.24)], outline="black", fill=(235, 235, 235))
    g.text(P(3.5, 7), "the undertaker's", fill="black")
    for name, segs in OBST:
        for a, b in segs:
            g.line([P(*a), P(*b)], fill=(120, 60, 20), width=3)
    g.line([P(GATE[0], 0), P(GATE[1], 0)], fill=(0, 160, 0), width=2)
    g.text(P(GATE[0], -0.9), "gate", fill=(0, 120, 0))
    g.text(P(SX0 + 0.3, SZ0 + 2.0), "hearse shed", fill="black")
    g.line([P(DOOR_C - DOOR_W / 2, SZ0), P(DOOR_C + DOOR_W / 2, SZ0)], fill=(0, 160, 0), width=2)
    g.text(P(-1.8, -3.2), "walk's steps", fill="black")
    g.text(P(-9.5, -15.5), "Main Street (66 ft)", fill="black")
    for side, col, label in [(1, (200, 30, 30, 40), "from the town"), (-1, (30, 60, 200, 40), "from the street's end")]:
        poses = drive(way(side))
        least, who, at = 1e9, "", None
        each = {}
        for k, (team, hearse, t, f, r) in enumerate(poses):
            for poly in (team, hearse):
                d, w = clearance(poly, each)
                if d < least:
                    least, who, at = d, w, t
            if k % 12 == 0:
                o.polygon([P(*q) for q in hearse], outline=col[:3] + (120,), fill=col)
                o.polygon([P(*q) for q in team], outline=col[:3] + (90,), fill=col[:3] + (25,))
        team, hearse, t, f, r = poses[-1]
        o.polygon([P(*q) for q in hearse], outline=col[:3] + (255,), fill=col[:3] + (90,))
        # into the shed by hand: the hearse's outline straight on through the door
        inside = [(q[0], q[1] + (SZ1 - 0.3 - max(p[1] for p in hearse))) for q in hearse]
        din, _ = clearance(inside)
        out.append((label, least, who, at, din))
        print("  %s, least to each: %s" % (label, ", ".join("%s %.2f" % (k, v) for k, v in sorted(each.items(), key=lambda kv: kv[1]))))
    o.polygon([P(*q) for q in inside], outline=(0, 0, 0, 255), fill=(0, 0, 0, 40))
    img = Image.alpha_composite(img.convert("RGBA"), dr).convert("RGB")
    g = ImageDraw.Draw(img)
    y = 820
    g.text((20, y - 40), "In the shed the tongue is raised: the hearse %.2f m from tongue tip to tail, the shed %.2f m deep inside" % (TAIL - TONGUE_TIP, SZ1 - SZ0), fill="black")
    g.text((20, y - 20), "Hearse %.2f m over the hubs, %.2f m tongue tip to tail; team of two %.2f m wide; leaders turning on %.1f m" % (2 * HALF_W, TAIL - TONGUE_TIP, 2 * TEAM_HALF_W, R), fill="black")
    for label, least, who, at, din in out:
        g.text((20, y), "%s: least clearance %.2f m (%s, team at x %.1f z %.1f); run in by hand: %.2f m to the shed" % (label, least, who, at[0], at[1], din), fill="black")
        y += 20
    img.save(HERE / "hearse.png")
    for label, least, who, at, din in out:
        print("%s: least clearance %.2f m (%s, team at x %.1f z %.1f); in the shed by hand %.2f m" % (label, least, who, at[0], at[1], din))
    print("gate %.2f m wide for a hearse %.2f m over the hubs; shed door %.2f m; shed inside %.2f x %.2f m, the stall from x %.2f"
          % (GATE[1] - GATE[0], 2 * HALF_W, DOOR_W, SX1 - SX0, SZ1 - SZ0, shed["stall"]["x"]))


if __name__ == "__main__":
    main()
