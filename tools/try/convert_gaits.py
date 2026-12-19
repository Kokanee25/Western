#!/usr/bin/env python3
"""ChatGPT's NPC walks, jogs and runs into the game's clips (`try walks on`, #2091).

The source (the private Studio's `chatgpt/active-ragdoll-falls`, experiments/chatgpt/active_ragdoll/
walks/ and locomotion/; made by ChatGPT with NVIDIA Kimodo-SOMA-RP-v1.2) is one stride a file: a row a
frame at 30 Hz of 17 parent-local bone rotations on the T1 rig, its rest pose included. The game's
clips (MotionClip) hold each segment's turn from its parent's, from the rig's rest. So each bone's turn
in the model's axes is `global * inverse(global at rest)`, and its clip turn is that against its
parent's. The rest pose is read from the T1 model's own skeleton (private: the model is never copied
here, only the converted turns are written).

  python3 tools/try/convert_gaits.py --studio=../saltcreek-characters --rig=<T1 .glb or its JSON chunk> \
      [--ref=origin/chatgpt/active-ragdoll-falls] [--out=assets/animations/try_gaits]

Each walk's 1.35 m/s cycle and each jog's and run's 3.0 m/s cycle is taken (the "matched" files: the
natural ones differ in speed, and the game sets a man's speed), a closing sample added (the game's
loops end on their first frame), and the hips' height scaled to the game's walk's and run's own.
"""
import json, math, os, struct, subprocess, sys

BONES = ["pelvis", "abdomen", "chest", "neck", "head", "upper_arm_r", "forearm_r", "hand_r", "upper_arm_l",
         "forearm_l", "hand_l", "thigh_r", "shin_r", "foot_r", "thigh_l", "shin_l", "foot_l"]
# The takes: file stem -> [clip name, the move it's a variant of, the hips' most (leg lengths, the game's own clip's)].
TAKES = {
    "walks/NPC-Walk-01-matched": ["walk_careful", "walk"], "walks/NPC-Walk-02-matched": ["walk_stroll", "walk"],
    "walks/NPC-Walk-03-matched": ["walk_long", "walk"], "walks/NPC-Walk-04-matched": ["walk_brisk", "walk"],
    "walks/NPC-Walk-05-matched": ["walk_lean", "walk"],
    "locomotion/NPC-Jog-01-matched": ["run_jog_a", "run"], "locomotion/NPC-Jog-03-matched": ["run_jog_b", "run"],
    "locomotion/NPC-Run-04-matched": ["run_a", "run"], "locomotion/NPC-Run-05-matched": ["run_b", "run"],
    "locomotion/NPC-Run-06-matched": ["run_c", "run"],
}
# As the library's clips: his neck and head are his pose's (where he looks).
LEFT_TO_THE_POSE = ("neck", "head")
RIG_LEG_M = 0.8
CREDIT = ("Made by ChatGPT for Salt Creek (the Character Studio's chatgpt/active-ragdoll-falls) with NVIDIA "
          "Kimodo-SOMA-RP-v1.2. Licensed by NVIDIA Corporation under the NVIDIA Open Model License")


def qmul(a, b):
    ax, ay, az, aw = a; bx, by, bz, bw = b
    return (aw * bx + ax * bw + ay * bz - az * by, aw * by - ax * bz + ay * bw + az * bx,
            aw * bz + ax * by - ay * bx + az * bw, aw * bw - ax * bx - ay * by - az * bz)


def qinv(q):
    return (-q[0], -q[1], -q[2], q[3])


def qnorm(q):
    n = math.sqrt(sum(v * v for v in q)) or 1.0
    q = tuple(v / n for v in q)
    return q if q[3] >= 0 else tuple(-v for v in q)


def rig(path):
    """The 17 bones' rest: {bone: (parent or None, global rest quaternion)}."""
    b = open(path, "rb").read(64 * 1024 * 1024)
    if b[:4] == b"glTF":
        n = struct.unpack("<I", b[12:16])[0]
        j = json.loads(b[20:20 + n])
    else:
        j = json.loads(b)
    nodes = j["nodes"]
    parent = {c: i for i, x in enumerate(nodes) for c in x.get("children", [])}
    def glob(i):
        q = tuple(nodes[i].get("rotation", [0, 0, 0, 1]))
        return qmul(glob(parent[i]), q) if i in parent else q
    by = {x.get("name"): i for i, x in enumerate(nodes)}
    out = {"_leg_m": sum(math.sqrt(sum(v * v for v in nodes[by[b]].get("translation", [0, 0, 0]))) for b in ("shin_r", "foot_r"))}
    for name in BONES:
        i = by[name]
        p = nodes[parent[i]].get("name") if i in parent else None
        out[name] = (p if p in BONES else None, glob(i), glob(parent[i]) if i in parent else (0, 0, 0, 1))
    return out


def convert(src, rest, hip_most):
    assert src["bones"] == BONES and int(src["fps"]) == 30
    rows = src["frames"] + [src["frames"][0]]
    hips = [p[1] for p in src["hip_midpoint_m"]] + [src["hip_midpoint_m"][0][1]]
    top = max(hips)
    frames, yaw = [], []
    for row in rows:
        local = {b: tuple(row[4 * i:4 * i + 4]) for i, b in enumerate(BONES)}
        glob, turn = {}, {}
        for b in BONES:   # parents come first in BONES
            p, rest_g, above = rest[b]
            glob[b] = qmul(glob[p] if p else above, local[b])
            turn[b] = qmul(glob[b], qinv(rest_g))
        fr = {}
        for b in BONES:
            if b in LEFT_TO_THE_POSE:
                continue
            p = rest[b][0]
            fr[b] = [round(v, 5) for v in qnorm(qmul(qinv(turn[p]), turn[b]) if p else turn[b])]
        frames.append(fr)
        x, y, z, w = turn["pelvis"]
        yaw.append(round(math.atan2(2 * (w * y + x * z), 1 - 2 * (y * y + x * x)), 4))
    y0 = yaw[0]
    # The stride on the rig the game measures strides on (LibraryMotion.RIG_LEG_M), from T1's legs.
    stride = math.sqrt(sum(v * v for v in src["advance_m"])) * RIG_LEG_M / rest["_leg_m"]
    n = len(rows)
    return {"fps": 30, "frames": frames, "root": [[0.0, 0.0, 0.0]] * n, "yaw": [round(v - y0, 4) for v in yaw],
            "hip_height": [round(h / top * hip_most, 4) for h in hips], "events": {}, "strikes": [],
            "length_s": round((n - 1) / 30.0, 3), "loop": True, "kind": "gait",
            "speed_mps": float(src["speed_m_s"]), "stride_m": round(stride, 3)}


def main():
    opt = dict(a[2:].split("=", 1) for a in sys.argv[1:] if a.startswith("--") and "=" in a)
    studio = opt.get("studio", "../saltcreek-characters")
    ref = opt.get("ref", "origin/chatgpt/active-ragdoll-falls")
    out = opt.get("out", "assets/animations/try_gaits")
    rest = rig(opt["rig"])
    os.makedirs(out, exist_ok=True)
    most = {}
    for base in ("walk", "run"):
        most[base] = max(json.load(open("assets/animations/library/%s.json" % base))["hip_height"])
    manifest = {"_doc": "ChatGPT's walks and runs (`try walks on`, #2091; tools/try/convert_gaits.py): the pool "
                "LibraryMotion picks a man's walk and run from in place of the library's own while the switch is on.",
                "credit": CREDIT, "clips": {}}
    for stem, (name, base) in TAKES.items():
        raw = subprocess.check_output(["git", "-C", studio, "show", "%s:experiments/chatgpt/active_ragdoll/%s.json" % (ref, stem)])
        src = json.loads(raw)
        clip = convert(src, rest, most[base])
        clip.update({"name": "try_gaits/" + name, "source": src["id"] + " (" + src["source"]["prompt"] + ")", "credit": CREDIT})
        json.dump(clip, open(os.path.join(out, name + ".json"), "w"), separators=(",", ":"))
        manifest["clips"][name] = {"variant_of": base, "source": src["id"], "length_s": clip["length_s"],
                                   "speed_mps": clip["speed_mps"], "stride_m": clip["stride_m"]}
        print("%-14s %2d frames  stride %.3f m  %.2f m/s" % (name, len(clip["frames"]), clip["stride_m"], clip["speed_mps"]))
    json.dump(manifest, open(os.path.join(out, "manifest.json"), "w"), indent=1)


if __name__ == "__main__":
    main()
