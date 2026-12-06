#!/usr/bin/env python3
"""The dark-third measure (docs/briefs/bounce-light.md B1, #1574): how much of a render is crushed to
black, and whether its darkest part still has texture.

For each image: `black` the share of pixels under 0.02 luminance (linear, Rec. 709 from sRGB);
`dark_hp` the high-pass energy in the darkest 20% of pixels (the mean absolute difference of the
luminance (sRGB, 0-255) from its 5x5 box blur, over those pixels): 0 is flat black, more is stone,
boards and the coffins' sides still readable. Same size images compare; a JPEG's blocks add a little.

    python3 tools/dark_corners.py DIR_BEFORE DIR_AFTER [--views=a,b] [--out=FILE.md]
"""
import argparse
import os
import sys

import numpy as np
from PIL import Image


def load(path, size=None):
    im = Image.open(path).convert("RGB")
    if size and im.size != size:
        im = im.resize(size, Image.LANCZOS)
    return np.asarray(im).astype(np.float64) / 255.0


def measure(rgb):
    lin = np.where(rgb <= 0.04045, rgb / 12.92, ((rgb + 0.055) / 1.055) ** 2.4)
    y = lin[..., 0] * 0.2126 + lin[..., 1] * 0.7152 + lin[..., 2] * 0.0722
    black = float((y < 0.02).mean())
    s = (rgb[..., 0] * 0.2126 + rgb[..., 1] * 0.7152 + rgb[..., 2] * 0.0722) * 255.0
    k = 2
    p = np.pad(s, k, mode="edge")
    c = np.cumsum(np.cumsum(p, 0), 1)
    c = np.pad(c, ((1, 0), (1, 0)))
    n = 2 * k + 1
    blur = (c[n:, n:] - c[:-n, n:] - c[n:, :-n] + c[:-n, :-n]) / (n * n)
    hp = np.abs(s - blur)
    cut = np.quantile(y, 0.2)
    dark = y <= cut
    return {"black": black, "dark_hp": float(hp[dark].mean()), "dark_mean": float(s[dark].mean())}


def find(d, view):
    for ext in (".png", ".jpg"):
        p = os.path.join(d, view + ext)
        if os.path.exists(p):
            return p
    return None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("before")
    ap.add_argument("after")
    ap.add_argument("--views", default="rack,coffins,embalming,embalming_shelves,ice,ice_bin")
    ap.add_argument("--out")
    a = ap.parse_args()
    rows = ["| view | black before | after | dark texture before | after | dark mean before | after |",
            "| --- | --- | --- | --- | --- | --- | --- |"]
    for v in a.views.split(","):
        pb, pa = find(a.before, v), find(a.after, v)
        if not pb or not pa:
            rows.append(f"| {v} | missing | | | | | |")
            continue
        after = load(pa)
        before = load(pb, (after.shape[1], after.shape[0]))
        mb, ma = measure(before), measure(after)
        rows.append(f"| {v} | {mb['black']:.1%} | {ma['black']:.1%} | {mb['dark_hp']:.2f} | {ma['dark_hp']:.2f} | "
                    f"{mb['dark_mean']:.1f} | {ma['dark_mean']:.1f} |")
    text = "\n".join(rows) + "\n"
    print(text)
    if a.out:
        with open(a.out, "w") as f:
            f.write(text)


if __name__ == "__main__":
    sys.exit(main())
