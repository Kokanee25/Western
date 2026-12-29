#!/usr/bin/env python3
"""Cottonwood leaf sprays (#2301; ValleyTrees' near crowns): four forked twigs of leaves drawn from a leaf's own
measurements, as one 2 x 2 sheet (colour and alpha) for src/art/leaf_cards.gdshader. Nothing scanned or copied.

    python3 tools/textures/leaf_sprays.py            # -> assets/textures/foliage/cottonwood_sprays.png

A narrowleaf/plains cottonwood's leaf is a blunt triangle 5-10 cm long on a long stalk that lets it hang and flutter
(USDA Fire Effects Information System, Populus deltoides); a spray here is 1.5 m of branch with leaves at that scale.
"""
import math, os, random
from PIL import Image, ImageDraw, ImageFilter

CELL, SS = 512, 3
OUT = os.path.join(os.path.dirname(__file__), "../../assets/textures/foliage/cottonwood_sprays.png")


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
    rnd = random.Random(1882)
    sheet = Image.new("RGBA", (CELL * 2, CELL * 2), (90, 104, 52, 0))
    for k in range(4):
        sheet.paste(spray(rnd), ((k % 2) * CELL, (k // 2) * CELL))
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    sheet.save(OUT, optimize=True)
    a = sheet.getchannel("A").tobytes()
    print("%s: %d KB, %.0f%% leaf" % (os.path.normpath(OUT), os.path.getsize(OUT) // 1024, 100.0 * sum(v > 127 for v in a) / len(a)))


main()
