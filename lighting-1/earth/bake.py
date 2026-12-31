"""Bake Main Street's terrain channels. Offline only. Requires NumPy, SciPy and Pillow."""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import zoom

# 32 samples per metre, texel centres in Valley X and Z. Half a metre
# beyond each end of Main Street, just behind the walks along its sides.
W, H = 8192, 512
x = (np.arange(W, dtype=np.float32)[None, :] + .5) / 32 - 125.5
z = (np.arange(H, dtype=np.float32)[:, None] + .5) / 32 - 8
rng = np.random.default_rng(1884)


def noise(length, width=None):
    """Unit-variance lattice values, cubic interpolation, lengths in metres."""
    rows = round(16 / width) + 1 if width else 1
    cols = round(256 / length) + 1
    grid = rng.standard_normal((rows, cols), dtype=np.float32)
    return zoom(grid, (H / rows if width else 1, W / cols), mode="reflect")


def smooth(lo, hi, v):
    t = np.clip((v - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def bake():
    # Hardpan survives where traffic scours away windblown fines. Vary
    # resistance across a wheel pair, so one wheel can cut a deeper track.
    pan = noise(2.6, 1.5) + .55 * noise(.74, .58) + .3 * noise(.22, .18)
    grain = noise(.095, .072)
    stones = noise(.56, .38) + .65 * noise(.2, .14) + .46 * grain
    bed = np.zeros((H, W), np.float32)
    lip = np.zeros_like(bed)
    traffic = np.zeros_like(bed)
    # Two travelled ways, an occasional centre pass and a couple of wagons
    # that drew close to the hitching rails. Use the game's 1.55 m gauge.
    for offset, weight in ((-2.25, 1), (2.1, .95), (.08, .72), (-4.18, .46), (4.38, .52)):
        path = offset + .43 * noise(13) + .19 * noise(4.7) + .044 * noise(1.35)
        use = weight * (.16 + .84 * smooth(-1.05, .72, noise(5.5) + .4 * noise(1.85)))
        d = z - path
        traffic = np.maximum(traffic, use * (1 - smooth(.48, 1.54, abs(d))))
        for sign in (-1, 1):
            # Break across old tracks at the crossroads. Vary the breadth of
            # crumbled shoulders independently of the pressed wheel centre.
            wear = .12 + .88 * smooth(-.95, .95, pan * .54 + noise(1.65) + .35 * stones)
            width = np.clip(.118 + .03 * noise(.92) + .012 * pan, .069, .196)
            dist = abs(d - sign * .775 + .012 * noise(.28) + .008 * stones)
            q = dist / width
            cut = use * wear * (.33 + .67 * smooth(2, 9, abs(x)))
            trough = np.exp(-q*q) * .74 + np.exp(-.24*q*q) * .26
            bed = np.maximum(bed, cut * trough)
            lip = np.maximum(lip, cut * np.exp(-((q - 1.55) / .76)**2))

    # Broken fines carried out of the lanes, coarse aggregate showing in
    # irregular islands. Wind and traffic stretch the smallest streaks.
    edge = smooth(3.3, 7.4, abs(z) + .36 * pan)
    wash = noise(4.7, 2.8) + .67 * noise(1.85, .6) + .48 * noise(.54, .22)
    streak = .5 * noise(1.4, .115) + .3 * noise(.3, .064)
    dust = smooth(-1.65, 1.75, .68 * wash + .5 * pan + streak + .24 * stones
                  + .42 * edge + .65 * lip - 1.05 * bed)
    gravel = smooth(-.48, 1.74, .78 * stones + .56 * pan - .45 * wash
                    + 1.08 * edge - .63 * traffic - 1.15 * bed)
    traffic = np.clip(traffic + .11 * streak + .08 * pan + .43 * bed, 0, 1)
    # R stores a signed profile. 192 is level. In the stock 11 cm depth
    # scale most of the relief is millimetres, with isolated deeper cuts.
    relief = -.51 * bed + .105 * lip + .026 * pan + .018 * stones + .015 * grain
    channels = [192 + 255 * relief, 255 * traffic, 255 * dust, 255 * gravel]
    pixels = np.clip(np.rint(np.stack(channels, axis=-1)), 0, 255).astype(np.uint8)
    Image.fromarray(pixels).save(Path(__file__).with_name("wear.png"))


if __name__ == "__main__":
    bake()
