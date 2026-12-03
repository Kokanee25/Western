"""The undertaker's props baked the gun way, batch U2 (#1474; Sean's A on #1468): the six props that carry his rooms,
drawn from Blender instead of the kit's boxes. Their members (physics, fire, breakage) are U1's, written by
tools/props/undertaker.py from the same numbers (loaded here by path); only the draw changes: each member names a
part of these models (`"draw": {"shape": "mesh", "model", "part"}`, look `pbr:<model>`), every part in its prop's
own space (x along its length, y up, z its front, origin on the floor at its middle).

    ~/.venvs/bpy/bin/python tools/blender/props/undertaker.py [--only=pump,carboy,coffins,trestles,bier,embalming,ice,cooler,rack,lantern]

Models (assets/props/models/<id>.glb and its _albedo/_orm sheets; ~1 min each):
  coffin_hex, coffin_hex_open, coffin_lid, coffin_rect, coffin_child  Base, Wall0..n (plinth and moulding on each),
      Handles, Lid (its crown and moulding), Plate; the open one's Lining (a tufted bed, the sides shirred, a ruffle
      over the rim) and Pillow. Refs: Habenstein and Lamers (1955); the trade's catalogue trimmings (silver-plated
      bar handles and plates); the cloth-covered casket of the 1880s.
  trestles     Beam_w, Leg_wa, Leg_wb, Beam_e, ... (x +-0.7, as `trestles` and the bier's) and SBeam_w, ... (x +-0.35,
               `trestles_short`): planed pine A-frames, a brace across each pair of legs.
  bier         Drape: the black crepe pall over the boards, falling to the floor in folds all round.
  embalming_table  Tray (sheet zinc, raised rolled rim, sloped a degree to the foot), Drain (the iron rose and pipe).
  ice_bin      WallB, WallF, EndW, EndE (planked), Sawdust (red-brown, heaped round the blocks), Block0..3, Chip (ice).
  corpse_cooler    Leg0..3 (square pine, stretchers: a trestle stand), WallB, WallF, EndW, EndE (the case clad in zinc), Lining (its zinc, rolled over the
               rim, the drain), Pan, Ice1, Ice2.
  coffin_rack  Post00.., Rail0b.., Bearer00.. (planed pine).
  iron_lantern Frame (sheet iron: base, guards, cap, bail), Font (tin), Chimney (its globe: the game's chimney glass, not baked;
               named so GlassProp lights it, #1477).
"""
import importlib.util
import math
import os
import random
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "..", "..", "props"))

import metal  # noqa: E402
from common import Part, box, lathe, moved, tube  # noqa: E402

_num = importlib.util.spec_from_file_location("undertaker_numbers", os.path.join(HERE, "..", "..", "props", "undertaker.py"))
N = importlib.util.module_from_spec(_num)
_num.loader.exec_module(N)

WALL = N.WALL


# === Shapes ======================================================================================================
def hexa(name, bottom, top, smooth=False):
    """A closed six-faced solid from four bottom and four top corners (each anticlockwise seen from above)."""
    verts = list(bottom) + list(top)
    faces = [[0, 3, 2, 1], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]
    return Part(name, smooth).add(verts, faces)


def prism(name, outline, y0, y1, top_scale=1.0, smooth=False):
    """A solid standing on an (x, z) outline from y0 to y1, its top ring scaled about the middle (a chamfer)."""
    o = np.asarray(outline, float)
    c = o.mean(axis=0)
    n = len(o)
    verts = [(x, y0, z) for x, z in o] + [(c[0] + (x - c[0]) * top_scale, y1, c[1] + (z - c[1]) * top_scale) for x, z in o]
    verts += [(c[0], y0, c[1]), (c[0], y1, c[1])]
    faces = []
    for k in range(n):
        a, b = k, (k + 1) % n
        faces.append([a, b, n + b, n + a])
        faces.append([2 * n, b, a])
        faces.append([2 * n + 1, n + a, n + b])
    return Part(name, smooth).add(verts, faces)


def stepped(name, outline, rings):
    """A solid of stacked rings over one outline: `rings` [(y, scale), ...] bottom up (a lid's crown, a moulding)."""
    o = np.asarray(outline, float)
    c = o.mean(axis=0)
    n = len(o)
    verts = []
    for y, s in rings:
        verts += [(c[0] + (x - c[0]) * s, y, c[1] + (z - c[1]) * s) for x, z in o]
    m = len(rings)
    verts += [(c[0], rings[0][0], c[1]), (c[0], rings[-1][0], c[1])]
    faces = []
    for i in range(m - 1):
        for k in range(n):
            a, b = i * n + k, i * n + (k + 1) % n
            faces.append([a, b, b + n, a + n])
    for k in range(n):
        faces.append([m * n, (k + 1) % n, k])
        faces.append([m * n + 1, (m - 1) * n + k, (m - 1) * n + (k + 1) % n])
    return Part(name).add(verts, faces)


def grow(outline, d):
    """An outline pushed out by d along its corners' bisectors (a lid's overhang, a lining's inset when d < 0)."""
    o = np.asarray(outline, float)
    n = len(o)
    area = sum(o[k][0] * o[(k + 1) % n][1] - o[(k + 1) % n][0] * o[k][1] for k in range(n))
    sgn = -1.0 if area < 0 else 1.0  # (the normals out from the middle, whichever way the outline runs)
    out = []
    for k in range(n):
        p, a, b = o[k], o[k - 1], o[(k + 1) % n]
        e1, e2 = p - a, b - p
        e1 /= np.linalg.norm(e1)
        e2 /= np.linalg.norm(e2)
        n1 = np.array([e1[1], -e1[0]]) * sgn
        n2 = np.array([e2[1], -e2[0]]) * sgn
        bis = n1 + n2
        bis /= np.linalg.norm(bis)
        cos_half = max(0.3, float(np.dot(bis, n1)))
        out.append(tuple(p + bis * d / cos_half))
    c = o.mean(axis=0)
    if d > 0 and np.linalg.norm(np.asarray(out[0]) - c) < np.linalg.norm(o[0] - c):
        raise ValueError("grow: the outline's winding read wrong")
    return out


def along(name, a, b, y0, y1, o0, o1, ext=0.0, centre=(0.0, 0.0)):
    """A board on the edge a->b (x, z) of an outline: from y0 to y1, from o0 to o1 out from the edge's line (away
    from `centre`), each end run on by `ext`."""
    a, b = np.asarray(a, float), np.asarray(b, float)
    d = b - a
    d /= np.linalg.norm(d)
    nrm = np.array([d[1], -d[0]])
    mid = (a + b) * 0.5
    if np.dot(nrm, mid - np.asarray(centre)) < 0:
        nrm = -nrm
    a2, b2 = a - d * ext, b + d * ext
    pts = [a2 + nrm * o0, b2 + nrm * o0, b2 + nrm * o1, a2 + nrm * o1]
    bot = [(p[0], y0, p[1]) for p in pts]
    top = [(p[0], y1, p[1]) for p in pts]
    return hexa(name, bot, top)


def skin(name, fn, nu, nv, thick, wrap_u=False, smooth=True):
    """A cloth: the surface fn(u, v) (u, v in 0..1) on an nu x nv grid, given `thick` behind it, closed."""
    us = nu if wrap_u else nu + 1
    P = np.array([[fn((i % nu) / nu if wrap_u else i / nu, j / nv) for j in range(nv + 1)] for i in range(us)], float)
    Nr = np.zeros_like(P)
    for i in range(us):
        for j in range(nv + 1):
            ia, ib = ((i - 1) % us, (i + 1) % us) if wrap_u else (max(0, i - 1), min(us - 1, i + 1))
            ja, jb = max(0, j - 1), min(nv, j + 1)
            du, dv = P[ib, j] - P[ia, j], P[i, jb] - P[i, ja]
            n = np.cross(du, dv)
            ln = np.linalg.norm(n)
            Nr[i, j] = n / ln if ln > 1e-9 else (0, 1, 0)
    B = P - Nr * thick
    verts = [tuple(p) for p in P.reshape(-1, 3)] + [tuple(p) for p in B.reshape(-1, 3)]
    off = us * (nv + 1)
    idx = lambda i, j: (i % us) * (nv + 1) + j
    faces = []
    for i in range(nu if wrap_u else us - 1):
        for j in range(nv):
            q = [idx(i, j), idx(i + 1, j), idx(i + 1, j + 1), idx(i, j + 1)]
            faces.append(q)
            faces.append([v + off for v in reversed(q)])
    for i in range(nu if wrap_u else us - 1):  # the v edges
        for j in (0, nv):
            a, b = idx(i, j), idx(i + 1, j)
            faces.append([a, b, b + off, a + off] if j == 0 else [b, a, a + off, b + off])
    if not wrap_u:
        for i in (0, us - 1):
            for j in range(nv):
                a, b = idx(i, j), idx(i, j + 1)
                faces.append([b, a, a + off, b + off] if i == 0 else [a, b, b + off, a + off])
    return Part(name, smooth).add(verts, faces)


def merged(name, parts, smooth=None):
    out = Part(name, parts[0].smooth if smooth is None else smooth)
    for p in parts:
        out.merge(p)
    return out


def ring_points(outline, n_per_m=40):
    """Points round a closed outline, evenly spaced, with each one's outward normal (x, z)."""
    o = np.asarray(outline, float)
    c = o.mean(axis=0)
    pts, nrms = [], []
    for k in range(len(o)):
        a, b = o[k], o[(k + 1) % len(o)]
        d = b - a
        ln = np.linalg.norm(d)
        nrm = np.array([d[1], -d[0]]) / ln
        if np.dot(nrm, (a + b) * 0.5 - c) < 0:
            nrm = -nrm
        steps = max(2, int(ln * n_per_m))
        for s in range(steps):
            pts.append(a + d * s / steps)
            nrms.append(nrm)
    return pts, nrms


# === Coffins =====================================================================================================
def _walls(outline, h, finish, plinth=True):
    """Each wall member's part (Wall0..): the board straddling the outline, a plinth at its foot and a moulding
    at its top, both proud of its outer face."""
    c = np.asarray(outline, float).mean(axis=0)
    parts = []
    for i, (a, b) in enumerate(N._ring(outline)):
        w = [along("Wall%d" % i, a, b, WALL, WALL + h, -WALL * 0.5, WALL * 0.5, WALL * 0.5, c)]
        if plinth:
            w.append(along("p", a, b, 0.0, 0.055, WALL * 0.5, WALL * 0.5 + 0.012, WALL * 0.5 + 0.012, c))
            w.append(along("p", a, b, 0.055, 0.07, WALL * 0.5, WALL * 0.5 + 0.006, WALL * 0.5 + 0.006, c))
        w.append(along("m", a, b, WALL + h - 0.04, WALL + h - 0.012, WALL * 0.5, WALL * 0.5 + 0.008, WALL * 0.5 + 0.008, c))
        w.append(along("m", a, b, WALL + h - 0.012, WALL + h, WALL * 0.5, WALL * 0.5 + 0.014, WALL * 0.5 + 0.014, c))
        parts.append((merged("Wall%d" % i, w), finish))
    return parts


def _handles(outline, h, n, finish, name="Handles"):
    """Bar handles on the long sides: a bar on two lugs at each, mid-height (the trade's swing bar)."""
    xs = [p[0] for p in outline]
    L = max(xs) - min(xs)
    hs = []
    y = WALL + h * 0.55
    for s in (-1, 1):
        for k in range(n):
            x = (k - (n - 1) * 0.5) * (L * 0.62 / max(1, n - 1)) if n > 1 else 0.0
            z = s * (N._side_z(outline, x) + WALL * 0.5)
            hw = min(0.075, L * 0.06)
            for dx in (-hw, hw):
                hs.append(box("lug", [0.026, 0.05, 0.016], (x + dx, y + 0.01, z + s * 0.008), bevel=0.004))
                hs.append(tube("arm", [(x + dx, y, z + s * 0.014), (x + dx, y - 0.012, z + s * 0.04)], [0.006, 0.006], 6))
            hs.append(tube("bar", [(x - hw - 0.01, y - 0.014, z + s * 0.042), (x + hw + 0.01, y - 0.014, z + s * 0.042)], [0.008, 0.008], 8))
    return (merged(name, hs), finish)


def _lid(outline, y0, finish, crown=(0.86, 0.035, 0.74), name="Lid"):
    """The lid: a board over the outline (2 cm over all round), a moulded edge, a raised crown (chamfered)."""
    big = grow(outline, 0.02)
    t = 0.026
    s1, ch, s2 = crown
    rings = [(y0, 1.0), (y0 + t * 0.6, 1.0), (y0 + t * 0.6, 0.985), (y0 + t, 0.985), (y0 + t, s1), (y0 + t + ch * 0.5, s1 - 0.03),
             (y0 + t + ch, s2), (y0 + t + ch + 0.006, s2 - 0.01)]
    return (stepped(name, big, rings), finish), y0 + t + ch + 0.006


def _plate(x, y, z, w, d, finish, name="Plate"):
    return (box(name, [w, 0.004, d], (x, y + 0.002, z), bevel=0.0015), finish)


def _base(outline, finish):
    return (prism("Base", outline, 0.0, WALL), finish)


def coffin_parts(kind):
    if kind == "coffin_hex":
        outline, h, wood, trim, n = N.HEX, N.HEX_H, "coffin_wood", "silver", 3
    elif kind == "coffin_hex_open":  # (#1487: stained it read near-black in the parlour; the target's is a pale pine box)
        outline, h, wood, trim, n = N.HEX, N.HEX_H, "pine_raw", "silver", 3
    elif kind == "coffin_rect":
        outline, h, wood, trim, n = N.RECT, N.RECT_H, "casket_cloth", "silver", 3
    elif kind == "coffin_pine":
        outline, h, wood, trim, n = N.HEX, N.HEX_H, "pine_raw", None, 0  # (#1477) the stock coffin, planed pine not yet stained
    else:
        outline, h, wood, trim, n = N.CHILD, N.CHILD_H, "white_paint", "silver", 2
    parts = [_base(outline, wood)] + _walls(outline, h, wood)
    if kind == "coffin_hex_open":
        parts += lining(outline, h)
        return parts
    if trim is None:
        lid, top = _lid(outline, WALL + h, wood, (0.86, 0.03, 0.74))
        return parts + [lid]
    parts.append(_handles(outline, h, n, trim))
    crown = (0.84, 0.05, 0.66) if kind == "coffin_rect" else ((0.8, 0.03, 0.7) if kind == "coffin_child" else (0.86, 0.04, 0.72))
    lid, top = _lid(outline, WALL + h, wood, crown)
    parts.append(lid)
    xs = [p[0] for p in outline]
    px = min(xs) + (max(xs) - min(xs)) * 0.33
    parts.append(_plate(px, top, 0.0, 0.2 if kind != "coffin_child" else 0.12, 0.08 if kind != "coffin_child" else 0.06, trim))
    return parts


def lining(outline, h):
    """The open coffin's lining (#1474: round 2 read an empty trough): a tufted bed, the sides shirred (vertical
    pleats) from the bed to the rim and a pleated ruffle turned out over the rim; a pillow at the head."""
    bed = 0.16
    # drawn over its member, 7 cm under the rim, so the parlour's wall lamp reaches it over the walls (#1474: a dark
    # trough from the room at 0.16 deep; #1477: at 10 cm over its member the walls still shadowed it)
    y_bed = WALL + h - 0.07
    inner = grow(outline, -(WALL * 0.5 + 0.004))
    o = np.asarray(inner, float)
    c = o.mean(axis=0)
    # The bed: the inner outline at the bed's height, buttoned (dimples on a grid).
    bed_o = grow(outline, -(WALL * 0.5 + 0.01))
    bed_part = stepped("bed", bed_o, [(WALL, 1.0), (y_bed - 0.02, 1.0), (y_bed, 0.97)])
    tufts = []
    for x in np.arange(-0.75, 0.8, 0.22):
        for z in (-0.09, 0.09):
            if abs(z) < N._side_z(outline, x) - 0.08:
                # (#1487: 12 mm buttons read as studs; low soft puffs)
                tufts.append(moved(lathe("t", [(0.024, -0.003), (0.03, 0.002), (0.0, 0.005)], 8), at=(x, y_bed - 0.002, z)))
    pts, nrms = ring_points(inner, 26)
    m = len(pts)
    rim = WALL + h
    rng = random.Random(1474)
    ph = [rng.uniform(0, 1) for _ in range(m)]

    def side(u, v):
        k = u * m
        i = int(k) % m
        f = k - int(k)
        p = pts[i] * (1 - f) + pts[(i + 1) % m] * f
        nr = nrms[i]
        pleat = math.cos(u * m * math.pi) * 0.003  # a pleat each sample, in and out (#1487: softer)
        y = y_bed - 0.01 + v * (rim - y_bed + 0.01)
        q = p + nr * (-0.003 + pleat)
        return (q[0], y, q[1])

    shirr = skin("side", side, m, 3, 0.003, wrap_u=True)

    def ruffle(u, v):
        k = u * m
        i = int(k) % m
        f = k - int(k)
        p = pts[i] * (1 - f) + pts[(i + 1) % m] * f
        nr = nrms[i]
        pleat = math.cos(u * m * math.pi) * 0.004  # (#1487: at 1 cm its pleats read as studs round the rim)
        # over the rim: up from inside, over the wall's top and down its outer face a few cm
        a = v * math.pi * 0.95
        r = WALL * 0.5 + 0.02
        out = -r * math.cos(a) + 0.004 * (1 - v)
        y = rim + 0.004 + math.sin(a) * 0.035 - (0.03 * v * v if v > 0.6 else 0.0)
        q = p + nr * (WALL * 0.5 + 0.003 + out + pleat * math.sin(a))
        return (q[0], y, q[1])

    ruff = skin("ruffle", ruffle, m, 5, 0.0025, wrap_u=True)
    lin = merged("Lining", [bed_part] + tufts + [shirr, ruff])
    xs = [p[0] for p in outline]
    hx = min(xs) + 0.28
    pz = min(0.15, N._side_z(outline, hx) - 0.06)
    pillow = stepped("Pillow", [(hx + dx, dz) for dx, dz in
                                [(-0.15, -pz), (0.15, -pz), (0.17, 0.0), (0.15, pz), (-0.15, pz), (-0.17, 0.0)]],
                     [(y_bed, 0.96), (y_bed + 0.02, 1.0), (y_bed + 0.06, 0.96), (y_bed + 0.085, 0.75), (y_bed + 0.09, 0.4)])
    # its head dented where a head would rest (a hollow in its middle: the crown scaled down there)
    frill = skin("frill", lambda u, v: (hx + math.cos(u * 2 * math.pi) * (0.17 + v * 0.03), y_bed + 0.045 + math.sin(u * 40 * math.pi) * 0.006 * v,
                                         math.sin(u * 2 * math.pi) * (pz + v * 0.03)), 48, 2, 0.002, wrap_u=True)
    return [(lin, "satin"), (merged("Pillow", [pillow, frill]), "satin")]


def coffins(only=None):
    for kind in ("coffin_hex", "coffin_hex_open", "coffin_rect", "coffin_child", "coffin_pine"):
        if only and kind not in only:
            continue
        metal.export_baked(kind, coffin_parts(kind), size=1024, recalc_normals=True)
    if not only or "coffin_lid" in only:
        lid, top = _lid(N.HEX, 0.0, "coffin_wood")
        xs = [p[0] for p in N.HEX]
        metal.export_baked("coffin_lid", [lid, _plate(min(xs) + (max(xs) - min(xs)) * 0.33, top, 0.0, 0.2, 0.08, "silver")], size=512, recalc_normals=True)


# === Trestles ====================================================================================================
def _trestle(x, tag, prefix):
    H = N.TRESTLE_H
    parts = [(box("%sBeam_%s" % (prefix, tag), [0.1, 0.07, 0.56], (x, H - 0.035, 0), bevel=0.006), "pine_raw")]
    for s, n in ((-1, "a"), (1, "b")):
        leg = box("l", [0.07, H, 0.05], (0, 0, 0), bevel=0.005)
        leg = moved(leg, -s * 14.0, (1, 0, 0), at=(x, H * 0.5 - 0.02, s * 0.2), name="%sLeg_%s%s" % (prefix, tag, n))
        bits = [leg]
        if n == "a":
            # the A's brace: a board across both legs, 18 cm up, nailed to their outer faces
            y = 0.18
            zl = 0.2 + (y - (H * 0.5 - 0.02)) * math.tan(math.radians(14.0))
            bits.append(box("brace", [0.022, 0.08, 2 * zl + 0.06], (x + 0.046, y, 0.0), bevel=0.003))
            bits.append(box("brace", [0.022, 0.08, 2 * zl + 0.06], (x - 0.046, y, 0.0), bevel=0.003))
        parts.append((merged("%sLeg_%s%s" % (prefix, tag, n), bits), "pine_raw"))
    return parts


def trestles():
    parts = _trestle(-0.7, "w", "") + _trestle(0.7, "e", "") + _trestle(-0.35, "w", "S") + _trestle(0.35, "e", "S")
    metal.export_baked("trestles", parts, size=1024, recalc_normals=True)


# === The bier's pall =============================================================================================
def bier():
    """The pall: black crepe over the boards (2.3 by 0.86, as the member), its skirt falling to the floor all round
    in folds, deeper at the corners, pooling a little at the floor."""
    top_y = N.TRESTLE_H + 0.03 + 0.012
    hx, hz, rc = 1.15, 0.43, 0.06
    # The perimeter of a rounded rectangle, with its outward normal.
    path = []
    corners = [(hx - rc, -(hz - rc), -90), (hx - rc, hz - rc, 0), (-(hx - rc), hz - rc, 90), (-(hx - rc), -(hz - rc), 180)]
    for k, (cx, cz, a0) in enumerate(corners):
        nx_, nz_ = corners[(k + 1) % 4][0], corners[(k + 1) % 4][1]
        for s in range(6):
            a = math.radians(a0 + 90.0 * s / 6)
            path.append(((cx + rc * math.cos(a), cz + rc * math.sin(a)), (math.cos(a), math.sin(a))))
        a = math.radians(a0 + 90.0)
        p0 = np.array([cx + rc * math.cos(a), cz + rc * math.sin(a)])
        p1 = np.array([nx_ + rc * math.cos(a), nz_ + rc * math.sin(a)])
        steps = max(1, int(np.linalg.norm(p1 - p0) / 0.04))
        for s in range(steps):
            path.append((tuple(p0 + (p1 - p0) * s / steps), (math.cos(a), math.sin(a))))
    m = len(path)
    rng = random.Random(1181)
    ph = [rng.uniform(0, 2 * math.pi) for _ in range(5)]
    drop = top_y - 0.012

    def corner_weight(p):
        return math.exp(-((abs(p[0]) - hx) ** 2 + (abs(p[1]) - hz) ** 2) / 0.02)

    def skirt(u, v):
        k = u * m
        i = int(k) % m
        f = k - int(k)
        (pa, na), (pb, nb) = path[i], path[(i + 1) % m]
        p = np.array(pa) * (1 - f) + np.array(pb) * f
        nr = np.array(na) * (1 - f) + np.array(nb) * f
        nr /= np.linalg.norm(nr)
        # over the edge in a quarter round (v < 0.08), then down
        if v < 0.08:
            a = v / 0.08 * math.pi * 0.5
            out = 0.012 * math.sin(a)
            y = top_y - 0.012 * (1 - math.cos(a))
        else:
            t = (v - 0.08) / 0.92
            dist = u * m * 0.04
            fold = (math.sin(dist * 2 * math.pi / 0.17 + ph[0]) * 0.6 + math.sin(dist * 2 * math.pi / 0.29 + ph[1]) * 0.4)
            amp = 0.006 + 0.028 * t ** 1.3 + 0.04 * corner_weight(p) * t
            out = 0.012 + fold * amp + 0.02 * t + 0.05 * t ** 6
            y = top_y - 0.012 - t * (drop - 0.006)
        q = p + nr * out
        return (q[0], y, q[1])

    sk = skin("Drape", skirt, m, 13, 0.004, wrap_u=True)
    # The top: flat, a little slack between the boards' edges.
    top = skin("top", lambda u, v: (-hx + rc * 0.5 + u * (2 * hx - rc), top_y - 0.002 * math.sin(v * math.pi), -hz + rc * 0.5 + v * (2 * hz - rc)), 12, 4, 0.004)
    metal.export_baked("bier", [(merged("Drape", [sk, top]), "crepe")], size=1024, recalc_normals=True)


# === The embalming table's zinc ==================================================================================
def embalming():
    """The tray: sheet zinc on the table's top, its floor sloped a degree to the foot (+x), a rim raised 4.5 cm on
    the sides and head (2.5 at the foot) with a rolled edge; the drain's iron rose at the foot and its pipe."""
    L, W, H = 1.9, 0.62, 0.84
    tl = math.tan(math.radians(1.0))
    x0, x1 = -L * 0.5 + 0.02, L * 0.5 - 0.02
    z0, z1 = -W * 0.5 + 0.02, W * 0.5 - 0.02
    fy = lambda x: 0.864 - x * tl + 0.0
    floor = hexa("floor", [(x0, H + 0.001, z0), (x1, H + 0.001, z0), (x1, H + 0.001, z1), (x0, H + 0.001, z1)],
                 [(x0, fy(x0), z0), (x1, fy(x1), z0), (x1, fy(x1), z1), (x0, fy(x0), z1)])
    t = 0.006
    rims = []
    for z, s in ((z0, 1), (z1, -1)):
        za, zb = (z, z + s * t)
        rims.append(hexa("r", [(x0, H + 0.001, min(za, zb)), (x1, H + 0.001, min(za, zb)), (x1, H + 0.001, max(za, zb)), (x0, H + 0.001, max(za, zb))],
                         [(x0, fy(x0) + 0.045, min(za, zb)), (x1, fy(x1) + 0.025, min(za, zb)), (x1, fy(x1) + 0.025, max(za, zb)), (x0, fy(x0) + 0.045, max(za, zb))]))
        rims.append(tube("roll", [(x0, fy(x0) + 0.045, z), (x1, fy(x1) + 0.025, z)], [0.008, 0.008], 8))
    rims.append(box("head", [t, fy(x0) + 0.045 - H, z1 - z0], (x0 + t * 0.5, (fy(x0) + 0.045 + H) * 0.5, 0.0)))
    rims.append(tube("roll", [(x0, fy(x0) + 0.045, z0), (x0, fy(x0) + 0.045, z1)], [0.008, 0.008], 8))
    rims.append(box("foot", [t, fy(x1) + 0.025 - H, z1 - z0], (x1 - t * 0.5, (fy(x1) + 0.025 + H) * 0.5, 0.0)))
    rims.append(tube("roll", [(x1, fy(x1) + 0.025, z0), (x1, fy(x1) + 0.025, z1)], [0.008, 0.008], 8))
    # A sheet's seams soldered across the floor (three sheets).
    for xs in (-0.31, 0.31):
        rims.append(box("seam", [0.012, 0.004, z1 - z0 - 0.01], (xs, fy(xs) + 0.001, 0.0)))
    tray = merged("Tray", [floor] + rims)
    dx = L * 0.5 - 0.08
    drain = merged("Drain", [lathe("rose", [(0.0, fy(dx) - 0.004), (0.038, fy(dx) - 0.004), (0.04, fy(dx) + 0.002), (0.03, fy(dx) + 0.004),
                                            (0.012, fy(dx) - 0.006), (0.0, fy(dx) - 0.006)], 16, at=(dx, 0, 0)),
                             tube("pipe", [(dx, H - 0.01, 0.0), (dx, 0.62, 0.0), (dx + 0.03, 0.54, 0.0), (dx + 0.03, 0.47, 0.0)], [0.018] * 4, 10)])
    metal.export_baked("embalming_table", [(tray, "zinc_scrubbed"), (drain, "cast_iron")], size=1024, recalc_normals=True)


# === The ice bin =================================================================================================
ICE = {"L": 1.3, "W": 0.9, "H": N.ICE_H, "sawdust": N.ICE_SD,  # (#1477: walls 0.6 hid the sawdust 0.3 deep)
       "blocks": N.ICE_BLOCKS, "block": N.ICE_BLOCK, "chip": (N.ICE_CHIP[0], N.ICE_CHIP[1])}


def _planks(name, size, at, axis, n, gap=0.006, seed=0):
    """A wall of n planks laid along x (axis 'x') or z, stacked up y, a cleat at each end."""
    sx, sy, sz = size
    rng = random.Random(seed)
    bits = []
    ph = (sy - gap * (n - 1)) / n
    for k in range(n):
        y = at[1] - sy * 0.5 + ph * 0.5 + k * (ph + gap)
        jitter = rng.uniform(-0.002, 0.002)
        bits.append(box("p", [sx, ph, sz + jitter] if axis == "x" else [sx + jitter, ph, sz], (at[0], y, at[2]), bevel=0.003))
    return merged(name, bits)


def ice():
    L, W, H = ICE["L"], ICE["W"], ICE["H"]
    parts = []
    for s, n in ((-1, "B"), (1, "F")):
        parts.append((_planks("Wall" + n, [L, H, 0.04], (0, 0.04 + H * 0.5, s * (W * 0.5 - 0.02)), "x", 4, seed=len(parts)), "pine_raw"))
    for s, n in ((-1, "W"), (1, "E")):
        parts.append((_planks("End" + n, [0.04, H, W - 0.08], (s * (L * 0.5 - 0.02), 0.04 + H * 0.5, 0), "z", 4, seed=len(parts) + 5), "pine_raw"))
    top = 0.04 + ICE["sawdust"]
    foot = top - N.ICE_SINK  # (#1490) the blocks' feet, 15 cm under the sawdust's level: sunk in it, not sat on it
    bx, by, bz = ICE["block"]

    def dust(u, v):
        x = -L * 0.5 + 0.045 + u * (L - 0.09)
        z = -W * 0.5 + 0.045 + v * (W - 0.09)
        y = top - 0.01 + 0.012 * math.sin(x * 23 + 1.3) * math.sin(z * 17)
        # heaped up each block's sides (#1487: 7 cm read as blocks sat on sand; the target's are sunk in it) and banked
        # against the walls; lumpy (clots of wet dust)
        for cx, cz in ICE["blocks"]:
            dx = max(0.0, abs(x - cx) - bx * 0.5)
            dz = max(0.0, abs(z - cz) - bz * 0.5)
            d = math.hypot(dx, dz)
            y += 0.08 * math.exp(-d * d / 0.006)  # (#1490: less heap now the blocks are sunk 15 cm in a full bin)
        y += 0.008 * math.sin(x * 61 + 0.7) * math.sin(z * 53 + 2.1) + 0.006 * math.sin(x * 97 - z * 83)
        wall = min(x + L * 0.5, L * 0.5 - x, z + W * 0.5, W * 0.5 - z)
        y += 0.06 * math.exp(-wall * wall / 0.003)
        return (x, y, z)

    parts.append((skin("Sawdust", dust, 60, 42, 0.03, smooth=True), "sawdust"))
    # (a mound of it on the floor by the bin's front, spilt shovelling)
    for k, (cx, cz) in enumerate(ICE["blocks"]):
        b = box("b", [bx, by, bz], (0, 0, 0), bevel=0.02)
        # (turned as N.ICE_YAW: the kit's glass shell over each is turned the same, #1487)
        b = moved(b, N.ICE_YAW[k], (0, 1, 0), at=(cx, foot + by * 0.5, cz), name="Block%d" % k)
        parts.append((b, "ice"))
    (cx, cz), (sx, sy, sz) = ICE["chip"]
    ch = moved(box("c", [sx, sy, sz], (0, 0, 0), bevel=0.025), N.ICE_CHIP[2], (0, 1, 0), at=(cx, foot + by + sy * 0.5, cz), name="Chip")
    parts.append((ch, "ice"))
    metal.export_baked("ice_bin", parts, size=1024, recalc_normals=True)


# === The corpse cooler ===========================================================================================
def cooler():
    L, W, H = 2.15, 0.66, 0.42
    y0 = 0.46
    parts = []
    # #1487 (the target's zinc case on trestles; the turned legs read as a cabinet's): square planed pine legs, a
    # stretcher across each end and a rail along the back, nailed on: a trestle stand.
    for k, (sx, sz) in enumerate([(-1, -1), (1, -1), (-1, 1), (1, 1)]):
        x, z = sx * (L * 0.5 - 0.06), sz * (W * 0.5 - 0.06)
        bits = [box("leg", [0.065, y0, 0.065], (x, y0 * 0.5, z), bevel=0.006)]
        if sz < 0:  # (the end's stretcher and the long rail on the back pair)
            bits.append(box("stretch", [0.025, 0.08, W - 0.04], (x - sx * 0.045, 0.16, 0.0), bevel=0.003))
            if sx < 0:
                bits.append(box("rail", [L - 0.2, 0.08, 0.025], (0.0, 0.2, z - 0.045), bevel=0.003))
        parts.append((merged("Leg%d" % k, bits), "pine_raw"))

    def panel(name, size, at, axis):
        sx, sy, sz = size
        bits = [box("b", size, at, bevel=0.004)]
        # stiles and rails proud of its outer face (both faces: it shows from inside too where the zinc stops)
        if axis == "x":
            for s in (-1, 1):
                z = at[2] + s * (sz * 0.5 + 0.006)
                bits.append(box("rail", [sx, 0.06, 0.012], (at[0], at[1] + sy * 0.5 - 0.03, z)))
                bits.append(box("rail", [sx, 0.05, 0.012], (at[0], at[1] - sy * 0.5 + 0.025, z)))
                for k in range(4):
                    x = at[0] - sx * 0.5 + 0.03 + k * (sx - 0.06) / 3
                    bits.append(box("stile", [0.05, sy, 0.012], (x, at[1], z)))
        else:
            for s in (-1, 1):
                x = at[0] + s * (sx * 0.5 + 0.006)
                bits.append(box("rail", [0.012, 0.06, sz], (x, at[1] + sy * 0.5 - 0.03, at[2])))
                bits.append(box("rail", [0.012, 0.05, sz], (x, at[1] - sy * 0.5 + 0.025, at[2])))
        return merged(name, bits)

    for s, n in ((-1, "B"), (1, "F")):
        parts.append((panel("Wall" + n, [L, H, 0.03], (0, y0 + 0.04 + H * 0.5, s * (W * 0.5 - 0.015)), "x"), "zinc_scrubbed"))
    for s, n in ((-1, "W"), (1, "E")):
        parts.append((panel("End" + n, [0.03, H, W - 0.06], (s * (L * 0.5 - 0.015), y0 + 0.04 + H * 0.5, 0), "z"), "zinc_scrubbed"))
    # (#1487: the case clad in sheet zinc outside, its panels' stiles and rails the sheet's seams and battens: the
    # target's grey zinc case; in stained pine the critic read a honey-wood cabinet)
    # The zinc: a box inside the case (its floor on the floor board, its sides 3 mm in from the walls), rolled over
    # the walls' tops as a cap, and the drain at the foot under the floor.
    t = 0.003
    yb, yt = y0 + 0.04, y0 + 0.04 + H
    ix, iz = L * 0.5 - 0.03, W * 0.5 - 0.03
    z_ = [box("floor", [2 * ix, t, 2 * iz], (0, yb + t * 0.5, 0))]
    for s in (-1, 1):
        z_.append(box("side", [2 * ix, H, t], (0, yb + H * 0.5, s * (iz - t * 0.5))))
        z_.append(box("end", [t, H, 2 * iz], (s * (ix - t * 0.5), yb + H * 0.5, 0)))
        z_.append(box("cap", [L + 0.01, 0.008, 0.05], (0, yt + 0.004, s * (W * 0.5 - 0.018)), bevel=0.003))
        z_.append(box("cap", [0.05, 0.008, W + 0.01], (s * (L * 0.5 - 0.018), yt + 0.004, 0), bevel=0.003))
    z_.append(tube("drain", [(L * 0.5 - 0.3, y0, 0.0), (L * 0.5 - 0.3, 0.12, 0.0)], [0.02, 0.02], 10))
    parts.append((merged("Lining", z_), "zinc"))
    # The ice pan (as the member: 0.8 by 0.5, a rim 10 cm) and two blocks in it.
    py = y0 + 0.04
    pan = [box("pfloor", [0.8, 0.006, 0.5], (0.15, py + 0.003, 0))]
    for s in (-1, 1):
        pan.append(box("pside", [0.8, 0.1, 0.006], (0.15, py + 0.05, s * 0.25)))
        pan.append(box("pend", [0.006, 0.1, 0.5], (0.15 + s * 0.4, py + 0.05, 0)))
        pan.append(tube("proll", [(0.15 - 0.4, py + 0.1, s * 0.25), (0.15 + 0.4, py + 0.1, s * 0.25)], [0.005, 0.005], 6))
    parts.append((merged("Pan", pan), "zinc"))
    parts.append((moved(box("i", [0.34, 0.18, 0.4], (0, 0, 0), bevel=0.018), 4.0, (0, 1, 0), at=(-0.02, py + 0.006 + 0.09, 0.0), name="Ice1"), "ice"))
    parts.append((moved(box("i", [0.3, 0.16, 0.38], (0, 0, 0), bevel=0.018), -5.0, (0, 1, 0), at=(0.34, py + 0.006 + 0.08, 0.0), name="Ice2"), "ice"))
    # #1477 (the critic: "an open wooden trough"): its lid hinged open, standing up off the back wall's top (the back
    # to the cellar's wall), panelled outside, zinc inside with a glass face plate at the head (the period coolers'
    # window to see the face); two strap hinges, a hasp on the front; zinc angles on the corners and a band round the rim.
    LH, LT = W, 0.03
    zb = -(W * 0.5 - 0.015)  # the back wall's middle, under the lid
    lid = [box("slab", [L, LH, LT], (0, yt + LH * 0.5, zb), bevel=0.004)]
    for s_ in (-1, 1):  # (the outer face's frame: to the wall, -z; a moulded edge on both)
        lid.append(box("rail", [L, 0.06, 0.012], (0, yt + LH * 0.5 + s_ * (LH * 0.5 - 0.03), zb - LT * 0.5 - 0.006)))
        lid.append(box("stile", [0.06, LH, 0.012], (s_ * (L * 0.5 - 0.03), yt + LH * 0.5, zb - LT * 0.5 - 0.006)))
    parts.append((merged("Lid", lid), "coffin_wood"))
    zi = [box("sheet", [L - 0.08, LH - 0.08, 0.004], (0, yt + LH * 0.5, zb + LT * 0.5 + 0.002))]
    wx, wy, ww, wh = -L * 0.5 + 0.42, yt + LH * 0.5 + 0.03, 0.34, 0.24  # the face plate at the head (-x)
    # (#1487: a square plate over a hinge read as "a monitor on a post": an oval glass in a rolled zinc ring, as the
    # period's viewing coolers had)
    ring = [(wx + (ww * 0.5 + 0.012) * math.cos(t), wy + (wh * 0.5 + 0.012) * math.sin(t), zb + LT * 0.5 + 0.008)
            for t in np.linspace(0, 2 * math.pi, 33)]
    zi.append(tube("wf", ring, [0.011] * len(ring), 8))
    for s_ in (-1, 1):  # the zinc angles down the case's corners and the band round its rim, outside
        for t_ in (-1, 1):
            cx_, cz_ = s_ * (L * 0.5 + 0.002), t_ * (W * 0.5 + 0.002)
            zi.append(box("ang", [0.05, H, 0.004], (s_ * (L * 0.5 - 0.022), yb + H * 0.5, cz_)))
            zi.append(box("ang", [0.004, H, 0.05], (cx_, yb + H * 0.5, t_ * (W * 0.5 - 0.022))))
        zi.append(box("band", [L + 0.008, 0.05, 0.004], (0, yt - 0.025, s_ * (W * 0.5 + 0.002))))
        zi.append(box("band", [0.004, 0.05, W + 0.008], (s_ * (L * 0.5 + 0.002), yt - 0.025, 0)))
    parts.append((merged("LidZinc", zi[:2]), "zinc_scrubbed"))  # (the sheet and the face plate's frame: the lid's)
    parts.append((merged("Bands", zi[2:]), "zinc"))     # (the angles and the rim's band: the case's)
    oval = [(wx + ww * 0.5 * math.cos(t), wy + wh * 0.5 * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 24, endpoint=False)]
    zw = zb + LT * 0.5 + 0.003
    win = Part("Window", False).add([(x, y, zw) for x, y in oval] + [(x, y, zw + 0.004) for x, y in oval],
                             [list(range(23, -1, -1)), list(range(24, 48))] + [[k, (k + 1) % 24, 24 + (k + 1) % 24, 24 + k] for k in range(24)])
    parts.append((win, "glass"))
    hw = []
    for x in (-L * 0.5 + 0.13, L * 0.5 - 0.13):  # strap hinges over the joint at the lid's ends (#1487: under the plate one read as its stalk)
        hw.append(box("strap", [0.035, 0.22, 0.005], (x, yt + 0.12, zb + LT * 0.5 + 0.006)))
        hw.append(tube("knuckle", [(x - 0.03, yt + 0.004, zb + LT * 0.5 + 0.004), (x + 0.03, yt + 0.004, zb + LT * 0.5 + 0.004)], [0.007, 0.007], 8))
    parts.append((merged("Hinges", hw), "cast_iron"))
    hw = [box("hasp", [0.04, 0.09, 0.006], (0, yt - 0.04, W * 0.5 + 0.006))]  # the hasp's staple on the front
    hw.append(tube("staple", [(-0.012, yt - 0.06, W * 0.5 + 0.009), (-0.012, yt - 0.06, W * 0.5 + 0.022), (0.012, yt - 0.06, W * 0.5 + 0.022),
                              (0.012, yt - 0.06, W * 0.5 + 0.009)], [0.004] * 4, 6))
    parts.append((merged("Hasp", hw), "cast_iron"))
    metal.export_baked("corpse_cooler", parts, size=1024, recalc_normals=True)


# === The embalmer's pump and the carboys (#1477: the critic saw an empty room; glass alone reads nothing there) ======
def pump():
    """The hand force-pump on its stand (members U1's: the stand's legs and top drawn by the kit): an iron barrel with
    brass caps, its lever on a fulcrum, red rubber tubes, one up into the fluid's jar, two over the stand's edges
    hanging toward the table and the floor. Prop space: the stand's top at 0.65, the barrel at (-0.12, 0.8, 0.02).
    (#1487: a 4 cm barrel and thin tubes read as "a brass candle": a stouter barrel, a heavy lever, thick hoses.)"""
    bx, bz = -0.12, 0.02
    R = 0.06
    barrel = lathe("Barrel", [(0.0, 0.65), (R + 0.01, 0.65), (R + 0.01, 0.665), (R, 0.67), (R, 0.93), (0.0, 0.93)], 16, at=(bx, 0, bz))
    caps = merged("Caps", [lathe("c0", [(0.0, 0.65), (R + 0.018, 0.65), (R + 0.018, 0.675), (0.0, 0.675)], 16, at=(bx, 0, bz)),
                           lathe("c1", [(0.0, 0.915), (R + 0.01, 0.915), (R + 0.01, 0.945), (0.03, 0.958), (0.016, 0.985), (0.0, 0.985)], 16, at=(bx, 0, bz)),
                           lathe("band", [(R - 0.002, 0.79), (R + 0.006, 0.792), (R + 0.006, 0.81), (R - 0.002, 0.812)], 16, at=(bx, 0, bz)),
                           lathe("c2", [(0.0, 0.7), (0.02, 0.7), (0.02, 0.745), (0.0, 0.745)], 8, at=(bx + R + 0.01, 0, bz)),
                           lathe("c3", [(0.0, 0.875), (0.02, 0.875), (0.02, 0.92), (0.0, 0.92)], 8, at=(bx + R + 0.01, 0, bz))])
    lever = merged("Lever", [box("post", [0.03, 0.14, 0.03], (bx - 0.08, 1.0, bz), bevel=0.004),
                             tube("rod", [(bx, 0.98, bz), (bx, 1.04, bz)], [0.012, 0.012], 8),
                             tube("arm", [(bx - 0.08, 1.07, bz), (bx, 1.055, bz), (bx + 0.13, 1.12, bz), (bx + 0.28, 1.21, bz)], [0.015] * 4, 8)])
    grip = tube("Grip", [(bx + 0.24, 1.185, bz), (bx + 0.37, 1.26, bz)], [0.022, 0.022], 10)
    ox = bx + R + 0.03
    # the delivery hose: out of the lower port, across the stand's top and off its front edge, hanging to the floor
    t1 = [(ox, 0.72, bz), (ox + 0.06, 0.69, bz + 0.07), (0.04, 0.668, 0.16), (0.12, 0.668, 0.21), (0.17, 0.66, 0.235), (0.19, 0.6, 0.25),
          (0.19, 0.45, 0.26), (0.17, 0.3, 0.27), (0.13, 0.16, 0.28), (0.08, 0.06, 0.3), (0.0, 0.02, 0.33), (-0.1, 0.015, 0.36)]
    # the suction hose: out of the upper port, up and over into the jar's mouth
    t2 = [(ox, 0.9, bz), (ox + 0.05, 0.96, bz), (0.07, 1.02, 0.0), (0.13, 1.0, 0.0), (0.14, 0.94, 0.0), (0.14, 0.86, 0.0)]
    # the drainage hose: from the lower port's tee off the stand's side (+x), looped to the floor
    t3 = [(ox, 0.71, bz - 0.02), (0.05, 0.672, -0.06), (0.2, 0.668, -0.1), (0.27, 0.66, -0.11), (0.3, 0.58, -0.12), (0.31, 0.4, -0.12),
          (0.3, 0.22, -0.1), (0.33, 0.08, -0.06), (0.4, 0.02, -0.02)]
    tubes = merged("Tubes", [tube("t1", t1, [0.012] * len(t1), 10), tube("t2", t2, [0.012] * len(t2), 10), tube("t3", t3, [0.012] * len(t3), 10),
                             lathe("nozzle", [(0.0, 0.0), (0.008, 0.0), (0.014, 0.05), (0.0, 0.05)], 8, at=(-0.12, 0.012, 0.37))], smooth=True)
    metal.export_baked("embalming_pump", [(barrel, "cast_iron"), (caps, "brass"), (lever, "cast_iron"), (merged("Grip", [grip]), "turned_wood"),
                                          (tubes, "rubber_red")], size=512, recalc_normals=True)


def carboy():
    """The carboy's wicker basket (its cradle member's draw): willow rings woven up the glass to its shoulder, stakes
    up through them, a plaited rim and two loop handles. Prop space: the glass's middle at y 0.34 (N.carboy)."""
    prof = [(0.09, 0.14), (0.22, 0.18), (0.42, 0.18)]  # (y, the glass's radius) up to where the basket stops

    def rad(y):
        if y <= prof[0][0]:
            return prof[0][1]
        for (y0, r0), (y1, r1) in zip(prof, prof[1:]):
            if y <= y1:
                return r0 + (r1 - r0) * (y - y0) / (y1 - y0)
        return prof[-1][1]

    bits = [lathe("foot", [(0.0, 0.0), (0.16, 0.0), (0.17, 0.02), (0.16, 0.06), (0.15, 0.09), (0.0, 0.09)], 18)]
    y = 0.07
    k = 0
    while y < 0.4:
        r_ = rad(y) + 0.012 + (0.003 if k % 2 else 0.0)
        bits.append(lathe("ring", [(r_ - 0.006, y - 0.008), (r_, y - 0.006), (r_ + 0.002, y), (r_, y + 0.006), (r_ - 0.006, y + 0.008)], 20))
        y += 0.017
        k += 1
    for j in range(12):  # the stakes
        a = 2 * math.pi * j / 12
        pts = [(math.cos(a) * (rad(yy) + 0.019), yy, math.sin(a) * (rad(yy) + 0.019)) for yy in (0.03, 0.12, 0.22, 0.32, 0.41)]
        bits.append(tube("stake", pts, [0.005] * len(pts), 5))
    bits.append(lathe("rim", [(0.17, 0.4), (0.2, 0.405), (0.205, 0.42), (0.19, 0.435), (0.17, 0.43)], 20))
    for s_ in (-1, 1):
        loop = [(s_ * (0.19 + 0.045 * math.sin(t)), 0.415, 0.06 * math.cos(t)) for t in np.linspace(0, math.pi, 9)]
        bits.append(tube("handle", loop, [0.009] * len(loop), 6))
    metal.export_baked("carboy", [(merged("Basket", bits, smooth=True), "wicker")], size=512, recalc_normals=True)


# === The coffin rack =============================================================================================
def rack():
    L, D = 2.3, N.RACK_D
    parts = []
    for sx in (-1, 1):
        for sz in (-1, 1):
            parts.append((box("Post%d%d" % (sx > 0, sz > 0), [0.08, 1.55, 0.08], (sx * (L * 0.5 - 0.04), 0.775, sz * (D * 0.5 - 0.04)), bevel=0.008), "pine_raw"))
    for sx in (-1, 1):  # (#1490) the middle posts under the upper tier's set-back front rail (N.coffin_rack)
        parts.append((box("Pm%d" % (sx > 0), [0.08, N.RACK_MID_H, 0.08], (sx * (L * 0.5 - 0.04), N.RACK_MID_H * 0.5, 0.0), bevel=0.008), "pine_raw"))
    for j, y in enumerate(N.RACK_TIERS):  # (#1490: the upper tier lowered, its front rail set back to the middle)
        for s, n in ((-1, "b"), (1, "f")):
            z = s * (D * 0.5 - 0.04) if (j == 0 or s < 0) else 0.0
            parts.append((box("Rail%d%s" % (j, n), [L - 0.16, 0.08, 0.05], (0, y - 0.04, z), bevel=0.006), "pine_raw"))
        for k, x in enumerate((-0.7, 0.7)):
            parts.append((box("Bearer%d%d" % (j, k), [0.08, 0.04, D - 0.08], (x, y + 0.02, 0), bevel=0.005), "pine_raw"))
    metal.export_baked("coffin_rack", parts, size=1024, recalc_normals=True)


# === The cellar's lantern ========================================================================================
LANTERN = {"drop": 0.52, "flame": 0.12}


def lantern():
    """A sheet-iron barn lantern (the 1870s-80s "tubular" and plain hand lanterns): a base holding a tin oil font, a
    glass globe in four guard wires, a pierced cone cap, a wire bail up to the ring it hangs by."""
    fr = []
    fr.append(lathe("base", [(0.0, 0.0), (0.07, 0.0), (0.075, 0.01), (0.072, 0.035), (0.06, 0.04), (0.0, 0.04)], 16))
    for k in range(4):
        a = math.pi * 0.5 * k + math.pi * 0.25
        c, s = math.cos(a), math.sin(a)
        pts = [(c * 0.06, 0.04, s * 0.06), (c * 0.078, 0.13, s * 0.078), (c * 0.06, 0.225, s * 0.06)]
        fr.append(tube("guard", pts, [0.004] * 3, 6))
    fr.append(lathe("ring", [(0.074, 0.12), (0.08, 0.124), (0.074, 0.128)], 16))
    fr.append(lathe("cap", [(0.0, 0.222), (0.068, 0.222), (0.07, 0.232), (0.04, 0.29), (0.022, 0.3), (0.022, 0.335), (0.03, 0.34),
                            (0.0, 0.345)], 16))
    bail = [(math.cos(t) * 0.07, 0.30 + math.sin(t) * 0.19, 0.0) for t in np.linspace(0.05, math.pi - 0.05, 12)]
    fr.append(tube("bail", bail, [0.0035] * len(bail), 6))
    fr.append(lathe("eye", [(0.012, 0.48), (0.016, 0.495), (0.012, 0.51)], 10))
    fr.append(tube("hook", [(0.0, 0.49, 0.0), (0.0, 0.515, 0.0)], [0.004, 0.004], 6))
    frame = merged("Frame", fr)
    font = lathe("Font", [(0.0, 0.04), (0.055, 0.04), (0.058, 0.06), (0.04, 0.075), (0.012, 0.08), (0.012, 0.1), (0.006, 0.106), (0.0, 0.106)], 14)
    globe = lathe("Chimney", [(0.042, 0.075), (0.056, 0.1), (0.062, 0.14), (0.055, 0.185), (0.04, 0.215), (0.038, 0.222)], 16, caps=(False, False))
    metal.export_baked("iron_lantern", [(frame, "sheet_iron"), (font, "tin"), (globe, None)], size=512, recalc_normals=True)


JOBS = {"pump": pump, "carboy": carboy, "coffins": coffins, "trestles": trestles, "bier": bier, "embalming": embalming, "ice": ice, "cooler": cooler, "rack": rack, "lantern": lantern}


def build():
    for f in JOBS.values():
        f()


if __name__ == "__main__":
    only = None
    for a in sys.argv[1:]:
        if a.startswith("--only="):
            only = a.split("=", 1)[1].split(",")
    for name, f in JOBS.items():
        if only is None or name in only:
            f()
