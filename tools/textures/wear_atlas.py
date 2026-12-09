#!/usr/bin/env python3
"""The wear atlas (docs/briefs/material-layers.md, "The texture factory's part"; #964 M3): one tileable RGBA
breakup texture for the material layers (src/render/wear_layers.gdshaderinc, `wear_atlas`), made from CC0 scans
already in the library (assets/textures/scans/, fetched by .github/workflows/scans.yml, credited in CREDITS.md).
Every source tiles, and every step here (resize, blur, high-pass by a wrapped blur, rank-normalise) keeps that.

  R grime:   blotches of ground dirt (Poly Haven `dirt`, its value at a few centimetres to a quarter metre)
  G speckle: dust and grit (`dry_ground_rocks`, its finest detail)
  B scuff:   rubbed, streaky patches (`white_rough_plaster`'s trowel marks)
  A cracks:  the dark network of a dried riverbed (`mud_cracked_dry_riverbed_002`): tide edges, packed joints

Each channel is rank-normalised (its histogram flattened to 0-1), so a threshold in the shader means the same
share of the surface in every channel. Run: python3 tools/textures/wear_atlas.py [--size=1024]
"""
import sys
import numpy as np
from PIL import Image

SCANS = "assets/textures/scans"
OUT = "assets/textures/wear/wear_atlas.png"


def lum(sid: str, size: int) -> np.ndarray:
    im = Image.open(f"{SCANS}/{sid}/albedo.jpg").convert("L").resize((size, size), Image.LANCZOS)
    return np.asarray(im, dtype=np.float32) / 255.0


def wrap_blur(a: np.ndarray, r: float) -> np.ndarray:
    """A Gaussian blur (sigma `r` px) that wraps round the edges as the scan tiles: done in the frequency domain."""
    n = a.shape[0]
    f = np.fft.fftfreq(n)
    k = np.exp(-2.0 * (np.pi * r) ** 2 * (f[:, None] ** 2 + f[None, :] ** 2))
    return np.real(np.fft.ifft2(np.fft.fft2(a) * k)).astype(np.float32)


def rank(a: np.ndarray) -> np.ndarray:
    flat = a.ravel()
    order = flat.argsort(kind="stable")
    out = np.empty_like(flat)
    out[order] = np.linspace(0.0, 1.0, flat.size, dtype=np.float32)
    return out.reshape(a.shape)


def main() -> int:
    size = 1024
    for a in sys.argv[1:]:
        if a.startswith("--size="):
            size = int(a.split("=")[1])
    s = size / 1024.0
    # R: the dirt's broad value, its very broadest lift taken off (no lighting gradient), a little softened.
    d = lum("dirt", size)
    r = wrap_blur(d, 3.0 * s) - wrap_blur(d, 90.0 * s)
    # G: the rocks' finest grain: the speckle.
    g0 = lum("dry_ground_rocks", size)
    g = g0 - wrap_blur(g0, 4.0 * s)
    # B: the plaster's trowel streaks, mid-scale.
    b0 = lum("white_rough_plaster", size)
    b = wrap_blur(b0, 1.5 * s) - wrap_blur(b0, 40.0 * s)
    # A: the cracks: dark lines against their neighbourhood, inverted so a crack is high.
    a0 = lum("mud_cracked_dry_riverbed_002", size)
    a = wrap_blur(a0, 12.0 * s) - wrap_blur(a0, 1.0 * s)
    rgba = np.stack([rank(c) for c in (r, g, b, a)], axis=-1)
    Image.fromarray((rgba * 255.0 + 0.5).clip(0, 255).astype(np.uint8), mode="RGBA").save(OUT, optimize=True)
    print(f"wrote {OUT} ({size} px)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
