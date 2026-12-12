#!/usr/bin/env python3
"""#1857 (Sean on #1864): plan B's moments rehearsed in plan, before any dressing goes back in.

Reads the building as built (config/buildings/undertaker.json: its walls and their doors, the stair and its well's
rails, the trap, the cellar's walls and posts, the blockout's furniture by each kit prop's own size in
assets/props/kit/) and carries each of the building's moments through it:

- a load carried by two men (a body on a board, a coffin) as two bearers do it: the front man walks the line, the
  rear man follows him at the load's length (he can only be pulled after him: the off-tracking of a trailer), the
  load between them; the load and both men are tested against every wall, door jamb, rail, post and piece of
  furniture on their floor, every 5 cm of the way;
- a person walking (a customer, a family) as a disc of a man's width;
- the trap's drop: the board's outline in the trap and in the cellar under it.

Each moment's least clearance and where it is goes in walkthrough.txt; walkthrough.png draws the ground floor and the
cellar with every moment's swept path, its tightest place ringed. Pure Python (PIL): no game needed, the same spec.
"""
from __future__ import annotations

import json
import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[3]
SPEC = json.loads((ROOT / "config/buildings/undertaker.json").read_text())
FONT = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 13)
SMALL = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 11)
BOLD = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 16)

W = 12.192
D = 15.24
MAN_R = 0.25  # a bearer's half width at the shoulders, carrying (arms in)
WALK_R = 0.3  # a man walking (the player's capsule)
OUTER_T = 0.15


# --- what stands on each floor ---------------------------------------------------------------------------------------

def kit_box(kit, tilt=0.0):
    """The kit prop's plan extent; `tilt` (degrees about its own z, as PropDressing stands a coffin up) folds its
    length up off the floor."""
    p = ROOT / "assets/props/kit" / ("%s.json" % kit)
    if not p.exists():
        return (-0.25, 0.25, -0.25, 0.25)
    xs, zs = [], []
    t = math.radians(tilt)
    for m in json.loads(p.read_text()).get("members", []):
        c, s = m.get("at"), m.get("size")
        if c and s:
            for x in (c[0] - s[0] / 2, c[0] + s[0] / 2):
                for y in (c[1] - s[1] / 2, c[1] + s[1] / 2):
                    xs.append(x * math.cos(t) - y * math.sin(t))
            zs += [c[2] - s[2] / 2, c[2] + s[2] / 2]
    return (min(xs), max(xs), min(zs), max(zs)) if xs else (-0.25, 0.25, -0.25, 0.25)


def footprint(e):
    x0, x1, z0, z1 = kit_box(e["kit"], float(e.get("tilt", 0.0)))
    a = math.radians(float(e.get("facing", 0.0)))
    out = []
    for x, z in [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]:
        out.append((e["at"][0] + x * math.cos(a) + z * math.sin(a), e["at"][2] - x * math.sin(a) + z * math.cos(a)))
    return out


def poly_segs(p):
    return list(zip(p, p[1:] + p[:1]))


def rect(x0, z0, x1, z1):
    return [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]


def wall_solids(w, level):
    """A wall's solid stretches (its doors left open) as thin rectangles."""
    (ax, az), (bx, bz) = w["line"]
    L = math.hypot(bx - ax, bz - az)
    ux, uz = (bx - ax) / L, (bz - az) / L
    t = OUTER_T if not w.get("partition") else 0.1
    gaps = []
    for o in w.get("openings", []):
        if o.get("type") in ("door", "arch") and o.get("level", "ground") == level:
            gaps.append((o["at"] - o["width"] / 2, o["at"] + o["width"] / 2))
    gaps.sort()
    cuts, s = [], 0.0
    for g0, g1 in gaps:
        cuts.append((s, g0))
        s = g1
    cuts.append((s, L))
    out = []
    for c0, c1 in cuts:
        if c1 - c0 < 0.01:
            continue
        p0 = (ax + ux * c0, az + uz * c0)
        p1 = (ax + ux * c1, az + uz * c1)
        nx, nz = -uz * t / 2, ux * t / 2
        # outer walls lie inside their line (the house's faces are its lines)
        if not w.get("partition"):
            inward = {"front": (0, 1), "back": (0, -1), "yard": (1, 0), "alley": (-1, 0)}[w["id"]]
            off = (inward[0] * t / 2, inward[1] * t / 2)
            p0 = (p0[0] + off[0], p0[1] + off[1])
            p1 = (p1[0] + off[0], p1[1] + off[1])
        out.append([(p0[0] + nx, p0[1] + nz), (p1[0] + nx, p1[1] + nz), (p1[0] - nx, p1[1] - nz), (p0[0] - nx, p0[1] - nz)])
    return out


C = SPEC["cellar"]
ST = C["stair"]
RUN = ST["going"] * (ST["risers"] - 1)
STAIR = rect(ST["head"][0], ST["head"][1], ST["head"][0] + ST["width"], ST["head"][1] + RUN + ST["going"])
HOLE = next(o["rect"] for o in SPEC["floors"][0]["openings"] if o["id"] == "stair")
TRAP = next(o["rect"] for o in SPEC["floors"][0]["openings"] if o["id"] == "trap")
CROOM = next(r["rect"] for r in SPEC["rooms"] if r["id"] == "cellar")

SOLIDS = {"ground": [], "cellar": []}  # [name, outline]
for w in SPEC["walls"]:
    lv = w.get("level", "ground")
    if lv is None or lv == "ground":
        for k, s in enumerate(wall_solids(w, "ground")):
            SOLIDS["ground"].append(["%s wall" % w["id"], s])
for k, r in enumerate(SPEC["well_rails"]):
    (ax, az), (bx, bz) = r
    SOLIDS["ground"].append(["the well's rail", rect(min(ax, bx) - 0.03, min(az, bz) - 0.03, max(ax, bx) + 0.03, max(az, bz) + 0.03)])
SOLIDS["ground"].append(["the stair's well", rect(*HOLE)])
for e in SPEC["dressing"]["batches"]["U0"] + SPEC["dressing"]["batches"]["U1"]:
    if e["id"].endswith("_coffin"):
        continue  # (on its trestles: the trestles' outline is the coffin's)
    lv = "cellar" if e["at"][1] < -0.5 else "ground"
    SOLIDS[lv].append([e["id"], footprint(e)])
# the cellar: its walls (its room's edges), its posts, the stair down into it (but its foot)
cx0, cz0, cx1, cz1 = CROOM
for a, b in poly_segs(rect(cx0, cz0, cx1, cz1)):
    SOLIDS["cellar"].append(["the cellar's wall", [a, b, b, a]])
for p in C.get("posts", []):
    x, z = p[0], p[1]
    SOLIDS["cellar"].append(["a post", rect(x - 0.1, z - 0.1, x + 0.1, z + 0.1)])
SOLIDS["cellar"].append(["the stair", rect(STAIR[0][0], STAIR[0][1], STAIR[2][0], STAIR[2][1] - 0.5)])
for sb in SPEC["summer_beams"]:
    for p in sb["posts"]:
        z = p["z"] if isinstance(p, dict) else p[0]
        SOLIDS["ground"].append(["a loft post", rect(sb["x"] - 0.06, z - 0.06, sb["x"] + 0.06, z + 0.06)])

# The inside doors' leaves as they stand open (#1857: the first film's walker caught on work_f's leaf, which the plan
# hadn't drawn): from the built building's members (build/undertaker_members.json, written by
# test_building_undertaker), so the rehearsal checks the leaves the game hangs.
MEMBERS = ROOT / "build/undertaker_members.json"
if MEMBERS.exists():
    for m in json.loads(MEMBERS.read_text())["members"]:
        if m["kind"] == "door" and m["id"].split("/")[0] in ("view_w", "work_f", "body_e", "work_b"):
            c, sz = m["c"], m["s"]
            ax, az = m["x"], m["z"]
            pts = []
            for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                pts.append((c[0] + ax[0] * sz[0] / 2 * i + az[0] * sz[2] / 2 * j, c[2] + ax[2] * sz[0] / 2 * i + az[2] * sz[2] / 2 * j))
            SOLIDS["ground"].append(["%s's leaf" % m["id"].split("/")[0], pts])
else:
    print("(no build/undertaker_members.json: run test_building_undertaker for the doors' leaves)")

OUTSIDE = [["the yard", rect(-12, -3, 0, 18)]]  # (the side ramp and the walk are outside the house: drawn, not tested)


# --- geometry --------------------------------------------------------------------------------------------------------

def seg_dist(p, a, b):
    ax, az = a
    bx, bz = b
    dx, dz = bx - ax, bz - az
    L2 = dx * dx + dz * dz
    t = 0.0 if L2 == 0 else max(0.0, min(1.0, ((p[0] - ax) * dx + (p[1] - az) * dz) / L2))
    return math.hypot(p[0] - (ax + t * dx), p[1] - (az + t * dz))


def cross(a, b, c, d):
    def o(p, q, r):
        return (q[0] - p[0]) * (r[1] - p[1]) - (q[1] - p[1]) * (r[0] - p[0])
    return (o(a, b, c) > 0) != (o(a, b, d) > 0) and (o(c, d, a) > 0) != (o(c, d, b) > 0)


def inside(p, poly):
    c = False
    for (ax, az), (bx, bz) in poly_segs(poly):
        if (az > p[1]) != (bz > p[1]) and p[0] < ax + (p[1] - az) * (bx - ax) / (bz - az):
            c = not c
    return c


def poly_gap(P, Q):
    """Distance between two outlines; negative when they overlap."""
    if any(cross(a, b, c, d) for a, b in poly_segs(P) for c, d in poly_segs(Q)) or inside(P[0], Q) or inside(Q[0], P):
        return -0.01
    return min(min(seg_dist(p, a, b) for p in P for a, b in poly_segs(Q)), min(seg_dist(q, a, b) for q in Q for a, b in poly_segs(P)))


def disc_gap(c, r, Q):
    if inside(c, Q):
        return -r
    return min(seg_dist(c, a, b) for a, b in poly_segs(Q)) - r


def line(pts, step=0.05):
    out = []
    for a, b in zip(pts, pts[1:]):
        n = max(1, int(math.hypot(b[0] - a[0], b[1] - a[1]) / step))
        out += [(a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n) for k in range(n)]
    out.append(pts[-1])
    return out


# --- the moments -----------------------------------------------------------------------------------------------------

class Carry:
    """Two bearers and a load between them, `length` (their centres apart) by `width`: the front man walks `path`,
    the rear man walks the same line behind him (bearers follow each other's steps, the load's ends on the line; at a
    corner it cuts across between them). `start_heading`: the way the load lies where he starts (the line runs back
    from there along it)."""

    def __init__(self, name, level, path, length, width, start_heading=None, ignore=()):
        self.name, self.level, self.path, self.length, self.width = name, level, path, length, width
        self.ignore = ignore
        self.gap = self.length
        self.start_heading = start_heading

    def poses(self):
        h = self.start_heading or (self.path[1][0] - self.path[0][0], self.path[1][1] - self.path[0][1])
        n = math.hypot(*h)
        h = (h[0] / n, h[1] / n)
        p0 = self.path[0]
        back = (p0[0] - h[0] * (self.gap + 0.1), p0[1] - h[1] * (self.gap + 0.1))
        pts = line([back] + list(self.path))
        k0 = next(i for i, p in enumerate(pts) if math.hypot(p[0] - p0[0], p[1] - p0[1]) < 0.051 and i > 0)
        j = 0
        for i in range(k0, len(pts)):
            p = pts[i]
            while j + 1 < i and math.hypot(pts[j + 1][0] - p[0], pts[j + 1][1] - p[1]) >= self.gap:
                j += 1
            r = pts[j]
            v = (p[0] - r[0], p[1] - r[1])
            vn = math.hypot(*v) or 1.0
            u = (v[0] / vn, v[1] / vn)
            nx, nz = -u[1] * self.width / 2, u[0] * self.width / 2
            load = [(r[0] + nx, r[1] + nz), (p[0] + nx, p[1] + nz), (p[0] - nx, p[1] - nz), (r[0] - nx, r[1] - nz)]
            yield p, r, load

    def check(self):
        least, at, who = 9.0, None, ""
        for p, r, load in self.poses():
            for nm, s in SOLIDS[self.level]:
                if nm in self.ignore:
                    continue
                g = min(poly_gap(load, s), disc_gap(p, MAN_R, s), disc_gap(r, MAN_R, s))
                if g < least:
                    least, at, who = g, ((p[0] + r[0]) / 2, (p[1] + r[1]) / 2), nm
        return least, at, who


class Walk:
    def __init__(self, name, level, path, ignore=()):
        self.name, self.level, self.path, self.ignore = name, level, path, ignore

    def check(self):
        least, at, who = 9.0, None, ""
        for p in line(self.path):
            for nm, s in SOLIDS[self.level]:
                if nm in self.ignore:
                    continue
                g = disc_gap(p, WALK_R, s)
                if g < least:
                    least, at, who = g, p, nm
        return least, at, who


class Turn:
    """A load turned round by hand where it lies (lifted, walked round its middle): the circle it sweeps."""

    def __init__(self, name, level, at, size, ignore=()):
        self.name, self.level, self.at, self.size, self.ignore = name, level, at, size, ignore

    def check(self):
        r = math.hypot(self.size[0], self.size[1]) / 2
        least, who = 9.0, ""
        for nm, s in SOLIDS[self.level]:
            if nm in self.ignore:
                continue
            g = disc_gap(self.at, r, s)
            if g < least:
                least, who = g, nm
        return least, self.at, who


class Drop:
    """A board lowered level through the trap: its outline in the trap's opening and in the cellar under it."""

    def __init__(self, name, board):
        self.name, self.level, self.board = name, "cellar", board

    def check(self):
        x0, z0, x1, z1 = TRAP
        cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
        b = rect(cx - self.board[1] / 2, cz - self.board[0] / 2, cx + self.board[1] / 2, cz + self.board[0] / 2)
        in_trap = min(b[0][0] - x0, x1 - b[2][0], b[0][1] - z0, z1 - b[2][1])
        least, who = in_trap, "the trap's opening"
        for nm, s in SOLIDS["cellar"]:
            g = poly_gap(b, s)
            if g < least:
                least, who = g, nm
        return least, (cx, cz), who


SIDE_Z = next(o["at"] for o in SPEC["walls"][2]["openings"] if o["type"] == "door")
BODY_DOOR_Z = 6.25 + 0.85
VIEW_X = 4.37
WORK_F_X = 0.1 + 6.5
FRONT_X = 6.95
BOARD = (2.6, 0.6)  # a body on a board (a cooling board, 6 ft 3 in, with its hand holds) between two men's centres
BOARD_ALONE = (2.0, 0.6)  # the board itself, slung under the hoist
COFFIN = (2.7, 0.7)  # a coffin with its bearers at its ends

MOMENTS = [
    ("1. A body in from the hearse", [
        Carry("up the side door's ramp, through the workroom and the body room's door, set down by the trap", "ground",
              [(-0.4, SIDE_Z), (1.6, SIDE_Z), (6.6, BODY_DOOR_Z), (10.45, BODY_DOOR_Z)],
              *BOARD, start_heading=(1, 0)),
        Turn("set down inside the door, turned round over the trap by hand", "ground", ((TRAP[0] + TRAP[2]) / 2, (TRAP[1] + TRAP[3]) / 2), BOARD_ALONE,
             ignore=("the stair's well",)),
    ]),
    ("2. Down the trap to the cellar", [Drop("lowered on the hoist through the trap", BOARD_ALONE)]),
    ("3. Onto the embalming table", [
        Carry("from under the trap round to the table's side", "cellar", [(9.35, 10.85), (9.35, 12.0), (6.95, 12.0)], *BOARD,
              start_heading=(0, 1), ignore=("embalming_table", "pail")),
    ]),
    ("4. Up to the viewing room", [
        Carry("a coffin hoisted up through the trap, slid over beside it, through the body room's door into the showroom, into the viewing room", "ground",
              [(8.7, 7.3), (8.7, 2.6), (0.95, 2.6)],
              *COFFIN, start_heading=(0, -1), ignore=("bier",)),
    ]),
    ("5. A coffin out to the hearse", [
        Carry("off the bier, out of the viewing room, through the showroom and out of the street doors", "ground",
              [(3.6, 2.6), (8.2, 2.6), (FRONT_X, 1.5), (FRONT_X, -0.6)],
              *COFFIN, start_heading=(1, 0), ignore=("bier",)),
    ]),
    ("6. A family in the viewing room", [
        Walk("in at the street doors, to the viewing room's door", "ground", [(FRONT_X, 0.2), (FRONT_X, 2.6), (VIEW_X - 0.45, 2.6)]),
        Walk("round the coffin", "ground", [(VIEW_X - 0.45, 2.6), (3.75, 1.4), (0.75, 1.4), (0.75, 3.8), (3.75, 3.8), (VIEW_X - 0.45, 2.6)]),
        Walk("to a chair in the rows", "ground", [(3.75, 3.8), (1.65, 4.3)]),
    ]),
    ("7. A customer in the showroom", [
        Walk("in at the street doors, along the coffins on show, to the window", "ground",
             [(FRONT_X, 0.2), (FRONT_X, 2.15), (11.6, 2.15), (10.3, 2.15), (10.3, 4.85)]),
        Walk("to his desk, and out", "ground", [(10.3, 4.85), (10.3, 2.15), (FRONT_X, 2.15), (FRONT_X, 0.2)]),
    ]),
    ("8. Down the stair and round the table", [
        Walk("the stair's head", "ground", [(9.0, 7.0), (11.34, 7.3), (11.34, 7.9)], ignore=("the stair's well",)),
        Walk("round the table, to the bulkhead", "cellar", [(11.34, 11.25), (9.4, 11.25), (9.4, 13.3), (2.4, 13.3), (2.4, 9.7), (9.4, 9.7), (9.4, 11.25)]),
    ]),
]


def main():
    lines = ["#1857 plan B: the moments rehearsed in plan (walkthrough.py; the spec as built)",
             "a bearer %.2f m wide, a man walking %.2f m; a body on a board %.1f x %.1f m between two men, a coffin %.1f x %.1f m" % (2 * MAN_R, 2 * WALK_R, BOARD[0], BOARD[1], COFFIN[0], COFFIN[1]), ""]
    results = []
    for title, legs in MOMENTS:
        lines.append(title)
        for leg in legs:
            g, at, who = leg.check()
            ok = "ok" if g >= 0.0 else "BLOCKED"
            lines.append("  %-7s %s: least clearance %.2f m (%s, at x %.1f z %.1f)" % (ok, leg.name, g, who, at[0], at[1]))
            results.append((title, leg, g, at, who))
    (HERE / "walkthrough.txt").write_text("\n".join(lines) + "\n")
    print("\n".join(lines))
    draw(results)
    draw([], clean=True)


def draw(results, clean=False):
    # clean: the plan alone (plan_B_built.png, for the blind reviewers and Sean), no moments or legend
    S = 52
    pad = 40
    pw = int((W + 1.0) * S)
    img = Image.new("RGB", (pad * 3 + pw * 2, int((D + 2.4) * S) + 200), "white")
    g = ImageDraw.Draw(img)
    over = Image.new("RGBA", img.size, (0, 0, 0, 0))
    o = ImageDraw.Draw(over)
    cols = [(200, 40, 40), (40, 90, 200), (20, 140, 60), (170, 90, 10), (130, 40, 160), (0, 140, 150), (90, 90, 90), (200, 0, 120)]
    for li, (level, title) in enumerate([("ground", "The ground floor (plan B, 40 x 50 ft)"), ("cellar", "The cellar: one room")]):
        ox = pad + li * (pw + pad)
        oz = pad + 30

        def P(x, z):
            # drawn as from above with the street at the top; x runs west to the right, as the spec's x does
            return (ox + (x + 0.5) * S, oz + (z + 0.8) * S)
        g.text((ox, pad - 10), title, font=BOLD, fill="black")
        g.rectangle([P(0, 0), P(W, D)], outline=(150, 150, 150))
        for nm, s in SOLIDS[level]:
            fill = (60, 60, 60) if "wall" in nm or nm in ("a post",) else ((150, 190, 230) if nm == "the stair's well" else (205, 185, 150))
            g.polygon([P(*q) for q in s], fill=fill, outline=(40, 40, 40))
        if level == "ground":
            g.rectangle([P(TRAP[0], TRAP[1]), P(TRAP[2], TRAP[3])], outline=(120, 60, 0), width=3)
            g.text(P(TRAP[0], TRAP[1] - 0.35), "trap", font=SMALL, fill=(120, 60, 0))
            for r in SPEC["rooms"]:
                if r["level"] == "ground":
                    x0, z0, x1, z1 = r["rect"]
                    g.text(P(x0 + 0.15, z0 + 0.12), r["id"].replace("_", " "), font=FONT, fill=(0, 0, 160))
            g.text(P(5.5, -0.7), "Main Street", font=FONT, fill="black")
            g.text(P(-0.45, 9.6), "yard", font=SMALL, fill="black")
        else:
            g.rectangle([P(*STAIR[0]), P(*STAIR[2])], outline=(0, 90, 160), width=2)
            g.text(P(STAIR[0][0] - 0.2, STAIR[0][1] - 0.4), "stair", font=SMALL, fill=(0, 90, 160))
            g.text(P(-0.45, 13.0), "bulkhead", font=SMALL, fill="black")
            g.rectangle([P(TRAP[0], TRAP[1]), P(TRAP[2], TRAP[3])], outline=(120, 60, 0), width=2)
        for e in SPEC["dressing"]["batches"]["U0"] + SPEC["dressing"]["batches"]["U1"]:
            if (e["at"][1] < -0.5) == (level == "cellar") and not e["id"].startswith(("chair_", "row")) and not e["id"].endswith("_coffin"):
                g.text(P(e["at"][0] - 0.3, e["at"][2] - 0.1), e["id"].replace("_", " "), font=SMALL, fill=(90, 50, 10))
        k = 0
        for title2, leg, gap, at, who in results:
            if leg.level != level:
                continue
            col = cols[int(title2.split(".")[0]) - 1]
            if isinstance(leg, Carry):
                for i, (p, r, load) in enumerate(leg.poses()):
                    if i % 6 == 0:
                        o.polygon([P(*q) for q in load], outline=col + (110,), fill=col + (14,))
                o.line([P(*q) for q in line(leg.path, 0.2)], fill=col + (255,), width=2)
            elif isinstance(leg, Walk):
                o.line([P(*q) for q in line(leg.path, 0.2)], fill=col + (255,), width=3)
            elif isinstance(leg, Turn):
                rr2 = math.hypot(*leg.size) / 2
                o.ellipse([P(leg.at[0] - rr2, leg.at[1] - rr2), P(leg.at[0] + rr2, leg.at[1] + rr2)], outline=col + (255,), width=2)
            else:
                x0, z0, x1, z1 = TRAP
                cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
                o.rectangle([P(cx - leg.board[1] / 2, cz - leg.board[0] / 2), P(cx + leg.board[1] / 2, cz + leg.board[0] / 2)], outline=col + (255,), width=3)
            rr = 0.35
            o.ellipse([P(at[0] - rr, at[1] - rr), P(at[0] + rr, at[1] + rr)], outline=(0, 0, 0, 255) if gap >= 0 else (255, 0, 0, 255), width=2)
            k += 1
    img = Image.alpha_composite(img.convert("RGBA"), over).convert("RGB")
    g = ImageDraw.Draw(img)
    y = int((D + 2.4) * S) + 20
    if clean:
        g.text((pad, y), "40 x 50 ft (12.2 x 15.2 m), the street at the top, the yard (east) at the left. Furniture and the trade's big pieces only, no small dressing.", font=FONT, fill="black")
        img.crop((0, 0, img.size[0], y + 40)).save(HERE / "plan_B_built.png")
        return
    for title, legs in MOMENTS:
        col = cols[int(title.split(".")[0]) - 1]
        worst = min((r for r in results if r[0] == title), key=lambda r: r[2])
        g.rectangle([pad, y + 3, pad + 12, y + 13], fill=col)
        g.text((pad + 18, y), "%s: least clearance %.2f m (%s)%s" % (title, worst[2], worst[4], "" if worst[2] >= 0 else "  BLOCKED"), font=FONT, fill="black" if worst[2] >= 0 else (200, 0, 0))
        y += 20
    img.save(HERE / "walkthrough.png")


if __name__ == "__main__":
    main()
