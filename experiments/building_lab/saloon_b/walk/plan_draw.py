#!/usr/bin/env python3
"""#1880: saloon B's floors drawn from its spec (config/buildings/saloon_b.json), the player's capsule flooded through
each floor, and numbered problems marked. Read-only on the spec: nothing here changes the building.

Coordinates are the spec's: x from the EAST (yard) corner westward to the North-South Street (12.8), z back from Main
Street's front wall (21.95). Drawn as from above, north up: Main Street at the bottom, the side street on the LEFT,
the yard on the RIGHT. The player's capsule is 0.6 m across (config/player_tuning.tres radius 0.3).

    python3 experiments/building_lab/saloon_b/walk/plan_draw.py   # -> walk/plan_now.png, walk/reach_now.txt
"""
from __future__ import annotations

import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[3]
SPEC = ROOT / "config/buildings/saloon_b.json"
PX = 44          # pixels a metre
CAP = 0.3        # the player's radius
CELL = 0.05      # the flood's grid
W, D = 12.8, 21.95
LEVEL_Y = {"cellar": -2.87, "ground": 0.0, "upper": 3.96}   # the dressing's y of each floor (building's y - 0.95)

try:
    FONT = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 12)
    BOLD = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 14)
    BIG = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 20)
except OSError:
    FONT = BOLD = BIG = ImageFont.load_default()

# Kits' half sizes in their own space (x, z), from assets/props/kit/*.json members' extents.
KIT = {
    "card_table": (0.55, 0.55), "chair": (0.22, 0.22), "bar": (1.57, 0.44), "back_bar": (1.36, 0.27),
    "upright_piano": (0.79, 0.36), "piano_stool": (0.17, 0.17), "faro_table": (0.69, 0.46), "lookout_stool": (0.23, 0.23),
    "wheel_of_fortune": (0.65, 0.08), "box_stove": (0.6, 0.45), "iron_cot": (0.42, 0.96), "plank_bed": (0.49, 1.01),
    "owner_desk": (0.61, 0.34), "washstand": (0.41, 0.21), "travelling_trunk": (0.43, 0.25), "dressing_screen": (0.71, 0.3),
    "keg_rack": (1.24, 0.28), "cookstove": (0.58, 0.48), "wall_bench": (0.92, 0.18), "crate": (0.3, 0.3),
    "whiskey_barrel": (0.3, 0.3), "whiskey_barrel_burnt_hollow": (0.3, 0.3), "water_barrel": (0.32, 0.32),
    "beer_keg_riedl": (0.29, 0.22), "beer_keg_side": (0.29, 0.22), "strongbox": (0.3, 0.2), "table": (0.7, 0.4),
    "work_board": (1.2, 0.28), "spittoon": (0.13, 0.13), "slat_mat": (0.9, 0.3),
}
LOW = {"slat_mat", "spittoon"}   # under foot: drawn, not solid

COL = {
    "ground": (236, 228, 210), "upper": (232, 226, 214), "cellar": (215, 210, 200), "reach": (178, 222, 170),
    "wall": (60, 40, 30), "door": (170, 90, 40), "window": (90, 140, 200), "arch": (230, 200, 120), "void": (255, 255, 255),
    "thing": (150, 120, 85), "low": (210, 195, 160), "stair": (205, 190, 160), "stage": (175, 60, 55), "well": (250, 250, 255),
    "rail": (120, 70, 40), "use": (40, 90, 200), "problem": (210, 20, 20),
}


def spec():
    return json.loads(SPEC.read_text())


def rot(hx, hz, facing):
    f = math.radians(facing or 0)
    c, s = abs(math.cos(f)), abs(math.sin(f))
    return hx * c + hz * s, hx * s + hz * c


def wall_segments(d, level):
    """Each wall's run on this floor as (x0, z0, x1, z1, openings[(a0, a1, type)]) along its line."""
    out = []
    for w in d["walls"]:
        if w.get("partition") and w.get("level") != level:
            continue
        if not w.get("partition") and level == "cellar":
            continue
        (x0, z0), (x1, z1) = w["line"]
        ops = []
        for o in w.get("openings", []):
            if not w.get("partition") and o.get("level") != level:
                continue
            a = o["at"]
            ops.append((a - o["width"] / 2, a + o["width"] / 2, o["type"], o))
        out.append((x0, z0, x1, z1, ops, w["id"]))
    return out


def corner_cut(level):
    # The ground floor's corner is cut off 8 ft each way; the upper floor is carried over it.
    return level == "ground"


def things(d, level):
    """Solid and low things on a floor: (x0, z0, x1, z1, kind, label, solid)."""
    ly = LEVEL_Y[level]
    out = []
    if level == "ground":
        for f in d["fixtures"]:
            n = f.get("repeat", {}).get("count", 1)
            st = f.get("repeat", {}).get("step", [0, 0])
            for i in range(n):
                x, z = f["at"][0] + st[0] * i, f["at"][1] + st[1] * i
                hx, hz = rot(*KIT[f["kit"]], f.get("facing", 0))
                if f["kit"] == "bar":
                    out.append((x - 0.34, z - 1.57, x + 0.53, z + 1.57, "thing", "bar" if i == 1 else "", True))
                else:
                    out.append((x - hx, z - hz, x + hx, z + hz, "thing", "back bar" if i == 1 else "", True))
    for f in d["furniture"]:
        if f.get("level", "ground") != level:
            continue
        x, z = f["at"]
        out.append((x - 0.55, z - 0.55, x + 0.55, z + 0.55, "table", f.get("id", "") and "No Law", True))
        for k in range(f.get("chairs", 0)):
            a = math.radians((f.get("facing", 0) or 0) + 90 * k)
            cx, cz = x + 0.78 * math.cos(a), z + 0.78 * math.sin(a)
            out.append((cx - 0.22, cz - 0.22, cx + 0.22, cz + 0.22, "chair", "", True))
    for batch in d["dressing"]["batches"].values():
        for p in batch:
            k = p.get("kit")
            if k not in KIT or p.get("on"):
                continue
            y = p["at"][1]
            if abs(y - ly) > 0.35:
                continue
            x, z = p["at"][0], p["at"][2]
            hx, hz = rot(*KIT[k], p.get("facing", 0))
            if "fit" in p:
                hx, hz = rot(p["fit"][0] / 2, p["fit"][2] / 2, p.get("facing", 0))
            out.append((x - hx, z - hz, x + hx, z + hz, "low" if k in LOW else "thing", "", k not in LOW))
    if level == "ground":
        for x, z in d["posts"]["free"]:
            if z < 13.36:
                out.append((x - 0.1, z - 0.1, x + 0.1, z + 0.1, "thing", "", True))
    if level == d["stage"].get("level", "upper"):   # (#1917: on the ground floor since A2)
        s = d["stage"]
        x0, z0, x1, z1 = s["rect"]
        out.append((x0, z0, x1, z1, "stage", "stage", True))
    return out


def stair_rects(d, level):
    """(x0, z0, x1, z1, label, foot(x, z), head(x, z), to_level) of each stair seen on this floor."""
    out = []

    def one(head, dirn, width, risers, going, label, frm, to):
        run = (risers - 1) * going
        hx, hz = head
        if dirn == "-z":
            r = (hx, hz, hx + width, hz + run); foot = (hx + width / 2, hz + run + 0.4); top = (hx + width / 2, hz - 0.4)
        elif dirn == "+z":
            r = (hx, hz - run, hx + width, hz); foot = (hx + width / 2, hz - run - 0.4); top = (hx + width / 2, hz + 0.4)
        elif dirn == "-x":
            r = (hx, hz, hx + run, hz + width); foot = (hx + run + 0.4, hz + width / 2); top = (hx - 0.4, hz + width / 2)
        else:
            r = (hx - run, hz, hx, hz + width); foot = (hx - run - 0.4, hz + width / 2); top = (hx + 0.4, hz + width / 2)
        return (*r, label, foot, top, frm, to)

    for s in d["stairs"]:
        out.append(one(s["head"], s["dir"], s["width"], s["risers"], s["going"], s["id"], s["from"], s["to"]))
    st = d["stage"]
    for s in st["steps"]:
        out.append(one(s["head"], s["dir"], s["width"], s["risers"], s["going"], s["id"] + " steps", st.get("level", "upper"), "stage"))
    c = d["cellar"]["stair"]
    out.append(one(c["head"], c["dir"], c["width"], c["risers"], c["going"], "cellar stair", "cellar", "ground"))
    return out


def blocked_grid(d, level, extra=()):
    """A grid over the building (and 3 m round it) of where the capsule's centre can't be."""
    m = 3.0
    nx, nz = int((W + 2 * m) / CELL), int((D + 2 * m) / CELL)
    xs = (np.arange(nx) + 0.5) * CELL - m
    zs = (np.arange(nz) + 0.5) * CELL - m
    X, Z = np.meshgrid(xs, zs, indexing="ij")
    B = np.zeros((nx, nz), bool)

    def box(x0, z0, x1, z1, pad=CAP):
        B[(X > x0 - pad) & (X < x1 + pad) & (Z > z0 - pad) & (Z < z1 + pad)] = True

    for x0, z0, x1, z1, ops, wid in wall_segments(d, level):
        L = math.hypot(x1 - x0, z1 - z0)
        ux, uz = (x1 - x0) / L, (z1 - z0) / L
        t = np.clip(((X - x0) * ux + (Z - z0) * uz), -1e9, 1e9)
        dist = np.abs((X - x0) * uz - (Z - z0) * ux)
        on = (t >= -0.1) & (t <= L + 0.1) & (dist < 0.08 + CAP)
        for a0, a1, typ, o in ops:
            if typ in ("door", "arch", "void"):
                on &= ~((t > a0 + CAP) & (t < a1 - CAP))
        B |= on
    if level == "ground":   # the cut corner: the diagonal wall, its doors; the outside beyond it is open
        cx0, cz0, cx1, cz1 = 10.36, 0.1, 12.7, 2.44
        L = math.hypot(cx1 - cx0, cz1 - cz0)
        ux, uz = (cx1 - cx0) / L, (cz1 - cz0) / L
        t = (X - cx0) * ux + (Z - cz0) * uz
        dist = np.abs((X - cx0) * uz - (Z - cz0) * ux)
        on = (t >= 0) & (t <= L) & (dist < 0.08 + CAP)
        on &= ~((t > L / 2 - 0.915 + CAP) & (t < L / 2 + 0.915 - CAP))
        B |= on
        # the walls' stretch inside the cut is not there
        cut = (X > 10.3) & (Z < 2.5) & ((X - 10.36) - (Z - 0.1) > 0.15)
        B &= ~(cut & ~on)
        # the walk outside is a step lower but walkable; only the building's inside matters here
    for x0, z0, x1, z1, kind, label, solid in things(d, level):
        if solid:
            box(x0, z0, x1, z1)
    for r in stair_rects(d, level):
        x0, z0, x1, z1, label, foot, top, frm, to = r
        lv = {0.0: "street"}.get(frm, frm)
        if (frm == level or to == level or (level == d["stage"].get("level", "upper") and to == "stage")) and "steps" not in label:
            if level == "ground" and label == "cellar stair":
                continue
            box(x0, z0, x1, z1)   # the stair's own floor: its run is walked on the stair, not the floor (#1917: and a man stands clear of its sides)
    if level == "upper":
        wx0, wz0, wx1, wz1 = d["galleries"]["well"]
        box(wx0 - 0.06, wz0, wx1 + 0.06, wz1 + 0.06)          # the well and its rail
        box(11.53 - 0.06, 15.29, 12.75, 21.9, pad=0.0)       # the stair's slot behind the stair wall (its own floor is the stair)
    if level == "ground":
        tr = d["cellar"]["trap"]["rect"]
        box(*tr)                                              # the trap stands open in the store room
    for e in extra:
        box(*e)
    return B, X, Z, m


def flood(B, X, Z, m, seeds):
    from collections import deque
    R = np.zeros_like(B)
    q = deque()
    for sx, sz in seeds:
        i, j = int((sx + m) / CELL), int((sz + m) / CELL)
        if 0 <= i < B.shape[0] and 0 <= j < B.shape[1] and not B[i, j]:
            R[i, j] = True
            q.append((i, j))
    while q:
        i, j = q.popleft()
        for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            a, b = i + di, j + dj
            if 0 <= a < B.shape[0] and 0 <= b < B.shape[1] and not B[a, b] and not R[a, b]:
                R[a, b] = True
                q.append((a, b))
    return R


def inside_mask(X, Z, level):
    M = (X > 0.1) & (X < 12.7) & (Z > 0.1) & (Z < 21.85)
    if level == "ground":
        M &= ~((X - 10.36) - (Z - 0.1) > 0.0)
    if level == "cellar":
        M = (X > 0.45) & (X < 4.43) & (Z > 8.15) & (Z < 21.5)
    return M


class Sheet:
    def __init__(self, panels, title):
        self.margin = 70
        self.pw = int((W + 4) * PX)
        self.ph = int((D + 6.5) * PX)
        self.img = Image.new("RGB", (self.pw * panels + self.margin, self.ph + 90), (255, 255, 255))
        self.dr = ImageDraw.Draw(self.img)
        self.dr.text((20, 14), title, fill=(0, 0, 0), font=BIG)

    def P(self, k, x, z):
        """The plan's point for building (x, z) in panel k: x mirrored so the side street is on the left, z up."""
        ox = self.margin // 2 + k * self.pw + int(2 * PX)
        oy = 70 + int((D + 3.5) * PX)
        return ox + (W - x) * PX, oy - z * PX

    def rect(self, k, x0, z0, x1, z1, fill=None, outline=None, width=1):
        a = self.P(k, x1, z1)
        b = self.P(k, x0, z0)
        self.dr.rectangle([min(a[0], b[0]), min(a[1], b[1]), max(a[0], b[0]), max(a[1], b[1])], fill=fill, outline=outline, width=width)

    def line(self, k, x0, z0, x1, z1, fill, width):
        self.dr.line([self.P(k, x0, z0), self.P(k, x1, z1)], fill=fill, width=width)

    def text(self, k, x, z, s, fill=(0, 0, 0), font=FONT, center=True):
        px, pz = self.P(k, x, z)
        if center:
            bb = self.dr.textbbox((0, 0), s, font=font)
            px -= (bb[2] - bb[0]) / 2
            pz -= (bb[3] - bb[1]) / 2
        self.dr.text((px, pz), s, fill=fill, font=font)

    def problem(self, k, x, z, n):
        px, pz = self.P(k, x, z)
        r = 11
        self.dr.ellipse([px - r, pz - r, px + r, pz + r], fill=COL["problem"], outline=(255, 255, 255), width=2)
        s = str(n)
        bb = self.dr.textbbox((0, 0), s, font=BOLD)
        self.dr.text((px - (bb[2] - bb[0]) / 2, pz - (bb[3] - bb[1]) / 2 - 2), s, fill=(255, 255, 255), font=BOLD)


def draw_floor(sh, k, d, level, R=None, X=None, Z=None, m=0.0, problems=()):
    names = {"ground": "GROUND FLOOR (bar room)", "upper": "UPPER FLOOR (+3.96 m)", "cellar": "CELLAR (-2.87 m)"}
    sh.text(k, W / 2, D + 2.6, names[level], font=BIG)
    if level == "cellar":
        c = d["cellar"]["rect"]
        sh.rect(k, 0, 0, W, D, outline=(200, 200, 200))
        sh.rect(k, *c, fill=COL["cellar"], outline=COL["wall"], width=3)
    else:
        sh.rect(k, 0.1, 0.1, 12.7, 21.85, fill=COL[level])
    if R is not None:
        img = sh.img.load()
        M = inside_mask(X, Z, level) & R
        ii, jj = np.nonzero(M)
        for i, j in zip(ii[::1], jj[::1]):
            px, pz = sh.P(k, X[i, j], Z[i, j])
            for a in range(int(px - CELL * PX / 2), int(px + CELL * PX / 2) + 1):
                for b in range(int(pz - CELL * PX / 2), int(pz + CELL * PX / 2) + 1):
                    img[a, b] = COL["reach"]
    for r in d["rooms"]:
        if r["level"] != level:
            continue
        x0, z0, x1, z1 = r["rect"]
        sh.text(k, (x0 + x1) / 2, (z0 + z1) / 2 + 0.35, r["id"].replace("_", " "), fill=(70, 70, 70), font=BOLD)
        sh.text(k, (x0 + x1) / 2, (z0 + z1) / 2 - 0.05, "%.1f x %.1f m" % (x1 - x0, z1 - z0), fill=(110, 110, 110))
    if level == "upper":
        wx0, wz0, wx1, wz1 = d["galleries"]["well"]
        sh.rect(k, wx0, wz0, wx1, wz1, fill=COL["well"], outline=(150, 150, 150))
        sh.text(k, (wx0 + wx1) / 2, (wz0 + wz1) / 2, "WELL (open to bar)", fill=(120, 120, 120), font=BOLD)
        for (a, b) in d["galleries"]["rails"]:
            sh.line(k, a[0], a[1], b[0], b[1], COL["rail"], 4)
    for x0, z0, x1, z1, kind, label, solid in things(d, level):
        fill = COL["stage"] if kind == "stage" else (COL["low"] if kind == "low" else COL["thing"])
        if kind == "chair":
            fill = (205, 190, 160)
        if kind == "table":
            a, b = sh.P(k, x1, z1), sh.P(k, x0, z0)
            sh.dr.ellipse([a[0], a[1], b[0], b[1]], fill=(70, 120, 80), outline=(20, 50, 30))
        else:
            sh.rect(k, x0, z0, x1, z1, fill=fill, outline=(60, 45, 30))
        if label:
            sh.text(k, (x0 + x1) / 2, (z0 + z1) / 2, label, fill=(255, 255, 255) if kind in ("stage", "thing") else (0, 0, 0))
    for r in stair_rects(d, level):
        x0, z0, x1, z1, label, foot, top, frm, to = r
        on = frm == level or to == level or (level == d["stage"].get("level", "upper") and to == "stage") or (level == "ground" and frm == 0.0)
        if level == "ground" and label == "cellar stair":
            on = False
        if level == "cellar" and label == "cellar stair":
            on = True
        if not on and not (level == "upper" and label in ("hall",)):
            continue
        sh.rect(k, x0, z0, x1, z1, fill=COL["stair"], outline=(110, 90, 60), width=2)
        n = 8
        for i in range(1, n):
            if abs(x1 - x0) < abs(z1 - z0):
                zz = z0 + (z1 - z0) * i / n
                sh.line(k, x0, zz, x1, zz, (150, 130, 100), 1)
            else:
                xx = x0 + (x1 - x0) * i / n
                sh.line(k, xx, z0, xx, z1, (150, 130, 100), 1)
        sh.text(k, (x0 + x1) / 2, (z0 + z1) / 2, label, fill=(60, 40, 20))
        fx, fz = foot
        sh.text(k, fx, fz, "foot", fill=(120, 80, 40))
    # walls
    for x0, z0, x1, z1, ops, wid in wall_segments(d, level):
        L = math.hypot(x1 - x0, z1 - z0)
        ux, uz = (x1 - x0) / L, (z1 - z0) / L
        cuts = sorted((a0, a1, typ) for a0, a1, typ, o in ops)
        pos = 0.0
        if level == "ground" and wid == "front":
            cuts = [c for c in cuts if c[2] != "void"] + [(10.36, L, "cut")]
        if level == "ground" and wid == "side":
            cuts = [c for c in cuts if c[2] != "void"] + [(0, 2.44, "cut")]
        cuts.sort()
        for a0, a1, typ in cuts:
            if a0 > pos:
                sh.line(k, x0 + ux * pos, z0 + uz * pos, x0 + ux * a0, z0 + uz * a0, COL["wall"], 4 if wid else 3)
            if typ in ("door", "window", "arch", "hatch"):
                sh.line(k, x0 + ux * a0, z0 + uz * a0, x0 + ux * a1, z0 + uz * a1, COL[typ if typ != "hatch" else "window"], 4)
            pos = max(pos, a1)
        if pos < L:
            sh.line(k, x0 + ux * pos, z0 + uz * pos, x1, z1, COL["wall"], 4)
    if level == "ground":
        sh.line(k, 10.36, 0.1, 12.7, 2.44, COL["wall"], 4)
        mx, mz = (10.36 + 12.7) / 2, (0.1 + 2.44) / 2
        sh.line(k, mx - 0.65, mz - 0.65, mx + 0.65, mz + 0.65, COL["door"], 5)
        sh.text(k, 12.0, -1.2, "corner doors", fill=COL["door"])
        tr = d["cellar"]["trap"]["rect"]
        sh.rect(k, *tr, fill=(255, 235, 120), outline=(150, 110, 0))
        sh.text(k, (tr[0] + tr[2]) / 2, (tr[1] + tr[3]) / 2, "trap", fill=(90, 60, 0))
    for u in d["use_points"]:
        if "at" not in u:
            continue
        x, y, z = u["at"]
        lv = "upper" if y > 3 else ("cellar" if y < -1 else "ground")
        if lv != level:
            continue
        px, pz = sh.P(k, x, z)
        sh.dr.ellipse([px - 3, pz - 3, px + 3, pz + 3], fill=COL["use"])
    # streets
    if level != "cellar":
        sh.text(k, W / 2, -1.6, "MAIN STREET", fill=(120, 120, 120), font=BOLD)
        px, pz = sh.P(k, W + 1.3, D / 2)
        sh.dr.text((px - 10, pz), "N-S\nSTREET", fill=(120, 120, 120), font=BOLD)
        sh.text(k, -1.3, D / 2, "YARD", fill=(120, 120, 120), font=BOLD)
    for n, x, z in problems:
        sh.problem(k, x, z, n)
    # scale bar
    sh.line(k, 0, -2.6, 5, -2.6, (0, 0, 0), 2)
    sh.text(k, 2.5, -2.95, "5 m", font=FONT)


def reach_report(d):
    lines = []
    res = {}
    for level, seeds in (("ground", [(11.9, -0.8)]), ("upper", [(11.2, 14.3)]), ("cellar", [(3.6, 17.2)])):
        B, X, Z, m = blocked_grid(d, level)
        Rg = flood(B, X, Z, m, seeds)
        res[level] = (Rg, X, Z, m)
        for r in d["rooms"]:
            if r["level"] != level:
                continue
            x0, z0, x1, z1 = r["rect"]
            M = (X > x0) & (X < x1) & (Z > z0) & (Z < z1)
            free = (M & ~B).sum()
            got = (M & Rg).sum()
            area = (x1 - x0) * (z1 - z0)
            lines.append("%-8s %-12s %5.1f m2  standable %5.1f m2  reached %5.1f m2  %s" % (
                level, r["id"], area, free * CELL * CELL, got * CELL * CELL, "OK" if got else "NOT REACHED"))
    return res, lines


def main():
    d = spec()
    res, lines = reach_report(d)
    probs = json.loads((HERE / "problems.json").read_text()) if (HERE / "problems.json").exists() else []
    sh = Sheet(3, "Saloon B as built (main 3d916eca): green = where the player's capsule (0.6 m) can stand, flooded from the doors; red = the numbered problems (walk/README.md)")
    for k, level in enumerate(("ground", "upper", "cellar")):
        Rg, X, Z, m = res[level]
        draw_floor(sh, k, d, level, Rg, X, Z, m, [(p["n"], p["x"], p["z"]) for p in probs if p["level"] == level])
    sh.img.save(HERE / "plan_now.png")
    (HERE / "reach_now.txt").write_text("\n".join(lines) + "\n")
    print("\n".join(lines))


if __name__ == "__main__":
    main()
