#!/usr/bin/env python3
"""The valley's trees' foliage (#2301; ValleyTrees' crowns): four forked twigs of cottonwood leaves and four boughs of
ponderosa needles, drawn from their own measurements, each kind one 2 x 2 sheet (colour and alpha) for
src/art/leaf_cards.gdshader. Nothing scanned or copied.

    python3 tools/textures/leaf_sprays.py            # -> assets/textures/foliage/<kind>_sprays.png

A narrowleaf/plains cottonwood's leaf is a blunt triangle 5-10 cm long on a long stalk that lets it hang and flutter
(USDA Fire Effects Information System, Populus deltoides); a spray here is 1.5 m of branch with leaves at that scale. A ponderosa's needles are 12-25 cm, in threes, held in brushes at the twigs' ends
with bare twig behind them (the same source, Pinus ponderosa): a bough here is 1.6 m.
"""
import math, os, random
from PIL import Image, ImageDraw, ImageFilter

CELL, SS = 512, 3
OUT = os.path.join(os.path.dirname(__file__), "../../assets/textures/foliage")


def leaf(d, x, y, a, size, col, rnd):
    """One leaf: its base at (x, y), pointing along `a`, `size` px long, seen at some tilt."""
    tilt = rnd.uniform(0.35, 1.0)
    pts = [(0, 0), (0.10, 0.36), (0.26, 0.47), (0.48, 0.38), (0.72, 0.20), (1.0, 0.0)]
    pts = pts + [(u, -v) for u, v in reversed(pts[1:-1])]
    ca, sa = math.cos(a), math.sin(a)
    def at(u, v):
        v *= tilt
        return (x + (u * ca - v * sa) * size, y + (u * sa + v * ca) * size)
    d.polygon([at(u, v) for u, v in pts], fill=col)
    # One half in its own shade, and the pale midrib.
    shade = tuple(int(c * 0.80) for c in col[:3]) + (255,)
    d.polygon([at(0, 0)] + [at(u, v) for u, v in pts[1:5]] + [at(1, 0)], fill=shade)
    rib = tuple(min(255, int(c * 1.22) + 8) for c in col[:3]) + (255,)
    d.line([at(0, 0), at(0.9, 0)], fill=rib, width=max(1, int(size * 0.03)))


def spray(rnd):
    n = CELL * SS
    im = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    twigs = []
    x0, y0 = n * 0.5, n * 0.97
    main = -math.pi / 2 + rnd.uniform(-0.12, 0.12)
    tip = (x0 + math.cos(main) * n * 0.74, y0 + math.sin(main) * n * 0.74)
    twigs.append(((x0, y0), tip))
    for k in range(9):
        t = 0.14 + 0.1 * k
        bx, by = x0 + (tip[0] - x0) * t, y0 + (tip[1] - y0) * t
        a = main + (1 if k % 2 else -1) * rnd.uniform(0.6, 1.15)
        run = n * rnd.uniform(0.28, 0.44) * (1.12 - 0.5 * t)
        ex, ey = bx + math.cos(a) * run, by + math.sin(a) * run
        twigs.append(((bx, by), (ex, ey)))
        for j in range(2):
            u = rnd.uniform(0.3, 0.75)
            b = a + rnd.choice([-1, 1]) * rnd.uniform(0.5, 1.0)
            r = run * rnd.uniform(0.3, 0.5)
            sx, sy = bx + (ex - bx) * u, by + (ey - by) * u
            twigs.append(((sx, sy), (sx + math.cos(b) * r, sy + math.sin(b) * r)))
    for (ax, ay), (bx, by) in twigs:
        d.line([(ax, ay), (bx, by)], fill=(92, 80, 58, 255), width=int(n * 0.004))
    leaves = []
    for (ax, ay), (bx, by) in twigs:
        a = math.atan2(by - ay, bx - ax)
        count = 22 if (ax, ay) == (x0, y0) else 14
        for k in range(count):
            t = rnd.uniform(0.2, 1.05)
            side = rnd.choice([-1, 1])
            la = a + side * rnd.uniform(0.3, 1.5)
            stalk = n * rnd.uniform(0.012, 0.035)
            px, py = ax + (bx - ax) * t, ay + (by - ay) * t
            if not n * 0.05 < px < n * 0.95 or py < n * 0.06:
                continue
            leaves.append((px, py, px + math.cos(la) * stalk, py + math.sin(la) * stalk,
                           la * 0.75 + (math.pi / 2) * 0.25 + rnd.uniform(-0.4, 0.4)))
    rnd.shuffle(leaves)
    for i, (px, py, lx, ly, la) in enumerate(leaves):
        depth = i / len(leaves)                       # the first drawn lie behind, in the others' shade
        v = (0.50 + 0.50 * depth) * rnd.uniform(0.86, 1.12)
        warm = rnd.random() ** 6                      # a few turning, as in a dry late summer
        base = (104 + 62 * warm, 122 + 22 * warm, 58 - 6 * warm)
        col = tuple(max(0, min(255, int(c * v))) for c in base) + (255,)
        d.line([(px, py), (lx, ly)], fill=(120, 116, 66, 255), width=max(1, int(n * 0.0025)))
        leaf(d, lx, ly, la, n * rnd.uniform(0.046, 0.074), col, rnd)
    return finish(im)


def bough(rnd):
    """A ponderosa's bough: a drooping branch, twigs off it, a brush of long needles round each twig's end."""
    n = CELL * SS
    im = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    x0, y0 = n * 0.5, n * 0.98
    main = -math.pi / 2 + rnd.uniform(-0.15, 0.15)
    ends, twigs = [], []
    tip = (x0 + math.cos(main) * n * 0.80, y0 + math.sin(main) * n * 0.80)
    twigs.append(((x0, y0), tip, 0.010))
    ends.append((tip, main))
    for k in range(12):
        t = 0.18 + 0.065 * k
        bx, by = x0 + (tip[0] - x0) * t, y0 + (tip[1] - y0) * t
        a = main + (1 if k % 2 else -1) * rnd.uniform(0.55, 1.0)
        run = n * rnd.uniform(0.27, 0.46) * (1.2 - 0.6 * t)
        ex, ey = bx + math.cos(a) * run, by + math.sin(a) * run
        twigs.append(((bx, by), (ex, ey), 0.006))
        ends.append(((min(max(ex, n * 0.12), n * 0.88), ey), a))
        if rnd.random() < 0.6:
            b = a + rnd.choice([-1, 1]) * rnd.uniform(0.4, 0.8)
            r = run * rnd.uniform(0.4, 0.6)
            mx, my = (bx + ex) / 2, (by + ey) / 2
            twigs.append(((mx, my), (mx + math.cos(b) * r, my + math.sin(b) * r), 0.005))
            ends.append(((mx + math.cos(b) * r, my + math.sin(b) * r), b))
    for p, q, w in twigs:
        d.line([p, q], fill=(84, 66, 50, 255), width=int(n * w))
    rnd.shuffle(ends)
    for i, ((ex, ey), a) in enumerate(ends):
        v = 0.55 + 0.45 * i / len(ends)
        for k in range(120):
            back = rnd.uniform(0.0, 0.07) * n             # the brush runs a little way back down the twig
            px, py = ex - math.cos(a) * back, ey - math.sin(a) * back
            la = a + rnd.gauss(0.0, 0.62)
            size = n * rnd.uniform(0.075, 0.125) * (1.0 - 0.25 * min(1.0, abs(la - a)))
            shade = v * rnd.uniform(0.72, 1.2)
            old = rnd.random() < 0.05
            base = (128, 104, 60) if old else (86, 100, 54)
            col = tuple(max(0, min(255, int(c * shade))) for c in base) + (255,)
            bend = rnd.uniform(-0.18, 0.18)
            mx, my = px + math.cos(la) * size * 0.55, py + math.sin(la) * size * 0.55
            d.line([(px, py), (mx, my), (mx + math.cos(la + bend) * size * 0.45, my + math.sin(la + bend) * size * 0.45)],
                   fill=col, width=max(2, int(n * 0.0032)))
    return finish(im)


def finish(im):
    # Colour bled out under the alpha so the mips don't draw a dark rim.
    small = im.resize((CELL, CELL), Image.LANCZOS)
    alpha = small.getchannel("A")
    fill = small.copy()
    for r in (2, 4, 8, 16, 32):
        blur = fill.filter(ImageFilter.GaussianBlur(r))
        px, bl = fill.load(), blur.load()
        for yy in range(CELL):
            for xx in range(CELL):
                p, q = px[xx, yy], bl[xx, yy]
                if p[3] < 250 and q[3] > 2:
                    s = 255.0 / q[3]
                    px[xx, yy] = (min(255, int(q[0] * s)), min(255, int(q[1] * s)), min(255, int(q[2] * s)), 255) if p[3] == 0 else (p[0], p[1], p[2], 255)
    fill.putalpha(alpha)
    return fill


def main():
    os.makedirs(OUT, exist_ok=True)
    for kind, draw, under in (("cottonwood", spray, (90, 104, 52, 0)), ("pine", bough, (70, 82, 44, 0))):
        rnd = random.Random(1882)
        sheet = Image.new("RGBA", (CELL * 2, CELL * 2), under)
        for k in range(4):
            sheet.paste(draw(rnd), ((k % 2) * CELL, (k // 2) * CELL))
        path = os.path.normpath(os.path.join(OUT, kind + "_sprays.png"))
        sheet.save(path, optimize=True)
        a = sheet.getchannel("A").tobytes()
        print("%s: %d KB, %.0f%% leaf" % (path, os.path.getsize(path) // 1024, 100.0 * sum(v > 127 for v in a) / len(a)))


main()
