"""Harlan's first-person arms, option 2 of #890's fallback (#896, the viewmodel rig lab): the
MetaHuman's hands cut at the wrist, on a first-person rig of their own, with modelled sleeves.

    ~/.venvs/studio/bin/python tools/blender/fp_arms.py \
        --src=../saltcreek-characters/frozen/sean_metahuman_s3/sean_metahuman_s3.glb \
        --out=experiments/viewmodel_rig/private [--cloth=experiments/viewmodel_rig/cloth]

What it makes (Godot space, metres; the man's rest pose, arms hanging):
  <out>/harlan_fp.glb   one armature `fp_rig` (per side: forearm_<s> as the root, hand_<s>, the 15
                        finger bones finger_<f>_<s>_<k>, the game skeleton's names) and three meshes:
                        `fp_hands` (his skin from the fingertips to KEEP_UP above the wrist, his own
                        weights, the twist bones folded into the forearm), `fp_cuffs` (the shirt's
                        cuff band, a button) and `fp_sleeves` (the coat's sleeve to near the elbow,
                        folds at the wrist, a turned hem).
  <out>/harlan_fp.json  the numbers: wrist and knuckle points, cut height, sleeve sizes, counts.
  <cloth>/wool_*.png, linen_*.png  the cloth (made here: the material library has woods only).

**The private folder is git-ignored:** the hands are the MetaHuman's mesh and skin, which never go in
this public repo (#692's licence rule; never used to train anything). The cloth and this script are
ours and are committed. The game reads it from assets/people/private/ (HeldHand, #914:
tools/characters/fetch_fp_hands.sh; CI's export with the STUDIO_TOKEN secret); the lab
(experiments/viewmodel_rig/) from its own private/. The hands are decimated to HAND_TRIANGLES; the cuff
and sleeve carry seeded grime in their vertex colours (dust, sweat, a worn hem), the sleeve's far end
closed.

Ideas, not code, from the usual first-person practice (a separate arms rig posed per weapon, the
sleeve hiding the cut: e.g. GDC talks on first-person viewmodels); written fresh here.
"""
import argparse
import json
import math
import os
import sys

import bpy  # first: bmesh and mathutils come with it
import bmesh
import numpy as np
from mathutils import Matrix, Vector

SIDES = ("r", "l")
FINGERS = ("thumb", "index", "middle", "ring", "little")
# His skin kept up the forearm from the wrist joint (m): inside the cuff and sleeve, so the cut never shows.
KEEP_UP = 0.095
# The shirt's cuff band (#1557: it fits the wrist): from the wrist's crease up the forearm (m along it),
# each ring his own section at that height plus this, so it tapers with him; a finger's width of
# wrist shows below it.
CUFF_FROM, CUFF_TO = 0.004, 0.066
CUFF_CLEAR = 0.0026   # off his skin (m)
# The coat's sleeve: its hem 1.8 cm up the cuff, up to near the elbow. Half the old bulk: 5 to 9 mm
# off his skin (it was 12.5 to 24), and the forearm under it thickens as a forearm does.
SLEEVE_FROM, SLEEVE_TO = 0.022, 0.36
SLEEVE_CLEAR = (0.0050, 0.0090)   # off his skin at the hem, at the top
SLEEVE_HEM = 0.024    # the turned hem's depth (its stitch line this far above the edge)
TILE = 0.04   # one cloth texture tile (m)
# The hands keep his own mesh (about 10k triangles a hand: knuckles and nails that don't facet in the
# middle of the screen, #1557); a smaller number decimates them.
HAND_TRIANGLES = 24000
GRIME_SEED = 914
# The hands' skin is re-laid on an atlas of its own this size and painted (paint_skin).
SKIN_SIZE = 2048


def args():
    p = argparse.ArgumentParser()
    p.add_argument("--src", required=True)
    p.add_argument("--out", required=True)
    p.add_argument("--cloth", default="experiments/viewmodel_rig/cloth")
    p.add_argument("--debug", default="", help="a folder for the painted skin's maps as PNGs (private: never commit)")
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    return p.parse_args(argv)


# --- the cloth -----------------------------------------------------------------------------------

def _height_to_normal(h, strength):
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5 * strength
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5 * strength
    n = np.stack([-gx, gy, np.ones_like(h)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return (n * 0.5 + 0.5)


def _periodic_noise(n, cells, rng):
    """Smooth noise that tiles: a sum of a few random waves with whole periods across the tile."""
    y, x = np.mgrid[0:n, 0:n] / n
    out = np.zeros((n, n))
    for _ in range(24):
        kx, ky = rng.integers(-cells, cells + 1, 2)
        if kx == 0 and ky == 0:
            continue
        out += rng.normal() * np.sin(2 * np.pi * (kx * x + ky * y) + rng.uniform(0, 6.3)) / math.hypot(kx, ky)
    return (out - out.min()) / (np.ptp(out) + 1e-9)


def make_cloth(folder):
    """Wool twill for the coat (2/2 twill: diagonal wales 2 mm apart, a heavy working cloth whose weave
    still reads at arm's length, #1557), plain-weave homespun for the shirt (warp and weft ~1 mm, with
    slubs). 512 px a 4 cm tile, seamless; albedo, normal and roughness (in the glTF way: G roughness,
    B metal)."""
    from PIL import Image
    os.makedirs(folder, exist_ok=True)
    n = 512
    rng = np.random.default_rng(896)
    y, x = np.mgrid[0:n, 0:n].astype(float)
    # Wool twill: 30 wales across the tile on the diagonal, the yarns' twist within each.
    wales = 20
    t = (x + y) / n * wales
    rib = 0.5 + 0.5 * np.cos(2 * np.pi * t)
    twist = 0.5 + 0.5 * np.cos(2 * np.pi * ((x - y) / n * wales * 3))
    fuzz = _periodic_noise(n, 40, rng)
    mottle = _periodic_noise(n, 3, rng)
    pill = _periodic_noise(n, 9, rng)          # the nap rubbed up in places, pilled
    h = rib ** 1.5 * (0.75 + 0.25 * twist) + 0.30 * fuzz + 0.25 * pill
    base = np.array([0.300, 0.232, 0.165])   # a worn brown wool, sun-faded (linear-ish sRGB values below)
    shade = (0.62 + 0.38 * rib * (0.8 + 0.2 * twist)) * (0.86 + 0.28 * mottle) * (0.90 + 0.20 * fuzz) * (0.92 + 0.16 * pill)
    alb = np.clip(base[None, None, :] * shade[..., None] * 1.0, 0, 1)
    Image.fromarray((alb ** (1 / 1.0) * 255).astype(np.uint8)).save(f"{folder}/wool_albedo.png")
    Image.fromarray((_height_to_normal(h, 4.0) * 255).astype(np.uint8)).save(f"{folder}/wool_normal.png")
    rough = np.clip(0.90 + 0.1 * fuzz - 0.04 * rib, 0, 1)
    orm = np.stack([np.ones_like(rough), rough, np.zeros_like(rough)], -1)
    Image.fromarray((orm * 255).astype(np.uint8)).save(f"{folder}/wool_orm.png")
    # Linen, plain weave: 50 threads each way across the tile, over-under, uneven yarn (slubs).
    th = 40
    u, v = x / n * th, y / n * th
    over = ((np.floor(u) + np.floor(v)) % 2)
    warp = np.sin(np.pi * (v % 1.0)) ** 0.7
    weft = np.sin(np.pi * (u % 1.0)) ** 0.7
    h = np.where(over > 0, warp * (0.6 + 0.4 * np.sin(np.pi * (u % 1.0))), weft * (0.6 + 0.4 * np.sin(np.pi * (v % 1.0))))
    slub = _periodic_noise(n, 20, rng)
    soil = _periodic_noise(n, 2, rng)
    h = h * (0.75 + 0.5 * slub)
    base = np.array([0.74, 0.69, 0.58])   # unbleached homespun, a week's wear
    shade = (0.70 + 0.30 * h) * (0.86 + 0.14 * slub) * (0.88 + 0.12 * soil)
    alb = np.clip(base[None, None, :] * shade[..., None], 0, 1)
    Image.fromarray((alb * 255).astype(np.uint8)).save(f"{folder}/linen_albedo.png")
    Image.fromarray((_height_to_normal(h, 3.0) * 255).astype(np.uint8)).save(f"{folder}/linen_normal.png")
    rough = np.clip(0.88 + 0.1 * slub, 0, 1)
    orm = np.stack([np.ones_like(rough), rough, np.zeros_like(rough)], -1)
    Image.fromarray((orm * 255).astype(np.uint8)).save(f"{folder}/linen_orm.png")


def cloth_material(name, folder, stem):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    def img(file, colour):
        node = nt.nodes.new("ShaderNodeTexImage")
        node.image = bpy.data.images.load(os.path.abspath(f"{folder}/{file}"))
        if not colour:
            node.image.colorspace_settings.name = "Non-Color"
        return node
    a = img(f"{stem}_albedo.png", True)
    # The grime (the tubes' colour attribute) multiplies the weave.
    va = nt.nodes.new("ShaderNodeVertexColor")
    va.layer_name = "Col"
    mix = nt.nodes.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    mix.blend_type = "MULTIPLY"
    mix.inputs["Factor"].default_value = 1.0
    nt.links.new(a.outputs["Color"], mix.inputs[6])
    nt.links.new(va.outputs["Color"], mix.inputs[7])
    nt.links.new(mix.outputs[2], bsdf.inputs["Base Color"])
    o = img(f"{stem}_orm.png", False)
    sep = nt.nodes.new("ShaderNodeSeparateColor")
    nt.links.new(o.outputs["Color"], sep.inputs["Color"])
    nt.links.new(sep.outputs["Green"], bsdf.inputs["Roughness"])
    nt.links.new(sep.outputs["Blue"], bsdf.inputs["Metallic"])
    nm = img(f"{stem}_normal.png", False)
    nmap = nt.nodes.new("ShaderNodeNormalMap")
    nt.links.new(nm.outputs["Color"], nmap.inputs["Color"])
    nt.links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])
    return m


def plain_material(name, rgb, rough):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*rgb, 1.0)
    b.inputs["Roughness"].default_value = rough
    return m


# --- the hands -----------------------------------------------------------------------------------

def frames(arm):
    """Per side: the wrist, the elbow, the forearm's axis (wrist to elbow), and a hand frame: x the
    back of the hand, y from the little finger's knuckle to the index's, z from the middle knuckle
    to the wrist (HeldHand's hand space; for the left hand x is its palm, its mirror)."""
    mw = arm.matrix_world
    bones = arm.data.bones
    out = {}
    for s in SIDES:
        w = mw @ bones[f"hand_{s}"].head_local
        e = mw @ bones[f"forearm_{s}"].head_local
        ki = mw @ bones[f"finger_index_{s}_0"].head_local
        km = mw @ bones[f"finger_middle_{s}_0"].head_local
        kl = mw @ bones[f"finger_little_{s}_0"].head_local
        z = (w - km).normalized()
        y = ki - kl
        y = (y - z * y.dot(z)).normalized()
        x = y.cross(z)
        out[s] = {"wrist": w, "elbow": e, "axis": (e - w).normalized(), "x": x, "y": y, "z": z,
                  "k_index": ki, "k_middle": km, "k_little": kl}
    return out


def cut_hands(skin, fr):
    """A copy of his skin with only the hands and the forearms' last KEEP_UP kept, each vertex by its
    own side's weights (his hands hang by his thighs: weights, not distance, say what's his hand)."""
    hands = skin.copy()
    hands.data = skin.data.copy()
    hands.name = "fp_hands"
    bpy.context.collection.objects.link(hands)
    groups = {g.index: g.name for g in hands.vertex_groups}
    mw = hands.matrix_world
    keep = []
    counts = {s: 0 for s in SIDES}
    for v in hands.data.vertices:
        p = mw @ v.co
        best = None
        for s in SIDES:
            chain = 0.0
            for g in v.groups:
                n = groups[g.group]
                if n.endswith(f"_{s}") or f"_{s}_" in n:
                    if n.startswith(("forearm", "hand", "finger")):
                        chain += g.weight
            if chain > 0.5:
                best = s
        ok = False
        if best:
            f = fr[best]
            ok = (p - f["wrist"]).dot(f["axis"]) < KEEP_UP
        keep.append(ok)
        if ok:
            counts[best] += 1
    bm = bmesh.new()
    bm.from_mesh(hands.data)
    bm.verts.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not keep[v.index]], context="VERTS")
    bm.to_mesh(hands.data)
    bm.free()
    # Twist bones fold into the forearm (the first-person rig has none; the sleeve covers the forearm).
    vg = hands.vertex_groups
    for s in SIDES:
        fa = vg.get(f"forearm_{s}")
        for tw in (f"forearm_twist_{s}_0", f"forearm_twist_{s}_1"):
            g = vg.get(tw)
            if g is None:
                continue
            for v in hands.data.vertices:
                for e in v.groups:
                    if e.group == g.index and e.weight > 0:
                        fa.add([v.index], e.weight, "ADD")
            vg.remove(g)
    return hands, counts


def trim_armature(arm):
    """Only the first-person rig's bones: forearm_<s> (now a root), hand_<s>, the fingers."""
    keep = set()
    for s in SIDES:
        keep |= {f"forearm_{s}", f"hand_{s}"} | {f"finger_{f}_{s}_{k}" for f in FINGERS for k in range(3)}
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    eb = arm.data.edit_bones
    for s in SIDES:
        eb[f"forearm_{s}"].parent = None
    for b in list(eb):
        if b.name not in keep:
            eb.remove(b)
    bpy.ops.object.mode_set(mode="OBJECT")
    arm.name = "fp_rig"
    arm.data.name = "fp_rig"


# --- the hands' skin ------------------------------------------------------------------------------

def _hash3(ix, iy, iz, seed):
    h = (ix * 374761393 + iy * 668265263 + iz * 2147483647 + seed * 1274126177) & 0xFFFFFFFF
    h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((h ^ (h >> 16)) & 0xFFFF) / 65535.0


def _noise3(p, freq, seed=0, octaves=3):
    """Value noise of points in space (N x 3, metres), 0..1: no seams where the atlas's islands part."""
    out = np.zeros(len(p))
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        q = p * (freq * 2 ** o)
        i = np.floor(q).astype(np.int64)
        f = q - i
        f = f * f * (3 - 2 * f)
        v = np.zeros(len(p))
        for dx in (0, 1):
            for dy in (0, 1):
                for dz in (0, 1):
                    wgt = (f[:, 0] if dx else 1 - f[:, 0]) * (f[:, 1] if dy else 1 - f[:, 1]) * (f[:, 2] if dz else 1 - f[:, 2])
                    v += wgt * _hash3(i[:, 0] + dx, i[:, 1] + dy, i[:, 2] + dz, seed + o * 17)
        out += amp * v
        tot += amp
        amp *= 0.5
    return out / tot


def _smooth(v, a, b):
    t = np.clip((v - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def _to_lines(u, t, lines, scale):
    """Each point's distance (m) to the nearest of some polylines drawn on the back of the hand
    (u across from the little knuckle to the index's, t from the wrist to the knuckles; `scale` their
    lengths in metres)."""
    best = np.full(len(u), 1e9)
    px, py = u * scale[0], t * scale[1]
    for line in lines:
        for (a0, b0), (a1, b1) in zip(line[:-1], line[1:]):
            ax, ay, bx, by = a0 * scale[0], b0 * scale[1], a1 * scale[0], b1 * scale[1]
            dx, dy = bx - ax, by - ay
            k = np.clip(((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy + 1e-12), 0.0, 1.0)
            best = np.minimum(best, np.hypot(px - ax - k * dx, py - ay - k * dy))
    return best


def _pixels(img):
    w, h = img.size
    a = np.empty(w * h * 4, dtype=np.float32)
    img.pixels.foreach_get(a)
    return a.reshape(h, w, 4)[..., :3].copy()


def _sample(tex, u, v):
    """Bilinear, rows running up as Blender's images and UVs do."""
    h, w = tex.shape[:2]
    x = np.clip(u * w - 0.5, 0, w - 1.001)
    y = np.clip(v * h - 0.5, 0, h - 1.001)
    x0, y0 = np.floor(x).astype(int), np.floor(y).astype(int)
    fx, fy = (x - x0)[:, None], (y - y0)[:, None]
    return (tex[y0, x0] * (1 - fx) + tex[y0, x0 + 1] * fx) * (1 - fy) + (tex[y0 + 1, x0] * (1 - fx) + tex[y0 + 1, x0 + 1] * fx) * fy


def _spread(img, on, rounds=10):
    """Covered texels bled outwards a few texels (no seam shows at an island's edge when filtered)."""
    img, on = img.copy(), on.copy()
    for _ in range(rounds):
        acc = np.zeros_like(img)
        cnt = np.zeros(on.shape)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            m = np.roll(on, (dy, dx), (0, 1))
            acc += np.roll(img, (dy, dx), (0, 1)) * m[..., None]
            cnt += m
        new = (~on) & (cnt > 0)
        img[new] = acc[new] / cnt[new][:, None]
        on |= new
    return img


def paint_skin(hands, arm, fr, debug=""):
    """A working man's hands (#1557, #693), painted into the MetaHuman's own skin.

    His body's maps give a hand about 380 texels across (half a millimetre each: a smooth pink glove
    in the middle of the screen). So the hands' UV islands are laid out again on an atlas of their own
    (each moved and scaled, never turned, so his normal map still means what it did), his albedo,
    normal and roughness are drawn across to it, and then the hand is painted by where each texel is
    on him: the back of the hand and fingers sunburnt brown and the skin under the cuff left pale (the
    tan line), veins over the back of the hand (colour and relief), the knuckles' creases and the
    nails' edges holding dirt, grime worked into the fingers and palm, pale calluses at the fingers'
    roots, sun spots, a healed scar across the back of the right hand, the skin's own fine grain so it
    doesn't read as wax, and his roughness kept and lifted where the dirt is. Seeded: the same hands
    every build. Nothing is taken from him but what the glb already holds, and it stays private."""
    me = hands.data
    N = SKIN_SIZE
    mat = me.materials[0]
    nodes = mat.node_tree.nodes
    tex_nodes = {}
    for nd in nodes:
        if nd.type == "TEX_IMAGE":
            to = nd.outputs[0].links[0].to_node.type if nd.outputs[0].links else ""
            tex_nodes["base" if to == "BSDF_PRINCIPLED" else "normal" if to == "NORMAL_MAP" else "rm"] = nd
    if set(tex_nodes) != {"base", "normal", "rm"}:
        print("paint_skin: his skin has no base, normal and roughness maps: left as it is")
        return {}
    old = {k: _pixels(nd.image) for k, nd in tex_nodes.items()}
    # Islands: loops joined where they share a vertex and a UV.
    uvl = me.uv_layers[0].data
    luv = np.array([tuple(d.uv) for d in uvl])
    lvert = np.array([l.vertex_index for l in me.loops])
    key = {}
    lid = np.empty(len(lvert), dtype=np.int64)
    for i in range(len(lvert)):
        lid[i] = key.setdefault((int(lvert[i]), round(float(luv[i, 0]), 5), round(float(luv[i, 1]), 5)), len(key))
    parent = list(range(len(key)))

    def find(i):
        while parent[i] != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i
    for poly in me.polygons:
        ids = [lid[li] for li in poly.loop_indices]
        r0 = find(ids[0])
        for j in ids[1:]:
            parent[find(j)] = r0
    root = np.array([find(i) for i in lid])
    isl = {}
    for r in np.unique(root):
        sel = root == r
        isl[r] = (luv[sel].min(0), luv[sel].max(0))
    # Shelf-pack their boxes into the square at one scale, the largest that fits.
    pad = 10.0 / N
    order = sorted(isl, key=lambda r: -(isl[r][1][1] - isl[r][0][1]))

    def pack(k):
        x = y = pad
        row = 0.0
        place = {}
        for r in order:
            lo, hi = isl[r]
            w_, h_ = (hi - lo) * k
            if x + w_ + pad > 1.0:
                x, y, row = pad, y + row + pad, 0.0
            if x + w_ + pad > 1.0 or y + h_ + pad > 1.0:
                return None
            place[r] = (x, y)
            x += w_ + pad
            row = max(row, h_)
        return place
    lo_k, hi_k = 0.2, 40.0
    for _ in range(40):
        mid = 0.5 * (lo_k + hi_k)
        if pack(mid) is None:
            hi_k = mid
        else:
            lo_k = mid
    k = lo_k
    place = pack(k)
    new_uv = np.empty_like(luv)
    for r in order:
        sel = root == r
        new_uv[sel] = (luv[sel] - isl[r][0]) * k + np.array(place[r])
    # Each texel of the new atlas: where it was in the old one, where it is on him, which way it faces, whose it is.
    mw = hands.matrix_world
    co = np.array([tuple(mw @ v.co) for v in me.vertices])
    nrm_m = mw.to_3x3()
    vn = np.array([tuple((nrm_m @ v.normal).normalized()) for v in me.vertices])
    groups = {g.index: g.name for g in hands.vertex_groups}
    names = sorted(set(groups.values()))
    name_id = {n: i for i, n in enumerate(names)}
    vbone = np.zeros(len(me.vertices), dtype=np.int32)
    for v in me.vertices:
        if v.groups:
            vbone[v.index] = name_id[groups[max(v.groups, key=lambda e: e.weight).group]]
    me.calc_loop_triangles()
    A = np.zeros((N, N, 8), dtype=np.float32)      # old u, v, position, normal
    bone = np.full((N, N), -1, dtype=np.int32)
    on = np.zeros((N, N), dtype=bool)
    for tri in me.loop_triangles:
        l3 = list(tri.loops)
        v3 = list(tri.vertices)
        p = new_uv[l3] * N
        x0, x1 = int(max(0, math.floor(p[:, 0].min() - 1))), int(min(N - 1, math.ceil(p[:, 0].max() + 1)))
        y0, y1 = int(max(0, math.floor(p[:, 1].min() - 1))), int(min(N - 1, math.ceil(p[:, 1].max() + 1)))
        if x1 < x0 or y1 < y0:
            continue
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1) + 0.5, np.arange(y0, y1 + 1) + 0.5)
        d = (p[1, 1] - p[2, 1]) * (p[0, 0] - p[2, 0]) + (p[2, 0] - p[1, 0]) * (p[0, 1] - p[2, 1])
        if abs(d) < 1e-12:
            continue
        w0 = ((p[1, 1] - p[2, 1]) * (gx - p[2, 0]) + (p[2, 0] - p[1, 0]) * (gy - p[2, 1])) / d
        w1 = ((p[2, 1] - p[0, 1]) * (gx - p[2, 0]) + (p[0, 0] - p[2, 0]) * (gy - p[2, 1])) / d
        w2 = 1.0 - w0 - w1
        inside = (w0 >= -0.02) & (w1 >= -0.02) & (w2 >= -0.02)
        if not inside.any():
            continue
        attr = np.concatenate([luv[l3], co[v3], vn[v3]], axis=1)      # 3 x 8
        val = w0[..., None] * attr[0] + w1[..., None] * attr[1] + w2[..., None] * attr[2]
        ys, xs = np.nonzero(inside)
        A[y0 + ys, x0 + xs] = val[ys, xs]
        bone[y0 + ys, x0 + xs] = vbone[v3[int(np.argmax([w0[ys[0], xs[0]], w1[ys[0], xs[0]], w2[ys[0], xs[0]]]))]]
        on[y0 + ys, x0 + xs] = True
    idx = np.nonzero(on)
    a = A[idx]
    P, Nw = a[:, 2:5].astype(np.float64), a[:, 5:8].astype(np.float64)
    Nw /= np.linalg.norm(Nw, axis=1, keepdims=True) + 1e-9
    base = _sample(old["base"], a[:, 0], a[:, 1]).astype(np.float64)
    rm = _sample(old["rm"], a[:, 0], a[:, 1]).astype(np.float64)
    nm = _sample(old["normal"], a[:, 0], a[:, 1]).astype(np.float64)
    b = bone[idx]
    bname = np.array(names)[b]
    is_r = np.char.endswith(bname, "_r") | (np.char.find(bname, "_r_") >= 0)
    tip = np.char.endswith(bname, "_2") & (np.char.find(bname, "finger_") >= 0)
    finger = np.char.find(bname, "finger_") >= 0
    # The nails: his roughness map has them smoother than the skin round them, on the fingers' last bones.
    rough0 = rm[:, 1]
    skin_r = np.median(rough0[tip]) if tip.any() else 0.5
    nail = tip & (rough0 < skin_r - 0.10)
    stats = {"scale": round(float(k), 2), "islands": len(order), "texels": int(on.sum()), "nail_texels": int(nail.sum())}
    out_base, out_rough = base.copy(), rough0.copy()
    height = np.zeros(len(P))
    bones = arm.data.bones
    amw = arm.matrix_world
    for sname, sel in (("r", is_r), ("l", ~is_r)):
        f = fr[sname]
        w = np.array(f["wrist"])
        ax, x, y, z = (np.array(f[q]) for q in ("axis", "x", "y", "z"))
        Ps, Ns = P[sel], Nw[sel]
        # Which side of x is the back of this hand: the side its nails face.
        nl = nail[sel]
        sign = 1.0 if (not nl.any() or float((Ns[nl] @ x).mean()) >= 0.0) else -1.0
        dors = _smooth(sign * (Ns @ x), -0.25, 0.45)
        L = float(np.linalg.norm(w - np.array(f["k_middle"])))
        W = float(np.linalg.norm(np.array(f["k_index"]) - np.array(f["k_little"])))
        t = -((Ps - w) @ z) / L
        u = ((Ps - np.array(f["k_little"])) @ y) / W
        up = (Ps - w) @ ax
        fing = finger[sel]
        n1 = _noise3(Ps, 45.0, 3)
        n2 = _noise3(Ps, 160.0, 5)
        n3 = _noise3(Ps, 900.0, 9, 2)
        col = out_base[sel]
        rough = out_rough[sel]
        hgt = np.zeros(len(Ps))
        # Less pink everywhere; then the sun on what the cuff doesn't cover.
        lum = col @ np.array([0.30, 0.59, 0.11])
        col = (col + 0.30 * (lum[:, None] - col)) * np.array([0.97, 0.93, 0.86])
        line = 0.016 + 0.004 * (n1 - 0.5)
        sunned = dors * (1.0 - _smooth(up, line - 0.003, line + 0.004)) * (0.80 + 0.35 * n1)
        col *= 1.0 + sunned[:, None] * (np.array([0.84, 0.73, 0.63]) - 1.0)
        pale = _smooth(up, line - 0.002, line + 0.006)
        col *= 1.0 + pale[:, None] * (np.array([1.04, 1.03, 1.03]) - 1.0)
        # Knuckles: redder brown and rougher over each joint on the back.
        for bn in bones:
            if f"_{sname}_" in bn.name and bn.name.startswith("finger_") and bn.name[-1] in "012":
                head = np.array(amw @ bn.head_local)
                dk = np.linalg.norm(Ps - head, axis=1)
                kn = np.exp(-(dk / 0.008) ** 2) * dors
                col *= 1.0 + kn[:, None] * (np.array([0.90, 0.80, 0.76]) - 1.0)
                rough += 0.08 * kn
        # Veins on the back of the hand.
        veins = [[(0.50, -0.30), (0.52, 0.12), (0.43, 0.48), (0.36, 0.84), (0.33, 1.02)],
                 [(0.52, 0.12), (0.63, 0.46), (0.68, 0.80), (0.69, 1.00)],
                 [(0.43, 0.48), (0.25, 0.70), (0.14, 0.96)],
                 [(0.63, 0.46), (0.80, 0.60), (0.94, 0.70)],
                 [(0.30, -0.25), (0.26, 0.20), (0.25, 0.70)]]
        wob_u, wob_t = u + 0.05 * (n1 - 0.5), t + 0.05 * (_noise3(Ps, 60.0, 11) - 0.5)
        dv = _to_lines(wob_u, wob_t, veins, (W, L))
        vein = np.exp(-(dv / 0.0016) ** 2) * dors * (~fing) * _smooth(t, -0.35, -0.2) * (1.0 - _smooth(t, 0.92, 1.03))
        col *= 1.0 + vein[:, None] * (np.array([0.76, 0.85, 0.90]) - 1.0)
        hgt += 1.6 * np.exp(-(dv / 0.0024) ** 2) * dors * (~fing) * _smooth(t, -0.35, -0.2) * (1.0 - _smooth(t, 0.92, 1.03))
        # A healed scar across the back of the right hand.
        if sname == "r":
            ds = _to_lines(u + 0.02 * (n2 - 0.5), t, [[(0.56, 0.30), (0.68, 0.37), (0.84, 0.49)]], (W, L))
            scar = np.exp(-(ds / 0.0011) ** 2) * dors
            rim = np.exp(-(ds / 0.0026) ** 2) * dors - scar
            col = col * (1.0 - 0.45 * scar[:, None]) + 0.45 * scar[:, None] * np.array([0.70, 0.52, 0.46])
            col *= 1.0 - 0.14 * np.clip(rim, 0, 1)[:, None]
            rough -= 0.16 * scar
            hgt += 0.5 * scar
        # Sun spots and blotches on the back; the palm's side dirtier, its finger roots callused pale.
        spots = _smooth(n2, 0.74, 0.82) * dors * 0.07
        col *= 1.0 - spots[:, None] * np.array([0.9, 1.0, 1.1])
        palm = 1.0 - dors
        grime = (0.06 + 0.16 * _smooth(n1, 0.35, 0.75)) * (0.55 + 0.45 * palm) * (0.8 + 0.5 * fing)
        callus = palm * np.exp(-((t - 0.92) / 0.10) ** 2) * (~fing) * _smooth(n2, 0.3, 0.6)
        col = col * (1.0 - 0.35 * callus[:, None]) + 0.35 * callus[:, None] * np.array([0.80, 0.70, 0.55])
        rough += 0.10 * callus
        col *= 1.0 + grime[:, None] * (np.array([0.62, 0.52, 0.42]) - 1.0)
        rough += 0.22 * grime
        # The skin's own grain.
        col *= (0.975 + 0.05 * n3)[:, None]
        hgt += 0.10 * n3
        out_base[sel], out_rough[sel] = col, rough
        height[sel] = hgt
    # The nails: dull and yellowed, dirt under the free edge and round the sides.
    for bn in bones:
        if not (bn.name.startswith("finger_") and bn.name.endswith("_2")):
            continue
        sel = nail & (bname == bn.name)
        if sel.sum() < 30:
            continue
        head = np.array(amw @ bn.head_local)
        along = P[sel].mean(0) - head
        along /= np.linalg.norm(along) + 1e-9
        q = (P[sel] - head) @ along
        qn = (q - np.percentile(q, 2)) / (np.percentile(q, 99.5) - np.percentile(q, 2) + 1e-9)
        col = out_base[sel] * np.array([1.10, 1.04, 0.92])       # the plate paler than tanned skin, a little yellow
        edge = _smooth(qn, 0.86, 0.94)
        root_ = 1.0 - _smooth(qn, 0.03, 0.12)
        dirt = np.clip(0.55 * edge + 0.18 * root_ + 0.03, 0.0, 1.0)[:, None]
        out_base[sel] = col * (1.0 - dirt) + dirt * np.array([0.16, 0.12, 0.09])
        out_rough[sel] = np.clip(out_rough[sel] + 0.12 + 0.35 * dirt[:, 0], 0, 1)
        stats.setdefault("nails", []).append(bn.name)
    out_base = np.clip(out_base, 0.0, 1.0)
    out_rough = np.clip(out_rough + 0.05, 0.0, 1.0)
    # Grids; the creases (where his normal map turns fastest) take dirt; the painted relief joins his normal.
    def grid(v, c):
        gimg = np.zeros((N, N, c))
        gimg[idx] = v.reshape(len(P), c)
        return gimg
    g_n = grid(nm, 3)
    nx, ny = g_n[..., 0] * 2 - 1, g_n[..., 1] * 2 - 1
    curv = np.abs(np.roll(nx, -1, 1) - np.roll(nx, 1, 1)) + np.abs(np.roll(ny, -1, 0) - np.roll(ny, 1, 0))
    deep = on.copy()
    for sh in (3, -3):
        deep &= np.roll(on, sh, 0) & np.roll(on, sh, 1)
    crease = _smooth(curv * deep, 0.05, 0.22)
    crease = np.maximum.reduce([crease, np.roll(crease, 1, 0) * 0.6, np.roll(crease, -1, 0) * 0.6, np.roll(crease, 1, 1) * 0.6, np.roll(crease, -1, 1) * 0.6])
    g_b = grid(out_base, 3)
    g_b = g_b * (1.0 - 0.13 * crease[..., None]) + 0.13 * crease[..., None] * np.array([0.22, 0.16, 0.12])
    g_r = grid(rm, 3)
    g_r[..., 1] = np.clip(grid(out_rough, 1)[..., 0] + 0.15 * crease, 0, 1)
    g_h = grid(height, 1)[..., 0]
    kk = 2.0
    hx = (np.roll(g_h, -1, 1) - np.roll(g_h, 1, 1)) * kk * on * np.roll(on, 1, 1) * np.roll(on, -1, 1)
    hy = (np.roll(g_h, -1, 0) - np.roll(g_h, 1, 0)) * kk * on * np.roll(on, 1, 0) * np.roll(on, -1, 0)
    nz = np.sqrt(np.clip(1.0 - nx * nx - ny * ny, 0.05, 1.0))
    nn = np.stack([nx - hx, ny - hy, nz], -1)
    nn /= np.linalg.norm(nn, axis=-1, keepdims=True) + 1e-9
    g_n = nn * 0.5 + 0.5
    made = {"base": _spread(g_b, on), "rm": _spread(g_r, on), "normal": _spread(g_n, on)}
    for knd, arr in made.items():
        img = bpy.data.images.new("fp_skin_" + knd, N, N, alpha=False)
        if knd != "base":
            img.colorspace_settings.name = "Non-Color"
        rgba = np.concatenate([np.clip(arr, 0, 1), np.ones((N, N, 1))], -1).astype(np.float32)
        img.pixels.foreach_set(rgba.ravel())
        img.pack()
        tex_nodes[knd].image = img
        if debug:
            from PIL import Image
            os.makedirs(debug, exist_ok=True)
            Image.fromarray((np.clip(arr[::-1], 0, 1) * 255).astype(np.uint8)).save(f"{debug}/fp_skin_{knd}.png")
    for i, d in enumerate(uvl):
        d.uv = (float(new_uv[i, 0]), float(new_uv[i, 1]))
    return stats


# --- the sleeves ---------------------------------------------------------------------------------

def slices(hands, fr, s, hs, segs=72):
    """His forearm's cross-section at each height (m above the wrist along the forearm): the centre,
    the half-extents along the back of the hand (x) and across it (y), and how far his skin reaches
    from that centre at each of `segs` angles round the arm (a wrist is no ellipse: a band cut as one
    lets the skin through on its flat sides, #1557), all from his own skin."""
    f = fr[s]
    mw = hands.matrix_world
    pts = np.array([tuple(mw @ v.co) for v in hands.data.vertices])
    w = np.array(f["wrist"])
    a, x = np.array(f["axis"]), np.array(f["x"])
    y = np.cross(a, x)
    rel = pts - w
    h = rel @ a
    near = np.linalg.norm(rel - np.outer(h, a), axis=1) < 0.09
    out = []
    for hh in hs:
        sel = near & (np.abs(h - hh) < 0.006)
        if sel.sum() < 6:
            out.append(out[-1] if out else (0.0, 0.0, 0.03, 0.025, np.full(segs, 0.03)))
            continue
        px, py = rel[sel] @ x, rel[sel] @ y
        cx, cy = (px.max() + px.min()) / 2, (py.max() + py.min()) / 2
        rx, ry = (px.max() - px.min()) / 2, (py.max() - py.min()) / 2
        ang = np.arctan2(py - cy, px - cx)
        rad = np.hypot(px - cx, py - cy)
        polar = np.empty(segs)
        for j in range(segs):
            d = np.abs((ang - 2 * math.pi * j / segs + math.pi) % (2 * math.pi) - math.pi)
            m = d < 2 * math.pi / segs * 2.5
            polar[j] = rad[m].max() if m.any() else 0.0
        ell = np.array([1.0 / math.hypot(math.cos(2 * math.pi * j / segs) / rx, math.sin(2 * math.pi * j / segs) / ry) for j in range(segs)])
        polar = np.where(polar > 0.0, polar, ell)
        polar = np.maximum.reduce([polar, np.roll(polar, 1), np.roll(polar, -1)])
        polar = (polar + np.roll(polar, 1) + np.roll(polar, -1)) / 3.0
        out.append((cx, cy, rx, ry, polar))
    return out


def rounder(sec, by):
    """A section pulled towards a circle of its own mean radius (cloth hangs rounder than the arm in
    it), never inside the arm."""
    cx, cy, rx, ry, polar = sec
    return (cx, cy, rx, ry, np.maximum(polar, polar + (polar.mean() - polar) * by))


def grown(sec, k, at_least=None):
    cx, cy, rx, ry, polar = sec
    polar = polar * k
    if at_least is not None:
        polar = np.maximum(polar, at_least)
    return (cx, cy, rx * k, ry * k, polar)


def _blotch(rng, n=7):
    """A seeded sum of a few soft blotches round a tube: f(h, th) in 0..1 (dust caught in a crease,
    a sweat mark), periodic round the arm."""
    waves = [(rng.integers(1, 6), rng.uniform(12, 70), rng.uniform(0, 6.3), rng.uniform(0, 6.3), rng.uniform(0.4, 1.0))
             for _ in range(n)]
    tot = sum(w[4] for w in waves)
    def f(h, th):
        v = sum(w[4] * math.sin(w[0] * th + w[2]) * math.sin(w[1] * h + w[3]) for w in waves) / tot
        return 0.5 + 0.5 * v
    return f


def _crease(x):
    """A fold's profile: round on the ridge, sharp in the valley (cloth, not a sine): -1..1."""
    return 1.0 - 2.0 * abs(math.sin(x * 0.5)) ** 0.75


def _near(th, at, width):
    """1 at angle `at`, 0 `width` radians away (round the arm)."""
    d = abs((th - at + math.pi) % (2 * math.pi) - math.pi)
    return max(0.0, 1.0 - d / width)


def grime_cuff(rng):
    """The shirt's cuff, worn: its open edge greyed and darkened where it rubs the heel of the hand
    (sweat, dirt), a dusty top where the coat's sleeve rests, soft blotches between, the stitch
    lines and the placket's edge a shade darker (multiplies the cloth's albedo, 1 = clean)."""
    bl = _blotch(rng)
    span = CUFF_TO - CUFF_FROM
    def f(h, th, part, fold):
        t = (h - CUFF_FROM) / span
        edge = max(0.0, 1.0 - t / 0.30) ** 1.4 if part != "lip" else 1.0
        under = 0.5 + 0.5 * max(0.0, -math.sin(th))          # the underside meets the table, the reins
        top = max(0.0, (t - 0.7) / 0.3)
        g = 0.30 * edge * (0.6 + 0.4 * under) + 0.14 * top + 0.20 * bl(h, th)
        if part in ("stitch", "seam"):
            g += 0.16
        g = min(g, 0.8)
        return (1.0 - g, 1.0 - g * 1.06, 1.0 - g * 1.22)     # sweat yellows as it greys
    return f


def grime_sleeve(rng):
    """The coat's sleeve: dust on its lower half (heaviest at the hem and on top, where it settles
    riding), lying on the folds' ridges and thin in their valleys, which are shaded darker (a fold
    should read in flat light too); the hem's edge worn pale, its stitch line and the seam dark."""
    bl = _blotch(rng)
    def f(h, th, part, fold):
        t = (h - SLEEVE_FROM) / (SLEEVE_TO - SLEEVE_FROM)
        low = max(0.0, 1.0 - t / 0.6) ** 1.1
        top = 0.5 + 0.5 * max(0.0, math.sin(th))
        ridge = max(0.0, fold)
        dust = 0.55 * low * (0.5 + 0.5 * top) * (0.5 + 0.7 * bl(h, th)) * (0.55 + 0.75 * ridge)
        if part == "lip":
            dust += 0.45                                   # the fold's edge: worn to the pale yarn
        # dust lightens and greys a dark wool: towards a dry yellow-grey
        k = min(dust, 0.9)
        dust_rgb = (2.2, 2.0, 1.72)
        c = [1.0 + (d - 1.0) * k * 0.6 for d in dust_rgb]
        shade = 1.0 - 0.42 * max(0.0, -fold) - (0.22 if part in ("stitch", "seam") else 0.0) - (0.5 if part == "inside" else 0.0)
        return tuple(x * shade for x in c)
    return f


def sway_sleeve(h, th):
    """How far a point of the sleeve swings with the cloth-sway dial (the vertex colour's alpha): the
    loose hem most, most of all underneath where it hangs; nothing from mid-forearm up, where the arm
    fills it."""
    t = min(1.0, max(0.0, (h - SLEEVE_FROM) / 0.20))
    return (1.0 - t) ** 1.6 * (0.4 + 0.6 * (0.5 - 0.5 * math.sin(th)))


def tube(name, fr, s, hs, sec, clear, folds, mat, group, segs=72, grime=None, cap=False, lip=(), marks=None, sway=None, fold_scale=0.003):
    """A cloth tube round the forearm: rings at heights `hs`, each an ellipse round that height's
    section plus `clear` (a number or (at the first ring, at the last)), pushed in and out by
    `folds(h, theta)` (m), UVs by the cloth's own scale. `lip`: the open end's edge turned back inside,
    as (m up the arm from the edge, m off the outer surface) from deepest inside to the edge: a hem
    with thickness, so the opening reads as cloth and not a shell. `marks(h, th)` names a stitch line
    or a seam (the grime darkens it); `sway(h, th)` the vertex colour's alpha."""
    f = fr[s]
    w, a, x = f["wrist"], f["axis"], f["x"]
    y = a.cross(x)
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    col = bm.loops.layers.color.new("Col") if grime else None
    n = len(hs)
    c_at = [clear if isinstance(clear, float) else clear[0] + (clear[1] - clear[0]) * i / max(n - 1, 1) for i in range(n)]
    rows = []   # (h, section, clearance, part, run along the cloth for V)
    c0 = c_at[0]
    back = 0.0
    prev = None
    for (dh, dr) in reversed(lip):
        back += math.hypot(dh - (prev[0] if prev else 0.0), dr - (prev[1] if prev else 0.0))
        prev = (dh, dr)
    run = -back
    prev = None
    for (dh, dr) in lip:
        if prev is not None:
            run += math.hypot(dh - prev[0], dr - prev[1])
        prev = (dh, dr)
        rows.append((hs[0] + dh, sec[0], c0 + dr, "inside" if dh > 0.006 else "lip", hs[0] + run))
    for i, h in enumerate(hs):
        rows.append((h, sec[i], c_at[i], "", h))
    rings = []
    for (h, (cx, cy, rx, ry, polar), c, part, _run) in rows:
        ring = []
        for j in range(segs):
            th = 2 * math.pi * j / segs
            r = float(polar[j * len(polar) // segs]) + c + (folds(h, th) if part != "inside" else 0.0)
            ring.append(bm.verts.new(w + a * h + x * (cx + r * math.cos(th)) + y * (cy + r * math.sin(th))))
        rings.append(ring)
    bm.verts.ensure_lookup_table()

    def paint(ri, jj):
        h, _sec, _c, part, _run = rows[ri]
        th = 2 * math.pi * jj / segs
        if not part and marks:
            part = marks(h, th)
        c3 = grime(h, th, part, max(-1.0, min(1.0, folds(h, th) / fold_scale)) if part != "inside" else 0.0)
        return (*[min(max(v, 0.0), 1.0) for v in c3], sway(h, th) if sway else 0.0)

    for i in range(len(rings) - 1):
        for j in range(segs):
            j2 = (j + 1) % segs
            face = bm.faces.new((rings[i][j], rings[i][j2], rings[i + 1][j2], rings[i + 1][j]))
            for k, (ri, jj) in enumerate(((i, j), (i, j2), (i + 1, j2), (i + 1, j))):
                _h, (_cx, _cy, _rx, _ry, polar), c, _part, run = rows[ri]
                per = 2 * math.pi * (float(polar.mean()) + c)
                u = (jj if not (jj == 0 and j == segs - 1) else segs) / segs * per / TILE
                face.loops[k][uv].uv = (u, run / TILE)
                if col is not None:
                    face.loops[k][col] = paint(ri, jj)
    if cap:
        # The far end closed (a shallow dome): in first person the forearm can point at the eye
        # (the rifle's support hand), and an open sleeve showed its hollow (#914).
        h, (cx, cy, _rx, _ry, polar), c, _part, _run = rows[-1]
        tip = bm.verts.new(w + a * (h + 0.35 * (float(polar.min()) + c)) + x * cx + y * cy)
        last = rings[-1]
        for j in range(segs):
            face = bm.faces.new((last[j], last[(j + 1) % segs], tip))
            for k in range(3):
                face.loops[k][uv].uv = (j / segs * 6.0, h / TILE)
                if col is not None:
                    face.loops[k][col] = paint(len(rows) - 1, j)
    # A tube's outside should face out (an open tube gives the recalculation nothing to go by: check a
    # face of the outer wall against the way out from the arm's axis, and turn them all if it's wrong).
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.faces.ensure_lookup_table()
    probe = bm.faces[(len(lip) + len(hs) // 2) * segs]
    c = probe.calc_center_median()
    radial = (c - w) - a * (c - w).dot(a) - x * sec[len(hs) // 2][0] - y * sec[len(hs) // 2][1]
    if probe.normal.dot(radial) < 0.0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    me.materials.append(mat)
    for p in me.polygons:
        p.use_smooth = True
    g = ob.vertex_groups.new(name=group)
    g.add(list(range(len(me.vertices))), 1.0, "REPLACE")
    return ob


def side_angle(fr, s):
    """The little finger's side of the wrist as an angle round the forearm (where a cuff buttons and a
    coat sleeve's hind seam runs): -y in hand space for both hands (y runs little -> index)."""
    f = fr[s]
    a, x = f["axis"], f["x"]
    y = a.cross(x)
    dirv = (f["y"] * -1.0)
    dirv = (dirv - a * dirv.dot(a)).normalized()
    return math.atan2(dirv.dot(y), dirv.dot(x))


def button(name, fr, s, h, sec, clear, mat, th=None, radius=0.0045):
    """A button on a tube's outside at height h, angle th (the little finger's side unless given)."""
    f = fr[s]
    w, a, x = f["wrist"], f["axis"], f["x"]
    y = a.cross(x)
    cx, cy, _rx, _ry, polar = sec
    if th is None:
        th = side_angle(fr, s)
    r = float(polar[int(round(th / (2 * math.pi) * len(polar))) % len(polar)]) + clear
    p = w + a * h + x * (cx + r * math.cos(th)) + y * (cy + r * math.sin(th))
    dirv = (x * math.cos(th) + y * math.sin(th)).normalized()
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=16, radius1=radius, radius2=radius * 0.9, depth=radius * 0.42)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    me.materials.append(mat)
    rot = Vector((0, 0, 1)).rotation_difference(dirv).to_matrix().to_4x4()
    ob.matrix_world = Matrix.Translation(p + dirv * radius * 0.2) @ rot
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    ob.select_set(False)
    ob.vertex_groups.new(name=f"forearm_{s}").add(list(range(len(me.vertices))), 1.0, "REPLACE")
    return ob


def coat_folds(seam):
    """The coat sleeve's folds (m out from the ellipse), #1557: where it's pushed up by the cuff and the
    bent wrist it bunches in three or four rings, round on top and sharp in the valleys, broken round
    the arm; above them long folds wind up the forearm as a sleeve twists with the hand; underneath it
    hangs off the arm, most at the open hem; the hind seam is a shallow groove with its ridge beside
    it. Its hem's stitch line pulls in a hair."""
    def f(h, th):
        up = h - SLEEVE_FROM
        env = max(0.0, 1.0 - up / 0.11) ** 1.2
        under = max(0.0, -math.sin(th))
        ring = _crease(2 * math.pi * (up + 0.007 * math.sin(2 * th + 0.7) + 0.004 * math.sin(5 * th + 1.9)) / 0.024)
        wind = _crease(3 * th + 34.0 * up + 0.8 * math.sin(th + 9.0 * up))
        wind_env = 0.35 + 0.65 * max(0.0, 1.0 - up / 0.26)
        sag = (0.0016 + 0.0034 * max(0.0, 1.0 - up / 0.14)) * under ** 1.5
        out = 0.0024 * env * ring * (0.55 + 0.45 * math.sin(2 * th + 3.1) ** 2) + 0.0015 * wind_env * wind + sag
        out += 0.0007 * math.sin(7 * th + 61 * up)
        out += 0.0010 * _near(th, seam + 0.11, 0.10) - 0.0012 * _near(th, seam, 0.07)
        out -= 0.0007 * max(0.0, 1.0 - abs(up - SLEEVE_HEM) / 0.003)
        return out
    return f


def coat_marks(seam):
    def f(h, th):
        if abs(h - SLEEVE_FROM - SLEEVE_HEM) < 0.0025:
            return "stitch"
        return "seam" if _near(th, seam, 0.07) > 0.3 else ""
    return f


def cuff_folds(placket):
    """The cuff band is stiff: its overlapping end stands a cloth's thickness proud (the placket's edge,
    where it buttons), its two stitch lines sit in a hair, a soft wave where it's gathered at the top."""
    def f(h, th):
        top = max(0.0, (h - (CUFF_TO - 0.015)) / 0.015)
        d = (th - placket + math.pi) % (2 * math.pi) - math.pi
        tab = 0.0011 if -0.55 < d < 0.10 else 0.0
        stitch = -0.0004 if min(abs(h - CUFF_FROM - 0.004), abs(h - CUFF_TO + 0.004)) < 0.0012 else 0.0
        return 0.0012 * top * math.sin(9 * th) + tab + stitch
    return f


def cuff_marks(placket):
    def f(h, th):
        if min(abs(h - CUFF_FROM - 0.004), abs(h - CUFF_TO + 0.004)) < 0.0012:
            return "stitch"
        d = (th - placket + math.pi) % (2 * math.pi) - math.pi
        return "seam" if 0.06 < d < 0.16 else ""
    return f


def to_rig(ob, rig):
    ob.parent = rig
    ob.matrix_parent_inverse = rig.matrix_world.inverted()
    mod = ob.modifiers.new("rig", "ARMATURE")
    mod.object = rig


def main():
    a = args()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    make_cloth(a.cloth)
    bpy.ops.import_scene.gltf(filepath=os.path.abspath(a.src))
    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    skin = bpy.data.objects["body_skin"]
    fr = frames(arm)
    hands, counts = cut_hands(skin, fr)
    for o in list(bpy.data.objects):
        if o not in (arm, hands):
            bpy.data.objects.remove(o, do_unlink=True)
    skin_info = paint_skin(hands, arm, fr, a.debug)
    trim_armature(arm)
    wool = cloth_material("wool_coat", a.cloth, "wool")
    linen = cloth_material("linen_shirt", a.cloth, "linen")
    horn = plain_material("button_bone", (0.36, 0.32, 0.25), 0.55)
    info = {"src": os.path.basename(a.src), "keep_up_m": KEEP_UP, "kept_vertices": counts, "sides": {}}
    rng = np.random.default_rng(GRIME_SEED)
    made = []
    horn_dark = plain_material("button_horn", (0.10, 0.075, 0.055), 0.5)
    for s in SIDES:
        seam = side_angle(fr, s)
        # The cuff: rings 4 mm apart (its stitch lines fall on rings), each his own section there, so
        # the band tapers with his wrist; never tighter than the widest of him below it (it went on
        # over the hand's heel end first).
        hc = [CUFF_FROM + 0.004 * i for i in range(int(round((CUFF_TO - CUFF_FROM) / 0.004)) + 1)]
        sc = slices(hands, fr, s, [min(h, KEEP_UP - 0.006) for h in hc], 64)
        # a band doesn't narrow much above where it went on: never under 96% of the widest below it
        widest = np.zeros(64)
        fitted = []
        for q in sc:
            widest = np.maximum(widest, q[4])
            fitted.append(rounder((q[0], q[1], q[2], q[3], np.maximum(q[4], 0.96 * widest)), 0.25))
        sc = fitted
        cuff_out = np.maximum.reduce([q[4] for q in sc]) + CUFF_CLEAR
        # the band's edge turned in and down to the skin: no looking into a shell (#1557, the critic)
        cuff_lip = [(0.016, -0.0085), (0.008, -0.0075), (0.003, -0.0045), (0.0012, -0.0022), (-0.0005, -0.0008)]
        made.append(tube(f"fp_cuff_{s}", fr, s, hc, sc, CUFF_CLEAR, cuff_folds(seam), linen, f"forearm_{s}", segs=64,
                         grime=grime_cuff(rng), lip=cuff_lip, marks=cuff_marks(seam), fold_scale=0.0012))
        mid = len(hc) // 2
        made.append(button(f"fp_button_{s}", fr, s, hc[mid], sc[mid], CUFF_CLEAR + 0.0011, horn, th=seam - 0.14))
        # The sleeve: rings 4 mm apart through its folds (the first 11 cm), 9 mm above.
        hs = [SLEEVE_FROM + 0.004 * i for i in range(28)]
        while hs[-1] < SLEEVE_TO - 0.009:
            hs.append(hs[-1] + 0.009)
        hs.append(SLEEVE_TO)
        ss = slices(hands, fr, s, [min(h, KEEP_UP - 0.006) for h in hs], 72)
        # past his kept skin the forearm thickens towards the elbow (about a third by 26 cm up); the
        # sleeve hangs rounder than the arm, and its hem sits over the cuff: never tighter than the
        # cuff's outside plus a little air
        over = np.interp(np.arange(72) * 64.0 / 72.0, np.arange(65), np.append(cuff_out, cuff_out[0]))
        ss = [rounder(grown(q, 1.0 + 2.1 * max(0.0, min(h, 0.26) - KEEP_UP), over - 0.002), 0.5) for q, h in zip(ss, hs)]
        sleeve_lip = [(0.040, -0.0036), (0.010, -0.0036), (0.0025, -0.0032), (-0.0006, -0.0016)]
        made.append(tube(f"fp_sleeve_{s}", fr, s, hs, ss, SLEEVE_CLEAR, coat_folds(seam), wool, f"forearm_{s}", segs=72,
                         grime=grime_sleeve(rng), cap=True, lip=sleeve_lip, marks=coat_marks(seam), sway=sway_sleeve))
        # Two horn buttons by the hind seam above the hem, as a sack coat's sleeve has.
        for k, up in enumerate((0.034, 0.056)):
            i = min(range(len(hs)), key=lambda j: abs(hs[j] - SLEEVE_FROM - up))
            c = SLEEVE_CLEAR[0] + (SLEEVE_CLEAR[1] - SLEEVE_CLEAR[0]) * i / (len(hs) - 1)
            made.append(button(f"fp_sleevebutton_{s}_{k}", fr, s, hs[i], ss[i], c + 0.0012, horn_dark, th=seam + 0.30, radius=0.0065))
        f = fr[s]
        # in Godot's space (glTF: x, z, -y)
        info["sides"][s] = {k: [round(f[k].x, 4), round(f[k].z, 4), round(-f[k].y, 4)] for k in ("wrist", "elbow", "k_index", "k_middle", "k_little")}
        info["sides"][s]["cuff_half_extents_m"] = [round(max(q[2] for q in sc) + CUFF_CLEAR, 4), round(max(q[3] for q in sc) + CUFF_CLEAR, 4)]
    # Join: the cuffs with their buttons, the sleeves; all on the rig.
    def join(names, into):
        obs = [o for o in bpy.data.objects if o.name.startswith(names)]
        bpy.ops.object.select_all(action="DESELECT")
        for o in obs:
            o.select_set(True)
        bpy.context.view_layer.objects.active = obs[0]
        bpy.ops.object.join()
        obs[0].name = into
        return obs[0]
    cuffs = join(("fp_cuff", "fp_button"), "fp_cuffs")
    sleeves = join(("fp_sleeve",), "fp_sleeves")
    for ob in (cuffs, sleeves):
        to_rig(ob, arm)
    # No solidify: each tube's hem is turned back inside (its lip), which is all of its thickness the eye can reach.
    # The hands decimated (collapse keeps his weights and UVs, blended); the seams' UVs kept by
    # weighting boundary edges (the modifier's own triangulate first).
    full = sum(len(p.vertices) - 2 for p in hands.data.polygons)
    if HAND_TRIANGLES < full:
        dec = hands.modifiers.new("fewer", "DECIMATE")
        dec.decimate_type = "COLLAPSE"
        dec.ratio = HAND_TRIANGLES / max(full, 1)
        dec.use_collapse_triangulate = True
        bpy.context.view_layer.objects.active = hands
        bpy.ops.object.modifier_move_to_index(modifier="fewer", index=0)
        bpy.ops.object.modifier_apply(modifier="fewer")
    info["hand_triangles_before"] = full
    info["skin"] = skin_info
    info["triangles"] = {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in (hands, cuffs, sleeves)}
    os.makedirs(a.out, exist_ok=True)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=os.path.abspath(f"{a.out}/harlan_fp.glb"), export_format="GLB",
                              use_selection=True, export_skins=True, export_apply=True,
                              export_animations=False, export_yup=True,
                              export_vertex_color="ACTIVE")
    with open(f"{a.out}/harlan_fp.json", "w") as fh:
        json.dump(info, fh, indent=1)
    print("fp arms:", json.dumps(info["triangles"]), "kept", counts)


main()
