#!/usr/bin/env python3
"""A video-to-motion model's rig against ours, once (#1704, docs/MOCAP.md "Video to motion"): the fixed
turn each segment's source bone is off ours at rest, found from takes of known clips, written for
tools/blender/retarget_motion.py to take out of every take from that rig (config/mocap_rig_calibration.json).

    python3 tools/mocap/calibrate_rig.py --truth=tests/mocap --est=build/mocap/<date>/raw --rig=soma \
        [--segments=a,b] [--write]

Per take (its best time offset as compare_takes.py finds it) and segment: the segment's turn in the
pelvis's frame, the clip's against the model's, and the steady turn between them (the mean of
est^-1 * truth over the frames, a turn in the segment's own frame: a rest difference of its source
bone would come out the same in every take). Most of a take's steady turn is the model's own on that
take, so the segments are picked by leaving one take out: calibrated from the others, does the held
out take's joint error fall? Those that help (or --segments=a,b) are written, their turns the mean
over every take. Prints each take's mean joint error held out, before and after. Run it on takes
retargeted without a calibration (retarget_takes.py --no-calibration).
Written for this project.
"""
import argparse
import copy
import json
import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import compare_takes as ct  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "config", "mocap_rig_calibration.json")
PARENT = {"pelvis": None, "abdomen": "pelvis", "chest": "abdomen", "neck": "chest", "head": "neck",
          "thigh_l": "pelvis", "shin_l": "thigh_l", "foot_l": "shin_l", "thigh_r": "pelvis", "shin_r": "thigh_r", "foot_r": "shin_r",
          "upper_arm_l": "chest", "forearm_l": "upper_arm_l", "hand_l": "forearm_l",
          "upper_arm_r": "chest", "forearm_r": "upper_arm_r", "hand_r": "forearm_r"}


def in_pelvis(frame):
    """Each segment's turn in the pelvis's frame (the clip's heading and the pelvis's own turn out)."""
    g = {}
    for s in PARENT:
        if s not in frame:
            continue
        p = PARENT[s]
        q = np.array(frame[s], dtype=float)
        if p is None:
            g[s] = np.array([0.0, 0.0, 0.0, 1.0])
        elif p in g:
            g[s] = ct.qmul(g[p], q)
    return g


def steady_turns(truth, est, off):
    """{segment: the mean turn D with est * D ~ truth, in the segment's frame} over the overlap."""
    skip = int(ct.SKIP_S * truth["fps"])
    ds = {}
    for k in range(skip, len(truth["frames"])):
        e = k + off
        if not 0 <= e < len(est["frames"]):
            continue
        gt, ge = in_pelvis(truth["frames"][k]), in_pelvis(est["frames"][e])
        for s in gt:
            if s != "pelvis" and s in ge:
                ds.setdefault(s, []).append(ct.qmul(ct.qconj(ge[s]), gt[s]))
    return {s: ct.qmean(v) for s, v in ds.items()}


def angle(q):
    return math.degrees(2.0 * math.acos(min(1.0, abs(float(q[3])))))


def apply(est, cal):
    """The take with each calibrated segment's turn in the pelvis's frame g made g * cal (as
    retarget_motion.py's calibration does it), its local turns rebuilt."""
    out = copy.deepcopy(est)
    for fr in out["frames"]:
        g = in_pelvis(fr)
        g = {s: (ct.qmul(q, np.array(cal[s])) if s in cal else q) for s, q in g.items()}
        for s in g:
            if PARENT[s] is not None and PARENT[s] in g:
                fr[s] = [float(c) for c in ct.qmul(ct.qconj(g[PARENT[s]]), g[s])]
    return out


def held_out(takes, per, segs):
    """Each take's mean joint error with `segs` calibrated from the other takes (deg)."""
    res = {}
    for t, (truth, est, off) in takes.items():
        cal = {s: ct.qmean([per[u][s] for u in takes if u != t and s in per[u]]) for s in segs}
        res[t] = ct.compare(truth, apply(est, cal), off)["turn_mean_deg"]
    return res


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--truth", required=True)
    ap.add_argument("--est", required=True)
    ap.add_argument("--rig", default="soma")
    ap.add_argument("--segments", default="", help="a,b: these segments, not the ones held-out takes pick")
    ap.add_argument("--write", action="store_true")
    a = ap.parse_args()
    takes, per = {}, {}
    for f in sorted(os.listdir(a.est)):
        if not f.endswith(".json") or f in ("report.json", "notes.json"):
            continue
        tn = f[:-5].split("__")[0]
        tp = os.path.join(a.truth, tn + ".json")
        if not os.path.exists(tp):
            continue
        truth, est = json.load(open(tp)), json.load(open(os.path.join(a.est, f)))
        off = ct.compare(truth, est, 15).get("offset_frames")
        if off is not None:
            takes[tn] = (truth, est, off)
            per[tn] = steady_turns(truth, est, off)
    if len(takes) < 3:
        sys.exit("calibrate_rig: needs three takes or more (%d)" % len(takes))
    segs = [s for s in PARENT if s != "pelvis" and all(s in per[t] for t in takes)]
    base = held_out(takes, per, [])
    print("segment: steady turn a take (deg) | the held-out error's change, mean over takes (deg)")
    pick = []
    for s in segs:
        d = float(np.mean(list(held_out(takes, per, [s]).values())) - np.mean(list(base.values())))
        print("  %-12s %s | %+.2f" % (s, " ".join("%5.1f" % angle(per[t][s]) for t in takes), d))
        if d < -0.1:
            pick.append(s)
    if a.segments:
        pick = [s for s in a.segments.split(",") if s in segs]
    after = held_out(takes, per, pick)
    print("calibrated: %s" % (", ".join(pick) or "nothing"))
    for t in takes:
        print("  %s: joint error held out %.1f -> %.1f deg" % (t, base[t], after[t]))
    print("  mean: %.1f -> %.1f deg" % (np.mean(list(base.values())), np.mean(list(after.values()))))
    if a.write:
        doc = json.load(open(OUT)) if os.path.exists(OUT) else {}
        doc.setdefault("_doc", "Each video-to-motion rig's fixed turn per segment (x, y, z, w; in the segment's own "
                       "frame, taken out of the source bone's rest by tools/blender/retarget_motion.py), from "
                       "tools/mocap/calibrate_rig.py on takes of known clips (#1704).")
        doc[a.rig] = {"takes": sorted(takes), "held_out_deg": [round(float(np.mean(list(base.values()))), 1),
                      round(float(np.mean(list(after.values()))), 1)],
                      "segments": {s: [round(float(c), 5) for c in ct.qmean([per[t][s] for t in takes])] for s in pick}}
        json.dump(doc, open(OUT, "w"), indent=1)
        print("wrote %s" % OUT)


if __name__ == "__main__":
    main()
