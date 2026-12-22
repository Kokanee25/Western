#!/usr/bin/env python3
"""The MetaHuman skin's pre-integrated diffuse (#2127): how much light a curved patch of skin gives
back at each angle to the light, light scattered round the curve under it (the red terminator).

Penner and Borshukov, "Pre-Integrated Skin Shading", GPU Pro 2 (2011): for a ring of radius r lit at
angle theta, the diffuse is the clamped cosine blurred round the ring by skin's diffusion profile,

    D(theta, r) = integral cos+(theta + x) R(2 r sin(x / 2)) dx / integral R(2 r sin(x / 2)) dx,

x over the ring. R is d'Eon and Luebke's six Gaussians fitted to measured skin ("Advanced Techniques
for Realistic Real-Time Skin Rendering", GPU Gems 3, ch. 14, 2007; variances in mm^2, RGB weights):
the same published profile Godot's own skin transmittance uses.

The table: u is N.L from -1 to 1, v the curvature 1/r as sqrt(c / C_MAX) (c in 1/mm, C_MAX 1/mm: a
cheek is ~0.03, a nose ~0.12, lips ~0.2, an ear's rim ~0.5-1). Stored as sqrt(D) in 8 bits (finer in
the shadow side); the shader squares it. Writes src/bodies/shaders/skin_preintegrated.png.

    python3 tools/characters/skin_lut.py [--check]
"""
import math
import os
import sys
import zlib
import struct

import numpy as np

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "src", "bodies", "shaders", "skin_preintegrated.png")
W, H = 128, 64
C_MAX = 1.0  # 1/mm at the table's top
# d'Eon and Luebke 2007, table 14-1 (skin): (variance mm^2, (r, g, b) weight).
PROFILE = [
    (0.0064, (0.233, 0.455, 0.649)),
    (0.0484, (0.100, 0.336, 0.344)),
    (0.187, (0.118, 0.198, 0.000)),
    (0.567, (0.113, 0.007, 0.007)),
    (1.99, (0.358, 0.004, 0.000)),
    (7.41, (0.078, 0.000, 0.000)),
]


def profile(d):
    """R(d) for each channel at distances d (mm): shape d.shape + (3,)."""
    out = np.zeros(d.shape + (3,))
    for v, w in PROFILE:
        g = np.exp(-d * d / (2.0 * v)) / (2.0 * math.pi * v)
        out += g[..., None] * np.array(w)
    return out


def table():
    x = np.linspace(-math.pi, math.pi, 2049)
    dx = x[1] - x[0]
    theta = np.arccos(np.clip(np.linspace(-1.0, 1.0, W), -1.0, 1.0))
    out = np.zeros((H, W, 3))
    for j in range(H):
        v = j / (H - 1)
        c = v * v * C_MAX
        if c < 1e-6:
            out[j] = np.maximum(np.cos(theta), 0.0)[:, None]
            continue
        r = 1.0 / c
        w = profile(2.0 * r * np.abs(np.sin(x / 2.0)))  # (n, 3)
        norm = w.sum(axis=0) * dx
        lit = np.maximum(np.cos(theta[:, None] + x[None, :]), 0.0)  # (W, n)
        out[j] = (lit @ w) * dx / norm
    return out


def write_png(path, rgb8):
    h, w, _ = rgb8.shape
    raw = b"".join(b"\x00" + rgb8[y].tobytes() for y in range(h))
    def chunk(t, data):
        return struct.pack(">I", len(data)) + t + data + struct.pack(">I", zlib.crc32(t + data) & 0xFFFFFFFF)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")
    with open(path, "wb") as f:
        f.write(png)


def main():
    t = table()
    rgb8 = np.clip(np.round(np.sqrt(np.clip(t, 0.0, 1.0)) * 255.0), 0, 255).astype(np.uint8)
    # Row 0 (flat skin) must be the plain clamped cosine; a lit ear's rim keeps red past the terminator.
    flat = rgb8[0, :, 0].astype(float) / 255.0
    cosv = np.sqrt(np.maximum(np.linspace(-1, 1, W), 0.0))
    assert np.abs(flat - cosv).max() < 0.01, "the flat row isn't the cosine"
    ear = t[H - 1, W // 2]  # N.L = 0 at the table's top curvature
    assert ear[0] > ear[1] > ear[2] and ear[0] > 0.05, "no red at the terminator: %s" % (ear,)
    if "--check" in sys.argv:
        print("ok: flat row = cosine; at N.L 0, c %.2f/mm: rgb %.3f %.3f %.3f" % (C_MAX, *ear))
        return
    write_png(os.path.normpath(OUT), rgb8)  # the image's top row is flat skin (UV v 0)
    print("wrote %s (%dx%d); at N.L 0, c %.2f/mm: rgb %.3f %.3f %.3f" % (os.path.normpath(OUT), W, H, C_MAX, *ear))


if __name__ == "__main__":
    main()
