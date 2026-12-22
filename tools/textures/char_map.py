"""Charred timber's map (docs/briefs/flames.md, #2166): assets/textures/fire/char_map.png, 512 square, a
tile 0.64 m along the grain (U) and across. Our own, by rule:

- R the cracks: burnt wood shrinks and breaks into blocks across and along the grain ("alligatoring"), a
  cell pattern longer along the grain, wandering, the cracks wide in places; 1 in a crack's middle, 0 on a block.
- G which wood the char reaches first: broad patches streaked along the grain, evenly spread 0 to 1 (so a
  board half charred is half of it: RoomLight.charred_albedo counts on that).
- B each block's own shade, ash-grey here and there, with the wood's fibre in it.

    python3 tools/textures/char_map.py
"""
import os

import numpy as np
from PIL import Image
from scipy import ndimage

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "textures", "fire", "char_map.png")
N = 512
rng = np.random.default_rng(2166)


def noise(cx, cy, octaves=4):
    """Tiling smooth noise, cx by cy waves across the tile, 0 to 1."""
    out = np.zeros((N, N))
    for o in range(octaves):
        g = rng.standard_normal((cy << o, cx << o))
        z = ndimage.zoom(np.pad(g, 3, mode="wrap"), (N / (cy << o), N / (cx << o)), order=3, mode="grid-wrap", grid_mode=True)
        py, px = round(3 * N / (cy << o)), round(3 * N / (cx << o))
        out += z[py:py + N, px:px + N] * 0.55 ** o
    return (out - out.min()) / (out.max() - out.min())


def cells(nx, ny, jitter, warp):
    """How far each point is from the crack between its block and the next (in blocks), and its block's number."""
    y, x = np.mgrid[0:N, 0:N] / N
    x = x + (noise(5, 9, 3) - 0.5) * warp
    y = y + (noise(9, 5, 3) - 0.5) * warp
    px, py = x * nx, y * ny
    jx, jy = rng.random((ny, nx)) * jitter, rng.random((ny, nx)) * jitter
    best = np.full((2, N, N), 9.0)
    ident = np.zeros((N, N))
    ids = rng.random((ny, nx))
    for dy in range(-2, 3):
        for dx in range(-2, 3):
            ix, iy = np.floor(px).astype(int) + dx, np.floor(py).astype(int) + dy
            a, b = ix % nx, iy % ny
            # (blocks: the longer of the two ways, softened, not the round distance)
            ux, uy = np.abs(ix + 0.5 + jx[b, a] - jitter / 2 - px), np.abs(iy + 0.5 + jy[b, a] - jitter / 2 - py)
            d = (ux ** 3 + uy ** 3) ** (1 / 3)
            near = d < best[0]
            best[1] = np.where(near, best[0], np.minimum(best[1], d))
            ident = np.where(near, ids[b, a], ident)
            best[0] = np.where(near, d, best[0])
    return best[1] - best[0], ident


def even(a):
    """The same picture with its values spread evenly over 0 to 1."""
    r = np.empty(a.size)
    r[np.argsort(a, axis=None)] = np.linspace(0, 1, a.size)
    return r.reshape(a.shape)


big, block = cells(13, 24, 0.75, 0.05)
small, _ = cells(30, 46, 0.8, 0.03)
wide = 0.05 + 0.13 * noise(4, 6, 2)
crack = np.clip(1.0 - big / wide, 0, 1) ** 0.8
crack = np.maximum(crack, 0.45 * np.clip(1.0 - small / 0.09, 0, 1) * (noise(5, 5, 2) > 0.5))
lead = even(0.75 * noise(3, 7, 5) + 0.25 * noise(8, 60, 2))
fibre = noise(6, 128, 2)
shade = np.clip(0.55 * block + 0.3 * fibre + 0.35 * (noise(6, 8, 3) - 0.5), 0, 1)
img = np.dstack([crack, lead, shade])
Image.fromarray((img.clip(0, 1) * 255 + 0.5).astype(np.uint8)).save(OUT, optimize=True)
