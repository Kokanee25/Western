#!/usr/bin/env python3
"""Footfall's lanes measured (#1789): how wide a building's worn lanes are, and how much floor is worn.

For each footfall map (assets/textures/footfall/<spec>_<level>.png, R 0..1 at 10 cm a pixel), every ridge
pixel (a lane's middle: highest across the lane, found from the smoothed map's Hessian) has its
cross-section sampled across the lane and its width at half its peak measured. Printed per map: the
median half-peak width over the lanes (dwell spots, round rather than long, are left out), the
busiest fifth's (the main lanes), the widest quarter's, and the share of floor with R > 0.2.

    python3 tools/footfall_lanes.py [--maps=store_ground,saloon_b_ground] [--dir=assets/textures/footfall]
"""
import argparse
import os

import numpy as np
from PIL import Image

PX = 0.1


def _smooth(a, s=1.0):
    r = int(np.ceil(s * 3))
    x = np.arange(-r, r + 1)
    k = np.exp(-0.5 * (x / s) ** 2)
    k /= k.sum()
    p = np.pad(a, r, mode="edge")
    p = np.apply_along_axis(lambda v: np.convolve(v, k, "valid"), 0, p)
    return np.apply_along_axis(lambda v: np.convolve(v, k, "valid"), 1, p)


def _sample(a, y, x):
    h, w = a.shape
    if x < 0 or y < 0 or x > w - 1 or y > h - 1:
        return 0.0
    x0, y0 = int(x), int(y)
    x1, y1 = min(x0 + 1, w - 1), min(y0 + 1, h - 1)
    fx, fy = x - x0, y - y0
    return (a[y0, x0] * (1 - fx) * (1 - fy) + a[y0, x1] * fx * (1 - fy)
            + a[y1, x0] * (1 - fx) * fy + a[y1, x1] * fx * fy)


def lanes(a, floor=0.25, step=0.25, reach=25):
    """[(width_m, peak)] at each ridge pixel whose peak is over `floor`."""
    s = _smooth(a, 1.0)
    gy, gx = np.gradient(s)
    hyy, hyx = np.gradient(gy)
    hxy, hxx = np.gradient(gx)
    out = []
    h, w = a.shape
    for y in range(2, h - 2):
        for x in range(2, w - 2):
            v = a[y, x]
            if v < floor:
                continue
            # The Hessian's most bending direction: across the lane.
            m = np.array([[hxx[y, x], (hxy[y, x] + hyx[y, x]) * 0.5], [(hxy[y, x] + hyx[y, x]) * 0.5, hyy[y, x]]])
            ev, evec = np.linalg.eigh(m)
            across = evec[:, 0]  # most negative eigenvalue
            along_bend = ev[1]
            if ev[0] > -1e-4:
                continue
            # A lane, not a spot: little bend along it beside the bend across.
            if along_bend < 0 and abs(along_bend) > 0.5 * abs(ev[0]):
                continue
            dx, dy = across
            # A ridge pixel: no higher a half pixel either side across the lane.
            if _sample(s, y + dy * 0.7, x + dx * 0.7) > s[y, x] or _sample(s, y - dy * 0.7, x - dx * 0.7) > s[y, x]:
                continue
            half = v * 0.5
            width = 0.0
            ok = True
            for sgn in (1.0, -1.0):
                t = 0.0
                while True:
                    t += step
                    if t > reach:
                        ok = False
                        break
                    if _sample(a, y + dy * t * sgn, x + dx * t * sgn) < half:
                        width += t
                        break
            if ok:
                out.append((width * PX, v))
    return out


def report(path):
    a = np.asarray(Image.open(path).convert("L")).astype(float) / 255.0
    ls = lanes(a)
    share = float((a > 0.2).mean())
    worn = a[a > 0.004]
    if not ls:
        return {"median": 0.0, "q75": 0.0, "share": share, "n": 0}
    w = np.array([l[0] for l in ls])
    pk = np.array([l[1] for l in ls])
    busy = w[pk >= np.percentile(pk, 80)]
    return {"median": float(np.median(w)), "q75": float(np.percentile(w, 75)), "busy": float(np.median(busy)),
            "share": share, "n": len(ls), "worn_share": float(worn.size) / a.size}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--maps", default="store_ground,saloon_b_ground,undertaker_ground")
    ap.add_argument("--dir", default="assets/textures/footfall")
    o = ap.parse_args()
    print("map | lane half-peak width, median (m) | the busiest fifth's (m) | widest quarter from (m) | floor R > 0.2 | ridge px")
    for m in o.maps.split(","):
        p = os.path.join(o.dir, m + ".png")
        if not os.path.exists(p):
            print(m, "missing")
            continue
        r = report(p)
        print("%s | %.2f | %.2f | %.2f | %.1f%% | %d" % (m, r["median"], r.get("busy", 0.0), r["q75"], r["share"] * 100.0, r["n"]))


if __name__ == "__main__":
    main()
