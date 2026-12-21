"""The covered wagon's canvas as cloth (#2149): its mesh, its bows and its painted duck, written by code.

    python3 tools/props/wagons.py      # calls build() for the covered wagon; writes
                                       # assets/props/models/covered_wagon_canvas.glb and _paint.png

Not a shell: a cotton-duck sheet laid over five bows and tied down along the box's sides, the way the
period's emigrant and farm wagons wore theirs. References (cited, nothing copied):
- Studebaker Bros. Mfg. Co., farm and emigrant wagon catalogues (1870s-80s): a box 10 ft by 3 ft
  6 in, bows of bent hickory in staples on the box's outside, the cover of 10-12 oz duck.
- Peter Schuttler wagon advertisements (Chicago, 1870s): the same box and bows; the cover's ends
  "puckered" on a drawstring through the hem.
- W. H. Jackson's and T. H. O'Sullivan's survey photographs (1870-73; the look bible's
  `jackson_survey_camp_1870.jpg`): covers sagging between the bows, lashed down to cleats along
  the box with short ropes, the ends drawn to an oval, dirty below and bleached on top, mended.
- Remington's wagon pictures (the bible's grade A): the cover dun and dirty cream, never white.
- I. W. Taber, "A prairie schooner of the 50's at '49 mining camp" (1894, Library of Congress
  LCCN2012645748; Commons: File:A prairie schooner of the 50's at '49 mining camp. California Midwinter
  International Exposition LCCN2012645748.jpg): the bows' line through the sheet, the drawn front, the
  cover's dirt low down.
- Oregon State University Special Collections, "Prairie schooner crossing the mountains" (Commons:
  File:Prairie schooner crossing the mountains (3641705082).jpg): the sheet's sag on the top between
  the bows and its tie ropes.

What it makes (a kit file draws each part on its member, `"draw": {"shape": "mesh"}`):
- `cloth_<member>`: the sheet over that member's stretch of the section (the six canvas members:
  each side's wall and two arcs), all along the wagon and into its ends: sag between the bows (more
  on the top, where its weight hangs), folds fanning up from every tie-down, the ends gathered on
  their drawstrings into puckered openings, a rip in the tail on the right, the hem rolled thick and
  the tie ropes down to the box;
- `bows_<member>`: the hickory bows under that stretch, down into their staples.
UVs: the sheet's u along the wagon and v round it over the whole paint (one painted map); the hems
and ropes on the paint's last strips. The bows in metres (a wood look).
Seeded: a re-run writes the same files.
"""
import json
import math
import os
import struct

import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
MODELS = os.path.join(ROOT, "assets", "props", "models")
NAME = "covered_wagon_canvas"
PAINT_PX = 1024
# The paint's strips (v): the sheet over [0, SHEET_V]; hems, then ropes, above.
SHEET_V = 0.94
HEM_V = (0.955, 0.97)
ROPE_V = (0.985, 0.995)
MEMBERS = ["wall_l", "l0", "l1", "r1", "r0", "wall_r"]


# --- The section: foot to foot over the top -----------------------------------------------------------

def section(side_top, bw, wall, crown, flare=0.03, n=2000):
    """The cover's section at a bow, (z, y), from the left foot up, over and down to the right,
    and where each member's stretch starts and ends (arc length). The walls rise from over the
    sideboards' tops, flaring a little out to the shoulders (the bows' feet in staples outside the
    box); the crown a half-ellipse over them."""
    foot_y = side_top - 0.05
    foot_z = bw * 0.5 + 0.016
    sh_y = side_top + wall
    sh_z = bw * 0.5 + flare
    pts = []
    marks = []
    k = n // 8
    for i in range(k):
        f = i / k
        pts.append((-(foot_z + (sh_z - foot_z) * f), foot_y + (sh_y - foot_y) * f))
    marks.append(len(pts))
    m = n - 2 * k
    for i in range(m):
        th = math.pi - math.pi * i / (m - 1)
        pts.append((sh_z * math.cos(th), sh_y + crown * math.sin(th)))
    for i in range(1, k + 1):
        f = 1.0 - i / k
        pts.append((foot_z + (sh_z - foot_z) * f, foot_y + (sh_y - foot_y) * f))
    p = np.array(pts)
    seg = np.linalg.norm(np.diff(p, axis=0), axis=1)
    s = np.concatenate([[0.0], np.cumsum(seg)])
    # Members: wall_l to the arc's start; the arc in quarters (l0 low left, l1, r1, r0); wall_r.
    a0 = s[marks[0]]
    a1 = s[marks[0] + m - 1]
    bounds = [0.0, a0, a0 + (a1 - a0) * 0.25, a0 + (a1 - a0) * 0.5, a0 + (a1 - a0) * 0.75, a1, s[-1]]
    return p, s, bounds, (foot_z, foot_y, sh_z, sh_y)


def resample(p, s, count):
    t = np.linspace(0.0, s[-1], count)
    z = np.interp(t, s, p[:, 0])
    y = np.interp(t, s, p[:, 1])
    pts = np.stack([z, y], axis=1)
    tan = np.gradient(pts, t, axis=0)
    tan /= np.linalg.norm(tan, axis=1, keepdims=True)
    nrm = np.stack([-tan[:, 1], tan[:, 0]], axis=1)  # outward (z, y)
    return t, pts, nrm


def member_of(sv, bounds):
    for i in range(6):
        if sv < bounds[i + 1] or i == 5:
            return MEMBERS[i]


# --- The sheet ---------------------------------------------------------------------------------------

def build(bx, bl, bw, side_top, wall, crown, bows, end_reach=0.42, seed=2149):
    """Every part's mesh (name -> dict of positions, normals, uvs, indices) and the six members'
    boxes (name -> (size, at, rot_x degrees)) in the kit's space (x along the wagon, tongue to -X)."""
    rng = np.random.default_rng(seed)
    p, s, bounds, (foot_z, foot_y, sh_z, sh_y) = section(side_top, bw, wall, crown)
    S = s[-1]
    NV = 120
    sv, sec, nrm = resample(p, s, NV)
    bow_x = np.linspace(bx - bl * 0.5 + 0.1, bx + bl * 0.5 - 0.1, bows)
    x0, x1 = bow_x[0] - end_reach, bow_x[-1] + end_reach
    # Along the wagon: ~3.5 cm through the body, closer toward the drawn ends.
    body = np.linspace(bow_x[0], bow_x[-1], int((bow_x[-1] - bow_x[0]) / 0.035) + 1)
    e = (1.0 - np.cos(np.linspace(0.0, math.pi * 0.5, 17))) ** 0.8
    xs = np.concatenate([bow_x[0] - end_reach * e[::-1][:-1], body, bow_x[-1] + end_reach * e[1:]])
    NU = len(xs)
    # Smooth seeded unevenness: a few long waves across the sheet.
    waves = [(rng.uniform(1.5, 4.0), rng.uniform(1.2, 3.5), rng.uniform(0, 6.28), rng.uniform(0.6, 1.0)) for _ in range(5)]
    ties = []
    for i in range(bows):
        ties.append(bow_x[i])
        if i < bows - 1:
            ties.append((bow_x[i] + bow_x[i + 1]) * 0.5)
    cy = sh_y + 0.12  # where the drawstrings pull the ends toward
    k_hem = 0.5
    folds = 23
    P = np.zeros((NU, NV, 3))
    T = np.zeros((NU, NV))  # 0 in the body, toward 1 at a drawn end's hem
    for iu, x in enumerate(xs):
        if x < bow_x[0]:
            t = (bow_x[0] - x) / end_reach
        elif x > bow_x[-1]:
            t = (x - bow_x[-1]) / end_reach
        else:
            t = 0.0
        T[iu] = t
        for iv in range(NV):
            z, y = sec[iv]
            nz, ny = nrm[iv]
            v = sv[iv] / S
            d = 0.0
            # Unevenness.
            for fx, fv, ph, a in waves:
                d += 0.0025 * a * math.sin(fx * x * 2.0 + fv * v * 6.28 + ph)
            if t == 0.0:
                # Sag between the bows: the top's weight hangs, the walls drawn tighter.
                j = min(int(np.searchsorted(bow_x, x, side="right")) - 1, bows - 2)
                f = (x - bow_x[j]) / (bow_x[j + 1] - bow_x[j])
                top = max(ny, 0.0)
                d -= (0.010 + 0.016 * top ** 1.5) * math.sin(math.pi * f) ** 1.6
                # The cloth ridged over each bow (it stands on it, the bays fall away).
            # Folds fanning up from the ties along each foot.
            h = min(sv[iv], S - sv[iv])
            if h < 0.6:
                fall = math.exp(-h / 0.2)
                for xt in ties:
                    for kf in (-1, 0, 1):
                        cx = xt + kf * (0.045 + h * 0.35)
                        d += 0.011 * fall * math.exp(-((x - cx) / (0.022 + h * 0.05)) ** 2) * (1.0 if kf == 0 else 0.7)
                    # Pulled in at the tie itself.
                    d -= 0.006 * math.exp(-(h / 0.05) ** 2) * math.exp(-((x - xt) / 0.05) ** 2)
            if t > 0.0:
                # Drawn in toward the drawstring: the section shrinks to the puckered opening.
                k = 1.0 - (1.0 - k_hem) * t ** 1.5
                z = z * k
                y = cy + (y - cy) * k
                amp = 0.04 * t ** 1.4
                # Gathers of uneven width and depth, rounded (a cloth's, not a cog's).
                ph = 2.0 * math.pi * folds * v + 1.6 * math.sin(7.0 * v + 1.3) + 0.9 * math.sin(19.0 * v)
                d += amp * (0.6 + 0.4 * math.sin(5.0 * v * 6.28 + 2.0)) * (math.sin(ph) - 0.25 * math.sin(2.0 * ph))
                # The overhang hangs a little under its own weight.
                y -= 0.035 * t * max(ny, 0.0)
            P[iu, iv] = (x, y + ny * d, z + nz * d)
    # The rip: a jagged slit in the tail's drawn end on the right, low; its lower lip curled out.
    rip_a = np.array([bow_x[-1] + end_reach * 0.18, 0.80])
    rip_b = np.array([bow_x[-1] + end_reach * 0.86, 0.71])
    cut = np.zeros((NU, NV), bool)
    for iu in range(NU):
        for iv in range(NV):
            q = np.array([xs[iu], sv[iv] / S])
            ab = rip_b - rip_a
            f = float(np.clip(np.dot(q - rip_a, ab) / np.dot(ab, ab), 0.0, 1.0))
            c = rip_a + ab * f
            c[1] += 0.008 * math.sin(f * 40.0) + 0.005 * math.sin(f * 97.0)
            dv = (q[1] - c[1]) * S
            dx = q[0] - c[0]
            dist = math.hypot(dx, dv)
            if 0.03 < f < 0.97 and dist < 0.017:
                cut[iu, iv] = True
            elif 0.03 < f < 0.97 and dv < 0 and dist < 0.09:
                nz, ny = nrm[iv]
                curl = 0.03 * (1.0 - dist / 0.09) * math.sin(math.pi * f)
                P[iu, iv] += (0.0, ny * curl - curl * 0.5, nz * curl)
    # Triangles, each to the member whose stretch its middle lies in.
    uv = np.zeros((NU, NV, 2))
    uv[:, :, 0] = ((xs - x0) / (x1 - x0))[:, None]
    uv[:, :, 1] = (sv / S * SHEET_V)[None, :]
    parts = {"cloth_" + m: Mesh() for m in MEMBERS}
    for iu in range(NU - 1):
        for iv in range(NV - 1):
            if cut[iu, iv] or cut[iu + 1, iv] or cut[iu, iv + 1] or cut[iu + 1, iv + 1]:
                continue
            m = member_of((sv[iv] + sv[iv + 1]) * 0.5, bounds)
            q = [(iu, iv), (iu + 1, iv), (iu + 1, iv + 1), (iu, iv + 1)]
            parts["cloth_" + m].quad([P[a] for a in q], [uv[a] for a in q])
    # The hems, rolled: along both feet and round both drawn ends.
    for iv_edge in (0, NV - 1):
        line = [P[iu, iv_edge] - np.array([0.0, 0.004, 0.0]) for iu in range(NU)]
        parts["cloth_" + member_of(sv[iv_edge], bounds)].tube(line, 0.009, HEM_V)
    for iu_edge in (0, NU - 1):
        for mi, m in enumerate(MEMBERS):
            ivs = [iv for iv in range(NV) if bounds[mi] - 1e-6 <= sv[iv] <= bounds[mi + 1] + S / NV]
            if len(ivs) > 1:
                parts["cloth_" + m].tube([P[iu_edge, iv] for iv in ivs], 0.011, HEM_V)
    # The tie ropes: from the hem at each tie down to a cleat on the box's side.
    for side, sign in (("wall_l", -1.0), ("wall_r", 1.0)):
        iv = 0 if sign < 0 else NV - 1
        for xt in ties:
            iu = int(np.argmin(np.abs(xs - xt)))
            top = P[iu, iv]
            low = np.array([xt, side_top - 0.2, sign * (bw * 0.5 + 0.012)])
            parts["cloth_" + side].tube([top, (top + low) * 0.5 + np.array([0.0, 0.0, sign * 0.004]), low], 0.006, ROPE_V)
    # The bows: bent hickory 3 x 4.5 cm under the sheet, their feet down the box's outside into staples.
    for xb in bow_x:
        for mi, m in enumerate(MEMBERS):
            ivs = [iv for iv in range(NV) if bounds[mi] - 1e-6 <= sv[iv] <= bounds[mi + 1] + S / NV]
            line = []
            for iv in ivs:
                z, y = sec[iv]
                nz, ny = nrm[iv]
                line.append(np.array([xb, y - ny * 0.03, z - nz * 0.03]))
            if m in ("wall_l", "wall_r"):
                # Down into the staples on the box's outside.
                foot = line[0] if m == "wall_l" else line[-1]
                down = np.array([xb, side_top - 0.28, foot[2]])
                line = ([down] + line) if m == "wall_l" else (line + [down])
            parts.setdefault("bows_" + m, Mesh()).bar(line, 0.035, 0.025)
    # The members' boxes: each stretch's chord, 1 cm thick, along the cover's length between the bows'
    # ends (the drawn ends are drawn on them).
    boxes = {}
    cl = bl + 0.1
    for mi, m in enumerate(MEMBERS):
        za, ya = np.interp(bounds[mi], s, p[:, 0]), np.interp(bounds[mi], s, p[:, 1])
        zb, yb = np.interp(bounds[mi + 1], s, p[:, 0]), np.interp(bounds[mi + 1], s, p[:, 1])
        if m == "wall_l":
            za, ya = -(bw * 0.5 - 0.006), side_top + 0.0
        if m == "wall_r":
            zb, yb = bw * 0.5 - 0.006, side_top + 0.0
        chord = math.hypot(zb - za, yb - ya)
        ang = math.degrees(math.atan2(yb - ya, zb - za))
        # A box's height along its local y: turned about X so y runs along the chord.
        boxes[m] = ([cl, chord, 0.01], [bx, (ya + yb) * 0.5, (za + zb) * 0.5], 90.0 - ang)
    return parts, boxes, {"bows_x": bow_x.tolist(), "x": [x0, x1], "top": float(sh_y + crown)}


class Mesh:
    def __init__(self):
        self.v = []
        self.uv = []
        self.i = []

    def quad(self, pts, uvs):
        b = len(self.v)
        self.v += [np.asarray(q, float) for q in pts]
        self.uv += [np.asarray(q, float) for q in uvs]
        self.i += [b, b + 1, b + 2, b, b + 2, b + 3]

    def _frames(self, line):
        line = [np.asarray(q, float) for q in line]
        out = []
        for k, q in enumerate(line):
            a = line[max(k - 1, 0)]
            c = line[min(k + 1, len(line) - 1)]
            t = c - a
            t /= np.linalg.norm(t) + 1e-9
            up = np.array([1.0, 0.0, 0.0]) if abs(t[0]) < 0.9 else np.array([0.0, 1.0, 0.0])
            n1 = np.cross(t, up)
            n1 /= np.linalg.norm(n1)
            n2 = np.cross(t, n1)
            out.append((q, n1, n2))
        return out

    def tube(self, line, r, vband, sides=6):
        fr = self._frames(line)
        L = 0.0
        for k in range(len(fr) - 1):
            l2 = L + np.linalg.norm(fr[k + 1][0] - fr[k][0])
            for j in range(sides):
                a0 = 2 * math.pi * j / sides
                a1 = 2 * math.pi * (j + 1) / sides
                ring = lambda f, a: f[0] + (f[1] * math.cos(a) + f[2] * math.sin(a)) * r
                pts = [ring(fr[k], a0), ring(fr[k + 1], a0), ring(fr[k + 1], a1), ring(fr[k], a1)]
                v0 = vband[0] + (vband[1] - vband[0]) * j / sides
                v1 = vband[0] + (vband[1] - vband[0]) * (j + 1) / sides
                self.quad(pts, [(L / 4.0, v0), (l2 / 4.0, v0), (l2 / 4.0, v1), (L / 4.0, v1)])
            L = l2

    def bar(self, line, depth, width):
        """A rectangular bar along `line`, `depth` across the cover's surface's normal and `width`
        along the wagon; UVs in metres, the grain along it."""
        fr = self._frames(line)
        L = 0.0
        corners = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
        for k in range(len(fr) - 1):
            l2 = L + np.linalg.norm(fr[k + 1][0] - fr[k][0])
            for j in range(4):
                c0, c1 = corners[j], corners[(j + 1) % 4]

                def at(f, c):
                    # n1 is across x (the cover's normal in its plane), n2 along x.
                    return f[0] + f[1] * c[0] * depth * 0.5 + f[2] * c[1] * width * 0.5
                pts = [at(fr[k], c0), at(fr[k + 1], c0), at(fr[k + 1], c1), at(fr[k], c1)]
                w = depth if j % 2 == 0 else width
                self.quad(pts, [(L, 0.0), (l2, 0.0), (l2, w), (L, w)])
            L = l2

    def arrays(self):
        v = np.array(self.v, np.float32)
        idx = np.array(self.i, np.uint32)
        # Smooth normals, welding coincident points (the quads are laid out unshared).
        key = np.round(v / 0.0005).astype(np.int64)
        _, inv = np.unique(key, axis=0, return_inverse=True)
        inv = inv.reshape(-1)
        tri = idx.reshape(-1, 3)
        fn = np.cross(v[tri[:, 1]] - v[tri[:, 0]], v[tri[:, 2]] - v[tri[:, 0]])
        acc = np.zeros((inv.max() + 1, 3))
        for c in range(3):
            np.add.at(acc, inv[tri[:, c]], fn)
        n = acc[inv]
        n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-12
        # Shared vertices where position and uv agree (a smaller mesh).
        uv = np.array(self.uv, np.float32)
        full = np.concatenate([np.round(v / 0.0001), np.round(uv / 1e-5)], axis=1).astype(np.int64)
        _, first, inv2 = np.unique(full, axis=0, return_index=True, return_inverse=True)
        return v[first], n[first].astype(np.float32), uv[first], inv2.reshape(-1)[idx].astype(np.uint32)


# --- glTF ---------------------------------------------------------------------------------------------

def write_glb(path, parts):
    """A plain glTF 2.0 binary: a node and a mesh a part (POSITION, NORMAL, TEXCOORD_0, indices)."""
    gl = {"asset": {"version": "2.0", "generator": "tools/props/wagon_canvas.py"}, "scenes": [{"nodes": []}], "scene": 0,
          "nodes": [], "meshes": [], "accessors": [], "bufferViews": [], "buffers": []}
    blob = bytearray()

    def view(data, target):
        while len(blob) % 4:
            blob.append(0)
        off = len(blob)
        blob.extend(data)
        gl["bufferViews"].append({"buffer": 0, "byteOffset": off, "byteLength": len(data), "target": target})
        return len(gl["bufferViews"]) - 1

    def acc(arr, kind, comp, target, mm=False):
        a = {"bufferView": view(arr.tobytes(), target), "componentType": comp, "count": int(arr.shape[0]), "type": kind}
        if mm:
            a["min"] = arr.min(axis=0).tolist()
            a["max"] = arr.max(axis=0).tolist()
        gl["accessors"].append(a)
        return len(gl["accessors"]) - 1

    for name, mesh in sorted(parts.items()):
        if not mesh.i:
            continue
        v, n, uv, idx = mesh.arrays()
        prim = {"attributes": {"POSITION": acc(v, "VEC3", 5126, 34962, True), "NORMAL": acc(n, "VEC3", 5126, 34962),
                               "TEXCOORD_0": acc(uv, "VEC2", 5126, 34962)},
                "indices": acc(idx, "SCALAR", 5125, 34963), "mode": 4}
        gl["meshes"].append({"name": name, "primitives": [prim]})
        gl["nodes"].append({"name": name, "mesh": len(gl["meshes"]) - 1})
        gl["scenes"][0]["nodes"].append(len(gl["nodes"]) - 1)
    gl["buffers"].append({"byteLength": len(blob)})
    js = json.dumps(gl, separators=(",", ":")).encode()
    js += b" " * ((4 - len(js) % 4) % 4)
    while len(blob) % 4:
        blob.append(0)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(blob)))
        f.write(struct.pack("<II", len(js), 0x4E4F534A) + js)
        f.write(struct.pack("<II", len(blob), 0x004E4942) + bytes(blob))


# --- The paint ----------------------------------------------------------------------------------------

def _noise(rng, h, w, scale):
    """Smooth value noise, `scale` px a cell, 0..1."""
    gh, gw = h // scale + 2, w // scale + 2
    g = rng.random((gh, gw))
    yy = np.linspace(0, gh - 1.001, h)
    xx = np.linspace(0, gw - 1.001, w)
    y0 = yy.astype(int)
    x0 = xx.astype(int)
    fy = (yy - y0)[:, None]
    fx = (xx - x0)[None, :]
    fy = fy * fy * (3 - 2 * fy)
    fx = fx * fx * (3 - 2 * fx)
    a = g[y0][:, x0]
    b = g[y0][:, x0 + 1]
    c = g[y0 + 1][:, x0]
    d = g[y0 + 1][:, x0 + 1]
    return a * (1 - fx) * (1 - fy) + b * fx * (1 - fy) + c * (1 - fx) * fy + d * fx * fy


def paint(path, bows_u, rip_uv, seed=2149):
    """Worn cotton duck: dun and dirty cream, bleached on top, the road's dust thick low down and
    run up in streaks from the bays, a weave, the bolts' seams along it, two patches sewn on (one on
    each side), the rip's frayed lips dark, the hem greyer and the rope hemp. Rows: v (0 the left foot
    up over to the right foot at SHEET_V; image row 0 is v 0)."""
    from PIL import Image
    rng = np.random.default_rng(seed)
    N = PAINT_PX
    v = ((np.arange(N) + 0.5) / N)[:, None] * np.ones((1, N))  # glTF's v runs down the image
    u = ((np.arange(N) + 0.5) / N)[None, :] * np.ones((N, 1))
    sv = np.clip(v / SHEET_V, 0.0, 1.0)
    low = np.abs(sv - 0.5) * 2.0          # 0 at the top, 1 at the feet
    # sRGB: duck gone dun with use, cream where the sun's bleached it, the road's dust below.
    cream = np.array([0.75, 0.70, 0.59])
    dun = np.array([0.65, 0.58, 0.46])
    dust = np.array([0.60, 0.51, 0.39])
    n1 = _noise(rng, N, N, 64)
    n2 = _noise(rng, N, N, 16)
    n3 = _noise(rng, N, N, 5)
    base = cream[None, None, :] * (1 - low[..., None] * 0.7) + dun[None, None, :] * (low[..., None] * 0.7)
    base = base * (0.94 + 0.10 * n1[..., None]) * (0.97 + 0.05 * n2[..., None])
    # Dust up from the feet, in streaks where rain ran it down off the bays.
    streak = _noise(rng, 8, N, 4)[rng.integers(0, 8, 1)[0]][None, :] * np.ones((N, 1))
    reach = 0.3 + 0.35 * streak + 0.15 * n1
    dusty = np.clip((low - (1.0 - reach)) / reach, 0.0, 1.0) ** 1.4
    base = base * (1 - dusty[..., None] * 0.85) + dust[None, None, :] * (0.8 + 0.3 * n2[..., None]) * dusty[..., None] * 0.85
    # Water stains: pale-edged blotches.
    blot = _noise(rng, N, N, 90)
    ring = np.exp(-((blot - 0.7) / 0.05) ** 2) * (low < 0.85) * (0.5 + n2)
    base *= (1 - 0.045 * ring[..., None])
    # The weave: a fine cross of threads (~1 mm; at 4 mm a texel it reads as a faint tooth).
    weave = (np.sin(np.arange(N)[None, :] * 2.6) * np.sin(np.arange(N)[:, None] * 2.6)) * 0.006
    base *= (1 + weave[..., None] + (n3[..., None] - 0.5) * 0.05)
    # The bolts' seams along the wagon (duck came 28-30 in wide), and the bows' lines (dirt at the ridges).
    S_len = 3.3
    for k in range(1, 5):
        sv_seam = k * 0.75 / S_len
        row = np.abs(sv - sv_seam) < 0.003
        base[row] *= 0.92
    for bu in bows_u:
        col = np.exp(-((u - bu) / 0.008) ** 2)
        base *= (1 - 0.06 * col * (low < 0.9))[..., None]
    # Patches: a square of newer duck, whiter, its stitches dark round it; and an older one on the left.
    for (pu, pv, w, hgt, tone) in ((0.33, 0.24, 0.07, 0.09, 1.04), (0.70, 0.76, 0.05, 0.06, 0.95)):
        # Hand-cut: its edges wander.
        wob = (n2 - 0.5) * 0.02
        inside = (np.abs(u - pu) < w + wob) & (np.abs(v - pv) < hgt + wob)
        edge = inside & ((np.abs(np.abs(u - pu) - w - wob) < 0.003) | (np.abs(np.abs(v - pv) - hgt - wob) < 0.003))
        base[inside] = base[inside] * tone
        stitch = edge & ((np.arange(N)[None, :] + np.arange(N)[:, None]) % 6 < 3)
        base[stitch] *= 0.8
    # The rip's lips: dark, frayed.
    ru0, rv0, ru1, rv1 = rip_uv
    ab = np.array([ru1 - ru0, rv1 - rv0])
    f = np.clip(((u - ru0) * ab[0] + (v - rv0) * ab[1]) / (ab @ ab), 0, 1)
    dist = np.hypot(u - (ru0 + ab[0] * f), (v - (rv0 + ab[1] * f)))
    base *= (1 - 0.45 * np.exp(-(dist / 0.012) ** 2) * (n3 > 0.35))[..., None]
    # The hems' strip greyer and dirtier; the rope's hemp.
    hem = (v >= HEM_V[0] - 0.005) & (v <= HEM_V[1] + 0.005)
    base[hem] = np.array([0.55, 0.49, 0.40]) * (0.9 + 0.2 * n2[hem][:, None])
    rope = v >= ROPE_V[0] - 0.005
    base[rope] = np.array([0.52, 0.44, 0.31]) * (0.85 + 0.3 * n3[rope][:, None])
    img = (np.clip(base, 0, 1) * 255 + 0.5).astype(np.uint8)
    Image.fromarray(img, "RGB").save(path, optimize=True)


def write(bx, bl, bw, side_top, wall, crown, bows):
    """Writes the model and its paint; returns the members' boxes (see build)."""
    parts, boxes, info = build(bx, bl, bw, side_top, wall, crown, bows)
    os.makedirs(MODELS, exist_ok=True)
    write_glb(os.path.join(MODELS, NAME + ".glb"), parts)
    x0, x1 = info["x"]
    bows_u = [(b - x0) / (x1 - x0) for b in info["bows_x"]]
    # The rip as build() cuts it, in the paint's (u, v).
    ra = (info["bows_x"][-1] + 0.42 * 0.18, 0.80)
    rb = (info["bows_x"][-1] + 0.42 * 0.86, 0.71)
    rip_uv = ((ra[0] - x0) / (x1 - x0), ra[1] * SHEET_V, (rb[0] - x0) / (x1 - x0), rb[1] * SHEET_V)
    paint(os.path.join(MODELS, NAME + "_paint.png"), bows_u, rip_uv)
    tris = sum(len(m.i) // 3 for m in parts.values())
    print("wagon canvas: %d parts, %d triangles, top %.2f m" % (len(parts), tris, info["top"]))
    return boxes, info
