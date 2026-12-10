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
  ice_bin      WallB, WallF, EndW, EndE (planked), Sawdust (red-brown, heaped round the blocks), Block0..3, Chip (the ice's
               milky cores, not baked: `glass:ice_milk`, #1517), Shell0..3, ShellChip (the clear blocks round them, not baked:
               `glass:ice_shell`, #1511).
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
from common import Part, blob, box, grained, lathe, moved, slab, tube  # noqa: E402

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
        # (#1702, U17's critic: the coffins "blank cardboard or foam blocks, no seams": a coffin's side is two boards edge-
        # glued (a 14-16 in pine board wasn't to be had clear), the joint a hair open over a slip behind it, so each side
        # shows its seam and the bake wears the boards' edges.)
        js = WALL + h * 0.56
        w = [along("Wall%d" % i, a, b, WALL, js - 0.0012, -WALL * 0.5, WALL * 0.5, WALL * 0.5, c),
             along("Wall%d" % i, a, b, js + 0.0012, WALL + h, -WALL * 0.5, WALL * 0.5, WALL * 0.5, c),
             along("j", a, b, js - 0.006, js + 0.006, -WALL * 0.5, WALL * 0.5 - 0.004, WALL * 0.5, c)]
        if plinth:
            w.append(along("p", a, b, 0.0, 0.055, WALL * 0.5, WALL * 0.5 + 0.012, WALL * 0.5 + 0.012, c))
            w.append(along("p", a, b, 0.055, 0.07, WALL * 0.5, WALL * 0.5 + 0.006, WALL * 0.5 + 0.006, c))
        w.append(along("m", a, b, WALL + h - 0.04, WALL + h - 0.012, WALL * 0.5, WALL * 0.5 + 0.008, WALL * 0.5 + 0.008, c))
        w.append(along("m", a, b, WALL + h - 0.012, WALL + h, WALL * 0.5, WALL * 0.5 + 0.014, WALL * 0.5 + 0.014, c))
        # (#1547: the grain along each wall's own edge, not the coffin's x: the head, foot and slanted shoulders took it across.)
        parts.append((grained(merged("Wall%d" % i, w), (b[0] - a[0], 0.0, b[1] - a[1])), finish))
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
            hw = min(0.095, L * 0.075)  # (#1503: U5's critic "the handles are tiny": a longer, stouter bar, bigger lugs)
            for dx in (-hw, hw):
                if finish == "silver_bright":
                    # (#1738, U19's critic: "plain straight bars, not the target's swing handles with backplates"): an oval
                    # backplate under each lug, flat on the cloth, as the trade's cast swing-bar handles.
                    hs.append(blob("plate", (x + dx, y + 0.006, z + s * 0.0015), (0.03, 0.05, 0.0028), rings=3, sides=16))
                hs.append(box("lug", [0.034, 0.064, 0.02], (x + dx, y + 0.012, z + s * 0.01), bevel=0.005))
                hs.append(tube("arm", [(x + dx, y, z + s * 0.018), (x + dx, y - 0.016, z + s * 0.052)], [0.008, 0.008], 6))
            hs.append(tube("bar", [(x - hw - 0.014, y - 0.02, z + s * 0.055), (x + hw + 0.014, y - 0.02, z + s * 0.055)], [0.011, 0.011], 10))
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


def _cloth_trim(outline, h, y_lid):
    """(#1709, U17's critic: the cloth casket "a flat matte slab, no trim; the nameplate a sticker") The covered casket's
    trimming: a row of tacks under the moulding and over the plinth. (#1721, U18's critic: the tacks and the silvered
    braids read "a thin white dotted stitch line, piping on a trunk"; the reference has no light trim: the braids and the
    lid's row dropped, the walls' tacks a dull tarnished grey that shows only close.)"""
    face = WALL * 0.5
    tacks = []
    ring = grow(outline, face + 0.0015)
    for y in (WALL + h - 0.058, 0.088):
        pts, _ = ring_points(ring, 26)
        for p in pts:
            tacks.append(blob("t", (p[0], y, p[1]), (0.0052, 0.0052, 0.0052), rings=3, sides=6))
    return [(merged("Tacks", tacks), "tack_dull")]


def _base(outline, finish):
    return (prism("Base", outline, 0.0, WALL), finish)


def coffin_parts(kind):
    if kind == "coffin_hex":
        outline, h, wood, trim, n = N.HEX, N.HEX_H, "coffin_wood", "silver", 3
    elif kind == "coffin_hex_open":  # (#1487: stained it read near-black in the parlour; the target's is a pale pine box)
        outline, h, wood, trim, n = N.HEX, N.HEX_H, "pine_raw", "silver", 3
    elif kind == "coffin_rect":
        outline, h, wood, trim, n = N.RECT, N.RECT_H, "casket_nap", "silver_bright", 3   # (#1709: `casket_cloth` read a matte slab; #1721 `broadcloth` "a lacquered trunk"; #1738 `casket_broadcloth` still lacquer)
    elif kind == "coffin_pine":
        outline, h, wood, trim, n = N.HEX, N.HEX_H, "pine_raw", None, 0
    elif kind == "casket_open":   # (#1794) the showroom's best, shown open: rosewood finish, brass bar handles, lined
        outline, h, wood, trim, n = N.RECT, N.RECT_H, "rosewood", "brass", 3  # (#1477) the stock coffin, planed pine not yet stained
    else:
        outline, h, wood, trim, n = N.CHILD, N.CHILD_H, "white_paint", "silver", 2
    parts = [_base(outline, wood)] + _walls(outline, h, wood)
    if kind == "casket_open":
        return parts + [_handles(outline, h, n, trim)] + lining(outline, h)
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
    if kind == "coffin_rect":
        parts += _cloth_trim(outline, h, WALL + h)
        # (#1709: the plate "a sticker"; #1721, U18's critic: "a plain grey square, a latch plate": an oval plate, domed, in a
        # raised beaded border, as the catalogues' engraved name plates)
        # (#1738, U19's critic: the oval in its ring "a round porthole-like disc, a fitting": the catalogues' commonest name
        # plate, an oblong with its corners cut, flat and bevelled, lying on the crown; two small screw heads at its ends.)
        pw, pd, cc = 0.22, 0.085, 0.02
        oblong = [(px - pw / 2 + cc, -pd / 2), (px + pw / 2 - cc, -pd / 2), (px + pw / 2, -pd / 2 + cc), (px + pw / 2, pd / 2 - cc),
                  (px + pw / 2 - cc, pd / 2), (px - pw / 2 + cc, pd / 2), (px - pw / 2, pd / 2 - cc), (px - pw / 2, -pd / 2 + cc)]
        plate = stepped("plate", [(x, z) for x, z in oblong], [(top, 1.0), (top + 0.0035, 1.0), (top + 0.0045, 0.97)])
        screws = [blob("s", (px + sx * (pw / 2 - 0.012), top + 0.0048, 0.0), (0.0045, 0.0018, 0.0045), rings=3, sides=8) for sx in (-1, 1)]
        parts.append((merged("Plate", [plate] + screws), trim))
        return parts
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
    for kind in ("coffin_hex", "coffin_hex_open", "coffin_rect", "coffin_child", "coffin_pine", "casket_open"):
        if only and kind not in only:
            continue
        metal.export_baked(kind, coffin_parts(kind), size=1024, recalc_normals=True)
    if not only or "coffin_lid" in only:
        lid, top = _lid(N.HEX, 0.0, "coffin_wood")
        xs = [p[0] for p in N.HEX]
        metal.export_baked("coffin_lid", [lid, _plate(min(xs) + (max(xs) - min(xs)) * 0.33, top, 0.0, 0.2, 0.08, "silver")], size=512, recalc_normals=True)


# === Trestles ====================================================================================================
def _trestle(x, tag, prefix):
    # (#1540, U11: "near-white, grainless" in planed `pine_raw`, its grain across the legs and beam: shop furniture's own
    # worn, dirty pine, the grain up the legs and along the beam.)
    H = N.TRESTLE_H
    parts = [(box("%sBeam_%s" % (prefix, tag), [0.1, 0.07, 0.56], (x, H - 0.035, 0), bevel=0.006), "pine_worn_z")]
    for s, n in ((-1, "a"), (1, "b")):
        leg = box("l", [0.07, H, 0.05], (0, 0, 0), bevel=0.005)
        ly = [v[1] for v in leg.verts]
        leg = moved(leg, -s * 14.0, (1, 0, 0), at=(x, H * 0.5 - 0.02, s * 0.2), name="%sLeg_%s%s" % (prefix, tag, n))
        # (#1738, Sean's showroom review: the trestles "float a hair off the floor": a splayed leg turned square meets the
        # boards on one edge, and KitProp._set_down stands the prop on its member's foot middle (1.2 cm under the origin),
        # so each foot's inner half stood ~7 mm clear. The legs sheared, not turned: the feet cut level, as a joiner cuts
        # them, at that middle's height, and the tops level under the beam.)
        c14 = math.cos(math.radians(14.0))
        leg.verts = [(v[0], H * 0.5 - 0.02 + y0 * c14, v[2]) for v, y0 in zip(leg.verts, ly)]
        bits = [leg]
        if n == "a":
            # the A's brace: a board across both legs, 18 cm up, nailed to their outer faces
            y = 0.18
            zl = 0.2 + (y - (H * 0.5 - 0.02)) * math.tan(math.radians(14.0))
            bits.append(box("brace", [0.022, 0.08, 2 * zl + 0.06], (x + 0.046, y, 0.0), bevel=0.003))
            bits.append(box("brace", [0.022, 0.08, 2 * zl + 0.06], (x - 0.046, y, 0.0), bevel=0.003))
        parts.append((merged("%sLeg_%s%s" % (prefix, tag, n), bits), "pine_worn_foot"))   # (#1738: its foot dirty, `foot_dirt`)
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
            # (#1702, U17's critic: "a black block": the folds deeper (they were a few cm, lost in the black at room light))
            amp = 0.01 + 0.05 * t ** 1.2 + 0.07 * corner_weight(p) * t
            out = 0.012 + fold * amp + 0.02 * t + 0.05 * t ** 6
            y = top_y - 0.012 - t * (drop - 0.006)
        q = p + nr * out
        return (q[0], y, q[1])

    sk = skin("Drape", skirt, m, 13, 0.004, wrap_u=True)
    # (#1702) a fringe of silvered thread along the pall's edge (the trade's palls were bordered: white, silver or
    # black-and-silver), 6 cm down the skirt, so it reads as a cloth hung over the bier, not a block

    def band(u, v):
        x, y, z = skirt(u, 0.1 + v * 0.05)
        k = u * m
        i = int(k) % m
        nr = np.array(path[i][1])
        return (x + nr[0] * 0.003, y, z + nr[1] * 0.003)
    fringe = skin("Fringe", band, m, 3, 0.003, wrap_u=True)
    # The top: flat, a little slack between the boards' edges.
    top = skin("top", lambda u, v: (-hx + rc * 0.5 + u * (2 * hx - rc), top_y - 0.002 * math.sin(v * math.pi), -hz + rc * 0.5 + v * (2 * hz - rc)), 12, 4, 0.004)
    metal.export_baked("bier", [(merged("Drape", [sk, top]), "crepe"), (fringe, "fringe")], size=1024, recalc_normals=True)


# === The embalming table's zinc ==================================================================================
def embalming():
    """The tray: sheet zinc on the table's top, its floor sloped a degree to the foot (+x), a rim raised 4.5 cm on
    the sides and head (2.5 at the foot) with a rolled edge; the drain's iron rose at the foot and its pipe."""
    L, W, H = N.EMBALM_TABLE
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
    # (#1721: the soldered seams across the floor, U18's critic: "split into three panels": one sheet, no seams.)
    tray = merged("Tray", [floor] + rims)
    dx = L * 0.5 - 0.08
    # (#1503: U5's critic saw "no drain hole": a wider iron rose, its dish sunk to a dark hole)
    drain = merged("Drain", [lathe("rose", [(0.0, fy(dx) - 0.004), (0.055, fy(dx) - 0.004), (0.058, fy(dx) + 0.003), (0.046, fy(dx) + 0.005),
                                            (0.022, fy(dx) - 0.012), (0.0, fy(dx) - 0.014)], 20, at=(dx, 0, 0)),
                             tube("pipe", [(dx, H - 0.01, 0.0), (dx, 0.62, 0.0), (dx + 0.03, 0.54, 0.0), (dx + 0.03, 0.47, 0.0)], [0.018] * 4, 10)])
    metal.export_baked("embalming_table", [(tray, "zinc_tray"), (drain, "cast_iron")], size=1024, recalc_normals=True)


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
    # (#1511, U8: an opaque block read "opaque boxes" in U3 to U7 whatever its blue; #1503's rime patches "stamped icons".
    # Pond ice is clear at its rim and milky at its heart: each block a clear Shell (not baked: the kit draws it in
    # `glass:ice_shell`), its edges melted round, round a milky Block core N.ICE_CORE in from its faces, rounder, set a
    # little high so the clear rim shows over the sawdust and the sawdust through it.)
    ci = N.ICE_CORE
    shells = []
    for k, (cx, cz) in enumerate(ICE["blocks"]):
        at = (cx, foot + by * 0.5, cz)
        sh = box("s", [bx + 2 * N.ICE_SHELL, by + 2 * N.ICE_SHELL, bz + 2 * N.ICE_SHELL], (0, 0, 0), smooth=True, bevel=0.04)
        shells.append((moved(sh, N.ICE_YAW[k], (0, 1, 0), at=at, name="Shell%d" % k), None))
        core = box("b", [bx - 2 * ci, by - 2 * ci, bz - 2 * ci], (0.01 * (k % 2), 0.02, -0.01 * (k % 2)), smooth=True, bevel=0.07)
        shells.append((moved(core, N.ICE_YAW[k] + 7.0 * (k - 1.5), (0, 1, 0), at=at, name="Block%d" % k), None))
    (cx, cz), (sx, sy, sz) = ICE["chip"]
    at = (cx, foot + by + sy * 0.5, cz)
    shells.append((moved(box("s", [sx + 2 * N.ICE_SHELL, sy + 2 * N.ICE_SHELL, sz + 2 * N.ICE_SHELL], (0, 0, 0), smooth=True, bevel=0.035),
                         N.ICE_CHIP[2], (0, 1, 0), at=at, name="ShellChip"), None))
    ch = moved(box("c", [sx - 2 * ci, sy - 0.08, sz - 2 * ci], (0, 0.01, 0), smooth=True, bevel=0.035), N.ICE_CHIP[2] - 5.0, (0, 1, 0), at=at, name="Chip")
    # (#1517, U9: the opaque milky core read "a bar of soap in glass": the core is glass too, not baked: the kit draws it in
    # `glass:ice_milk`, a half-clear white with no edge of its own, so the cloud fades out into the clear rim.)
    shells.append((ch, None))
    parts += shells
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
    """The embalmer's force-pump on its table (#1503: U5's read "a short dull cylinder with a red tube dangling", the
    target's a tall brass pitcher pump with a curved handle and a red hose coiled in loops): a brass body on a flange,
    a spout, a cap, an iron handle on a fulcrum over it, a wooden grip; the red hose coiled flat on the table beside it,
    out of the pump's lower port, its end over the table's front edge to the floor; the suction hose from the upper port
    into the jar. Prop space: the table's top at N.PUMP_TABLE[2], the pump at N.PUMP_AT (members U1's)."""
    T = N.PUMP_TABLE[2]
    bx, bz = N.PUMP_AT
    # (#1709, U17's critic: "far too large for the little table ... reads as a coffee urn": drawn as before and shrunk
    # about its foot, `N.PUMP_SCALE` (the hand pumps of the trade's catalogues stood a foot high), its hose's ends with it)
    R = 0.075
    k = N.PUMP_SCALE

    def P(x, y, z):
        return (bx + (x - bx) * k, T + (y - T) * k, bz + (z - bz) * k)

    def shrunk(part):
        out = Part(part.name, part.smooth)
        return out.add([P(*v) for v in part.verts], part.faces, part.gco)
    body = lathe("Barrel", [(0.0, T), (R + 0.004, T), (R + 0.004, T + 0.03), (R - 0.006, T + 0.05), (R - 0.008, T + 0.2), (R - 0.004, T + 0.28),
                            (R + 0.004, T + 0.33), (R + 0.004, T + 0.36), (0.0, T + 0.36)], 20, at=(bx, 0, bz))
    spout = tube("spout", [(bx, T + 0.31, bz + R - 0.02), (bx, T + 0.315, bz + R + 0.04), (bx, T + 0.30, bz + R + 0.09), (bx, T + 0.27, bz + R + 0.12)],
                 [0.024, 0.022, 0.018, 0.016], 12)
    caps = merged("Caps", [lathe("flange", [(0.0, T), (R + 0.035, T), (R + 0.035, T + 0.012), (R + 0.012, T + 0.022), (R + 0.006, T + 0.04), (0.0, T + 0.04)], 20, at=(bx, 0, bz)),
                           lathe("band", [(R - 0.006, T + 0.15), (R + 0.004, T + 0.153), (R + 0.004, T + 0.175), (R - 0.006, T + 0.178)], 20, at=(bx, 0, bz)),
                           lathe("cap", [(0.0, T + 0.355), (R + 0.012, T + 0.355), (R + 0.012, T + 0.375), (R - 0.01, T + 0.39), (0.03, T + 0.41), (0.014, T + 0.44), (0.0, T + 0.44)], 20, at=(bx, 0, bz)),
                           spout,
                           lathe("lp", [(0.0, 0.0), (0.02, 0.0), (0.02, 0.04), (0.0, 0.04)], 10, at=(bx + R, T + 0.06, bz + 0.02)),
                           lathe("up", [(0.0, 0.0), (0.018, 0.0), (0.018, 0.035), (0.0, 0.035)], 10, at=(bx + R - 0.004, T + 0.24, bz - 0.03)),
                           # (#1721, U18's critic: the hose "unattached, a wire": a brass ferrule out of the lower port, the hose pushed on it)
                           tube("ferrule", [(bx + R + 0.004, T + 0.085, bz + 0.02), (bx + R + 0.05, T + 0.07, bz + 0.034)], [0.022, 0.022], 12),
                           tube("bead", [(bx + R + 0.044, T + 0.072, bz + 0.032), (bx + R + 0.052, T + 0.069, bz + 0.035)], [0.026, 0.026], 12)])
    # the handle: a fulcrum lug on the cap's back (-x), the iron handle curving up and back over it, out past the
    # table's end (the pitcher pump's swan-neck), the link down to the plunger
    lever = merged("Lever", [box("lug", [0.03, 0.09, 0.04], (bx - 0.05, T + 0.46, bz), bevel=0.005),
                             tube("rod", [(bx, T + 0.42, bz), (bx + 0.005, T + 0.5, bz)], [0.009, 0.009], 8),
                             tube("arm", [(bx + 0.03, T + 0.5, bz), (bx - 0.05, T + 0.5, bz), (bx - 0.13, T + 0.54, bz), (bx - 0.2, T + 0.6, bz),
                                          (bx - 0.26, T + 0.62, bz), (bx - 0.31, T + 0.6, bz)], [0.014, 0.015, 0.015, 0.014, 0.013, 0.013], 10)])
    grip = tube("Grip", [(bx - 0.29, T + 0.607, bz), (bx - 0.36, T + 0.56, bz), (bx - 0.4, T + 0.5, bz)], [0.019, 0.021, 0.019], 10)
    body, caps, lever, grip = shrunk(body), shrunk(caps), shrunk(lever), shrunk(grip)
    # the hose coiled flat (three loops), its outer end to the lower port, its inner end up over the loops and lying
    # out to the table's front edge, the nozzle just over it (#1709: dropped to the floor it read "a red wire")
    cx, cz, ro = N.PUMP_COIL
    y = T + 0.0125
    coil = []
    turns = 2.6
    n = 70
    for i in range(n + 1):
        t = i / n
        a = math.pi + 2 * math.pi * turns * t  # starts at -x (toward the pump)
        rr = ro - 0.026 * turns * t
        coil.append((cx + math.cos(a) * rr, y + 0.0008 * math.sin(i * 1.7), cz + math.sin(a) * rr))
    ex, _, ez = coil[-1]
    edge = N.PUMP_TABLE[1] * 0.5
    inner = [(ex, y, ez), (ex + 0.015, y + 0.026, ez + 0.03), (cx + 0.03, y + 0.03, cz + ro + 0.01), (cx + 0.08, y + 0.004, edge - 0.06),
             (cx + 0.14, y, edge - 0.025), (cx + 0.19, y - 0.002, edge + 0.005), (cx + 0.215, T - 0.035, edge + 0.025)]
    sx0, _, sz0 = coil[0]
    outer = [P(bx + R + 0.03, T + 0.076, bz + 0.027), P(bx + R + 0.075, T + 0.055, bz + 0.045), (sx0 - 0.03, y + 0.012, sz0 - 0.03), (sx0, y, sz0)]
    jx, jz = N.PUMP_JAR
    suction = [P(bx + R + 0.015, T + 0.258, bz - 0.03), P(bx + R + 0.05, T + 0.33, bz - 0.06), (jx - 0.05, T + 0.3, jz), (jx, T + 0.29, jz), (jx, T + 0.22, jz)]
    hr = 0.0115   # (#1709: at 23 mm the hose read as thick as the spout; #1721, at 19 mm "a wire": 23 mm, the spout's shrunk with the pump)
    hoses = [tube("coil", coil, [hr] * len(coil), 10), tube("inner", inner, [hr] * len(inner), 10), tube("outer", outer, [hr] * len(outer), 10),
             tube("suction", suction, [0.008] * len(suction), 10),
             lathe("nozzle", [(0.0, 0.0), (0.004, 0.0), (0.007, 0.035), (0.011, 0.05), (0.0, 0.05)], 8, at=(cx + 0.215, T - 0.085, edge + 0.025), axis="y")]
    metal.export_baked("embalming_pump", [(merged("Barrel", [body]), "brass_old"), (caps, "brass_old"), (lever, "cast_iron"), (merged("Grip", [grip]), "turned_wood"),
                                          (merged("Tubes", hoses, smooth=True), "rubber_old")], size=1024, recalc_normals=True)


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
            parts.append((box("Post%d%d" % (sx > 0, sz > 0), [0.08, N.RACK_H, 0.08], (sx * (L * 0.5 - 0.04), N.RACK_H * 0.5, sz * (D * 0.5 - 0.04)), bevel=0.008), "pine_raw"))
    for sx in (-1, 1):  # (#1490) the middle posts under the upper tier's set-back front rail (N.coffin_rack)
        parts.append((box("Pm%d" % (sx > 0), [0.08, N.RACK_MID_H, 0.08], (sx * (L * 0.5 - 0.04), N.RACK_MID_H * 0.5, 0.0), bevel=0.008), "pine_raw"))
    for j, y in enumerate(N.RACK_TIERS):  # (#1490: the upper tier lowered, its front rail set back to the middle)
        for s, n in ((-1, "b"), (1, "f")):
            z = s * (D * 0.5 - 0.04) if (j == 0 or s > 0) else 0.0
            parts.append((box("Rail%d%s" % (j, n), [L - 0.16, 0.08, 0.05], (0, y - 0.04, z), bevel=0.006), "pine_raw"))
        for k, x in enumerate(N.RACK_BEARERS[j]):  # (#1503: a third tier, four bearers)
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


# === U6 (#1503): the rooms dressed dense ===========================================================================
def ice_tools():
    """The ice room's tool board (N.ice_tools): a pine board, four pegs, ice tongs, a one-man ice saw, a scoop shovel
    and an ice pick hung from them. Prop space: the board's middle at the origin, its back on the wall (z 0), front +z."""
    board = box("Board", [1.1, 0.24, 0.03], (0, 0, 0.015), bevel=0.004)
    xs = (-0.4, -0.12, 0.17, 0.42)
    pegs = merged("Pegs", [tube("peg", [(x, 0.04, 0.03), (x, 0.05, 0.1)], [0.012, 0.012], 8) for x in xs])
    zt = 0.085
    # tongs: two iron bars crossed at a rivet, their bows up over the peg, their jaws curving out and in to points
    x0 = xs[0]
    jaw = lambda s_: [(x0 - s_ * 0.05, 0.05, zt), (x0 - s_ * 0.06, 0.0, zt), (x0 - s_ * 0.03, -0.09, zt), (x0, -0.15, zt + 0.004 * s_),
                      (x0 + s_ * 0.06, -0.24, zt), (x0 + s_ * 0.11, -0.36, zt), (x0 + s_ * 0.1, -0.47, zt), (x0 + s_ * 0.05, -0.55, zt), (x0 + s_ * 0.015, -0.57, zt - 0.02)]
    tongs = merged("Tongs", [tube("j", jaw(s_), [0.01] * 9, 8) for s_ in (-1, 1)] +
                   [tube("bow", [(x0 - 0.05, 0.05, zt), (x0, 0.075, zt), (x0 + 0.05, 0.05, zt)], [0.008] * 3, 6),
                    lathe("rivet", [(0.0, 0.0), (0.014, 0.0), (0.014, 0.02), (0.0, 0.02)], 10, at=(x0, -0.15, zt - 0.01), axis="z")])
    # the ice saw: a long tapered blade with its teeth down one edge, a T handle over the peg
    x1 = xs[1]
    blade = [(x1 - 0.055, 0.0), (x1 + 0.055, 0.0), (x1 + 0.04, -0.98), (x1 - 0.005, -1.02), (x1 - 0.03, -0.98)]
    teeth = []
    for k in range(40):
        yk = -0.03 - 0.0235 * k
        w = 0.055 - 0.025 * (k / 40.0)
        teeth.append(box("t", [0.012, 0.016, 0.002], (x1 - w - 0.004, yk, zt), bevel=0.0))
    saw = merged("Saw", [moved(slab("b", blade, -0.0012, 0.0012), 0.0, (0, 0, 1), at=(0, 0, zt))] + teeth)
    grip = merged("SawGrip", [tube("t", [(x1 - 0.17, 0.11, zt), (x1 + 0.17, 0.11, zt)], [0.02, 0.02], 10), box("s", [0.05, 0.11, 0.03], (x1, 0.05, zt), bevel=0.006)])
    # the scoop shovel: a D grip hung on the peg, an ash shaft, a sheet-iron scoop turned up at its sides
    x2 = xs[2]
    shaft = tube("sh", [(x2, 0.02, zt), (x2, -0.62, zt)], [0.017, 0.017], 10)
    dgrip = tube("d", [(x2 - 0.06, 0.12, zt), (x2, 0.135, zt), (x2 + 0.06, 0.12, zt), (x2 + 0.05, 0.04, zt), (x2, 0.02, zt), (x2 - 0.05, 0.04, zt), (x2 - 0.06, 0.12, zt)], [0.011] * 7, 8)
    scoop = []
    for k in range(9):
        u = (k - 4) / 4.0
        scoop.append(box("s", [0.034, 0.34, 0.003], (x2 + u * 0.13, -0.8, zt + 0.045 * u * u), bevel=0.0))
    scoop.append(box("n", [0.05, 0.1, 0.03], (x2, -0.63, zt + 0.005), bevel=0.006))
    # the ice pick: an awl's steel spike in a turned handle, hung by a leather loop
    x3 = xs[3]
    spike = lathe("p", [(0.0, -0.42), (0.004, -0.4), (0.006, -0.22), (0.009, -0.2), (0.0, -0.2)], 8, at=(x3, 0, zt))
    handle = lathe("h", [(0.0, -0.2), (0.016, -0.2), (0.02, -0.12), (0.018, -0.06), (0.0, -0.05)], 10, at=(x3, 0, zt))
    loop = tube("l", [(x3, -0.05, zt), (x3 - 0.02, 0.0, zt), (x3, 0.06, zt), (x3 + 0.02, 0.0, zt), (x3, -0.05, zt)], [0.004] * 5, 6)
    metal.export_baked("ice_tools", [(board, "pine_raw"), (pegs, "pine_raw"), (tongs, "cast_iron"), (saw, "saw_steel"), (grip, "turned_wood"),
                                     (merged("Shovel", scoop), "sheet_iron"), (merged("Handles", [shaft, dgrip, handle]), "turned_wood"),
                                     (merged("Pick", [spike, loop]), "saw_steel")], size=1024, recalc_normals=True)


def _heap(name, rx, rz, h, seed, edge=0.002, lump=0.006, floor=0.0015):
    rng = random.Random(seed)
    ph = [rng.uniform(0, 6.28) for _ in range(6)]

    def f(u, v):
        x, z = (u - 0.5) * 2 * rx, (v - 0.5) * 2 * rz
        d = (x / rx) ** 2 + (z / rz) ** 2
        y = edge + h * max(0.0, 1.0 - d) ** 0.8
        y += lump * max(0.0, 1.0 - d) * (math.sin(x * 41 + ph[0]) * math.sin(z * 37 + ph[1]) + 0.6 * math.sin(x * 93 + z * 71 + ph[2]))
        return (x, max(floor, y), z)
    return skin(name, f, 36, 28, 0.006, smooth=True)


def _puddle(name, rx, rz, seed, at=(0.0, 0.0), y=0.0025):
    rng = random.Random(seed)
    ph = [rng.uniform(0, 6.28) for _ in range(4)]
    pts = []
    for k in range(40):
        a = 2 * math.pi * k / 40
        rr = 1.0 + 0.18 * math.sin(3 * a + ph[0]) + 0.1 * math.sin(5 * a + ph[1]) + 0.06 * math.sin(9 * a + ph[2])
        pts.append((at[0] + math.cos(a) * rx * rr, -(at[1] + math.sin(a) * rz * rr)))
    return moved(slab(name, pts, 0.0, 0.003), -90.0, (1, 0, 0), at=(0, y - 0.003, 0))


def _lobe(name, rx, rz, h, seed, at=(0.0, 0.0), rag=0.22, floor=-0.016, res=(40, 32)):
    """A low heap whose outline is ragged (`rag`, a share of its radii): shovelled sawdust slumped, not a dome."""
    rng = random.Random(seed)
    ph = [rng.uniform(0, 6.28) for _ in range(8)]

    def rad(a_):
        return 1.0 + rag * (0.5 * math.sin(3 * a_ + ph[3]) + 0.3 * math.sin(5 * a_ + ph[4]) + 0.2 * math.sin(11 * a_ + ph[5]))

    def f(u, v):
        x, z = (u - 0.5) * 2 * rx * (1 + rag), (v - 0.5) * 2 * rz * (1 + rag)
        a_ = math.atan2(z / rz, x / rx)
        d = ((x / rx) ** 2 + (z / rz) ** 2) ** 0.5 / rad(a_)
        y = (h + 0.008) * max(0.0, 1.0 - d * d) ** 1.4 - 0.008   # its edge into the flags, the grid's skirt under them
        y += 0.006 * max(0.0, 1.0 - d) * (math.sin(x * 61 + ph[0]) * math.sin(z * 53 + ph[1]) + 0.7 * math.sin(x * 131 + z * 97 + ph[2]))
        return (x + at[0], max(floor, y), z + at[1])
    return skin(name, f, res[0], res[1], 0.006, smooth=True)


def melt_sawdust():
    """Wet sawdust and meltwater (N.melt_sawdust): sawdust shovelled out of the bin dark with melt, slumped in ragged lobes,
    its crumbs spread into the water; a wide pool round it running off two ways and a damp rim round the pool (both plain:
    the kit draws them see-through, `glass:meltwater` and `glass:damp`)."""
    # (#1506: "doormats"; #1511: an opaque grey pool "a decal", "flat grey planes": the water see-through, so the flags
    # show through darker and its sheen is the lamp's, a darker damp rim round it, the heap broken into clods.)
    # (#1517, U9: nine flat clods on a 1.6 cm heap read "flat brown cutouts with pebbles": one low soft heap shovelled out,
    # 6 cm, the bin's sawdust wetter (`sawdust_melt`), and four round clods fallen off its side.)
    # (#1520, U10: a smooth dome with four round clods read "turtle-shaped pads" from 2 m over it: no clods (the legs), the
    # heap three slumped lobes with ragged edges, darker and coarser, a hundred crumbs and fibres strewn off its edge into
    # the water, the water half as wide again.)
    rng = random.Random(1520)
    heap = [_lobe("a", 0.17, 0.13, 0.05, 1), _lobe("b", 0.11, 0.09, 0.032, 2, at=(0.17, 0.08)), _lobe("c", 0.09, 0.07, 0.022, 3, at=(-0.14, -0.1))]
    crumbs = []
    for k in range(110):
        a_ = rng.uniform(0, 6.28)
        d = 0.16 + rng.expovariate(1 / 0.09)
        x, z = math.cos(a_) * d * 1.15, math.sin(a_) * d * 0.85
        if rng.random() < 0.55:   # a crumb: a squashed lump
            r_ = rng.uniform(0.005, 0.014)
            crumbs.append(blob("c", (x, r_ * 0.3, z), (r_, r_ * 0.45, r_ * rng.uniform(0.7, 1.2)), rings=4, sides=6, squash_bottom=0.0005,
                               noise=0.25, seed=k))
        else:                     # a fibre: a sliver of wet wood lying flat
            ln = rng.uniform(0.015, 0.04)
            crumbs.append(moved(box("f", [ln, 0.0025, rng.uniform(0.002, 0.004)], (0, 0.0013, 0)), rng.uniform(0, 180), (0, 1, 0), at=(x, 0.0, z)))
    water = merged("Water", [_puddle("w", 0.62, 0.45, 5, y=0.0016), _puddle("r", 0.38, 0.2, 8, at=(0.62, 0.26), y=0.0015),
                             _puddle("s", 0.24, 0.12, 9, at=(-0.62, -0.28), y=0.0014), _puddle("t", 0.2, 0.1, 12, at=(0.1, -0.5), y=0.0013)])
    damp = merged("Damp", [_puddle("dw", 0.74, 0.56, 5, y=0.0009), _puddle("dr", 0.48, 0.28, 8, at=(0.64, 0.27), y=0.0008),
                           _puddle("ds", 0.32, 0.18, 9, at=(-0.62, -0.28), y=0.0007), _puddle("dt", 0.28, 0.16, 12, at=(0.1, -0.52), y=0.0006)])
    metal.export_baked("melt_sawdust", [(merged("Heap", heap + crumbs), "sawdust_melt"), (water, None), (damp, None)], size=1024, recalc_normals=True)


def _crumbs(rng, n, rx, rz, spread=0.07):
    """Crumbs and fibres strewn off a heap's edge (melt_sawdust's, #1520): squashed lumps and flat slivers."""
    out = []
    for k in range(n):
        a_ = rng.uniform(0, 6.28)
        d = 1.0 + rng.expovariate(1 / 0.35)
        x, z = math.cos(a_) * rx * d + math.cos(a_) * rng.uniform(0, spread), math.sin(a_) * rz * d + math.sin(a_) * rng.uniform(0, spread)
        if rng.random() < 0.6:
            r_ = rng.uniform(0.004, 0.011)
            out.append(blob("c", (x, r_ * 0.3, z), (r_, r_ * 0.45, r_ * rng.uniform(0.7, 1.2)), rings=4, sides=6, squash_bottom=0.0005,
                            noise=0.25, seed=k))
        else:
            ln = rng.uniform(0.012, 0.03)
            out.append(moved(box("f", [ln, 0.0022, rng.uniform(0.002, 0.0035)], (0, 0.0011, 0)), rng.uniform(0, 180), (0, 1, 0), at=(x, 0.0, z)))
    return out


def _crumbly(name, rx, rz, h, seed, at=(0.0, 0.0), wob=0.2):
    """A heap of loose sawdust (#1757): a rounded cone, not a slumped lobe, its face gritty (fine, sharp bumps), its edge
    ragged and sunk into the flags so the crumbs round it carry the outline."""
    rng = random.Random(seed)
    ph = [rng.uniform(0, 6.28) for _ in range(9)]

    def rad(a_):
        return 1.0 + wob * (0.5 * math.sin(3 * a_ + ph[3]) + 0.3 * math.sin(5 * a_ + ph[4]) + 0.25 * math.sin(13 * a_ + ph[5]))

    def f(u, v):
        x, z = (u - 0.5) * 2.5 * rx, (v - 0.5) * 2.5 * rz
        a_ = math.atan2(z / rz, x / rx)
        d = ((x / rx) ** 2 + (z / rz) ** 2) ** 0.5 / rad(a_)
        y = (h + 0.006) * max(0.0, 1.0 - d) ** 1.15 - 0.006
        k = max(0.0, 1.0 - d) ** 0.5
        y += k * (0.0035 * math.sin(x * 140 + ph[0]) * math.sin(z * 120 + ph[1]) + 0.0025 * math.sin(x * 310 + z * 270 + ph[2])
                  + 0.0015 * math.sin(x * 520 - z * 610 + ph[6]))
        return (x + at[0], max(-0.012, y), z + at[1])
    return skin(name, f, 44, 40, 0.006, smooth=True)


def _rim(rng, n, rx, rz, at=(0.0, 0.0)):
    """Crumbs round a heap's foot (#1757): most within a hand of its outline, sitting on and over it, a few strays."""
    out = []
    for k in range(n):
        a_ = rng.uniform(0, 6.28)
        d = rng.uniform(0.78, 1.12) if rng.random() < 0.8 else 1.1 + rng.expovariate(1 / 0.3)
        x, z = at[0] + math.cos(a_) * rx * d, at[1] + math.sin(a_) * rz * d
        r_ = rng.uniform(0.003, 0.009)
        lift = 0.0 if d > 1.0 else 0.006 * (1.0 - d) / 0.22
        if rng.random() < 0.75:
            out.append(blob("c", (x, lift + r_ * 0.35, z), (r_, r_ * 0.55, r_ * rng.uniform(0.7, 1.3)), rings=3, sides=5, squash_bottom=0.0005,
                            noise=0.3, seed=k))
        else:
            ln = rng.uniform(0.008, 0.022)
            out.append(moved(box("f", [ln, 0.002, rng.uniform(0.002, 0.004)], (0, lift + 0.001, 0)), rng.uniform(0, 180), (0, 1, 0), at=(x, 0.0, z)))
    return out


def sawdust_heaps():
    """The cellar's sawdust heaps (N.sawdust_wet, N.sawdust_pale; #1738): Wet, the sawdust thrown down under the embalming
    table and soaked, slumped in two ragged lobes, red-brown and soft-shiny; Pale, dry sawdust swept into a corner, a
    low heap with a broom's fan of fine dust on one side. Both within their members' footprints (0.42 by 0.42, 0.55 by
    0.4), their crumbs strewn just past the edge."""
    # (#1738, U19's critic: the kit's three stacked boxes read "five or six flat brown stepped plaques ... placeholder
    # tiles or misplaced lids". melt_sawdust's lobes (U10 on) read as a heap: the same way here.)
    rng = random.Random(1738)
    # (#1738, U20's critic: three dark glossy lobes "croissants, dung or clotted blood": one broad low mound, round, 2 cm, a
    # thin spill off one side, few crumbs, `sawdust_soaked` (tan-brown, matte).)
    # (#1757, U20's round 2: that mound read "flat orange-brown stains, hard outlines, no height": loose sawdust heaped 3.5 cm,
    # its top paler (`sawdust_damp`) and gritty, its outline broken into a rim of a few hundred crumbs; darker only at its
    # foot (`sawdust_soaked`, a low skirt showing round it) and a see-through damp patch on the flags under it (WetDamp).)
    # (#1757, U21's round 1: a dark soaked foot and damp rim round each read "spilled sawdust or vomit, dark speckled rims":
    # no dark foot; the heap rounder, a little taller, its top paler and less orange; the damp a small patch off one side.)
    wet = [_crumbly("a", 0.13, 0.12, 0.045, 21, wob=0.1), _crumbly("b", 0.07, 0.06, 0.022, 22, at=(0.12, 0.08), wob=0.1)]
    wet += _rim(rng, 200, 0.13, 0.12) + _rim(rng, 50, 0.07, 0.06, at=(0.12, 0.08))
    damp = merged("WetDamp", [_puddle("da", 0.1, 0.07, 25, at=(-0.13, -0.09), y=0.0009)])
    pale = [_lobe("a", 0.2, 0.13, 0.055, 31, rag=0.16), _lobe("b", 0.12, 0.08, 0.025, 32, at=(-0.13, 0.06)),
            _lobe("fan", 0.1, 0.16, 0.008, 33, at=(0.17, 0.0), rag=0.3)]
    pale += _crumbs(rng, 50, 0.22, 0.15)
    metal.export_baked("sawdust_heaps", [(merged("Wet", wet), "sawdust_damp"), (damp, None),
                                         (merged("Pale", pale), "sawdust_dry")], size=1024, recalc_normals=True)


def _ribbon(rng, at, yaw=None, w=None, r0=None, turns=None, flat=0.6, tilt=None, seg=14, drift=None, t=0.0006, nv=2):
    """A plane shaving (#1511: thin helices read "chain"): a ribbon `w` wide (along its curl's axis, x) and `t` thick
    (#1552, U12's critic: at 1.2 mm the curls read "pasta": a plane's shaving is a few tenths of a mm),
    curled `turns` times round that axis from radius r0, opening as it unrolls, squashed `flat` (lying, trodden); its
    lowest point at `at`'s height."""
    w = w if w is not None else rng.uniform(0.025, 0.042)
    r0 = r0 if r0 is not None else rng.uniform(0.014, 0.028)
    turns = turns if turns is not None else rng.uniform(1.1, 2.1)
    T = turns * 2 * math.pi
    # each turn steps along the axis: a loose spiral, not a ring (#1540: `drift` given, a jack plane's long spring of a shaving)
    drift = drift if drift is not None else rng.uniform(0.003, 0.009)
    ph = rng.uniform(0, 6.28)

    def f(u, v):
        t = u * T + ph
        r_ = r0 * (1.0 + 1.3 * u * u)   # unrolling to a long tail
        s_ = (v - 0.5) * w * (0.7 + 0.3 * math.sin(u * math.pi))
        return (s_ + drift * u * T, r_ * math.sin(t) * flat, r_ * math.cos(t))
    p = skin("r", f, max(min(8, seg), int(turns * seg)), nv, t)   # (a chip's seg under 8 is its floor too: #1652, the Pages size)
    p = moved(p, tilt if tilt is not None else rng.uniform(-25, 25), (0, 0, 1))
    p = moved(p, yaw if yaw is not None else rng.uniform(0, 360), (0, 1, 0))
    v = np.asarray(p.verts)
    return moved(p, 0.0, (0, 1, 0), at=(at[0] - v[:, 0].mean(), at[1] - v[:, 1].min(), at[2] - v[:, 2].mean()))


def _chip(rng, at, flat=None):
    """(#1552, U12's critic: "pasta or cornflakes, all one size") the small stuff a plane and a chisel leave: a flat open
    curl 0.6-1.5 cm wide, a part-turn, lying nearly flat."""
    k_ = rng.uniform(0.5, 1.0)
    return _ribbon(rng, at, w=rng.uniform(0.006, 0.015) * (0.6 + 0.4 * k_), r0=rng.uniform(0.004, 0.009) * k_, turns=rng.uniform(0.45, 1.1),
                   flat=flat if flat is not None else rng.uniform(0.2, 0.4), tilt=rng.uniform(-10, 10), seg=5, drift=0.002, nv=1)


def _fine(name, rng, n, spot, dust=(), y_at=None, keep_dust=False):
    """A sawdust-fine layer (#1552): `n` chips where `spot(rng)` puts them (x, z), and low dust lobes `dust` (baked in
    `shaving_deep`: in `sawdust_dry` the first GPU round drew them white patches and the chips white flecks)
    ((rx, rz, at), ...) under them: the fine stuff that lies between the curls on a worked floor."""
    bits = []
    for _ in range(n):
        x, z = spot(rng)
        bits.append(_chip(rng, (x, y_at(x, z) if y_at else 0.0, z)))
    # (#1552: the dust lobes, 4 mm skins, drew pale blue-white patches on the GPU in either finish: left out, the chips kept)
    for k, (rx, rz, at) in enumerate(dust if keep_dust else ()):
        bits.append(_lobe("d", rx, rz, 0.004, 900 + k + int(rng.random() * 1000), at=at, rag=0.45, floor=-0.012, res=(16, 12)))
    return merged(name, bits)


def shavings():
    """Plane shavings (N.shavings, N.SHAVINGS_SPREAD): a carpet of pine ribbons spread thin over the boards where the planing
    is done, thickest in a long patch and thinning out ragged to single curls, a few offcuts of coffin board."""
    # (#1511: "chain on a tray": the drift's flat sheet showed and the curls were thin dark helices: no sheet, wide pale
    # ribbons, piled.)
    # (#1520, U10: 48 ribbons piled 3.5 cm in a 0.6 m patch read "crumpled paper, too few": the target's shavings carpet the
    # floor. 170 ribbons spread over 1.6 by 1.1 m, lying flatter, longer and looser (a plane's long shavings, not balls),
    # thickest along a patch, thinning to strays; tighter curls, narrower (a jack plane's), 240 of them; pine's honey with its
    # grain and darker edges (`shaving`), not white.)
    # (#1540, U11: "flat, evenly sized flecks like confetti": the sizes varied, a few long jack-plane springs among them,
    # the heaps are `shavings_drift`'s.)
    rng = random.Random(11)
    SX, SZ = N.SHAVINGS_SPREAD
    bits = []
    for k in range(8):
        bits.append(_long_curl(rng, (rng.gauss(0, 0.25) * SX, 0.0, rng.gauss(0, 0.25) * SZ), lying=True))
    for k in range(240):
        # thick along an off-centre streak (where he stood), thinning out
        u = rng.gauss(0.0, 0.42)
        v = rng.gauss(0.0, 0.4)
        x0, z0 = max(-1.0, min(1.0, u)) * SX * 0.5, max(-1.0, min(1.0, v + 0.25 * u)) * SZ * 0.5
        core = math.exp(-(u * u + v * v) * 3.0)
        y0 = 0.012 * core * rng.uniform(0.0, 1.0)
        long_ = rng.random() < 0.45
        k_ = rng.choice((0.55, 0.8, 1.0, 1.0, 1.35, 1.8))   # a size: chips to big curls
        # (#1692, U15's critic: "too thick and too regular": narrower ribbons, a jack plane's, 1-2.4 cm)
        bits.append(_ribbon(rng, (x0, y0, z0), w=rng.uniform(0.010, 0.024) * k_, r0=rng.uniform(0.008, 0.02) * k_,
                            turns=rng.uniform(0.8, 1.4) if long_ else rng.uniform(1.4, 2.4), flat=rng.uniform(0.3, 0.55), tilt=rng.uniform(-12, 12), seg=7))
    offcuts = [moved(grained(box("o", [rng.uniform(0.12, 0.34), 0.028, rng.uniform(0.05, 0.14)], (0, 0, 0), bevel=0.005)), rng.uniform(0, 180), (0, 1, 0),
                     at=(rng.uniform(-0.5, 0.5) * SX, 0.014, rng.uniform(-0.4, 0.4) * SZ)) for k in range(4)]
    # (#1552, U12's critic: "pasta, all one size"): the fine layer between them, chips and a pale dust, thickest at the patch.
    fine = _fine("Fine", rng, 150, lambda r_: (max(-0.5, min(0.5, r_.gauss(0, 0.22))) * SX, max(-0.5, min(0.5, r_.gauss(0, 0.22))) * SZ),
                 dust=((0.32, 0.2, (0.05, 0.02)), (0.2, 0.14, (-0.38, -0.12)), (0.16, 0.12, (0.42, 0.15))))
    # (#1675, U14's critic: the chips "flat grey-white flakes, confetti" in every view: the fine layer is drawn, for the rng,
    # and left out; the curls carry the floor.)
    del fine
    metal.export_baked("shavings", [(merged("Curls", bits), "shaving"), (merged("Offcuts", offcuts), "pine_rough")],
                       size=1024, recalc_normals=True, fill=True)


def lids_leaning():
    """Three toe-pincher lids stood on their feet against the wall (N.lids_leaning): each lid is U2's `coffin_lid`
    stood up (its foot, +x, down; its crown to the room, +z) and leant N.LIDS_LEAN back to the wall (-z) on a batten."""
    W, Hb, D = N.LIDS_BOX
    out = {"pine": [], "stained": []}
    for k, (x, zf, kind) in enumerate(((-0.24, -D * 0.5 + 0.05, "pine"), (0.02, -D * 0.5 + 0.14, "stained"), (0.26, -D * 0.5 + 0.23, "pine"))):
        lid, top = _lid(N.HEX, 0.0, None)
        p = lid[0]
        p = moved(p, -90.0, (0, 0, 1))          # its foot (+x) down, its crown to +x
        p = moved(p, -90.0, (0, 1, 0))          # its crown to the room (+z)
        p = moved(p, -N.LIDS_LEAN, (1, 0, 0))   # its head back to the wall
        v = np.asarray(p.verts)
        p = moved(p, 0.0, (0, 1, 0), at=(x - v[:, 0].mean(), 0.006 - v[:, 1].min(), zf - v[v[:, 1] < v[:, 1].min() + 0.05][:, 2].min()))
        out[kind].append(p)
    batten = box("Batten", [W - 0.1, 0.045, 0.06], (0, 0.0225, D * 0.5 - 0.035), bevel=0.004)
    metal.export_baked("lids_leaning", [(merged("Lids", out["pine"]), "pine_raw"), (merged("LidStained", out["stained"]), "coffin_wood"), (batten, "pine_raw")],
                       size=1024, recalc_normals=True)


def boards_leaning():
    """Coffin boards stood on end against the wall (N.boards_leaning, #1517): six pine boards, 22 mm, of differing widths
    and lengths, each leant N.BOARDS_LEAN back to the wall (-z), the later ones on the earlier, staggered along it."""
    W, Hb, D = N.BOARDS_BOX
    rng = random.Random(1517)
    # (#1547, U11's critic: "a sheet of thatch, one flat cut-out with a stepped top, straw grain": the grain ran across
    # them (along x; `grained` along each board's length now), all one tone, all one lean in one plane. Each board its
    # own stock (heart, sap, planed, rough), lean and twist, a gap or an overlap to the next, their edges eased so they
    # catch the light.)
    tones = {"Boards": [], "Heart": [], "Sap": [], "Rough": []}
    order = ("Boards", "Rough", "Heart", "Sap", "Boards", "Heart")
    x = -W * 0.5
    layer, lean, right = 0, N.BOARDS_LEAN, -W
    for k in range(6):
        w = rng.uniform(0.18, 0.3)
        L = rng.uniform(1.7, 2.05)
        cx = min(W * 0.5 - w * 0.5 - 0.01, x + w * 0.5)
        over = k > 0 and cx - w * 0.5 < right - 0.002   # (pushed back inside the box at the end: over the last too)
        right = cx + w * 0.5
        # A board over the last leans on it: a layer out, a little more upright (never through it); one past a gap
        # stands back on the wall at its own lean.
        if over:
            layer, lean = layer + 1, lean - rng.uniform(0.6, 1.6)
        else:
            layer, lean = 0, N.BOARDS_LEAN + rng.uniform(-2.0, 3.0)
        b = grained(box("b", [w, L, 0.022], (0, L * 0.5, 0), bevel=0.005), (0.0, 1.0, 0.0))
        b.add([(0.0, L * 0.5, 0.011), (0.0, L * 0.5, 1.011)], [])   # its front face's middle and normal (a probe, no faces)
        b = moved(b, rng.uniform(-2.0, 2.0), (0, 0, 1))       # not quite square to the floor
        b = moved(b, rng.uniform(-1.2, 1.2), (0, 1, 0))       # nor square to the wall
        b = moved(b, -lean, (1, 0, 0))  # its top back to the wall
        v = np.asarray(b.verts[:-2])
        b = moved(b, 0.0, (0, 1, 0), at=(cx - v[:, 0].mean(), 0.002 - v[:, 1].min(), -D * 0.5 + 0.004 + 0.03 * layer - v[:, 2].min()))
        if over:
            # never through the board it leans on: out along z till every corner is in front of that one's face
            v = np.asarray(b.verts[:-2])
            dz = max(0.0, max(float(np.dot(face - p_, nrm)) for p_ in v) + 0.002) / max(0.2, nrm[2])
            b = moved(b, 0.0, (0, 1, 0), at=(0.0, 0.0, dz))
        face, nrm = np.asarray(b.verts[-2]), np.asarray(b.verts[-1]) - np.asarray(b.verts[-2])
        b.verts, b.gco = b.verts[:-2], b.gco[:-2]
        tones[order[k]].append(b)
        x += w * (rng.uniform(0.6, 0.8) if k in (0, 2, 3) else rng.uniform(1.04, 1.12))   # overlapping the next, or a gap to it
    metal.export_baked("boards_leaning", [(merged(n, bs), f) for n, f in (("Boards", "pine_fresh"), ("Rough", "pine_rough"), ("Heart", "pine_heart"), ("Sap", "pine_sap"))
                                          for bs in [tones[n]]], size=1024, recalc_normals=True)


# === U7 (#1506) ==================================================================================================
def zinc_pail():
    """The galvanised pail (N.zinc_pail): its body turned (outside up, the rolled rim, inside down), a bead pressed round
    it, two ears and a wire bail; the stain inside (a tide-line and a brown skin) and the pinkish dregs."""
    def inner(y):
        return 0.098 + (0.124 - 0.098) * (y - 0.012) / (0.255 - 0.012)
    body = lathe("b", [(0.0, 0.0), (0.11, 0.0), (0.14, 0.26), (0.132, 0.262), (0.124, 0.255), (0.098, 0.012), (0.0, 0.012)], 28, caps=(False, False))
    rim = tube("r", [(math.cos(a) * 0.139, 0.259, math.sin(a) * 0.139) for a in np.linspace(0, 2 * math.pi, 29)], 0.0055, 6)
    bead = tube("d", [(math.cos(a) * 0.1235, 0.09, math.sin(a) * 0.1235) for a in np.linspace(0, 2 * math.pi, 29)], 0.003, 5)
    ears = [box("e%d" % s_, [0.008, 0.04, 0.03], (s_ * 0.142, 0.225, 0.0), bevel=0.002) for s_ in (-1, 1)]
    bail = tube("Bail", [(-0.146, 0.232, 0.0), (-0.12, 0.31, 0.0), (-0.06, 0.355, 0.0), (0.0, 0.365, 0.0), (0.06, 0.355, 0.0), (0.12, 0.31, 0.0), (0.146, 0.232, 0.0)], 0.0035, 6)
    stain = lathe("Stain", [(inner(0.2) - 0.0015, 0.2), (inner(0.035) - 0.0015, 0.035), (0.0, 0.03)], 28, caps=(False, False))
    stain = merged("Stain", [stain, tube("t", [(math.cos(a) * (inner(0.2) - 0.0018), 0.2, math.sin(a) * (inner(0.2) - 0.0018)) for a in np.linspace(0, 2 * math.pi, 29)], 0.004, 5)])
    dregs = lathe("Dregs", [(0.0, 0.07), (inner(0.075) - 0.002, 0.07), (inner(0.075) - 0.002, 0.075), (0.0, 0.075)], 28)
    metal.export_baked("zinc_pail", [(merged("Pail", [body, rim, bead] + ears), "galvanised"), (bail, "steel"), (stain, "sawdust_wet"), (dregs, "tincture")],
                       size=512, recalc_normals=True)


def _fold(name, w, t, d, at, yaw=0.0, seed=0, sag=None):
    """A folded sheet (#1511: U7's slabs read "stacked plates"): a soft pillow `t` thick, its top domed and lumpy, its sides
    rounded down, its folded front edge (+z) the roundest; `sag` (a drop, m) lets its front run on over an edge at
    z = d/2 and hang down that far (a sheet half off the pile)."""
    rng = random.Random(seed)
    ph = [rng.uniform(0, 6.28) for _ in range(4)]
    hang = sag or 0.0
    run = d + hang

    def f(u, v):
        x = (u - 0.5) * w
        zz = -d * 0.5 + v * run
        y = t
        if zz > d * 0.5:   # over the edge: falling, a little out
            k = zz - d * 0.5
            y, zz = t - k, d * 0.5 + 0.012 + 0.02 * math.sin(k / max(hang, 1e-3) * 1.6)
            x *= 1.0 + 0.05 * (k / max(hang, 1e-3))
        else:
            ex = min(u, 1 - u) * w
            ez = (zz + d * 0.5)
            ez2 = d * 0.5 - zz if not hang else 1.0
            round_ = min(1.0, ex / (t * 1.2)) * min(1.0, ez / (t * 1.2)) * min(1.0, ez2 / (t * 1.6))
            y = t * (0.25 + 0.75 * math.sqrt(max(0.0, round_)))
            y += t * 0.12 * math.sin(u * 9 + ph[0]) * math.sin(v * 7 + ph[1]) + t * 0.08 * math.sin(u * 23 + v * 17 + ph[2])
        return (x, y, zz)
    p = skin(name, f, 18, 14 if hang else 10, t * 0.7)
    return moved(p, yaw, (0, 1, 0), at=at)


def linens():
    """The linens (N.linen_shelf's Folds and Stain, on its board; N.linen_pile's Pile and Satin, on a table): folded
    sheets, towels and muslin as thick soft folds, white, a towel hung over the shelf's front, a sheet on the pile sagging
    over the table's edge; a sample of pleated lining satin draped down the front of a stack."""
    rng = random.Random(21)
    folds, stain = [], []
    T = N.LINEN_FOLD
    for k, (x, n, w) in enumerate(N.LINEN_STACKS):
        y = 0.015
        for j in range(n):
            t = T * rng.uniform(0.8, 1.25)
            folds.append(_fold("f", w - 0.02 * (j % 2), t, 0.24, (x + rng.uniform(-0.015, 0.015), y, 0.15 + rng.uniform(-0.01, 0.01)), rng.uniform(-5, 5),
                               seed=k * 10 + j, sag=(0.16 if (k == 1 and j == n - 1) else None)))
            if k == 2 and j == 1:
                stain.append(box("s", [w * 0.5, t * 0.4, 0.004], (x + 0.03, y + t * 0.5, 0.15 + 0.12 + 0.001), bevel=0.001))
            y += t * 0.92
    # The pile: two stacks on the table (its top y 0, its front edge z +0.275), fewer and thicker; one sheet sagging over.
    pile = []
    tops = []
    for k, (x, n, w, d) in enumerate(((-0.15, 3, 0.32, 0.36), (0.17, 2, 0.3, 0.34))):
        y = 0.0
        for j in range(n):
            t = rng.uniform(0.045, 0.06)
            sag = 0.2 if (k == 1 and j == n - 1) else None
            zc = 0.275 - d * 0.5 if sag else rng.uniform(-0.01, 0.01)
            pile.append(_fold("p", w - 0.015 * (j % 2), t, d, (x + rng.uniform(-0.012, 0.012), y, zc), 0.0 if sag else rng.uniform(-5, 5), seed=50 + k * 10 + j, sag=sag))
            y += t * 0.92
        tops.append(y)
    # The satin sample: a pleated length of lining laid over the left stack's top and draped down its front onto the table.
    top = tops[0]
    x0, d0 = -0.15, 0.36

    def drape(u, v):
        x = x0 + (u - 0.5) * 0.36
        s_ = v * 0.62   # along its run: over the top from the back, down the front, out on the table
        if s_ < d0 * 0.75:
            z, y = -d0 * 0.3 + s_, top + 0.004
        elif s_ < d0 * 0.75 + top:
            k = s_ - d0 * 0.75
            z, y = -d0 * 0.3 + d0 * 0.75 + 0.012 + 0.012 * math.sin(k / max(top, 1e-3) * 3.1), top + 0.004 - k
        else:
            k = s_ - d0 * 0.75 - top
            z, y = -d0 * 0.3 + d0 * 0.75 + 0.02 + k, 0.004
        y += 0.007 * math.sin(u * 2 * math.pi * 8)   # its pleats
        return (x, max(0.003, y), z)
    satin = skin("Satin", drape, 64, 24, 0.003)
    zf = -d0 * 0.3 + 0.62 - top + 0.02
    ruffle = tube("u", [(x0 + (i / 30 - 0.5) * 0.38, 0.012 + 0.005 * math.sin(i * 1.7), min(0.27, zf) + 0.008 * math.sin(i * 2.3)) for i in range(31)], [(0.014, 0.007)] * 31, 6)
    metal.export_baked("linens", [(merged("Folds", folds), "linen_white"), (merged("Stain", stain), "sawdust_wet"),
                                  (merged("Pile", pile), "linen_white"), (merged("Satin", [satin, ruffle]), "satin")], size=1024, recalc_normals=True)


def _text(name, body, size, x, y, z, align="LEFT", clip=None):
    """A line of type (#1757): Blender's own font as a thin solid, its baseline at (x, y) on the plane z, facing +z;
    `clip` drops every glyph past that x (dot leaders run to the price)."""
    import bpy
    cu = bpy.data.curves.new(name, "FONT")
    cu.body, cu.size, cu.extrude, cu.align_x = body, size, 0.0003, align
    cu.resolution_u = 2   # (a 1 cm letter needs few curve steps: at 12 the list was 177k triangles)
    ob = bpy.data.objects.new(name, cu)
    bpy.context.scene.collection.objects.link(ob)
    me = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    p = Part(name, smooth=False)
    p.verts = [(v.co.x + x, v.co.y + y, v.co.z + z) for v in me.vertices]
    p.faces = [list(f.vertices) for f in me.polygons if clip is None or max(me.vertices[i].co.x + x for i in f.vertices) < clip]
    ob.to_mesh_clear()
    bpy.data.objects.remove(ob)
    return p


def price_board():
    """The price list on its easel (N.price_board): three pine legs and a ledge, the undertaker's printed price list in a
    black frame stood on it: a cream sheet, its heading in big type over a double rule, the lines in small type (words, dot
    leaders, a price), a rule and a line of small print at its foot."""
    # (#1757, U20's critic: the chalked black board read "a chalk menu / timetable on an easel": the trade's lists were
    # printed (Crane, Breed & Co.'s), so a framed printed sheet, the same two members; the ink fine and dense, not chalk.)
    W, H, T = N.PRICE_BOARD
    foot = N.PRICE_FOOT
    lean = math.degrees(math.atan2(0.1, 1.62))
    legs = [tube("l", [(s_ * 0.3, 0.0, 0.06), (s_ * 0.1, 1.62, -0.04)], 0.018, 6) for s_ in (-1, 1)]
    legs.append(tube("b", [(0.0, 0.0, -0.3), (0.0, 1.55, -0.03)], 0.016, 6))
    legs.append(box("g", [0.66, 0.03, 0.07], (0.0, foot - 0.015, 0.035), bevel=0.004))
    legs.append(box("p", [0.5, 0.025, 0.02], (0.0, 1.5, -0.03), bevel=0.003))

    def tilt(p):
        return moved(p, lean, (1, 0, 0), at=(0, 0, 0))
    M = 0.05   # the frame's moulding
    zc = 0.04
    back = box("Back", [W - 0.02, H - 0.02, T * 0.5], (0, foot + H * 0.5, zc - T * 0.2), bevel=0.002)
    sheet = box("Sheet", [W - 2 * M + 0.004, H - 2 * M + 0.004, 0.002], (0, foot + H * 0.5, zc + T * 0.1), bevel=0.0)
    frame = merged("Frame", [box("t", [W, M, T], (0, foot + H - M * 0.5, zc), bevel=0.006), box("b", [W, M, T], (0, foot + M * 0.5, zc), bevel=0.006),
                             box("l", [M, H - 2 * M, T], (-W * 0.5 + M * 0.5, foot + H * 0.5, zc), bevel=0.006),
                             box("r", [M, H - 2 * M, T], (W * 0.5 - M * 0.5, foot + H * 0.5, zc), bevel=0.006),
                             box("bt", [W - 2 * M, 0.008, 0.008], (0, foot + H - M - 0.004, zc + T * 0.5), bevel=0.002),
                             box("bb", [W - 2 * M, 0.008, 0.008], (0, foot + M + 0.004, zc + T * 0.5), bevel=0.002)])
    # (#1757, U21's round 1: blocks of ink read "a redacted form or barcode": real type, Blender's own font, cut flat on
    # the sheet: a heading, a line under it, the prices with dot leaders, the terms at the foot.)
    zf = zc + T * 0.1 + 0.0011
    L, R = -W * 0.5 + M + 0.025, W * 0.5 - M - 0.025
    y = foot + H - M - 0.075
    ink = [_text("h", "PRICE LIST", 0.062, 0.0, y, zf, "CENTER")]
    y -= 0.036
    ink.append(_text("s", "Coffins, Caskets & Funeral Furnishings", 0.019, 0.0, y, zf, "CENTER"))
    y -= 0.018
    ink += [box("r1", [R - L, 0.003, 0.0008], (0, y, zf)), box("r2", [R - L, 0.0012, 0.0008], (0, y - 0.006, zf))]
    y -= 0.042
    for (text, _tw), price in zip(N.PRICE_LINES[1:], N.PRICE_FIGURES):
        ink.append(_text("w", text + " " + "." * 45, 0.021, L, y, zf, clip=R - 0.085))
        ink.append(_text("n", price, 0.021, R, y, zf, "RIGHT"))
        y -= 0.046
    ink.append(box("r3", [(R - L) * 0.4, 0.002, 0.0008], (0, y + 0.012, zf)))
    y -= 0.016
    ink.append(_text("f", "Terms cash. Orders by telegraph", 0.015, 0.0, y, zf, "CENTER"))
    ink.append(_text("g", "attended to day or night.", 0.015, 0.0, y - 0.019, zf, "CENTER"))
    board = merged("Board", [back, frame])
    metal.export_baked("price_board", [(merged("Easel", legs), "pine_raw"), (tilt(board), "ebonised"), (tilt(sheet), "paper"),
                                       (tilt(merged("Print", ink)), "ink_print")], size=1024, recalc_normals=True)


def handle_board():
    """The sample board of coffin trimmings (N.handle_board): a walnut frame round a black cloth panel; on it, in rows,
    silver-plated bar handles on their lugs and name plates (oblong, oval, a shield), brass swing handles on backplates
    and an oval plate, and lid screws with domed heads in a row."""
    W, H, T = N.HANDLE_BOARD
    zf = T + 0.003
    frame = merged("Frame", [box("t", [W, 0.05, T + 0.006], (0, -0.025, (T + 0.006) * 0.5), bevel=0.006), box("b", [W, 0.05, T + 0.006], (0, -H + 0.025, (T + 0.006) * 0.5), bevel=0.006),
                             box("l", [0.05, H, T + 0.006], (-W * 0.5 + 0.025, -H * 0.5, (T + 0.006) * 0.5), bevel=0.006), box("r", [0.05, H, T + 0.006], (W * 0.5 - 0.025, -H * 0.5, (T + 0.006) * 0.5), bevel=0.006)])
    panel = box("Panel", [W - 0.09, H - 0.09, 0.006], (0, -H * 0.5, T), bevel=0.001)
    silver, brass, screws = [], [], []
    for k, x in enumerate((-0.28, 0.0, 0.28)):   # row 1: bar handles on lugs
        y = -0.13
        L = (0.22, 0.26, 0.18)[k]
        silver.append(tube("bar", [(x - L * 0.5, y, zf + 0.03), (x + L * 0.5, y, zf + 0.03)], 0.008 + 0.002 * k, 10))
        for s_ in (-1, 1):
            silver.append(lathe("lug", [(0.0, 0.0), (0.018, 0.0), (0.012, 0.012), (0.008, 0.03), (0.0, 0.032)], 10, at=(x + s_ * (L * 0.5 - 0.02), y, zf), axis="z"))
    for k, x in enumerate((-0.28, 0.0, 0.28)):   # row 2: swing handles hung from backplates
        y = -0.28
        mat = brass if k != 1 else silver
        mat.append(box("bp", [0.1, 0.05, 0.004], (x, y + 0.02, zf + 0.002), bevel=0.0015))
        mat.append(tube("sw", [(x - 0.05, y + 0.02, zf + 0.008), (x - 0.045, y - 0.04, zf + 0.014), (x, y - 0.055, zf + 0.016), (x + 0.045, y - 0.04, zf + 0.014), (x + 0.05, y + 0.02, zf + 0.008)], 0.0055, 8))
    plates = [("oblong", -0.28, 0.16, 0.06), ("oval", 0.0, 0.14, 0.08), ("shield", 0.28, 0.1, 0.12)]   # row 3: name plates
    for k, (kind, x, w, h) in enumerate(plates):
        y = -0.43
        if kind == "oblong":
            p = box("pl", [w, h, 0.003], (x, y, zf + 0.0015), bevel=0.001)
        else:
            pts = []
            for i in range(24):
                a = 2 * math.pi * i / 24
                if kind == "oval":
                    pts.append((x + math.cos(a) * w * 0.5, y + math.sin(a) * h * 0.5))
                else:
                    sy = math.sin(a)
                    pts.append((x + math.cos(a) * w * 0.5 * (1.0 if sy > 0 else 1.0 + sy * 0.6), y + sy * h * 0.5))
            p = slab("pl", pts, zf, zf + 0.003, bevel=0.001)
        (silver if k != 1 else brass).append(p)
    for i in range(9):   # row 4: lid screws, domed heads
        screws.append(lathe("sc", [(0.0, 0.0), (0.011, 0.0), (0.011, 0.002), (0.007, 0.007), (0.0, 0.008)], 10, at=(-0.32 + 0.08 * i, -0.54, zf - 0.002), axis="z"))
    metal.export_baked("handle_board", [(frame, "coffin_wood"), (panel, "casket_cloth"), (merged("Silver", silver), "silver"), (merged("Brass", brass), "brass"),
                                        (merged("Screws", screws), "nickel")], size=1024, recalc_normals=True)


def _handscrew(at, yaw, roll=0.0, open_=0.05, L=0.3, jaw=0.042, screw=0.009):
    """A handscrew: two maple jaws `open_` apart (their inner faces), two screws through them; jaws along -y from `at`
    (its top), set apart along x; turned `roll` about z then `yaw` about y, then moved to `at`."""
    g = open_ * 0.5 + jaw * 0.5
    jaws = [box("j", [jaw, L, jaw], (s_ * g, -L * 0.5, 0.0), bevel=0.006) for s_ in (-1, 1)]
    scr = []
    for yy, out in ((-0.06, 0.09), (-L * 0.62, 0.11)):
        k_ = screw / 0.009
        scr.append(tube("s", [(-g - jaw * 0.5 - out, yy, 0.0), (g + jaw * 0.5 + 0.02, yy, 0.0)], screw, 8))
        scr.append(lathe("h", [(0.0, 0.0), (0.014 * k_, 0.01), (0.016 * k_, 0.05 * k_), (0.012 * k_, 0.07 * k_), (0.0, 0.075 * k_)], 8,
                         at=(-g - jaw * 0.5 - out - 0.075 * k_, yy, 0.0), axis="x"))
    j = merged("Jaws", jaws)
    s_ = merged("Screws", scr)
    out = []
    for p in (j, s_):
        if roll:
            p = moved(p, roll, (0, 0, 1))
        out.append(moved(p, yaw, (0, 1, 0), at=at))
    return out


def coffin_half():
    """The half-made coffin (N.coffin_half): its bottom and the walls glued up (Base, Wall0, 1, 2, 5; #1517 its own), two
    handscrews over the -z side's top edge, a bar clamp from the head to the foot over the open box, curls inside."""
    top = WALL + N.HEX_H
    jaws, screws = [], []
    a, b = N.HEX[1], N.HEX[2]
    yaw = -math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))
    for x in (-0.25, 0.55):
        z = a[1] + (b[1] - a[1]) * (x - a[0]) / (b[0] - a[0])
        # (#1511: "clamps unread" at 0.24 long, 4.2 cm jaws: a big cabinetmaker's handscrew, 14 in, 6 cm jaws)
        j, s_ = _handscrew((x, top + 0.12, z), yaw + 90.0, open_=WALL + 0.004, L=0.36, jaw=0.06, screw=0.014)
        jaws.append(j)
        screws.append(s_)
    xs = [p[0] for p in N.HEX]
    x0, x1 = min(xs) - 0.03, max(xs) + 0.03
    bar = [box("bar", [x1 - x0 + 0.08, 0.045, 0.014], (0.0, top + 0.04, 0.0), bevel=0.003),
           box("hj", [0.045, 0.16, 0.06], (x0, top - 0.02, 0.0), bevel=0.006), box("fj", [0.045, 0.14, 0.06], (x1, top - 0.01, 0.0), bevel=0.006),
           tube("sc", [(x1 - 0.08, top - 0.02, 0.0), (x1 + 0.14, top - 0.02, 0.0)], 0.011, 8), box("hd", [0.025, 0.022, 0.16], (x1 + 0.14, top - 0.02, 0.0), bevel=0.004)]
    # (#1511: 26 thin helices read "chain": eight wide pale ribbons, flat, lying on its bottom)
    rng = random.Random(41)
    curls = [_ribbon(rng, (rng.uniform(-0.6, 0.5), WALL + 0.001, rng.uniform(-0.1, 0.1)), flat=0.45) for _ in range(8)]
    # (#1517, U9: U8's "dark grey trough" was not the bake (coffin_pine's albedo and occlusion are pale on its inside faces,
    # checked): its one side stood between the yard window and its inside, lit only by the room's fill. It is turned to the
    # window now (make_spec.py), and baked its own bottom and walls in fresh-planed pine, paler than the stock coffin's,
    # a box just made; the kit draws its members from here.)
    box_ = [_base(N.HEX, "pine_fresh")] + [w for i, w in enumerate(_walls(N.HEX, N.HEX_H, "pine_fresh")) if i in N.HALF_WALLS]
    metal.export_baked("coffin_half", box_ + [(merged("Clamps", jaws + screws), "maple"), (merged("Screws", bar), "cast_iron"), (merged("Curls", curls), "shaving")],
                       size=1024, recalc_normals=True, fill=True)


def clamp_rack():
    """The workroom's clamps on the wall (N.clamp_rack): a pine board and six pegs, three handscrews hung by their top
    screws on the first three (a peg between their jaws), two iron bar clamps laid across the last three."""
    L, H, T = N.CLAMP_RACK
    board = box("Board", [L, H, T], (0, 0, T * 0.5), bevel=0.004)
    px = [-0.55, -0.33, -0.11, 0.11, 0.33, 0.55]
    pegs = [lathe("p", [(0.0, 0.0), (0.012, 0.0), (0.011, 0.1), (0.015, 0.105), (0.0, 0.11)], 8, at=(x, 0.0, T), axis="z") for x in px]
    jaws, screws = [], []
    for k, x in enumerate(px[:3]):
        j, s_ = _handscrew((x, 0.08, T + 0.05), 0.0, open_=0.03 + 0.02 * k, L=(0.3, 0.26, 0.34)[k])
        jaws.append(j)
        screws.append(s_)
    bars = []
    for k, (y, z) in enumerate(((0.024, T + 0.04), (0.024, T + 0.075))):
        xa, xb = 0.06 - 0.04 * k, 0.66 - 0.02 * k
        bars += [box("b", [xb - xa, 0.03, 0.009], ((xa + xb) * 0.5, y, z), bevel=0.002),
                 box("h", [0.03, 0.13, 0.035], (xa + 0.015, y - 0.05, z), bevel=0.004), box("s", [0.03, 0.1, 0.035], (xb - 0.12, y - 0.04, z), bevel=0.004)]
    metal.export_baked("clamp_rack", [(board, "pine_raw"), (merged("Pegs", pegs), "turned_wood"), (merged("Jaws", jaws), "maple"),
                                      (merged("Screws", screws), "maple"), (merged("Bars", bars), "iron_grey")],   # (#1652: grey iron, not black)
                       size=1024, recalc_normals=True)


def _bench_plank(name, z0, z1, H, rng, kerfs=(), dip=0.0):
    """One of the top's oak planks (#1552, U12's critic: "flat, clean, no wear" at room light): a heightfield 70 mm deep, its
    face dished `dip` where the planing's been done for years (deepest a third from the vise, toward the front) and the
    saw kerfs of crosscuts run past the board into the front edge (`kerfs`: x of each, cut 6-10 mm deep, 3 cm in)."""
    xs = sorted(set([round(-1.2 + 0.03 * k, 4) for k in range(81)] + [round(xk + d, 4) for xk in kerfs for d in (-0.0018, 0.0, 0.0018)]))
    depth = {round(xk, 4): rng.uniform(0.006, 0.01) for xk in kerfs}
    nu, nv = 8, len(xs) - 1

    def f(u, v):
        z = z0 + (z1 - z0) * u
        x = xs[int(round(v * nv))]
        y = H - dip * math.exp(-((x + 0.25) / 0.55) ** 2) * (0.35 + 0.65 * min(1.0, max(0.0, (z + 0.35) / 0.7)))
        if z > z1 - 0.03 and z1 > 0.3:
            for xk, dk in depth.items():
                if abs(x - xk) < 0.001:
                    y -= dk * min(1.0, (z - (z1 - 0.03)) / 0.012)
        return (x, y, z)
    return skin(name, f, nu, nv, 0.07, smooth=False)


def bench_tools():
    """What's on the workbench's top (N.workbench, BENCH_TOOLS; its top at 0.86, front +z, the vise at -x): a coffin's side
    board being planed with a wooden jack plane on it and its shavings, a try square, a beech mallet, two firmer chisels and
    offcuts. Refs: the 1880s joiners' lists (Sargent, Disston, Greenlee); the trade's planes were wooden till the 1890s.
    (#1552, Sean's A on U12: a coffin ON the bench as in the target: a child's coffin glued up stands at its east end
    (`coffin_bench`, N.BENCH_SHELL), the board being planed moved to the vise's end, the tools round them; the bench's own
    legs, aprons and ends baked in `pine_worn` (art's `wood:framing` read "bark"); its top dished and kerfed.)"""
    # (#1511, the placement critic: "the workroom has almost no tools on the bench": U1's were dress boxes on the floor.)
    H = 0.86
    rng = random.Random(61)
    bx, bz = -0.55, 0.15   # the board being planed: its middle
    board = moved(grained(box("b", [1.3, 0.022, 0.3], (0, 0, 0), bevel=0.003)), 3.0, (0, 1, 0), at=(bx, H + 0.011, bz), name="Board")
    bt = H + 0.022

    def on_board(x, z):
        return abs(x - bx) < 0.64 and abs(z - bz) < 0.14
    # A jack plane: a beech stock 15 in, a tote behind, a horn-less front, its iron and wedge in the throat.
    stock = box("s", [0.38, 0.06, 0.065], (0, 0.03, 0), bevel=0.006)
    tote = merged("t", [box("t1", [0.03, 0.09, 0.024], (0.1, 0.1, 0), bevel=0.008), box("t2", [0.07, 0.022, 0.024], (0.085, 0.14, 0), bevel=0.008)])
    wedge = box("w", [0.028, 0.06, 0.03], (-0.01, 0.085, 0), bevel=0.004)
    plane_at, plane_yaw = (-0.22, bt, 0.17), 12.0
    plane = moved(merged("Plane", [stock, tote, wedge]), plane_yaw, (0, 1, 0), at=plane_at)
    iron = [moved(box("i", [0.012, 0.07, 0.05], (-0.035, 0.08, 0), bevel=0.001), plane_yaw, (0, 1, 0), at=plane_at)]
    # A try square (rosewood stock, steel blade), lying flat on the board; chisels laid along the front.
    sq_at = (-0.78, bt, 0.12)
    stock_sq = moved(box("q", [0.03, 0.018, 0.2], (0, 0.009, 0), bevel=0.002), -20.0, (0, 1, 0), at=sq_at)
    iron.append(moved(box("bl", [0.3, 0.002, 0.04], (0.165, 0.004, -0.08), bevel=0.0), -20.0, (0, 1, 0), at=sq_at))
    handles = []
    for k, (x, z, yaw) in enumerate(((0.72, 0.25, 80.0), (0.83, 0.27, 95.0))):
        iron.append(moved(box("c", [0.16, 0.006, 0.022], (-0.08, 0.012, 0), bevel=0.001), yaw, (0, 1, 0), at=(x, H, z)))
        handles.append(moved(lathe("h", [(0.0, 0.0), (0.012, 0.004), (0.014, 0.05), (0.016, 0.1), (0.012, 0.115), (0.0, 0.12)], 8, axis="x"), yaw, (0, 1, 0),
                             at=(x, H + 0.016, z)))
    # A beech mallet on its side in front of the coffin, the handle toward the room.
    head = box("m", [0.15, 0.085, 0.1], (0, 0.05, 0), bevel=0.008)
    shaft = tube("sh", [(0.0, 0.045, 0.05), (0.0, 0.03, 0.32)], 0.014, 8)
    mallet = merged("Mallet", [moved(merged("m", [head, shaft]), -25.0, (0, 1, 0), at=(0.36, H, 0.17))] + handles)
    # offcuts stacked at the back between the fore plane and the coffin
    offcuts = [moved(grained(box("o", [rng.uniform(0.14, 0.3), 0.026, rng.uniform(0.07, 0.14)], (0, 0, 0), bevel=0.004)), rng.uniform(-20, 20), (0, 1, 0),
                     at=(0.05 + rng.uniform(-0.06, 0.04), H + 0.013 + 0.026 * k, -0.17 + rng.uniform(-0.03, 0.03))) for k in range(3)]
    curls = []
    # (#1547) a fore plane at the back, a smoothing plane and a rabbet; chisels, a marking gauge, a pencil, a can of nails.
    planes, wood2, tin, nails = [], [], [], []
    for at, kw, yaw in (((-0.55, H, -0.2), dict(L=0.56, H=0.07, W=0.07), 4.0), ((-0.95, bt, 0.2), dict(L=0.2, H=0.06, W=0.06, tote=False), -32.0),
                        ((-1.02, H, -0.14), dict(L=0.24, H=0.085, W=0.03, tote=False), 70.0)):
        st, ir = _plane((0.0, 0.0, 0.0), **kw)
        planes.append(moved(st, yaw, (0, 1, 0), at=at))
        iron.append(moved(ir, yaw, (0, 1, 0), at=at))
    for x, z, yaw in ((0.96, 0.26, 100.0), (1.06, 0.27, 84.0)):
        iron.append(moved(box("c", [0.15, 0.006, 0.016], (-0.075, 0.012, 0), bevel=0.001), yaw, (0, 1, 0), at=(x, H, z)))
        wood2.append(moved(lathe("h", [(0.0, 0.0), (0.011, 0.004), (0.013, 0.05), (0.015, 0.1), (0.011, 0.112), (0.0, 0.117)], 8, axis="x"), yaw, (0, 1, 0),
                           at=(x, H + 0.015, z)))
    # a marking gauge (a beech stem through its fence) and a carpenter's flat pencil
    wood2.append(moved(merged("g", [box("gs", [0.22, 0.02, 0.02], (0.0, 0.01, 0.0), bevel=0.002), box("gf", [0.03, 0.06, 0.07], (0.05, 0.03, 0.0), bevel=0.004)]),
                       -12.0, (0, 1, 0), at=(0.52, H, 0.29)))
    wood2.append(moved(box("pn", [0.17, 0.008, 0.012], (0, 0.004, 0), bevel=0.001), 35.0, (0, 1, 0), at=(-0.5, bt, 0.26)))
    # a tin of coffin nails, open, on the board's end, the nails heaped in it and a few spilt
    can_at = (0.14, H, 0.24)
    tin.append(lathe("can", [(0.0, 0.002), (0.05, 0.0), (0.052, 0.002), (0.052, 0.11), (0.048, 0.112), (0.046, 0.11), (0.046, 0.008), (0.0, 0.008)], 18, at=can_at))
    nails.append(blob("nh", (can_at[0], H + 0.09, can_at[2]), (0.044, 0.02, 0.044), noise=0.3, seed=3))
    for k in range(9):
        x, z = can_at[0] + rng.uniform(-0.12, 0.04), can_at[2] + rng.uniform(-0.1, 0.08)
        nails.append(moved(box("n", [0.05, 0.004, 0.004], (0, 0.002, 0)), rng.uniform(0, 360), (0, 1, 0), at=(x, bt if on_board(x, z) else H, z)))
    # curls heaped where the jack plane has been working the board and fallen off its front, and along the back rail
    # (none where the coffin stands); every size, open and tight (#1552: "all one size")
    sx, sz, _ = N.BENCH_SHELL

    def in_shell(x, z):
        return abs(x - sx) < 0.6 and abs(z - sz) < 0.21

    def curl(x, y, z, flat):
        k_ = rng.choice((0.5, 0.7, 0.9, 1.0, 1.2, 1.5))
        return _ribbon(rng, (x, y, z), w=rng.uniform(0.016, 0.032) * k_, r0=rng.uniform(0.009, 0.018) * k_, turns=rng.uniform(0.7, 2.0), flat=flat, seg=10)
    for _ in range(34):
        x, z = bx + rng.uniform(-0.55, 0.62), bz + rng.uniform(-0.17, 0.2)
        curls.append(curl(x, (bt if on_board(x, z) else H) + rng.uniform(0.0, 0.025), z, rng.uniform(0.3, 0.7)))
    for _ in range(14):
        x, z = rng.uniform(-1.1, 1.1), -0.25 + rng.uniform(-0.04, 0.05)
        if not in_shell(x, z):
            curls.append(curl(x, H + rng.uniform(0.0, 0.02), z, 0.5))
    for _ in range(40):
        x, z = bx + rng.uniform(-0.6, 0.7), bz + rng.uniform(-0.2, 0.2)
        curls.append(_chip(rng, (x, bt if on_board(x, z) else H, z)))
    # The top (#1547): three oak planks 70 mm thick, their joints open a hair, the finish worked and dirty (`bench_oak`);
    # (#1552) dished where the planing's done, kerfed along its front where boards were crosscut against it.
    kerfs = (-0.12, -0.04, 0.27, 0.31, 0.58, 0.66, 0.9, 1.08)
    top = [_bench_plank("tb", z - w * 0.5 + 0.0015, z + w * 0.5 - 0.0015, H, rng, kerfs=kerfs if z > 0.1 else (), dip=d)
           for z, w, d in ((-0.235, 0.23, 0.0015), (0.0, 0.24, 0.003), (0.235, 0.23, 0.0045))]
    # The bench's frame (N.workbench's legs, aprons and ends; #1552): pine handled dark, its grain along each piece.
    L, W_, Hl = 2.4, 0.7, 0.86 - 0.07
    frame = []
    for i, (sx_, sz_) in enumerate([(-1, -1), (1, -1), (-1, 1), (1, 1)]):
        frame.append((grained(box("Leg%d" % i, [0.1, Hl, 0.1], (sx_ * (L * 0.5 - 0.15), Hl * 0.5, sz_ * (W_ * 0.5 - 0.1)), bevel=0.006), (0, 1, 0)), "pine_worn"))
    for s_, n in ((-1, "b"), (1, "f")):
        frame.append((grained(box("Apron_" + n, [L - 0.4, 0.14, 0.04], (0, Hl - 0.1, s_ * (W_ * 0.5 - 0.1)), bevel=0.004)), "pine_worn"))
    for s_, n in ((-1, "w"), (1, "e")):
        frame.append((grained(box("End_" + n, [0.04, 0.14, W_ - 0.2], (s_ * (L * 0.5 - 0.15), Hl - 0.1, 0), bevel=0.004), (0, 0, 1)), "pine_worn"))
    # The lower shelf (the member's 2.1 by 0.52, its top at 0.1825): four pine boards, and on it a tool tote, a jointer
    # plane, a pile of offcuts, a can, a few curls fallen through.
    S = 0.17 + 0.0125
    shelf = [grained(box("sb", [2.1, 0.025, 0.128], (0.0, 0.17, -0.195 + 0.13 * k), bevel=0.003)) for k in range(4)]
    tote = [box("tf", [0.6, 0.14, 0.014], (-0.6, S + 0.07, -0.1), bevel=0.002), box("tk", [0.6, 0.14, 0.014], (-0.6, S + 0.07, 0.1), bevel=0.002),
            box("tbt", [0.6, 0.014, 0.21], (-0.6, S + 0.007, 0.0), bevel=0.002), box("te", [0.014, 0.26, 0.21], (-0.9, S + 0.13, 0.0), bevel=0.002),
            box("te", [0.014, 0.26, 0.21], (-0.3, S + 0.13, 0.0), bevel=0.002), tube("th", [(-0.9, S + 0.24, 0.0), (-0.3, S + 0.24, 0.0)], 0.014, 8)]
    for k in range(4):   # chisel and gouge handles stood in it, a saw's handle up its back
        wood2.append(lathe("th", [(0.0, 0.0), (0.012, 0.0), (0.014, 0.08), (0.0, 0.1)], 8, at=(-0.75 + 0.06 * k, S + 0.1, -0.05 + 0.03 * (k % 2))))
    wood2.append(box("sh", [0.11, 0.12, 0.024], (-0.45, S + 0.17, -0.05), bevel=0.01))
    # (#1702, U16's critic: "a bare stretcher frame" where the target's lower shelf is "piled with planes and offcuts": the
    # shelf lay in the top's shadow with a tote and one plane on it. Now piled the length of it, in fresh pine that takes
    # what light gets under: coffin boards stacked along its back running out past its east end between the legs, a
    # jointer on a heap of offcuts in front, a fore plane on its side, a box of short ends, curls over all of it.)
    rng_u = random.Random(1702)
    jp, ji = _plane((0.27, S + 0.049, 0.13), L=0.62, H=0.07, W=0.07)   # on the offcut heap's front (two boards under it)
    planes.append(jp)
    iron.append(ji)
    fp, fi = _plane((0.0, 0.0, 0.0), L=0.46, H=0.068, W=0.068)
    planes.append(moved(moved(fp, 90.0, (1, 0, 0)), 6.0, (0, 1, 0), at=(-0.3, S + 0.034, 0.14)))   # on its side, its sole to the room
    iron.append(moved(moved(fi, 90.0, (1, 0, 0)), 6.0, (0, 1, 0), at=(-0.3, S + 0.034, 0.14)))
    under_off = []
    y = S
    for k in range(7):   # coffin boards along the back, the top ones longest, out past the east legs
        ln, w, t_ = rng_u.uniform(1.25, 1.6) + 0.08 * k, rng_u.uniform(0.15, 0.18), 0.022
        under_off.append(moved(grained(box("bd", [ln, t_, w], (0, 0, 0), bevel=0.003)), rng_u.uniform(-1.0, 1.0), (0, 1, 0),
                               at=(1.12 - ln * 0.5 + rng_u.uniform(-0.03, 0.06), y + t_ * 0.5, -0.08 + rng_u.uniform(-0.01, 0.01))))   # (clear of the back legs, z -0.3..-0.2)
        y += t_ + 0.001
    under_heap = []
    for k in range(4):   # a heap of offcuts under the jointer, the plane's bed
        under_heap.append(moved(grained(box("o", [rng_u.uniform(0.5, 0.75), 0.024, rng_u.uniform(0.09, 0.14)], (0, 0, 0), bevel=0.004)),
                                rng_u.uniform(-10, 10), (0, 1, 0), at=(0.3 + rng_u.uniform(-0.06, 0.06), S + 0.012 + 0.0245 * min(k, 1), 0.135 + rng_u.uniform(-0.02, 0.02))))
    for k in range(9):   # short ends tossed in at the east end, some on edge
        e = rng_u.random() < 0.35
        sz_ = [rng_u.uniform(0.1, 0.28), rng_u.uniform(0.02, 0.05), rng_u.uniform(0.05, 0.12)]
        o = grained(box("e", sz_, (0, 0, 0), bevel=0.004))
        if e:
            o = moved(o, 90.0, (1, 0, 0))
        hh = (sz_[2] if e else sz_[1]) * 0.5
        under_heap.append(moved(o, rng_u.uniform(0, 180), (0, 1, 0), at=(0.86 + rng_u.uniform(-0.08, 0.08), S + hh + 0.03 * (k // 3), 0.08 + rng_u.uniform(-0.04, 0.04))))
    oilcan = [lathe("oc", [(0.0, 0.0), (0.05, 0.0), (0.05, 0.08), (0.02, 0.11), (0.006, 0.17), (0.0, 0.17)], 14, at=(-0.96, S, 0.12))]
    under_curls = [_ribbon(rng, (rng.uniform(-0.2, 0.9), S, rng.uniform(-0.2, 0.2)), flat=0.4) for _ in range(9)]
    under_curls += [_chip(rng, (rng.uniform(-1.0, 1.0), S, rng.uniform(-0.22, 0.22))) for _ in range(30)]
    top_y = S + 7 * 0.023
    for _ in range(16):   # fallen through onto the boards and the heap, and on the shelf's front
        x, z = rng_u.uniform(-0.25, 1.1), rng_u.uniform(-0.2, 0.2)
        yy = top_y if z < -0.02 and x > 1.12 - 1.25 else (S + 0.05 if 0.0 < x < 0.6 and z > 0.05 else S)
        under_curls.append(_ribbon(rng_u, (x, yy, z), w=rng_u.uniform(0.014, 0.026), r0=rng_u.uniform(0.008, 0.016), turns=rng_u.uniform(0.8, 1.8), flat=0.45, seg=10))
    metal.export_baked("bench_tools", [(board, "pine_fresh"), (plane, "maple"), (merged("Iron", iron), "steel"), (merged("Square", [stock_sq]), "coffin_wood"),
                                       (mallet, "maple"), (merged("Offcuts", offcuts), "pine_rough"), (merged("Curls", curls), "shaving"),
                                       (merged("Planes", planes), "maple"), (merged("Handles", wood2), "maple"), (merged("Tin", tin), "tin"),
                                       (merged("Nails", nails + oilcan), "japanned"), (merged("Top", top), "bench_oak"), (merged("Shelf", shelf), "pine_worn"),
                                       (merged("Tote", tote), "pine_worn"), (merged("UnderOffcuts", under_off), "pine_fresh"), (merged("UnderHeap", under_heap), "pine_raw"),
                                       (merged("UnderCurls", under_curls), "shaving")] + frame, size=1024, recalc_normals=True, fill=True)


def coffin_bench():
    """A child's coffin glued up on the bench (N.coffin_bench, its own space; #1552, Sean's A on U12: "a coffin or its parts
    ON the bench, as in the target"): a toe-pincher 1.09 m long in planed pine, all six walls on, no lid yet; a handscrew
    on its head's corner, shavings in it. Its middle on the bench's top at BENCH_SHELL."""
    out, h = N.CHILD_HEX, N.CHILD_HEX_H
    box_ = [_base(out, "pine_fresh")] + _walls(out, h, "pine_fresh", plinth=False)
    xh = min(p[0] for p in out)
    jaws, screws = _handscrew((xh, WALL + h + 0.04, max(p[1] for p in out) - 0.07), 0.0, open_=WALL + 0.006, L=0.24, jaw=0.04, screw=0.01)
    rng = random.Random(1553)
    curls = [_ribbon(rng, (rng.uniform(-0.35, 0.4), WALL + 0.001, rng.uniform(-0.06, 0.06)), flat=0.4) for _ in range(6)]
    curls += [_chip(rng, (rng.uniform(-0.4, 0.4), WALL + 0.001, rng.uniform(-0.08, 0.08))) for _ in range(14)]
    metal.export_baked("coffin_bench", box_ + [(merged("Clamps", [jaws, screws]), "maple"), (merged("Curls", curls), "shaving")],
                       size=1024, recalc_normals=True, fill=True)


# === U10 (#1520) ==================================================================================================
def _saw(name, x, top, length=0.6, heel=0.12, toe=0.05, z=0.004, t=0.0012, nuts=None, teeth_line=None, pitch=0.005, depth=0.004, gullet=None):
    """A panel saw hung by its handle (Disston's No. 7, the 1880s joiner's): a steel blade `length` long tapering from the
    heel to the toe, its teeth along +x, hanging down from `top`; a beech handle, closed (a loop round its hand hole),
    over the blade's heel. Returns (blade, handle), the blade's face on the wall plane z.
    (#1552, U12's critic: the saws "flat cut-outs": teeth 4 mm deep at a 5 mm pitch (U10's 3 mm every 24 read as a straight
    edge), the back skewed, a fuller handle with its horns, and three brass saw nuts through the cheek into `nuts`.)"""
    # (#1702: `slab` fans its faces from the outline's middle, so on a 0.6 m blade the notches away from the middle folded
    # over and filled in: the teeth never drew, at any size. The blade is cut to the teeth's root line now, and each tooth
    # is its own small triangle.)
    n = int(length / pitch)
    n += n % 2   # end on a tip
    ys = [top - 0.05 - length * k / n for k in range(n + 1)]
    tip, root = x + heel * 0.5, x + heel * 0.5 - depth
    back = []
    for k in range(9):
        f = 1 - k / 8
        back.append((x - heel * 0.5 + (heel - toe) * f - 0.008 * math.sin(math.pi * f), top - 0.05 - length * f))   # the skew-back
    body = slab(name, [(root, ys[0]), (root, ys[-1])] + back, z, z + t)
    teeth = []
    for k in range(0, n + 1, 2):
        lo, hi = ys[min(k + 1, n)], ys[max(k - 1, 0)]
        tri = [(root, hi), (root, lo), (tip, ys[k])] if k not in (0, n) else ([(root, ys[0]), (root, ys[1]), (tip, ys[0])] if k == 0 else [(root, ys[n - 1]), (root, ys[n]), (tip, ys[n])])
        teeth.append(slab(name + "k", tri, z - 0.0003, z + t + 0.0003))
    if teeth_line is not None:
        # (#1675, U14's critic: "no visible teeth, no shine of steel": the filed tooth line bright, the teeth and a strip
        # along their roots over both faces of the blade, a hair proud of them; #1692: 9 mm didn't show at room light: 16)
        band = max(0.016, depth + 0.006)
        inner = tip - band
        teeth_line.extend(teeth)
        teeth_line.append(slab(name + "t", [(root, ys[0]), (root, ys[-1]), (inner, ys[-1]), (inner, ys[0])], z - 0.0003, z + t + 0.0003))
        if gullet is not None:
            # (#1702, U16's critic: "no teeth visible": a dark line where the set and the filing end, under the bright band,
            # so the tooth line reads as an edge against the grey blade from the room)
            gullet.append(slab(name + "g", [(inner, ys[0]), (inner, ys[-1]), (inner - 0.003, ys[-1]), (inner - 0.003, ys[0])], z - 0.0004, z + t + 0.0004))
        blade = body
    else:
        blade = merged(name, [body] + teeth)
    hx, hy = x, top - 0.02
    s_ = 1.2
    loop = [(hx - 0.045 * s_, hy - 0.06 * s_), (hx + 0.05 * s_, hy - 0.065 * s_), (hx + 0.06 * s_, hy + 0.01 * s_), (hx + 0.035 * s_, hy + 0.065 * s_),
            (hx - 0.03 * s_, hy + 0.06 * s_), (hx - 0.055 * s_, hy + 0.01 * s_), (hx - 0.045 * s_, hy - 0.06 * s_)]
    handle = tube(name + "h", [(px, py, z + 0.012) for px, py in loop], [(0.021, 0.012)] * len(loop), 8, up_hint=(0, 0, 1))
    cheek = slab(name + "c", [(hx - 0.06, hy - 0.1), (hx + 0.065, hy - 0.1), (hx + 0.06, hy - 0.055), (hx - 0.055, hy - 0.055)], z - 0.004, z + 0.024)
    horns = [box(name + "hn", [0.03, 0.04, 0.024], (hx + 0.045 * s_, hy + 0.08 * s_, z + 0.012), bevel=0.01),
             box(name + "hn", [0.028, 0.035, 0.024], (hx - 0.035 * s_, hy + 0.075 * s_, z + 0.012), bevel=0.01)]
    if nuts is not None:
        for dx, dy in ((-0.03, -0.078), (0.02, -0.07), (0.045, -0.088)):
            for zz, ax in ((z + 0.024, 1.0), (z - 0.004, -1.0)):
                nuts.append(moved(lathe("nut", [(0.0, 0.0), (0.008, 0.0), (0.008, 0.002), (0.005, 0.003), (0.0, 0.003)], 10, axis="z"),
                                  0.0 if ax > 0 else 180.0, (0, 1, 0), at=(hx + dx, hy + dy, zz)))
    return blade, merged(name + "H", [handle, cheek] + horns)


def _plane(at, L=0.38, H=0.065, W=0.065, tote=True):
    """A wooden bench plane standing on its sole along x at `at`: a beech stock, a tote, the wedge and its iron."""
    x, y, z = at
    parts = [box("s", [L, H, W], (x, y + H * 0.5, z), bevel=0.007)]
    if tote:
        parts += [box("t1", [0.03, 0.08, 0.024], (x + L * 0.22, y + H + 0.04, z), bevel=0.008), box("t2", [0.07, 0.02, 0.024], (x + L * 0.2, y + H + 0.075, z), bevel=0.008)]
    parts.append(box("w", [0.026, 0.05, 0.03], (x - L * 0.05, y + H + 0.02, z), bevel=0.004))
    iron = box("i", [0.01, 0.06, 0.05], (x - L * 0.05 - 0.02, y + H + 0.02, z), bevel=0.001)
    return merged("p", parts), iron


def tool_rack():
    """His tools hung straight on the wall boards (N.tool_rack, N.TOOL_RACK; #1520, U9's critic: U1's drawn boxes on a dark
    board read "a dark poster"): a pine peg rail and on its pegs two coffin-lid templates, two panel saws, a brace, a
    drawknife, a claw hammer, a try square, a row of firmer chisels in a leather strap under the rail, and on a shelf over
    its east end a jack plane and a smoothing plane. Refs: Disston's, Sargent's and Greenlee's lists of the 1880s; the
    trade's toe-pincher patterns (Habenstein and Lamers). Space: x along the wall, y up from the rail's middle, z out of
    the wall (its face at 0).
    (#1652, U13's critic: the saws "pure black silhouettes, no handles": their blades in `steel` (metal 0.8) mirrored the
    dark wall boards; baked in their own part now (`Blades`, `saw_hung`: a dull grey that takes the room's light).)"""
    L, H, T = N.TOOL_RACK
    rail = box("Rail", [L, H, T], (0, 0, T * 0.5), bevel=0.004)
    pegs, wood, steel, leather, lids, blades = [], [], [], [], [], []

    def peg(x, y=0.0, ln=0.1):
        pegs.append(lathe("p", [(0.0, 0.0), (0.011, 0.0), (0.01, ln - 0.008), (0.014, ln - 0.004), (0.0, ln)], 8, at=(x, y, T), axis="z"))

    # Two lid templates (thin pine patterns of the toe-pincher's outline, a child's and a man's half), hung by a hole.
    for cx, ln, w in ((-0.86, 0.92, 0.27), (-0.58, 0.74, 0.21)):
        hx = [(-0.975, -0.18), (-0.45, -0.29), (0.975, -0.09), (0.975, 0.09), (-0.45, 0.29), (-0.975, 0.18)]
        sx, sz = ln / 1.95, w / 0.58
        outline = [(cx + zz * sz, 0.07 - (xx + 0.975) * sx) for xx, zz in hx]
        lids.append(grained(slab("l", outline, T + 0.002, T + 0.009), (0.0, 1.0, 0.0)))   # (#1547) its grain down its length
        peg(cx, 0.0, 0.05)
    # Two panel saws, a rip and a crosscut.
    # (#1702, U16's critic: "grey steel, no teeth visible": 4 mm teeth are ~1 px from the room. A rip saw's teeth (4.5 ppi)
    # and a crosscut's drawn coarse, 7 and 6 mm deep, their gullets a dark line under the filed band.)
    nuts, teeth, gullets = [], [], []
    for k, cx in enumerate((-0.32, -0.1)):
        bl, hd = _saw("s", cx, 0.03, length=(0.62, 0.55)[k], heel=(0.13, 0.12)[k], nuts=nuts, teeth_line=teeth,
                      pitch=(0.0056, 0.0045)[k], depth=(0.007, 0.006)[k], gullet=gullets)
        blades.append(bl)
        wood.append(hd)
        peg(cx, 0.0, 0.06)
    # A brace (its sweep, a beech head and grip, the chuck), hung by its sweep.
    bx = 0.1
    sweep = [(bx, 0.17, 0.03), (bx, 0.11, 0.03), (bx + 0.1, 0.07, 0.03), (bx + 0.1, -0.12, 0.03), (bx, -0.16, 0.03), (bx, -0.21, 0.03)]
    steel.append(tube("b", sweep, 0.0065, 8))
    steel.append(lathe("ch", [(0.0, 0.0), (0.012, 0.0), (0.014, 0.05), (0.008, 0.06), (0.0, 0.06)], 10, at=(bx, -0.27, 0.03)))
    steel.append(tube("bit", [(bx, -0.27, 0.03), (bx, -0.42, 0.03)], 0.004, 6))
    wood.append(lathe("hd", [(0.0, 0.0), (0.03, 0.005), (0.032, 0.02), (0.02, 0.035), (0.0, 0.04)], 12, at=(bx, 0.17, 0.03)))
    wood.append(tube("gr", [(bx + 0.1, 0.04, 0.03), (bx + 0.1, -0.09, 0.03)], [0.016, 0.019, 0.016][:2], 10))
    peg(bx + 0.05, -0.0, 0.06)
    # A drawknife across two pegs over the rail's top, and the chisels in their strap under it.
    steel.append(slab("dk", [(0.27, 0.035), (0.55, 0.035), (0.53, 0.07), (0.29, 0.07)], T + 0.03, T + 0.034))
    for s_, xx in ((-1, 0.27), (1, 0.55)):
        steel.append(tube("tg", [(xx, 0.05, T + 0.032), (xx + s_ * 0.03, 0.05, T + 0.06)], 0.004, 6))
        wood.append(lathe("dh", [(0.0, 0.0), (0.011, 0.005), (0.014, 0.05), (0.01, 0.1), (0.0, 0.105)], 8, at=(xx + s_ * 0.03, 0.05, T + 0.06), axis="z"))
    peg(0.3, 0.0, 0.07)
    peg(0.52, 0.0, 0.07)
    leather.append(box("st", [0.34, 0.04, 0.008], (0.41, -0.17, 0.006), bevel=0.002))
    for k in range(7):
        cx = 0.27 + k * 0.047
        w = (0.006, 0.01, 0.013, 0.019, 0.025, 0.032, 0.038)[k]
        steel.append(box("cb", [w, 0.17, 0.004], (cx, -0.26, 0.012)))
        wood.append(lathe("chh", [(0.0, 0.0), (0.009, 0.0), (0.013, 0.02), (0.014, 0.08), (0.011, 0.1), (0.0, 0.105)], 8, at=(cx, -0.16, 0.016)))
    # A claw hammer hung by its head on a peg, a try square on the next.
    steel.append(box("hh", [0.12, 0.024, 0.026], (0.68, 0.035, T + 0.04), bevel=0.004))
    wood.append(tube("hs", [(0.68, 0.02, T + 0.04), (0.67, -0.27, T + 0.04)], [0.011, 0.014], 8))
    peg(0.68, 0.0, 0.07)
    wood.append(box("sq", [0.03, 0.2, 0.016], (0.9, -0.08, 0.01), bevel=0.002))
    steel.append(box("sqb", [0.16, 0.036, 0.002], (0.83, 0.0, 0.004)))
    peg(0.9, -0.0, 0.05)
    # A shelf on two brackets over the east end, the planes on it on their sides, toes to the west.
    shelf = [box("sh", [0.62, 0.02, 0.12], (0.66, 0.24, 0.06), bevel=0.003)] + [box("br", [0.02, 0.18, 0.1], (xx, 0.14, 0.05), bevel=0.003) for xx in (0.42, 0.9)]
    pj, ij = _plane((0.56, 0.25, 0.06), L=0.38)
    ps, is_ = _plane((0.86, 0.25, 0.06), L=0.2, H=0.06, W=0.06, tote=False)
    steel += [ij, is_]
    metal.export_baked("tool_rack", [(rail, "pine_raw"), (merged("Pegs", pegs), "turned_wood"), (merged("Shelf", shelf), "pine_raw"),
                                     (merged("Templates", lids), "pine_fresh"), (merged("Wood", wood + [pj, ps]), "maple"),
                                     (merged("Steel", steel), "steel"), (merged("Blades", blades), "saw_hung"), (merged("Teeth", teeth), "saw_teeth"), (merged("Gullets", gullets), "japanned"), (merged("Strap", leather), "leather"),
                                     (merged("Nuts", nuts), "brass")],
                       size=1024, recalc_normals=True, fill=True)


def coffin_carcass():
    """A coffin's carcass on the trestles in the room's middle (N.coffin_carcass; #1520): its bottom and the two sides being
    fitted, the shoulders kerfed and bent round (Wall0, 1, 3, 4), no head or foot yet; a handscrew pulling the sides' foot
    ends in, a bar clamp across the shoulders, a panel saw laid across the head, shavings in it."""
    top = WALL + N.HEX_H
    # (#1552, U12's critic: with no head or foot its open end read "a crate frame" from the room: the head board is on now.)
    box_ = [_base(N.HEX, "pine_fresh")] + [w for i, w in enumerate(_walls(N.HEX, N.HEX_H, "pine_fresh", plinth=False)) if i in N.CARCASS_WALLS]
    xf = max(p[0] for p in N.HEX)
    jaws, screws = _handscrew((xf - 0.04, top + 0.1, 0.0), 90.0, open_=0.18 + 2 * WALL + 0.004, L=0.36, jaw=0.06, screw=0.014)
    x0 = -0.45
    zw = 0.29 + WALL
    # (#1652, U13's critic: the bar clamp read "thin black rails" in `cast_iron`: a deeper bar in dull grey iron (`iron_grey`),
    # its screw cut with a thread (a ring each 4 mm) through a boss on the tail jaw, a turned tommy bar through its end.)
    sy = top - 0.05
    thread = [(0.0, 0.0)] + [((0.0125 if k % 2 else 0.0095), k * 0.004) for k in range(38)] + [(0.0, 37 * 0.004)]
    bar = [box("bar", [0.05, 0.02, 2 * zw + 0.16], (x0, top + 0.03, 0.0), bevel=0.003),
           box("hj", [0.065, 0.16, 0.05], (x0, top - 0.04, -zw - 0.03), bevel=0.006), box("fj", [0.065, 0.14, 0.05], (x0, top - 0.03, zw + 0.03), bevel=0.006),
           lathe("bs", [(0.0, 0.0), (0.022, 0.0), (0.022, 0.03), (0.0, 0.03)], 12, at=(x0, sy, zw + 0.045), axis="z"),
           lathe("sc", thread, 10, at=(x0, sy, zw + 0.06), axis="z"),
           lathe("tb", [(0.0, 0.0), (0.017, 0.0), (0.017, 0.028), (0.0, 0.028)], 12, at=(x0, sy, zw + 0.205), axis="z"),
           tube("hd", [(x0 - 0.085, sy, zw + 0.22), (x0 + 0.085, sy, zw + 0.22)], 0.0065, 8)]
    nuts = []
    bl, hd = _saw("Saw", 0.0, 0.0, length=0.6, heel=0.12, nuts=nuts)
    saw = [moved(moved(p, -90.0, (1, 0, 0)), 72.0, (0, 1, 0), at=(-0.75, top + 0.004, 0.02)) for p in (bl, hd, merged("Nuts", nuts))]
    rng = random.Random(1520)
    curls = [_ribbon(rng, (rng.uniform(-0.5, 0.7), WALL + 0.001, rng.uniform(-0.1, 0.1)), flat=0.4) for _ in range(10)]
    metal.export_baked("coffin_carcass", box_ + [(merged("Clamps", [jaws, screws]), "maple"), (merged("Iron", bar), "iron_grey"),
                                                (merged("Blade", [saw[0]]), "saw_steel"), (merged("SawGrip", [saw[1]]), "maple"), (merged("Nuts", [saw[2]]), "brass"),
                                                (merged("Curls", curls), "shaving")], size=1024, recalc_normals=True, fill=True)


# === U11 (#1540) ==================================================================================================
def _long_curl(rng, at, lying=False):
    """A jack plane's long shaving (#1540): a ribbon 3-4.5 cm wide sprung into a loose spiral 20-40 cm long, lying."""
    return _ribbon(rng, at, w=rng.uniform(0.026, 0.044), r0=rng.uniform(0.012, 0.02), turns=rng.uniform(2.6, 4.2),
                   drift=rng.uniform(0.010, 0.016), flat=rng.uniform(0.55, 0.75) if lying else rng.uniform(0.75, 0.95),
                   tilt=rng.uniform(-15, 15), seg=7)


def _drift_y(x, z, ph):
    """The drift's surface over the floor at (x, z) (N.DRIFT): heaped against its back (-z: the wall, the legs it was
    swept to), its crest a third of the way back, falling steep behind and long to the front, its outline ragged."""
    rx, rz, h = N.DRIFT
    zc = z + 0.35 * rz
    sz = rz * (1.35 if zc > 0 else 0.65)
    a_ = math.atan2(zc / sz, x / rx)
    rad = 1.0 + 0.2 * (0.5 * math.sin(3 * a_ + ph[3]) + 0.3 * math.sin(5 * a_ + ph[4]) + 0.2 * math.sin(11 * a_ + ph[5]))
    d = math.hypot(x / rx, zc / sz) / rad
    y = h * max(0.0, 1.0 - d * d) ** 0.9
    y *= 1.0 + 0.25 * math.sin(x * 9.0 + ph[0]) * math.sin(z * 11.0 + ph[1])   # lumps of a hand's size
    return y, d


def shavings_drift():
    """Plane shavings swept into a drift (N.shavings_drift, N.DRIFT; #1540, U10's critic: "the target's curled shavings
    piled in drifts under the bench and against the legs"): a heap 7-9 cm high banked against its back (-z), curls of every
    size piled loose over a core of trodden ones (`shaving_deep`, their shade), long jack-plane springs over its crest and
    trailing off it, strays round it on the boards."""
    rng = random.Random(1540)
    ph = [rng.uniform(0, 6.28) for _ in range(6)]
    rx, rz, h = N.DRIFT

    def core(u, v):
        x, z = (u - 0.5) * 2.5 * rx, (v - 0.5) * 2.5 * rz
        y, d = _drift_y(x, z, ph)
        return (x, max(-0.014, y - 0.012), z)   # (its skin's thickness stands above it: the skirt well under the boards)
    heap = skin("Core", core, 44, 30, 0.006, smooth=True)
    curls = []
    n = 0
    while n < 230:
        x, z = rng.uniform(-1.15, 1.15) * rx, rng.uniform(-1.15, 1.15) * rz
        y, d = _drift_y(x, z, ph)
        if d > 1.05 or rng.random() > 0.35 + 0.65 * y / h:
            continue
        n += 1
        k_ = rng.choice((0.6, 0.8, 1.0, 1.0, 1.25, 1.6, 2.0))
        curls.append(_ribbon(rng, (x, max(0.0, y - rng.uniform(0.006, 0.02)), z), w=rng.uniform(0.016, 0.03) * k_,
                             r0=rng.uniform(0.009, 0.016) * k_, turns=rng.uniform(1.1, 2.4), flat=rng.uniform(0.6, 0.95),
                             tilt=rng.uniform(-60, 60), seg=7))
    for k in range(7):   # springs over the crest, a few trailing down its front onto the boards
        x = rng.uniform(-0.8, 0.8) * rx
        z = rng.uniform(-0.6, 0.2) * rz if k < 4 else rng.uniform(0.7, 1.2) * rz
        y, d = _drift_y(x, z, ph)
        curls.append(_long_curl(rng, (x, max(0.0, y - 0.008), z), lying=k >= 4))
    strays = []
    for k in range(45):
        a_ = rng.uniform(0, 6.28)
        rr = rng.uniform(1.05, 1.8)
        x, z = math.cos(a_) * rr * rx, math.sin(a_) * rr * rz
        if z < -rz:   # nothing behind it: the wall
            z = -z
        k_ = rng.choice((0.6, 0.8, 1.0, 1.3))
        strays.append(_ribbon(rng, (x, 0.0, z), w=rng.uniform(0.016, 0.03) * k_, r0=rng.uniform(0.009, 0.016) * k_,
                              turns=rng.uniform(1.0, 2.0), flat=rng.uniform(0.35, 0.6), tilt=rng.uniform(-12, 12), seg=7))
    # (#1552) the fine layer: chips over the drift's skirt and in front of it, a pale dust where it was swept from.
    def spot(r_):
        while True:
            x, z = r_.uniform(-1.6, 1.6) * rx, r_.uniform(-0.9, 2.0) * rz
            y, d = _drift_y(x, z, ph)
            if 0.55 < d < 1.9:
                return x, z
    fine = _fine("Fine", rng, 110, spot, dust=((0.36, 0.13, (0.0, 0.34)), (0.18, 0.1, (-0.3, 0.42))),
                 y_at=lambda x, z: max(0.0, _drift_y(x, z, ph)[0] - 0.004))
    del fine   # (#1675: "confetti": drawn for the rng, left out)
    metal.export_baked("shavings_drift", [(heap, "shaving_deep"), (merged("Curls", curls), "shaving"), (merged("Strays", strays), "shaving")],
                       size=1024, recalc_normals=True, fill=True)


def saw_horse():
    """A saw horse with a coffin board on it being ripped (N.saw_horse, N.SAW_HORSE, N.RIP_BOARD; #1540, U10's critic: "walls
    bare, the floor between props clean"): a joiner's horse (a beam on four legs splayed both ways, gussets nailed over
    their heads, a stretcher between each pair), a pine board laid along it overhanging both ends, a rip kerf run in from
    its +x end and the rip saw standing in it, handle up; the sawdust under the kerf, the strip already ripped off on the
    floor."""
    L, H, Wd = N.SAW_HORSE
    bL, bW, bT = N.RIP_BOARD
    beam = box("Beam", [L, 0.09, 0.1], (0.0, H - 0.045, 0.0), bevel=0.006)
    legs = []
    for sx in (-1, 1):
        for sz in (-1, 1):
            lg = box("l", [0.06, H + 0.04, 0.045], (0, 0, 0), bevel=0.004)
            lg = moved(lg, -sz * 14.0, (1, 0, 0))         # splayed out across the beam (its foot out, its head in)
            lg = moved(lg, sx * 8.0, (0, 0, 1))           # and out along it
            v = np.asarray(lg.verts)
            legs.append(moved(lg, 0.0, (0, 1, 0), at=(sx * (L * 0.5 - 0.12) - v[:, 0].mean() + sx * 0.04, -v[:, 1].min(),
                                                         sz * Wd * 0.25 - v[:, 2].mean())))
        legs.append(box("g", [0.16, 0.12, 0.018], (sx * (L * 0.5 - 0.1), H - 0.11, 0.08), bevel=0.003))   # gussets
        legs.append(box("g", [0.16, 0.12, 0.018], (sx * (L * 0.5 - 0.1), H - 0.11, -0.08), bevel=0.003))
        legs.append(box("s", [0.022, 0.07, Wd * 0.7], (sx * (L * 0.5 - 0.06), 0.2, 0.0), bevel=0.003))     # stretchers
    # the board: along the beam, a kerf 1.5 mm wide run 0.5 m in from its +x end, a third of its width from its front
    kz = bW * 0.5 - 0.07   # a 7 cm strip off its +z edge (clear of the beam's side)
    kx0 = bL * 0.5 - 0.5
    y0 = H
    main = box("b", [bL - 0.0, bT, bW - (bW * 0.5 - kz) - 0.001], (0.0, y0 + bT * 0.5, (kz - 0.001 - bW * 0.5) * 0.5), bevel=0.002)
    tail = box("t", [kx0 + bL * 0.5, bT, bW * 0.5 - kz - 0.001], (-(bL * 0.5) + (kx0 + bL * 0.5) * 0.5, y0 + bT * 0.5, (kz + 0.001 + bW * 0.5) * 0.5), bevel=0.002)
    split = box("s", [bL * 0.5 - kx0, bT, bW * 0.5 - kz - 0.001], (kx0 + (bL * 0.5 - kx0) * 0.5, y0 + bT * 0.5 + 0.002, (kz + 0.002 + bW * 0.5) * 0.5), bevel=0.002)
    board = merged("Board", [main, tail, split])
    # the saw in the kerf, its teeth down at 50 degrees, handle up and toward +x (the sawyer's side)
    # (_saw hangs it from its handle at y 0, the blade down, teeth on +x: turned -50 about z its teeth face down and its
    # toe runs down to -x under the board; the blade's point 40% down its length at the kerf's end on the board's top)
    sl = 0.66
    nuts = []
    bl, hd = _saw("Saw", 0.0, 0.0, length=sl, heel=0.13, toe=0.055, z=-0.0006, nuts=nuts)
    a_ = math.radians(-50.0)
    py = -0.05 - 0.4 * sl
    px_, py_ = -py * math.sin(a_), py * math.cos(a_)
    saw = [moved(p_, -50.0, (0, 0, 1), at=(kx0 + 0.02 - px_, y0 + bT - py_, kz)) for p_ in (bl, hd, merged("Nuts", nuts))]
    dust = _lobe("Dust", 0.16, 0.12, 0.022, 7, at=(kx0 + 0.1, kz + 0.02))
    strip = moved(box("Strip", [1.05, bT, 0.06], (0, bT * 0.5, 0), bevel=0.002), 12.0, (0, 1, 0), at=(-0.1, 0.0, Wd * 0.5 + 0.12))
    metal.export_baked("saw_horse", [(beam, "pine_worn"), (merged("Legs", legs), "pine_worn_y"), (board, "pine_fresh"),
                                     (merged("Blade", [saw[0]]), "saw_steel"), (merged("Grip", [saw[1]]), "maple"), (merged("Nuts", [saw[2]]), "brass"),
                                     (dust, "sawdust_dry"), (strip, "pine_fresh")], size=1024, recalc_normals=True)


def broom():
    """A sewn broom leant on the wall (N.broom, N.BROOM; #1540): the 1880s factory broom (broomcorn sewn flat in five
    rows of twine, a wire wrap at its neck, on a turned handle), its foot out from the wall, the handle's top against it
    (-z); its foot worn on the slant."""
    Lh, lean = N.BROOM
    rng = random.Random(1542)
    straws = []
    for k in range(70):
        s_ = (k / 69.0 - 0.5)
        top_x, foot_x = s_ * 0.07, s_ * 0.30 + rng.uniform(-0.006, 0.006)
        zf = rng.uniform(-0.03, 0.03)
        foot_y = 0.012 * (1 + s_)  # worn on the slant
        straws.append(tube("st", [(top_x, 0.43, zf * 0.4), (top_x * 0.6 + foot_x * 0.4, 0.26, zf * 0.8), (foot_x, foot_y, zf)], 0.0032, 5))
    twine = [box("tw", [0.08 + 0.23 * (0.43 - y_) / 0.43, 0.008, 0.05], (0.0, y_, 0.0), bevel=0.003) for y_ in (0.2, 0.25, 0.3, 0.35)]
    wire = [lathe("w", [(0.0, 0.0), (0.03, 0.0), (0.03, 0.05), (0.0, 0.05)], 12, at=(0.0, 0.41, 0.0))]
    handle = [tube("h", [(0.0, 0.43, 0.0), (0.0, 0.43 + Lh, 0.0)], 0.0135, 10)]
    out = []
    for name, ps, fin in (("Straws", straws, "broomcorn"), ("Twine", twine, "hemp"), ("Wire", wire, "sheet_iron"), ("Handle", handle, "maple_y")):
        p_ = merged(name, ps)
        p_ = moved(p_, -lean, (1, 0, 0))   # its top back to the wall (-z)
        out.append((p_, fin))
    allv = np.concatenate([np.asarray(p_.verts) for p_, _ in out])
    dz = -N.BROOM_BOX[2] * 0.5 + 0.01 - allv[:, 2].min()
    out = [(moved(p_, 0.0, (0, 1, 0), at=(0.0, -allv[:, 1].min(), dz)), f) for p_, f in out]
    metal.export_baked("broom", out, size=512, recalc_normals=True)


# === U12 (#1547) ==================================================================================================
def floor_litter():
    """What lies on the workroom's floor between the stations (N.floor_litter, N.LITTER; #1547, U11's critic: "spread thin,
    the floor between them clean"): a trail of shavings carried and kicked from one work to the next, a coffin board
    dropped across it, the wedge offcuts a toe-pincher's tapered sides leave, short ends and a few nails. Along x, its
    middle at 0.
    (#1552, U12's critic: "a straight strip", "pasta, all one size", offcuts "paper cards": the trail bends and breaks into
    kicked clumps with bare boards between, curls of every size down to chips and a sawdust-fine layer, the offcuts
    rough-sawn and heart pine, 28 mm, their edges eased.)"""
    L, Wd = N.LITTER
    rng = random.Random(1552)
    curls, offcuts, nails = [], [], []
    bL, bW = N.LITTER_BOARD
    board = grained(box("b", [bL, 0.022, bW], (0, 0, 0), bevel=0.004))
    board = moved(board, 7.0, (0, 1, 0), at=(0.12, 0.011, Wd * 0.36), name="Board")

    def y_at(x, z):   # on the dropped board where it lies (else in it: dark squares in the first bake), else the floor
        return 0.022 if abs(x - 0.12) < bL * 0.5 + 0.2 and abs(z - Wd * 0.36) < bW * 0.5 + 0.2 else 0.0

    def path(t):      # the trail's line: an S bending a third of a metre off straight
        return 0.17 * math.sin(t * 2.2 + 0.4) - 0.08 * t
    # clumps where it was kicked and dropped, bare boards between; thinner toward its ends
    # (#1652, U13's critic: "a path of offcut sticks across open floor": the shavings heaped at its two ends, against the
    # legs of the works it runs between, its middle only a few kicked clumps and strays; fewer offcuts, ends and nails.)
    clumps = [(-0.95, 1.5), (-0.8, 1.1), (-0.45, 0.35), (-0.05, 0.45), (0.4, 0.3), (0.8, 1.1), (0.95, 1.5)]
    for tc, wt in clumps:
        n = int(22 * wt)
        for _ in range(n):
            t = tc + rng.gauss(0.0, 0.06)
            x = t * L * 0.5
            z = path(t) + rng.gauss(0.0, Wd * 0.12 * (0.7 + wt * 0.5))
            sz = rng.choice((0.45, 0.6, 0.8, 1.0, 1.0, 1.3, 1.7))
            heap = 0.014 * max(0.0, wt - 1.0) * math.exp(-((t - tc) / 0.06) ** 2) * rng.random()   # (#1652) the end heaps piled up
            curls.append(_ribbon(rng, (x, y_at(x, z) + heap, z), w=rng.uniform(0.014, 0.03) * sz, r0=rng.uniform(0.008, 0.016) * sz,
                                 turns=rng.uniform(0.6, 1.9), flat=rng.uniform(0.2, 0.5), tilt=rng.uniform(-14, 14), seg=7))
    for _ in range(12):   # strays along it
        t = rng.uniform(-1.0, 1.0)
        x, z = t * L * 0.5, path(t) + rng.gauss(0.0, Wd * 0.35)
        curls.append(_ribbon(rng, (x, y_at(x, z), z), w=rng.uniform(0.012, 0.03), r0=rng.uniform(0.007, 0.015), turns=rng.uniform(0.6, 1.6),
                             flat=rng.uniform(0.2, 0.45), seg=7))
    for k in range(5):
        t = rng.choice(clumps)[0]
        curls.append(_long_curl(rng, (t * L * 0.5 + rng.uniform(-0.1, 0.1), 0.0, path(t) + rng.gauss(0.0, 0.06)), lying=True))

    def spot(r_):
        t = r_.choices([c[0] for c in clumps], [c[1] for c in clumps])[0] + r_.gauss(0.0, 0.12)   # (#1652: by each clump's weight)
        return t * L * 0.5, path(t) + r_.gauss(0.0, Wd * 0.2)
    fine = _fine("Fine", rng, 160, spot, y_at=y_at,  # (#1675: "confetti": drawn for the rng (the offcuts after it), left out)
        dust=tuple((0.14 + 0.1 * wt, 0.09 + 0.05 * wt, (tc * L * 0.5, path(tc))) for tc, wt in clumps if wt >= 0.7))
    for k in range(2):   # the shoulders' tapered offcuts: long thin wedges of the side boards, 28 mm
        ln, wa = rng.uniform(0.3, 0.55), rng.uniform(0.05, 0.09)
        wedge = grained(slab("w", [(0.0, 0.0), (ln, 0.0), (ln, wa), (0.0, 0.01)], -0.014, 0.014, bevel=0.003))
        wedge = moved(wedge, 90.0, (1, 0, 0))
        t = rng.choice((-0.88, 0.86)) + rng.gauss(0.0, 0.05)   # (#1652: in the heaps at its ends, not along it)
        x, z = t * L * 0.5, path(t) + rng.gauss(-0.06, 0.1)
        offcuts.append(moved(wedge, rng.uniform(0, 360), (0, 1, 0), at=(x, 0.014 + y_at(x, z), z)))
    ends = []
    for k in range(2):   # short ends cut off the boards, rough-sawn
        t = rng.choice((-0.9, 0.9)) + rng.gauss(0.0, 0.05)
        x, z = t * L * 0.5, path(t) + rng.gauss(-0.04, 0.12)
        ends.append(moved(grained(box("o", [rng.uniform(0.08, 0.24), 0.028, rng.uniform(0.15, 0.28)], (0, 0, 0), bevel=0.005)), rng.uniform(0, 180), (0, 1, 0),
                          at=(x, 0.014 + y_at(x, z), z)))
    for k in range(5):
        t = rng.uniform(-0.8, 0.8)
        nails.append(moved(box("n", [0.05, 0.004, 0.004], (0, 0.002, 0)), rng.uniform(0, 360), (0, 1, 0), at=(t * L * 0.5, 0.0, path(t) + rng.gauss(0.0, 0.12))))
    metal.export_baked("floor_litter", [(board, "pine_heart"), (merged("Curls", curls), "shaving"), (merged("Offcuts", offcuts), "pine_heart"),
                                        (merged("Ends", ends), "pine_rough"), (merged("Nails", nails), "cast_iron")],
                       size=1024, recalc_normals=True, fill=True)


# === The parlour's wall: the hair wreath and the mirror in crape (#1709) =============================================
def _frame(name, w, h, rail, depth, slip=0.012):
    """A moulded picture frame in prop space (x across, y up, its back on z 0): four rails, a gilt slip inside."""
    rails = [box("t", [w, rail, depth], (0, h * 0.5 - rail * 0.5, depth * 0.5), bevel=0.006),
             box("b", [w, rail, depth], (0, -h * 0.5 + rail * 0.5, depth * 0.5), bevel=0.006),
             box("l", [rail, h - 2 * rail, depth], (-w * 0.5 + rail * 0.5, 0, depth * 0.5), bevel=0.006),
             box("r", [rail, h - 2 * rail, depth], (w * 0.5 - rail * 0.5, 0, depth * 0.5), bevel=0.006)]
    iw, ih = w - 2 * rail, h - 2 * rail
    gilt = [box("s", [iw, slip, 0.01], (0, ih * 0.5 - slip * 0.5, depth - 0.006)), box("s", [iw, slip, 0.01], (0, -ih * 0.5 + slip * 0.5, depth - 0.006)),
            box("s", [slip, ih - 2 * slip, 0.01], (-iw * 0.5 + slip * 0.5, 0, depth - 0.006)), box("s", [slip, ih - 2 * slip, 0.01], (iw * 0.5 - slip * 0.5, 0, depth - 0.006))]
    return (merged(name, rails), "coffin_wood"), (merged(name + "Slip", gilt), "brass_old")


def hair_wreath():
    """The hair wreath under glass (#1181; U17's critic: "a red square"): a deep walnut shadow box, a gilt slip, a cream
    silk ground, and on it the wreath as the mourning workers made it: a horseshoe open at the top, of loops of a family's
    hair worked over wire (each loop a petal), mid brown, with five flowers of fairer hair and a bow at its foot."""
    W = N.WREATH_W
    frame, slip = _frame("Frame", W, W, 0.06, 0.07)
    # (#1721, U18's critic: "the palette inverted: a light frame and a white mat with a dark wreath; the reference a dark
    # frame and dark ground with a pale wreath": the mourning frame ebonised, the ground black velvet, the hair fair.)
    frame = (frame[0], "ebonised")
    ground = (box("Ground", [W - 0.1, W - 0.1, 0.006], (0, 0, 0.012)), "velvet_black")
    rng = random.Random(1709)
    loops, flowers = [], []
    R = 0.17
    for k in range(64):
        a = math.radians(115 + k * (310 / 63))   # from beside the top gap round the bottom to the other side
        for ring, out in ((R - 0.022, -1), (R, 1), (R + 0.022, 1)):
            ln = rng.uniform(0.026, 0.036)
            wd = rng.uniform(0.008, 0.012)
            tilt = a + out * rng.uniform(0.3, 0.9) * (1 if k % 2 else -1)
            cx, cy = math.cos(a) * ring, math.sin(a) * ring
            pts = []
            for j in range(11):
                t = j / 10 * 2 * math.pi
                u, v = (1 - math.cos(t)) * 0.5 * ln, math.sin(t) * wd * 0.5
                pts.append((cx + math.cos(tilt) * u - math.sin(tilt) * v, cy + math.sin(tilt) * u + math.cos(tilt) * v, 0.03 + 0.008 * math.sin(t * 0.5)))
            loops.append(tube("l", pts, [0.0024] * len(pts), 5))
    for a in (150, 205, 270, 335, 30):
        fx, fy = math.cos(math.radians(a)) * R, math.sin(math.radians(a)) * R
        for p_ in range(7):
            t0 = p_ / 7 * 2 * math.pi
            pts = [(fx + math.cos(t0 + d * 0.5) * 0.028 * math.sin(d * math.pi / 2), fy + math.sin(t0 + d * 0.5) * 0.028 * math.sin(d * math.pi / 2), 0.042 + 0.006 * math.sin(d * math.pi / 2))
                   for d in np.linspace(0, 2, 9)]
            flowers.append(tube("f", pts, [0.0028] * len(pts), 5))
        flowers.append(blob("c", (fx, fy, 0.046), (0.01, 0.01, 0.006), rings=3, sides=6))
    for s_ in (-1, 1):   # the bow at its foot
        pts = [(0, -R, 0.045), (s_ * 0.03, -R + 0.02, 0.048), (s_ * 0.05, -R, 0.046), (s_ * 0.03, -R - 0.016, 0.046), (0, -R, 0.045)]
        flowers.append(tube("bow", pts, [0.004] * 5, 6))
        flowers.append(tube("end", [(0, -R, 0.045), (s_ * 0.02, -R - 0.05, 0.044), (s_ * 0.03, -R - 0.09, 0.043)], [0.0035] * 3, 6))
    metal.export_baked("hair_wreath", [frame, slip, ground, (merged("Wreath", loops), "hair_fair"), (merged("Flowers", flowers), "hair_flaxen")],
                       size=1024, recalc_normals=True, fill=True)


def crape_mirror():
    """A parlour glass draped in crape (#1709; the period's custom, the house's mirrors covered while the dead lay in it):
    a walnut frame with a gilt slip, black crepe brought over its top and swagged across the glass, its two tails falling
    down the sides past the frame's foot, gathered at the corners in rosettes."""
    w, h = N.MIRROR_W, N.MIRROR_H
    frame, slip = _frame("Frame", w, h, 0.07, 0.035)
    top = h * 0.5
    zf = 0.045
    rng = random.Random(1710)
    ph = [rng.uniform(0, 6.28) for _ in range(4)]

    def over(u, v):   # over the top rail from behind, down its face
        x = -w * 0.5 - 0.01 + u * (w + 0.02)
        a = v * math.pi * 0.5
        return (x, top - 0.01 + math.sin(a) * 0.022 + 0.004 * math.sin(u * 23 + ph[0]), 0.004 + (zf - 0.004) * (1 - math.cos(a)) + 0.0)

    def swag(u, v):   # swagged across the glass: deepest in the middle, folds gathered to the corners
        x = (-w * 0.5 + 0.03 + u * (w - 0.06))
        sag = 0.05 + 0.15 * math.sin(math.pi * u)
        fold = math.sin(u * 9 * math.pi + ph[1]) ** 2 * (0.004 + 0.014 * v)
        return (x, top - 0.01 - v * sag + 0.008 * math.sin(u * 17 + ph[2]) * v, zf + fold + 0.004 * v)

    def tail(s_):
        def f(u, v):
            spread = 0.09 + 0.05 * v
            x = s_ * (w * 0.5 - 0.035) + (u - 0.5) * spread
            fold = math.sin(u * 4 * math.pi + v * 2 + ph[3]) * (0.004 + 0.01 * v)
            return (x, top - 0.02 - v * (h + 0.14) - 0.02 * math.sin(u * math.pi) * v, zf + 0.008 + fold)
        return f

    crape = [skin("over", over, 40, 3, 0.0018), skin("swag", swag, 60, 8, 0.0018), skin("tl", tail(-1), 10, 16, 0.0018), skin("tr", tail(1), 10, 16, 0.0018)]
    roses = [blob("rose", (s_ * (w * 0.5 - 0.035), top - 0.025, zf + 0.025), (0.045, 0.045, 0.022), rings=5, sides=12, noise=0.35, seed=k)
             for k, s_ in enumerate((-1, 1))]
    metal.export_baked("crape_mirror", [frame, slip, (merged("Crape", crape), "crepe"), (merged("Rosettes", roses), "crepe")],
                       size=1024, recalc_normals=True)


# === U22 (#1794): the showroom selling, the viewing room in grief ================================================
def _pleated(name, x0, x1, top, bottom, z0, amp, folds, seed, flare=0.0, nu=None, nv=14, sway=0.0):
    """A hanging panel from x0 to x1 (its top at `top`, its hem at `bottom`), pleated in `folds` deep folds `amp` deep
    round z0 (never behind z0 - amp), the folds a little irregular, the hem's folds deeper by `flare`."""
    rng = random.Random(seed)
    ph = [rng.uniform(-0.25, 0.25) for _ in range(folds + 2)]
    nu = nu or folds * 8

    def f(u, v):
        k = u * folds
        i = int(min(folds, k))
        a = amp * (1.0 + flare * v * v) * (0.85 + 0.3 * abs(ph[i]))
        z = z0 + a * math.sin((k + ph[i] * 0.3) * 2 * math.pi)
        y = top - v * (top - bottom) - (0.006 * math.sin(k * math.pi * 2 + 1.3) * v if v > 0.95 else 0.0)
        x = x0 + u * (x1 - x0) + sway * v * v * math.sin(u * math.pi)
        return (x, y, z)
    return skin(name, f, nu, nv, 0.004)


def drapes():
    """Window drapes (N.DRAPES, N.DRAPE_OVER, N.DRAPE_OFF), every kind in one model, its parts named by the kit's id: the
    walnut pole on two brackets and its finials (_Pole); the cloth (_Cloth): drawn closed but for a hand's gap in heavy
    black wool, a crepe valance over its top (_Crepe); or tied back to either side in green wool rep (the folds fanned
    from the pole to the tie and flaring under it) with gold cords and tassels (_Ties) and a black holland roller blind
    a third down the window (_Blind)."""
    parts = []
    off = N.DRAPE_OFF
    for id_, (W, drop, tied, ww, wh) in N.DRAPES.items():
        rng = random.Random(len(id_) * 31)
        pole = [tube("p", [(-W * 0.5 - 0.04, 0.0, off), (W * 0.5 + 0.04, 0.0, off)], 0.017, 12)]
        for s_ in (-1, 1):
            pole.append(lathe("f", [(0.0, -0.02), (0.022, -0.012), (0.03, 0.0), (0.024, 0.02), (0.0, 0.034)], 12, at=(s_ * (W * 0.5 + 0.06), 0.0, off), axis="x"))
            pole.append(box("b", [0.03, 0.03, off + 0.02], (s_ * (W * 0.5 - 0.06), 0.0, (off + 0.02) * 0.5), bevel=0.006))
            pole.append(box("r", [0.07, 0.09, 0.012], (s_ * (W * 0.5 - 0.06), 0.0, 0.006), bevel=0.003))
        for k in range(14 if W > 1.5 else 9):   # the rings on the pole
            x = (-W * 0.5 + 0.03) + k * (W - 0.06) / (13 if W > 1.5 else 8)
            pole.append(tube("ring", [(x, 0.026 * math.cos(t), off + 0.026 * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 9)], 0.004, 5, caps=(False, False)))
        parts.append((merged(id_ + "_Pole", pole), "turned_wood"))
        top, hem = -0.03, -drop
        if not tied:
            gap = 0.05
            cloth = [_pleated("l", -W * 0.5 + 0.02, -gap * 0.5, top, hem, off, 0.032, 11 if W > 1.5 else 7, rng.randrange(999), flare=0.5),
                     _pleated("r", gap * 0.5, W * 0.5 - 0.02, top, hem, off, 0.032, 11 if W > 1.5 else 7, rng.randrange(999), flare=0.5)]
            parts.append((merged(id_ + "_Cloth", cloth), "drape_black"))
            ph = rng.uniform(0, 6.28)

            def val(u, v, W=W, ph=ph):   # the crepe valance: swagged across, deepest in each half's middle
                x = -W * 0.5 - 0.03 + u * (W + 0.06)
                sag = 0.12 + 0.1 * abs(math.sin(math.pi * u * 2))
                fold = math.sin(u * 22 * math.pi + ph) ** 2 * (0.004 + 0.012 * v)
                return (x, 0.04 - v * sag, off + 0.05 + fold)
            crepe = [skin("v", val, 90, 6, 0.002)]
            crepe += [blob("rose", (s_ * (W * 0.5 + 0.0), 0.0, off + 0.07), (0.05, 0.05, 0.025), rings=5, sides=12, noise=0.35, seed=k) for k, s_ in enumerate((-1, 1))]
            for s_ in (-1, 1):   # its tails down the drapes' outer edges
                crepe.append(skin("t", lambda u, v, s_=s_: (s_ * (W * 0.5 - 0.02 - u * 0.08), -0.02 - v * 0.55, off + 0.065 + 0.008 * math.sin(u * 9 + v * 3)), 6, 10, 0.002))
            parts.append((merged(id_ + "_Crepe", crepe), "crepe"))
            continue
        # Tied back: each panel fans from its share of the pole to the tie at the window's sill height and flares below.
        y_tie = -(N.DRAPE_OVER + wh * 0.62)
        cloth, ties = [], []
        for s_ in (-1, 1):
            outer = s_ * (W * 0.5 - 0.02)
            wt = W * 0.3   # each panel's share of the pole

            def panel(u, v, s_=s_, outer=outer, wt=wt):
                y = top + v * (hem - top)
                t = (top - y) / (top - y_tie)   # 0 at the pole, 1 at the tie
                if t <= 1.0:
                    w = wt + (0.11 - wt) * (math.sin(t * math.pi * 0.5) ** 1.4)
                    a = 0.018 + 0.05 * (1 - w / wt)
                else:
                    tb = (y_tie - y) / (y_tie - hem)
                    w = 0.11 + 0.17 * tb ** 0.8
                    a = 0.06 - 0.025 * tb
                xe = outer - s_ * (0.0 if t <= 1.0 else 0.0)
                x = xe - s_ * u * w
                k = u * 7
                z = off - 0.012 + a * (0.6 + 0.4 * math.sin(k * 2 * math.pi + s_))
                return (x, y, max(0.012, z))
            cloth.append(skin("p", panel, 56, 28, 0.004))
            xc = outer - s_ * 0.055
            loop = [(xc + 0.085 * math.cos(t), y_tie + 0.012 * math.sin(t * 2), off + 0.0 + 0.085 * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 17)]
            ties.append(tube("cord", loop, 0.006, 6, caps=(False, False)))
            ties.append(tube("cord", [(xc - s_ * 0.06, y_tie, off + 0.07), (xc - s_ * 0.07, y_tie - 0.08, off + 0.09)], 0.005, 6))
            ties.append(lathe("tassel", [(0.006, 0.0), (0.016, -0.02), (0.022, -0.06), (0.026, -0.1), (0.0, -0.105)], 10, at=(xc - s_ * 0.07, y_tie - 0.08, off + 0.09)))
            ties.append(box("hook", [0.02, 0.02, 0.03], (outer + s_ * 0.0, y_tie, 0.015), bevel=0.004))
        parts.append((merged(id_ + "_Cloth", cloth), "drape_green"))
        parts.append((merged(id_ + "_Ties", ties), "cord_gold"))
        # The blind: on a roller just under the pole, over the window's casing, a third down the glass; a slat in its hem and
        # a ring pull on a cord.
        y_r = -N.DRAPE_OVER + 0.06
        y_b = -N.DRAPE_OVER - wh * N.BLIND_DOWN
        bw = ww + 0.06
        blind = [tube("roller", [(-bw * 0.5 - 0.01, y_r, 0.055), (bw * 0.5 + 0.01, y_r, 0.055)], 0.02, 10),
                 skin("sheet", lambda u, v, bw=bw: (-bw * 0.5 + u * bw, y_r - 0.02 - v * (y_r - 0.02 - y_b), 0.04 + 0.002 * math.sin(u * 30) * v), 30, 8, 0.0015, smooth=False),
                 box("slat", [bw - 0.02, 0.02, 0.012], (0.0, y_b - 0.008, 0.04), bevel=0.003),
                 tube("pull", [(0.0, y_b - 0.018, 0.045), (0.0, y_b - 0.09, 0.046)], 0.0015, 4),
                 tube("ring", [(0.018 * math.cos(t), y_b - 0.11 + 0.018 * math.sin(t), 0.046) for t in np.linspace(0, 2 * math.pi, 11)], 0.0025, 5, caps=(False, False))]
        parts.append((merged(id_ + "_Blind", blind), "holland_black"))
    metal.export_baked("drapes", parts, size=2048, recalc_normals=True)


def crepe_swag():
    """Black crepe over the viewing room's door (N.crepe_swag, N.SWAG_W): a pine batten, the crepe swagged across in two
    loops from it, a rosette at each corner and over the middle, two tails falling down the casing's sides."""
    W = N.SWAG_W
    rng = random.Random(1794)
    ph = [rng.uniform(0, 6.28) for _ in range(4)]
    bat = box("Batten", [W, 0.04, 0.02], (0, 0, 0.01), bevel=0.003)

    def swag(u, v):
        x = -W * 0.5 + u * W
        sag = 0.04 + 0.16 * abs(math.sin(math.pi * u * 2))
        fold = math.sin(u * 26 * math.pi + ph[0]) ** 2 * (0.004 + 0.016 * v)
        return (x, 0.015 - v * sag + 0.006 * math.sin(u * 17 + ph[1]) * v, 0.022 + fold + 0.006 * v)

    def tail(s_):
        def f(u, v):
            spread = 0.1 + 0.06 * v
            x = s_ * (W * 0.5 - 0.06) + (u - 0.5) * spread
            fold = math.sin(u * 4 * math.pi + v * 2 + ph[2]) * (0.004 + 0.012 * v)
            return (x, -0.03 - v * 0.62, 0.03 + fold)
        return f
    crepe = [skin("swag", swag, 90, 8, 0.002), skin("tl", tail(-1), 10, 18, 0.002), skin("tr", tail(1), 10, 18, 0.002)]
    roses = [blob("rose", (x, -0.005, 0.05), (0.05, 0.05, 0.026), rings=5, sides=12, noise=0.35, seed=k) for k, x in enumerate((-W * 0.5 + 0.06, 0.0, W * 0.5 - 0.06))]
    metal.export_baked("crepe_swag", [(bat, "pine_raw"), (merged("Crepe", crepe), "crepe"), (merged("Rosettes", roses), "crepe")],
                       size=1024, recalc_normals=True)


def funeral_wreath():
    """A funeral wreath (N.funeral_wreath, N.FUNERAL_WREATH): a ring of cedar sprays and ivy leaves, white everlastings and
    lily trumpets worked into its face, a black crepe bow with long tails at its foot, hung by a cord from its nail (the
    prop's origin, at its top)."""
    R = N.FUNERAL_WREATH * 0.5
    rc = R - 0.06   # the ring's middle
    cy = -0.05 - R   # its centre, under the nail and cord
    rng = random.Random(4711)
    leaves = []
    for k in range(300):
        a = rng.uniform(0, 2 * math.pi)
        rr = rc + rng.uniform(-0.055, 0.055)
        zz = 0.035 + 0.03 * math.cos((rr - rc) / 0.06 * math.pi * 0.5) + rng.uniform(-0.01, 0.01)
        lf = blob("l", (0, 0, 0), (rng.uniform(0.018, 0.03), 0.004, rng.uniform(0.008, 0.013)), rings=3, sides=6)
        lf = moved(lf, rng.uniform(0, 360), (0, 0, 1))
        lf = moved(lf, math.degrees(a) + rng.uniform(-40, 40), (0, 1, 0) if False else (0, 0, 1))
        leaves.append(moved(moved(lf, rng.uniform(55, 90), (1, 0, 0)), 0, (0, 0, 1), at=(math.cos(a) * rr, cy + math.sin(a) * rr, zz)))
    flowers = []
    for k in range(22):
        a = math.radians(-90 + (k - 10.5) * 11 + rng.uniform(-4, 4)) if k < 16 else rng.uniform(0, 2 * math.pi)
        rr = rc + rng.uniform(-0.03, 0.03)
        p = (math.cos(a) * rr, cy + math.sin(a) * rr, 0.07)
        if k % 3 == 0:   # a lily's trumpet, open toward the room
            flowers.append(lathe("lily", [(0.003, 0.0), (0.008, 0.02), (0.02, 0.045), (0.032, 0.055), (0.0, 0.05)], 8, at=p, axis="z"))
        else:            # an everlasting's round head
            flowers.append(blob("e", p, (0.018, 0.018, 0.012), rings=4, sides=10, noise=0.25, seed=k))
    bow = []
    by = cy - rc
    for s_ in (-1, 1):
        bow.append(tube("loop", [(0, by, 0.09), (s_ * 0.05, by + 0.035, 0.1), (s_ * 0.09, by + 0.005, 0.095), (s_ * 0.05, by - 0.025, 0.095), (0, by, 0.09)], [(0.022, 0.006)] * 5, 8))
        bow.append(skin("tail", lambda u, v, s_=s_: (s_ * (0.015 + v * 0.07) + (u - 0.5) * 0.045, by - 0.01 - v * 0.3, 0.085 + 0.01 * math.sin(v * 5 + s_)), 4, 12, 0.002))
    bow.append(blob("knot", (0, by, 0.095), (0.022, 0.02, 0.014), rings=4, sides=8))
    cord = [tube("c", [(0, 0.0, 0.006), (-0.04, cy + rc + 0.02, 0.03)], 0.002, 4), tube("c", [(0, 0.0, 0.006), (0.04, cy + rc + 0.02, 0.03)], 0.002, 4)]
    core = tube("core", [(math.cos(t) * rc, cy + math.sin(t) * rc, 0.03) for t in np.linspace(0, 2 * math.pi, 33)], 0.04, 10, caps=(False, False))
    metal.export_baked("funeral_wreath", [(merged("Leaves", leaves + [core]), "evergreen"), (merged("Flowers", flowers), "petal_white"),
                                          (merged("Bow", bow + cord), "crepe")], size=1024, recalc_normals=True)


def candle_stand():
    """A floor candlestick (N.candle_stand, N.CANDLE_STAND): three scrolled feet, a turned ebonised column, a brass drip pan
    and pricket, and a white wax candle burnt a little, wax run down its side; the flame is the dressing's."""
    h, c = N.CANDLE_STAND["h"], N.CANDLE_STAND["candle"]
    col = [lathe("col", [(0.05, 0.07), (0.062, 0.1), (0.05, 0.13), (0.032, 0.17), (0.026, 0.3), (0.036, 0.36), (0.044, 0.39), (0.036, 0.42),
                         (0.024, 0.48), (0.021, 0.85), (0.03, 0.9), (0.036, 0.93), (0.024, 0.97), (0.02, 1.12), (0.03, 1.16), (0.026, h - 0.02), (0.0, h - 0.02)], 14)]
    for k in range(3):
        a = k * 2 * math.pi / 3
        ca, sa = math.cos(a), math.sin(a)
        col.append(tube("foot", [(ca * 0.03, 0.1, sa * 0.03), (ca * 0.1, 0.06, sa * 0.1), (ca * 0.155, 0.025, sa * 0.155), (ca * 0.17, 0.012, sa * 0.17)], [0.018, 0.016, 0.014, 0.012], 8))
        col.append(blob("toe", (ca * 0.172, 0.012, sa * 0.172), (0.02, 0.012, 0.02), rings=3, sides=8))
    pan = [lathe("pan", [(0.02, h - 0.025), (0.03, h - 0.02), (0.08, h - 0.004), (0.088, h + 0.006), (0.082, h + 0.008), (0.03, h - 0.004), (0.0, h - 0.004)], 18),
           lathe("socket", [(0.026, h - 0.005), (0.028, h + 0.03), (0.024, h + 0.032), (0.0, h + 0.032)], 12)]
    rng = random.Random(99)
    top = h + c
    candle = [lathe("c", [(0.0215, h + 0.005), (0.0215, top - 0.012), (0.02, top - 0.004), (0.016, top), (0.0, top - 0.003)], 14),
              tube("wick", [(0.0, top - 0.004, 0.0), (0.001, top + 0.012, 0.0005)], 0.0012, 4)]
    run = [(0.019 + 0.002 * math.sin(i), top - 0.006 - i * 0.03, 0.006 * math.sin(i * 0.7)) for i in range(7)]
    candle.append(tube("run", run, [(0.005, 0.004)] * 6 + [(0.007, 0.006)], 6))
    candle.append(blob("drip", (0.04, h + 0.009, 0.01), (0.012, 0.003, 0.01), rings=3, sides=8))
    metal.export_baked("candle_stand", [(merged("Stand", col), "ebonised"), (merged("Pan", pan), "brass_old"), (merged("Candle", candle), "wax")],
                       size=1024, recalc_normals=True)


def settee():
    """A parlour settee (N.settee, N.SETTEE): walnut, Renaissance Revival: four turned legs on casters, a moulded seat rail
    with a carved boss, a stuffed seat and a buttoned back in black horsehair, scrolled arms padded on top, a crest rail
    arched over the back with a carved cartouche."""
    L, D, sy, by = N.SETTEE
    legs = []
    for sx in (-1, 1):
        for sz in (-1, 1):
            x, z = sx * (L * 0.5 - 0.07), sz * (D * 0.5 - 0.07) + 0.02
            legs.append(lathe("leg", [(0.014, 0.02), (0.022, 0.05), (0.03, 0.09), (0.024, 0.13), (0.03, 0.17), (0.034, 0.19), (0.0, 0.19)], 12, at=(x, 0, z)))
            legs.append(blob("caster", (x, 0.012, z), (0.016, 0.012, 0.016), rings=3, sides=8))
    rail = [box("front", [L - 0.06, 0.12, 0.05], (0, 0.24, D * 0.5 - 0.03 + 0.02), bevel=0.012),
            box("backr", [L - 0.06, 0.12, 0.05], (0, 0.24, -D * 0.5 + 0.05), bevel=0.012),
            box("endw", [0.05, 0.12, D - 0.12], (-L * 0.5 + 0.055, 0.24, 0.02), bevel=0.012),
            box("ende", [0.05, 0.12, D - 0.12], (L * 0.5 - 0.055, 0.24, 0.02), bevel=0.012),
            blob("boss", (0, 0.24, D * 0.5 + 0.0), (0.07, 0.04, 0.018), rings=4, sides=12, noise=0.15, seed=3)]
    seat = blob("Seat", (0, sy - 0.07, 0.04), ((L - 0.18) * 0.5, 0.07, (D - 0.16) * 0.5), rings=6, sides=20, squash_bottom=sy - 0.115)
    seat_box = box("sb", [L - 0.18, 0.06, D - 0.16], (0, sy - 0.09, 0.04), bevel=0.02)
    zb = -D * 0.5 + 0.06
    back_pad = blob("bp", (0, 0, 0), ((L - 0.26) * 0.5, (by - sy) * 0.42, 0.04), rings=8, sides=24)
    back = moved(back_pad, -8, (1, 0, 0), at=(0, (sy + by) * 0.5 - 0.02, zb + 0.03))   # leant back a little
    buttons = []
    for row, yb in enumerate((0.55, 0.66, 0.77)):
        n = 6 - (row % 2)
        for k in range(n):
            x = (k - (n - 1) * 0.5) * 0.17
            buttons.append(blob("btn", (x, yb, zb + 0.075 - (yb - 0.55) * 0.12), (0.009, 0.009, 0.006), rings=3, sides=8))
    arch = [(-L * 0.5 + 0.1, sy + 0.04, zb), (-L * 0.5 + 0.12, sy + 0.25, zb - 0.01), (-0.45, by - 0.1, zb - 0.02), (-0.2, by - 0.05, zb - 0.025),
            (0.0, by - 0.035, zb - 0.025), (0.2, by - 0.05, zb - 0.025), (0.45, by - 0.1, zb - 0.02), (L * 0.5 - 0.12, sy + 0.25, zb - 0.01), (L * 0.5 - 0.1, sy + 0.04, zb)]
    crest = [tube("frame", arch, 0.026, 10), blob("cartouche", (0, by - 0.02, zb - 0.01), (0.09, 0.05, 0.03), rings=5, sides=14, noise=0.2, seed=7)]
    arms = {}
    for s_, n in ((-1, "w"), (1, "e")):
        x = s_ * (L * 0.5 - 0.045)
        a = [tube("arm", [(x, sy + 0.28, zb + 0.02), (x, sy + 0.24, zb + 0.2), (x, sy + 0.23, D * 0.5 - 0.02), (x + s_ * 0.01, sy + 0.2, D * 0.5 + 0.03), (x, sy + 0.14, D * 0.5 + 0.01)], 0.024, 10),
             tube("post", [(x, sy - 0.02, D * 0.5 - 0.02), (x, sy + 0.08, D * 0.5 - 0.0), (x, sy + 0.16, D * 0.5 + 0.015)], [0.026, 0.02, 0.026], 10),
             blob("pad", (x, sy + 0.255, 0.0), (0.035, 0.022, D * 0.36), rings=5, sides=12),
             box("side", [0.03, 0.2, D - 0.16], (x - s_ * 0.0, sy + 0.08, 0.0), bevel=0.01)]
        arms[n] = a
    metal.export_baked("settee", [(merged("Legs", legs), "turned_wood"), (merged("Frame", rail), "turned_wood"),
                                  (merged("Seat", [seat, seat_box]), "horsehair"), (merged("Back", [back]), "horsehair"),
                                  (merged("Buttons", buttons), "horsehair"), (merged("Crest", crest), "turned_wood"),
                                  (merged("Arm_w", arms["w"][:2] + arms["w"][3:]), "turned_wood"), (merged("Arm_e", arms["e"][:2] + arms["e"][3:]), "turned_wood"),
                                  (merged("Pads", [arms["w"][2], arms["e"][2]]), "horsehair")], size=1024, recalc_normals=True)


def catalogue_stand():
    """The catalogue on its stand (N.catalogue_stand, N.CATALOGUE_STAND): three feet, a turned walnut pedestal, a sloped desk
    with a ledge, the catalogue open on it: dark cloth boards, two page blocks, an engraved casket on each page with its
    name and price."""
    W, H, F = N.CATALOGUE_STAND
    tilt = 24.0
    stand = [lathe("ped", [(0.05, 0.06), (0.04, 0.1), (0.026, 0.16), (0.022, 0.7), (0.032, 0.74), (0.026, 0.78), (0.04, 0.84), (0.0, 0.84)], 12)]
    for k in range(3):
        a = k * 2 * math.pi / 3 + math.pi / 2
        ca, sa = math.cos(a), math.sin(a)
        stand.append(tube("foot", [(ca * 0.03, 0.09, sa * 0.03), (ca * 0.12, 0.05, sa * 0.12), (ca * F * 0.5, 0.012, sa * F * 0.5)], [0.02, 0.016, 0.012], 8))
    dd = 0.36
    yc = H - math.sin(math.radians(tilt)) * dd * 0.5 - 0.01
    desk = box("desk", [W, 0.022, dd], (0, 0, 0), bevel=0.004)
    ledge = box("ledge", [W, 0.035, 0.018], (0, 0.017, dd * 0.5 - 0.009), bevel=0.003)
    stand.append(box("block", [0.1, 0.08, 0.1], (0, 0.86, 0), bevel=0.01))

    def onto(p):   # the desk's own space (x across, y up from its face, z down the slope toward its front) to the prop's
        return moved(p, tilt, (1, 0, 0), at=(0, yc, 0))
    stand += [onto(desk), onto(ledge)]
    bw, bh = 0.2, 0.28
    book = [onto(box("cover", [bw * 2 + 0.02, 0.006, bh + 0.02], (0, 0.014, -0.01), bevel=0.002))]
    pages = [onto(stepped("pg", [(s_ * 0.005, -bh * 0.5 - 0.01), (s_ * bw, -bh * 0.5 - 0.01), (s_ * bw, bh * 0.5 - 0.01), (s_ * 0.005, bh * 0.5 - 0.01)] if s_ < 0 else
                          [(s_ * 0.005, -bh * 0.5 - 0.01), (s_ * 0.005, bh * 0.5 - 0.01), (s_ * bw, bh * 0.5 - 0.01), (s_ * bw, -bh * 0.5 - 0.01)],
                          [(0.017, 1.0), (0.028, 1.0), (0.031, 0.985)])) for s_ in (-1, 1)]
    ink = []
    for s_, (name, price) in zip((-1, 1), (("No. 14  Rosewood Finish Casket", "$75.00"), ("No. 22  Black Cloth Casket", "$35.00"))):
        cx = s_ * (bw * 0.5 + 0.005)
        lines = [_text("t", "CRANE, BREED & CO." if s_ < 0 else "CINCINNATI, O.", 0.011, cx, 0.1, 0.0, "CENTER")]
        # an engraved casket: its outline and lid in fine lines
        cl = [(-0.075, -0.02), (0.075, -0.02), (0.08, 0.0), (0.075, 0.03), (-0.075, 0.03), (-0.08, 0.0), (-0.075, -0.02)]
        lines.append(tube("eng", [(cx + x, 0.035 + y, 0.0) for x, y in cl], 0.0008, 4, caps=(False, False)))
        lines.append(tube("eng", [(cx - 0.075, 0.035 + 0.012, 0.0), (cx + 0.075, 0.035 + 0.012, 0.0)], 0.0007, 4))
        for hx in (-0.04, 0.0, 0.04):
            lines.append(tube("eng", [(cx + hx - 0.012, 0.03, 0.0), (cx + hx + 0.012, 0.03, 0.0)], 0.0009, 4))
        lines.append(_text("n", name, 0.0085, cx, -0.01, 0.0, "CENTER"))
        lines.append(_text("p", price, 0.012, cx, -0.03, 0.0, "CENTER"))
        for k in range(6):
            lines.append(box("l", [0.14 - 0.03 * (k % 2), 0.0018, 0.0006], (cx, -0.05 - k * 0.012, 0.0)))
        ink += lines
    # the print lies on the pages: its (x, y) plane laid onto the desk's face (y up the slope is -z down it)
    ink = [onto(moved(merged("i", ink), -90, (1, 0, 0), at=(0, 0.0315, -0.01)))]
    metal.export_baked("catalogue_stand", [(merged("Stand", stand), "turned_wood"), (merged("Book", book), "leather"), (merged("Pages", pages), "paper"),
                                           (merged("Print", ink), "ink_print")], size=1024, recalc_normals=True)


def card_case():
    """His calling cards (N.card_case): a silver-plated card stand (a tray on four ball feet, a pierced back), his cards
    stacked in it, a few fanned on the counter in front."""
    case = [box("tray", [0.1, 0.008, 0.065], (0, 0.012, 0), bevel=0.002),
            moved(box("back", [0.1, 0.05, 0.004], (0, 0.025, 0), bevel=0.0015), -15, (1, 0, 0), at=(0, 0.012, -0.03))]
    case += [blob("ft", (sx * 0.045, 0.004, sz * 0.028), (0.005, 0.004, 0.005), rings=3, sides=6) for sx in (-1, 1) for sz in (-1, 1)]
    cards = [moved(box("c", [0.089, 0.004, 0.051], (0, 0, 0)), -15, (1, 0, 0), at=(0, 0.04, -0.012))]
    for k in range(3):
        cards.append(moved(box("f", [0.089, 0.0008, 0.051], (0, 0, 0)), 12 * k - 12, (0, 1, 0), at=(0.01 * k - 0.01, 0.0005 + 0.0009 * k, 0.075)))
    metal.export_baked("card_case", [(merged("Case", case), "silver"), (merged("Cards", cards), "paper")], size=512, recalc_normals=True)


JOBS_U22 = {"drapes": drapes, "crepe_swag": crepe_swag, "funeral_wreath": funeral_wreath, "candle_stand": candle_stand, "settee": settee,
            "catalogue_stand": catalogue_stand, "card_case": card_case}


JOBS = {"pump": pump, "carboy": carboy, "coffins": coffins, "trestles": trestles, "bier": bier, "embalming": embalming, "ice": ice, "cooler": cooler, "rack": rack, "lantern": lantern,
        "ice_tools": ice_tools, "melt_sawdust": melt_sawdust, "shavings": shavings, "lids_leaning": lids_leaning,
        "zinc_pail": zinc_pail, "linens": linens, "price_board": price_board, "handle_board": handle_board, "coffin_half": coffin_half, "clamp_rack": clamp_rack,
        "bench_tools": bench_tools, "boards_leaning": boards_leaning, "tool_rack": tool_rack, "coffin_carcass": coffin_carcass,
        "shavings_drift": shavings_drift, "saw_horse": saw_horse, "broom": broom, "floor_litter": floor_litter, "coffin_bench": coffin_bench,
        "hair_wreath": hair_wreath, "crape_mirror": crape_mirror, "sawdust_heaps": sawdust_heaps, **JOBS_U22}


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
