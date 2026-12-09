#!/usr/bin/env python3
"""Saloon B's bar room at night as numbers (#1768): from night_lights.gd's JSON, the light on the floor
(and on a face, a vertical surface turned to the nearest lamp... or away) at a grid over the bar room,
by Godot's omni and spot falloff (no shadows, as the lamps draw), plus the room's probe fill. Prints the
pools' contrast: the floor's brightest tenth over its darkest tenth, the share of the floor the fill
alone lights (the fill's share of the light where it's darkest), and a coarse map.

    python3 experiments/building_lab/saloon_b/night_pools.py build/nl/base.json [--fill=E] [--atten=A] [--range=X] [--energy=X] [--map]

--fill / --atten / --range: what-ifs on the dump (the probe's energy; the lamps' attenuation; their range x).
The numbers are light before the grade and exposure: a ratio, not a picture. Godot's diffuse from a light
and from the ambient are compared as energy x falloff x cos against the probe's energy (both x albedo).
"""
import json
import math
import sys

BAR_ROOM = (0.4, 12.4, 0.4, 13.5)  # x0, x1, z0, z1 in the building's space (the bar room and the well under it)
FLOOR_Y = 0.95


def falloff(d, reach, att):
    nd = (d / max(reach, 0.001)) ** 4
    w = max(1.0 - nd, 0.0)
    return w * w * max(d, 0.0001) ** (-att)


def light_at(lights, p, n, atten=None, rng=1.0, gain=1.0):
    tot = 0.0
    for l in lights:
        lp = l["pos"]
        v = [lp[i] - p[i] for i in range(3)]
        d = math.sqrt(sum(x * x for x in v))
        if d < 0.05:
            continue
        L = [x / d for x in v]
        cos = sum(L[i] * n[i] for i in range(3))
        if cos <= 0:
            continue
        lum = 0.2126 * l["colour"][0] + 0.7152 * l["colour"][1] + 0.0722 * l["colour"][2]
        a = l.get("attenuation", 1.0)
        r = l.get("range", 5.0)
        if l["kind"] == "OmniLight3D" and l["parent"] not in ("Building_saloon",) and l["parent"] != "StoveFire":
            if atten is not None:
                a = atten
            r *= rng
        f = falloff(d, r, a)
        if l["kind"] == "OmniLight3D" and l["parent"] not in ("Building_saloon", "StoveFire"):
            f *= gain
        if l["kind"] == "SpotLight3D":
            dirv = l["dir"]
            c = -sum(L[i] * dirv[i] for i in range(3))
            ca = math.cos(math.radians(l["angle"]))
            if c <= ca:
                continue
            t = (1 - c) / (1 - ca)
            f *= max(1 - t ** l.get("angle_attenuation", 1.0), 0)
        tot += l["energy"] * f * cos * lum
    return tot


def main():
    path = sys.argv[1]
    fill = atten = None
    rng = 1.0
    gain = 1.0
    show = "--map" in sys.argv
    for a in sys.argv[2:]:
        if a.startswith("--fill="):
            fill = float(a[7:])
        elif a.startswith("--atten="):
            atten = float(a[8:])
        elif a.startswith("--energy="):
            gain = float(a[9:])
        elif a.startswith("--range="):
            rng = float(a[8:])
    d = json.load(open(path))
    lights = d["lights"]
    z = d["zones"][0] if d["zones"] else {"energy": 0, "colour": [1, 1, 1]}
    zc = z["colour"]
    amb = (fill if fill is not None else z["energy"]) * (0.2126 * zc[0] + 0.7152 * zc[1] + 0.0722 * zc[2])
    x0, x1, z0, z1 = BAR_ROOM
    rows = []
    vals = []
    face = []
    for j in range(28):
        zz = z0 + (z1 - z0) * (j + 0.5) / 28
        row = []
        for i in range(24):
            xx = x0 + (x1 - x0) * (i + 0.5) / 24
            v = light_at(lights, (xx, FLOOR_Y, zz), (0, 1, 0), atten, rng, gain) + amb
            row.append(v)
            vals.append(v)
            # a face at 1.65 m turned toward the room's middle (the camera's side): the light on it
            f = light_at(lights, (xx, FLOOR_Y + 1.65, zz), (1, 0, 0), atten, rng, gain) + amb
            face.append(f)
        rows.append(row)
    vals.sort()
    face.sort()
    n = len(vals)
    p10, p50, p90 = vals[n // 10], vals[n // 2], vals[n * 9 // 10]
    print("fill %.3f  floor p10 %.3f p50 %.3f p90 %.3f  p90/p10 %.1f  fill's share at p10 %.0f%%  at p50 %.0f%%  | face p90/p10 %.1f" % (
        amb, p10, p50, p90, p90 / max(p10, 1e-6), 100 * amb / max(p10, 1e-6), 100 * amb / max(p50, 1e-6),
        face[n * 9 // 10] / max(face[n // 10], 1e-6)))
    if show:
        ramp = " .:-=+*#%@"
        top = vals[-1]
        for row in rows:
            print("".join(ramp[min(9, int(9 * (v / top) ** 0.5))] for v in row))


if __name__ == "__main__":
    main()
