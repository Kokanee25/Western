"""Bake a short, additive upper-body reaction for a backward hand brace.

From Western run python3 experiments/mocap_walk/brace_recoil.py build/cmu/104_13.bvh
CMU Graphics Lab, NSF EIA-0196217. B. Hahne 2010 BVH conversion, as in fetch.sh.
This take turns as the performer stumbles. Drop the turn and all root travel.
"""
import hashlib
import json
import math
import sys
from pathlib import Path

import numpy as np

import bvh
import retarget as rt


def bake(path):
    if hashlib.sha256(path.read_bytes()).hexdigest() != "05b4bd8bbe394c1e5a04bce761e7069dc2066d1eb5ac0a472d3415df42321b37":
        raise ValueError("Expected the 2010 conversion of CMU 104_13")
    joints, data, dt = bvh.load(path)
    rig = json.loads(Path(__file__).with_name("rig_rest.json").read_text())
    rest = bvh.pose(joints, data[0])
    offsets = {}
    for name, (bone, tip) in rt.MAP.items():
        direction = np.array(rig[name]["b"]) - rig[name]["a"]
        axis = rt.arc(rt.C @ (rest[tip][0] - rest[bone][0]), direction) if tip else np.eye(3)
        offsets[name] = rest[bone][1].T @ rt.C @ axis.T

    def sample(index):
        pose = bvh.pose(joints, data[index])
        def world(name):
            return rt.C @ pose[rt.MAP[name][0]][1] @ offsets[name]
        hips = world("pelvis")
        heading = rt.yaw(-math.atan2(hips[0, 2], hips[2, 2]))
        chest = world("chest")
        arm = world("upper_arm_r")
        forearm = world("forearm_r")
        return {"chest": heading @ chest, "neck": chest.T @ world("head"),
                "upper_arm_r": chest.T @ arm, "forearm_r": arm.T @ forearm,
                "hand_r": forearm.T @ world("hand_r")}

    assert abs(dt * 120 - 1) < .001
    # Filter at capture rate before decimating. Project the weighted matrix
    # back onto SO(3) so the blended shoulders keep their lengths.
    raw = {i: sample(i) for i in range(289, 412)}
    def smooth(index, joint):
        m = sum(w * raw[index + k - 3][joint] for k, w in enumerate((1, 6, 15, 20, 15, 6, 1)))
        u, _, vh = np.linalg.svd(m)
        return u @ vh
    neutral = {key: smooth(292, key) for key in raw[292]}
    frames = [{key: rt.quat(smooth(i, key) @ start.T) for key, start in neutral.items()}
              for i in range(292, 409, 4)]
    return dict(name="brace_recoil", fps=30, kind="once", loop=False,
                source="CMU Graphics Lab 104_13 StumbleWalk, BVH frames 292-408 incl. T pose at 0",
                credit="mocap.cs.cmu.edu, NSF EIA-0196217, B. Hahne 2010 conversion",
                frames=frames)


if __name__ == "__main__":
    clip = bake(Path(sys.argv[1]))
    out = Path("assets/animations/brace_recoil.json")
    out.write_text(json.dumps(clip, separators=(",", ":")) + "\n")
