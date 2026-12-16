"""Bake CMU 76_11's first pair of backward steps. Frame zero includes the T pose.
From Western run python3 experiments/mocap_walk/back_step.py build/cmu/76_11.bvh
Source and conversion as in fetch.sh. No root travel or absolute foot placement.
"""
import hashlib
import json
from pathlib import Path
import sys

import numpy as np

import bvh
import retarget as rt


def bake(path):
    if hashlib.sha256(path.read_bytes()).hexdigest() != "136fbddeaa956c7b826b663ddaecf0b3ddd62312d5a31c1d4b3317b04514b0d0":
        raise ValueError("Expected CMU 76_11, B. Hahne's 2010 BVH conversion")
    joints, data, dt = bvh.load(path)
    assert abs(dt * 120 - 1) < .001
    rig = json.loads(Path(__file__).with_name("rig_rest.json").read_text())
    rest = bvh.pose(joints, data[0])
    offsets = {}
    for name, (bone, tip) in rt.MAP.items():
        direction = np.array(rig[name]["b"]) - rig[name]["a"]
        axis = rt.arc(rt.C @ (rest[tip][0] - rest[bone][0]), direction) if tip else np.eye(3)
        offsets[name] = rest[bone][1].T @ rt.C @ axis.T

    def turns(pose):
        w = {name: rt.C @ pose[bone][1] @ offsets[name] for name, (bone, _) in rt.MAP.items()}
        q = {"pelvis": w["pelvis"], "chest": w["pelvis"].T @ w["chest"],
             "neck": w["chest"].T @ w["head"]}
        for side in ("_l", "_r"):
            for parent, child in (("chest", "upper_arm"), ("upper_arm"+side, "forearm"), ("forearm"+side, "hand")):
                q[child+side] = w[parent].T @ w[child+side]
            q["foot"+side] = w["foot"+side]
        return q

    poses = {i: bvh.pose(joints, data[i]) for i in range(33, 208)}
    raw = {i: turns(p) for i, p in poses.items()}
    def smooth(i, key):
        m = sum(w * raw[i + k - 3][key] for k, w in enumerate((1, 6, 15, 20, 15, 6, 1)))
        u, _, vh = np.linalg.svd(m)
        return u @ vh

    # Anatomical frames relative to the starting stance. Conjugate world-space
    # boot rotations into the initial heading, since the performer faces -X.
    ref = {k: smooth(36, k) for k in raw[36]}
    def delta(i, k):
        turn = smooth(i, k) @ ref[k].T
        if k.startswith("foot") or k == "pelvis":
            turn = ref["pelvis"].T @ turn @ ref["pelvis"]
        return rt.quat(turn)

    events = {}
    for name, foot, start, end in (("lead", "LeftFoot", 50, 124), ("follow", "RightFoot", 118, 202)):
        peak = max(range(start, end), key=lambda i: poses[i][foot][0][1])
        for event, frame in (("lift", start), ("peak", peak), ("land", end)):
            events[name+"_"+event] = round((frame-36)/120, 6)
    return dict(name="back_step", fps=30, kind="once", loop=False,
                source="CMU Graphics Lab 76_11 quick large steps backwards, BVH frames 36-204",
                credit="mocap.cs.cmu.edu, NSF EIA-0196217, B. Hahne 2010 conversion",
                events=events, frames=[{k: delta(i, k) for k in ref} for i in range(36, 205, 4)])


if __name__ == "__main__":
    dst = Path("assets/animations/back_step.json")
    dst.write_text(json.dumps(bake(Path(sys.argv[1])), separators=(",", ":")) + "\n")
