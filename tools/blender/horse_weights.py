#!/usr/bin/env python3
"""The horse's skin weights put right for a walk (#2154): run on assets/creatures/horse/horse.glb after tools/blender/horse.py.

The tail's mask (horse_rodin.measure, by colour) misses most of his tail, so those points took their skin weights
from the nearest bones of any part: the pelvis, and at its tip the hind legs, whose hocks carried a wedge of it out
behind them once he walked (src/creatures/horse_gait.gd). Here a tail point's share on a leg goes to the pelvis,
in place. And his legs' skin is welded: points within WELD of each other (the seams the cut-down mesh came apart
at) get one set of weights, so his stifles and hocks don't crack open as they fold. Left for whoever rebuilds the rig: the tail on its own six bones.

  python3 tools/blender/horse_weights.py [--check]
"""
import json
import struct
import sys
from pathlib import Path

import numpy as np

GLB = Path(__file__).resolve().parents[2] / "assets/creatures/horse/horse.glb"
LEG = ("thigh", "shin", "hcannon", "hpastern", "hhoof")
TYPES = {5126: "<f4", 5121: "u1", 5123: "<u2"}
WIDTH = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def is_tail(pos):
    """Behind his buttocks and hocks (x back, y up, m): there's only tail there."""
    x, y = pos[:, 0], pos[:, 1]
    return ((x > 0.845) & (y < 0.9)) | ((x > 0.76) & (y >= 0.75) & (y < 1.3))


WELD = 0.006  # m
LEGS_BELOW = 1.2  # m: his legs, and the skin they pull


def weld(pos, joints, weights, bones):
    """One set of weights (their mean, its four biggest) a cluster of near points; how many points changed."""
    legs = np.where((pos[:, 1] < LEGS_BELOW) & ~is_tail(pos))[0]
    near = ((pos[legs, None] - pos[None, legs]) ** 2).sum(-1) < WELD**2
    group = np.arange(len(legs))
    while True:  # each point takes the lowest number among its neighbours, till nothing changes
        lowest = np.where(near, group[None], len(legs)).min(axis=1)
        if (lowest == group).all():
            break
        group = lowest
    changed = 0
    for g in np.unique(group):
        these = legs[group == g]
        if len(these) < 2:
            continue
        full = np.zeros((len(these), bones))
        for k in range(4):
            np.add.at(full, (np.arange(len(these)), joints[these, k]), weights[these, k])
        if np.abs(full - full[0]).max() < 0.02:
            continue
        mean = full.mean(axis=0)
        top = np.argsort(-mean)[:4]
        joints[these] = top
        weights[these] = mean[top] / mean[top].sum()
        changed += len(these)
    return changed


def main():
    data = bytearray(GLB.read_bytes())
    n = struct.unpack("<I", data[12:16])[0]
    gltf = json.loads(bytes(data[20 : 20 + n]))
    base = 20 + n + 8

    def view(index):
        a = gltf["accessors"][index]
        v = gltf["bufferViews"][a["bufferView"]]
        at = base + v.get("byteOffset", 0) + a.get("byteOffset", 0)
        w = WIDTH[a["type"]]
        return np.frombuffer(data, dtype=TYPES[a["componentType"]], count=a["count"] * w, offset=at).reshape(-1, w)

    names = [gltf["nodes"][i]["name"] for i in gltf["skins"][0]["joints"]]
    legs = [i for i, b in enumerate(names) if b.split(".")[0] in LEG]
    pelvis = names.index("pelvis")
    moved = welded = 0
    for mesh in gltf["meshes"]:
        if mesh["name"] not in ("coat", "coat_lod"):
            continue
        at = mesh["primitives"][0]["attributes"]
        joints, weights = view(at["JOINTS_0"]), view(at["WEIGHTS_0"])
        on_leg = np.isin(joints, legs) & (weights > 0.0) & is_tail(view(at["POSITION"]))[:, None]
        moved += int(on_leg.any(axis=1).sum())
        joints[on_leg] = pelvis
        welded += weld(view(at["POSITION"]), joints, weights, len(names))
    print(f"{moved} tail points held by a leg, {welded} seam points pulled apart" + ("" if "--check" in sys.argv else ": put right"))
    if "--check" in sys.argv:
        sys.exit(1 if moved or welded else 0)
    GLB.write_bytes(data)


if __name__ == "__main__":
    main()
