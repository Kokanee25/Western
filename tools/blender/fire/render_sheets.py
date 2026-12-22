"""The fire library's flipbooks, drawn from its simulations (bake_sims.py): docs/briefs/flames.md, #2166.

    python tools/blender/fire/render_sheets.py [--only=spill] [--sim=build/fire] [--preview=DIR] [--every=8]

Each frame's grids are looked through from the front, near cells to far, as light goes through a fire:
a flame gives light where it burns, most in the thin sheets at its edges (real flames are sheets of
glowing soot), hottest low and in its middle; its smoke, and the soot of the flame itself, hide what's
behind. What's kept is not a colour but what the shader makes one from (assets/textures/fire/):

- `fire_sheets.png`, seven layers of 8 x 8 frames, one over the other. The five flames: R how hot (the
  colour: a black body's, 0 = COLD K to 1 = HOT K), G how much the smoke and soot cover, B how much of
  the fire's own light falls on that smoke (its root), A how bright the flame is (its root, so the faint
  tips keep their steps; in the alpha, the channel the texture's compression keeps best). Then a billow
  of smoke lit from six sides, twice: what's left of the light that came in from the right, the top and
  the eye's side, and the billow's cover; from the left, below and behind.
- `fire_motion.png`, a layer a flame: R G how far each pixel moves to the next frame (0.5 still).
- `fire_sheets.json`, each layer's size, motion and flicker.

Motion is measured between the drawn frames (OpenCV's dense inverse search), so two frames pushed along
it meet halfway. Each sheet loops: its tail is faded into its head.
"""
import json
import os
import sys

import cv2
import numpy as np
from PIL import Image
from scipy import ndimage

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
OUT = os.path.join(ROOT, "assets", "textures", "fire")
ORDER = ["spill", "board", "window", "roof", "figure"]
SIZE, MV = 256, 128  # a frame's pixels in the flames' sheets, and in the motion's
COLD, HOT = 1050.0, 2700.0  # kelvin, as film shows a flame's thin tips and its thick middle


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def through(flame, smoke, cell, look):
    """One frame looked through from the front (y rising away from the eye): bright, hot, cover, lit."""
    f = flame.astype(np.float32) / 255.0
    s = smoke.astype(np.float32) / 255.0
    # Upsampled first where the sheet has more pixels than the simulation has cells: the flame's edge is
    # cut after, so it's as sharp as the sheet.
    gz, gy, gx = np.gradient(f)
    edge = np.sqrt(gz * gz + gy * gy + gx * gx)
    cut = smoothstep(look["from"], look["full"], f)
    # Not the fuel's own bed (a bright bar along the foot): the light comes in over its first hand's breadth.
    up = smoothstep(0.0, look["foot"] / cell, np.arange(f.shape[0], dtype=np.float32))[:, None, None]
    burn = cut * (0.12 + 0.88 * up) * (look["body"] + look["sheet"] * np.clip(edge * look["edge_gain"], 0.0, 1.0))
    heat = np.clip(0.12 + 0.88 * f, 0.0, 1.0)
    glow = burn * (0.25 + 0.75 * f) * cell * look["bright"]
    soot = (s * look["smoke"] + burn * look["soot"]) * cell
    # The light left after what's nearer the eye.
    clear = np.exp(-(np.cumsum(soot, axis=1) - soot * 0.5))
    seen = (glow * clear)
    bright = seen.sum(axis=1)
    hot = (seen * heat).sum(axis=1) / (bright + 1e-6)
    cover = 1.0 - np.exp(-soot.sum(axis=1))
    # The fire's own light on its smoke: the glow spread through the air round it.
    around = ndimage.gaussian_filter(glow, (6, 4, 6)) * 60.0
    only = s * look["smoke"] * cell
    lit = (only * clear * around).sum(axis=1) / ((only * clear).sum(axis=1) + 1e-6)
    return bright, hot, cover, lit


def frame_of(img, w, h):
    """[z up, x] to a frame w x h, y down."""
    return cv2.resize(np.flipud(img).astype(np.float32), (w, h), interpolation=cv2.INTER_CUBIC if img.shape[0] < h else cv2.INTER_AREA)


def looped(a, n, k):
    """n + k frames into n that loop: the tail's k faded into the head."""
    out = a[:n].copy()
    for j in range(k):
        w = smoothstep(0.0, 1.0, (j + 0.5) / k)
        out[j] = a[n + j] * (1.0 - w) + a[j] * w
    return out


def motion(gray):
    """Each frame's motion to the next (pixels, x right, y down), the last's to the first."""
    dis = cv2.DISOpticalFlow_create(cv2.DISOPTICAL_FLOW_PRESET_MEDIUM)
    g = [(np.clip(x, 0, 1) * 255).astype(np.uint8) for x in gray]
    out = []
    for i in range(len(g)):
        fl = dis.calc(g[i], g[(i + 1) % len(g)], None)
        w = ndimage.gaussian_filter(gray[i], 3.0) + 1e-3
        out.append(np.dstack([ndimage.gaussian_filter(fl[..., c] * w, 3.0) / ndimage.gaussian_filter(w, 3.0) for c in (0, 1)]))
    return np.stack(out)


def warp(img, mv, t):
    h, w = img.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    return cv2.remap(img, xx - mv[..., 0] * t, yy - mv[..., 1] * t, cv2.INTER_LINEAR)


def fade_edges(h, w, top, side):
    y = np.linspace(0, 1, h, dtype=np.float32)[:, None]
    x = np.linspace(0, 1, w, dtype=np.float32)[None, :]
    return smoothstep(0, top, y) * smoothstep(0, side, np.minimum(x, 1 - x))


def flames(kind, spec, sim, cfg_man):
    d = os.path.join(sim, kind)
    meta = json.load(open(os.path.join(d, "meta.json")))
    look = {"from": 0.1, "full": 0.3, "body": 0.35, "sheet": 1.0, "edge_gain": 7.0, "bright": 6.0, "smoke": 6.0, "soot": 1.5, "foot": 0.12, "lift": 0.0, "side": 0.06, "skin": 0.0}
    look.update(spec.get("look", {}))
    fl, sm = (np.load(os.path.join(d, k + ".npy"), mmap_mode="r") for k in ("flame", "smoke"))
    cell, n, k = meta["cell"], meta["frames"], meta["blend"]
    lo, hi, top = extent(fl, spec)
    see = seen_past(fl.shape[1:], cell, look["skin"], cfg_man)[:top, :, lo:hi]
    z0 = int(round(look["lift"] / cell))  # the fuel's own bed, a bright bar, left off the bottom
    got = [through((fl[i, :top, :, lo:hi] * see)[z0:], (sm[i, :top, :, lo:hi] * see)[z0:], cell, look) for i in range(n + k)]
    b, t, c, l = (looped(np.stack([frame_of(g[j], SIZE, SIZE) for g in got]), n, k) for j in range(4))
    win = fade_edges(SIZE, SIZE, 0.12, look["side"])
    ref = max(float(np.percentile(b[b > 0.02], 99)), 1e-3) if (b > 0.02).any() else 1.0
    b = np.clip(b / ref, 0, 1) * win
    c = np.clip(c, 0, 1) * win
    l = np.clip(l / ref, 0, 1)
    seen = np.sqrt(b)
    mv = motion(seen)
    # How well two frames meet halfway, against just fading one into the other (the even frames' halves
    # against the odd frames between them).
    err = lambda f: float(np.mean([np.mean((f(i) - seen[i + 1]) ** 2) for i in range(0, n - 2, 4)]))
    big = motion(seen[::2])
    half = err(lambda i: 0.5 * (warp(seen[i], big[i // 2], 0.5) + warp(seen[i + 2], -big[i // 2], 0.5)))
    fade = err(lambda i: 0.5 * (seen[i] + seen[i + 2]))
    small = np.stack([np.dstack([cv2.resize(m[..., j], (MV, MV), interpolation=cv2.INTER_AREA) for j in (0, 1)]) for m in mv]) / SIZE
    rng = float(max(np.percentile(np.abs(small), 99.8), 0.004))
    info = {"size": [round((hi - lo) * cell, 3), round((top - z0) * cell, 3)], "mv_range": round(rng, 5),
            "blend_error": round(half / max(fade, 1e-9), 3),
            "step": round(float(np.mean([np.abs(seen[i + 1] - seen[i]).mean() for i in range(n - 1)])), 5),
            "seam": round(float(np.abs(seen[0] - seen[n - 1]).mean()), 5), "covers": round(float((b > 0.05).mean()), 3),
            "light": [round(float(x), 3) for x in b.mean(axis=(1, 2)) / max(b.mean(), 1e-6)]}
    print("%s: %.2f x %.2f m, motion %.3f of a frame, halfway error %.2f of a plain fade's, drawn on %.0f%%"
          % (kind, *info["size"], rng, info["blend_error"], info["covers"] * 100), flush=True)
    return np.stack([np.clip(t, 0, 1), c, np.sqrt(l), seen], axis=-1), np.clip(small / (2 * rng) + 0.5, 0, 1), info


def seen_past(res, cell, skin, man):
    """How much of each cell shows: all of it, but round a man (`skin` m over 0) nothing behind him, nor the bed
    of flame right at his skin, which would draw the boxes the fuel came off."""
    rz, ry, rx = res
    if skin <= 0.0:
        return np.ones(res, dtype=np.float32)
    z, y, x = np.meshgrid((np.arange(rz) + 0.5) * cell, (np.arange(ry) + 0.5 - ry / 2) * cell, (np.arange(rx) + 0.5 - rx / 2) * cell, indexing="ij")
    body = np.zeros(res, dtype=bool)
    for size, at in man:
        body |= (np.abs(x - at[0]) < size[0] / 2) & (np.abs(y - at[1]) < size[1] / 2) & (np.abs(z - at[2]) < size[2] / 2)
    off = ndimage.distance_transform_edt(~body) * cell
    m = smoothstep(skin * 0.35, skin, off) * (np.maximum.accumulate(body, axis=1) == 0)
    return ndimage.gaussian_filter(m.astype(np.float32), 2.5)


def extent(fl, spec):
    """The part of the simulation the flame uses: its columns either side of the middle, and as high as it
    reaches in a third of its frames (a scrap now and then goes higher: faded out)."""
    m = np.max(fl[::3], axis=2) > 30
    cols = np.nonzero(m.any(axis=(0, 1)))[0]
    rows = np.nonzero(m.any(axis=2).mean(axis=0) > 0.34)[0]
    w = fl.shape[3]
    half = min(int(max(w / 2 - cols.min(), cols.max() - w / 2) * 1.08) + 2, w // 2)
    return w // 2 - half, w // 2 + half, min(int(rows.max() * 1.06) + 2, fl.shape[1])


def smoke_sheets(spec, sim):
    """A billow, lit from six sides: a ball cut out of the middle of a standing column of smoke (`window`: its
    middle's height, its half width), worn away toward its edge so it's the smoke's own shapes that end it."""
    d = os.path.join(sim, "smoke")
    meta = json.load(open(os.path.join(d, "meta.json")))
    sm = np.load(os.path.join(d, "smoke.npy"), mmap_mode="r")
    cell, n, k = meta["cell"], meta["frames"], meta["blend"]
    thick = spec.get("thick", 9.0) * cell
    out = []
    rz, ry, rx = sm.shape[1:]
    mid, half = spec["window"][0] / cell, int(spec["window"][1] / cell)
    z0, x0 = int(mid) - half, rx // 2 - half
    z, y, x = np.meshgrid(np.arange(2 * half) - half, np.arange(ry) - ry / 2, np.arange(2 * half) - half, indexing="ij")
    r = np.sqrt(z * z + y * y + x * x) / half
    worn = smoothstep(0.35, 0.95, r) * 1.35
    top = float(np.percentile(sm[::16, z0:z0 + 2 * half][sm[::16, z0:z0 + 2 * half] > 8], 90)) / 255.0
    for i in range(n + k):
        s = np.clip(sm[i, z0:z0 + 2 * half, :, x0:x0 + 2 * half].astype(np.float32) / 255.0 / top, 0.0, 1.3)
        s = np.clip(s - worn, 0.0, None) * (r < 0.97)
        t = s * thick
        a = 1.0 - np.exp(-t.sum(axis=1))
        eye = np.exp(-(np.cumsum(t, 1) - t * 0.5)) * t
        got = []
        for axis, rev in ((2, True), (0, True), (1, False), (2, False), (0, False), (1, True)):
            q = np.flip(t, axis) if rev else t
            left = np.exp(-(np.cumsum(q, axis) - q * 0.5) * 0.55)
            left = np.flip(left, axis) if rev else left
            left = 0.8 * left + 0.2 * ndimage.gaussian_filter(left, 5)  # light bounced about inside it
            # (carried on past its edge, or it would have a dark rim)
            num, den = (eye * left).sum(axis=1), eye.sum(axis=1)
            got.append((num + ndimage.gaussian_filter(num, 6) * 0.02 + 1e-7) / (den + ndimage.gaussian_filter(den, 6) * 0.02 + 1.4e-7))
        out.append(np.dstack([frame_of(x, SIZE, SIZE) for x in got + [a]]))
    o = looped(np.stack(out), n, k)
    o = np.clip(o, 0, 1)
    return np.concatenate([o[..., 0:3], o[..., 6:7]], -1), o[..., 3:6], {"size": [round(2 * half * cell, 3)] * 2}


def packed(frames):
    n, h, w, c = frames.shape
    g = 8
    frames = np.concatenate([frames] * (g * g // n + 1))[:g * g]  # (a quick look's few frames over again)
    return (frames.reshape(g, g, h, w, c).transpose(0, 2, 1, 3, 4).reshape(g * h, g * w, c) * 255 + 0.5).astype(np.uint8)


def kelvin(t):
    """A black body's colour (linear RGB, green's own scale), CIE by Wyman's fit."""
    wl = np.arange(380, 781, 5) * 1e-9
    g = lambda x, a, m, s1, s2: a * np.exp(-0.5 * ((x - m) / np.where(x < m, s1, s2)) ** 2)
    nm = wl * 1e9
    xyz = np.stack([g(nm, 1.056, 599.8, 37.9, 31.0) + g(nm, 0.362, 442.0, 16.0, 26.7) - g(nm, 0.065, 501.1, 20.4, 26.2),
                    g(nm, 0.821, 568.8, 46.9, 40.5) + g(nm, 0.286, 530.9, 16.3, 31.1), g(nm, 1.217, 437.0, 11.8, 36.0) + g(nm, 0.681, 459.0, 26.0, 13.8)])
    t = np.atleast_1d(np.asarray(t, dtype=np.float64))
    planck = 1.0 / (wl[None] ** 5 * (np.exp(0.0143877 / (wl[None] * t[:, None])) - 1))
    m = np.array([[3.2406, -1.5372, -0.4986], [-0.9689, 1.8758, 0.0415], [0.0557, -0.2040, 1.0570]])
    rgb = np.clip(planck @ xyz.T @ m.T, 0, None)
    return rgb / rgb.max(axis=1, keepdims=True)


def coloured(sheet, bg=(0.02, 0.02, 0.025), energy=9.0):
    """A look at a sheet's frames as the shader draws them."""
    s = sheet
    c = kelvin(COLD + (HOT - COLD) * np.linspace(0, 1, 256))[(s[..., 0] * 255).astype(int)]
    rgb = np.array(bg) * (1 - s[..., 1:2]) + c * (s[..., 3:4] ** 2) * energy + np.array([0.9, 0.35, 0.1]) * (s[..., 2:3] ** 2) * s[..., 1:2] * 0.25
    x = 1 - np.exp(-rgb)
    return (np.clip(x, 0, 1) ** (1 / 2.2) * 255).astype(np.uint8)


def main():
    args = dict(a[2:].split("=", 1) for a in sys.argv[1:] if a.startswith("--") and "=" in a)
    cfg = json.load(open(os.path.join(HERE, "sims.json")))
    sim = os.path.join(ROOT, args.get("sim", "build/fire"))
    out = os.path.join(ROOT, args.get("out", os.path.relpath(OUT, ROOT)))
    os.makedirs(out, exist_ok=True)
    only = args["only"].split(",") if args.get("only") else ORDER + ["smoke"]
    parts = os.path.join(sim, "sheets")
    os.makedirs(parts, exist_ok=True)
    for kind in only:
        spec = cfg["types"][kind]
        if kind == "smoke":
            a, b, info = smoke_sheets(spec, sim)
            np.save(os.path.join(parts, "smoke.npy"), np.concatenate([packed(a), packed(np.concatenate([b, np.ones_like(b[..., :1])], -1))]))
            look = np.concatenate([a[::8, ..., 1:2] * 0.8 + a[::8, ..., 2:3] * 0.2] * 3, -1) * a[::8, ..., 3:4] + 0.25 * (1 - a[::8, ..., 3:4])
            strip = np.concatenate(list((look[:8] * 255).astype(np.uint8)), 1)
        else:
            s, mv, info = flames(kind, spec, sim, cfg["man"])
            np.save(os.path.join(parts, kind + ".npy"), packed(s))
            np.save(os.path.join(parts, kind + "_mv.npy"), packed(np.concatenate([mv, np.zeros_like(mv[..., :1])], -1)))
            wide = info["size"][0] / info["size"][1]
            strip = np.concatenate([cv2.resize(x, (int(300 * wide), 300)) for x in coloured(s[::int(args.get("every", 8))][:8])], 1)
        json.dump(info, open(os.path.join(parts, kind + ".json"), "w"))
        if args.get("preview"):
            os.makedirs(args["preview"], exist_ok=True)
            Image.fromarray(strip).save(os.path.join(args["preview"], kind + ".png"))
    if "--pack" in sys.argv:
        pack(parts, out)


def pack(parts, out):
    """Every layer drawn so far into the game's files."""
    got = [np.load(os.path.join(parts, k + ".npy")) for k in ORDER + ["smoke"]]
    # What's not seen says nothing, and the block compression keeps five or six bits: so does the file.
    for i, a in enumerate(got[:-1]):
        a[(a[..., 3] < 6) & (a[..., 1] < 4)] = 0
    got = [np.where(a > 0, (a & 0xFC) | 2, 0).astype(np.uint8) for a in got]
    Image.fromarray(np.concatenate(got)).save(os.path.join(out, "fire_sheets.png"))
    Image.fromarray(np.concatenate([np.load(os.path.join(parts, k + "_mv.npy")) for k in ORDER])).save(os.path.join(out, "fire_motion.png"))
    # One billow, still, for the particles that only want a puff (the steam, a train's stack).
    a = got[-1][:SIZE, :SIZE]
    Image.fromarray(np.dstack([np.repeat((110 + 145 * (a[..., 1:2] / 255.0)).astype(np.uint8), 3, -1), a[..., 3]])).resize((128, 128), Image.LANCZOS).save(os.path.join(out, "puff.png"))
    json.dump({"_doc": "Written by tools/blender/fire/render_sheets.py --pack: each layer's size in metres (across, up), its motion's range (a share of the frame), how much a frame differs from the next (`step`) and the last from the first (`seam`), how bright each frame is against the mean (FireLook's lights flicker by it).",
               "order": ORDER, "types": {k: json.load(open(os.path.join(parts, k + ".json"))) for k in ORDER}},
              open(os.path.join(out, "fire_sheets.json"), "w"), indent=1)

if __name__ == "__main__":
    main()
