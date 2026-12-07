#!/usr/bin/env python3
"""How close a video-to-motion model came (#1684): its take, retargeted as captured (clean_takes.sh's
build/mocap/<date>/raw/<name>.json, kept whole with notes' "trim": 0), against the clip the video was
filmed from (tools/mocap/actor_video.gd: the man stood 0.5 s, then played it).

    python3 tools/mocap/compare_takes.py --truth=tests/mocap --est=build/mocap/<date>/raw \
        --video=build/actor [--out=build/mocap/<date>/compare.json] [--map=est_name:truth_name,...]

Per take: the best time offset (frames, searched about the 0.5 s lead), the segments' mean and 90th
percentile turn error (degrees: each segment's local turn, the clip's against the model's), the arms',
legs' and spine's separately, the heading's error (degrees, from the start) and the root's path error
(metres, from the start, in the first frame's heading); and the turn errors again with each segment's
steady offset taken out ("steady_": a rest difference between the model's skeleton and the game's,
which one calibration a rig removes, is not the model's error). The game's own first 0.3 s of ease is skipped.
Written for this project.
"""
import argparse
import json
import math
import os

import numpy as np

GROUPS = {
    "arms": ["upper_arm_l", "forearm_l", "hand_l", "upper_arm_r", "forearm_r", "hand_r"],
    "legs": ["thigh_l", "shin_l", "foot_l", "thigh_r", "shin_r", "foot_r"],
    "spine": ["abdomen", "chest", "neck", "head"],
}
SKIP_S = 0.3


def qangle(a, b):
    d = abs(float(np.dot(a, b)))
    return math.degrees(2.0 * math.acos(min(1.0, d)))


def qmul(a, b):
    x1, y1, z1, w1 = a
    x2, y2, z2, w2 = b
    return np.array([w1 * x2 + x1 * w2 + y1 * z2 - z1 * y2, w1 * y2 - x1 * z2 + y1 * w2 + z1 * x2,
                     w1 * z2 + x1 * y2 - y1 * x2 + z1 * w2, w1 * w2 - x1 * x2 - y1 * y2 - z1 * z2])


def qconj(a):
    return np.array([-a[0], -a[1], -a[2], a[3]])


def qmean(qs):
    """The average of quaternions (signs aligned to the first), normalised."""
    q0 = qs[0]
    m = sum((q if np.dot(q, q0) >= 0 else -q) for q in qs)
    return m / np.linalg.norm(m)


def steady(pairs):
    """The turn error left once a constant offset is taken out (a rest difference the retarget would
    fix once per rig, not the model's error): the offset applied on either side, the smaller kept."""
    best = None
    for side in (0, 1):
        ds = [qmul(qconj(e), t) if side else qmul(t, qconj(e)) for t, e in pairs]
        c = qmean(ds)
        r = [qangle(t, qmul(e, c) if side else qmul(c, e)) for t, e in pairs]
        best = r if best is None or np.mean(r) < np.mean(best) else best
    return best


def compare(truth, est, lead):
    fps = truth["fps"]
    tf, ef = truth["frames"], est["frames"]
    segs = [s for s in tf[0] if s in ef[0] and s != "pelvis"]
    skip = int(SKIP_S * fps)
    best = None
    for off in range(lead - 8, lead + 9):
        errs = []
        for k in range(skip, len(tf)):
            e = k + off
            if 0 <= e < len(ef):
                errs.append([qangle(np.array(tf[k][s]), np.array(ef[e][s])) for s in segs])
        if len(errs) < len(tf) // 2:
            continue
        m = float(np.mean(errs))
        if best is None or m < best[0]:
            best = (m, off, np.array(errs))
    if best is None:
        return {"error": "too few overlapping frames"}
    m, off, errs = best
    r = {"offset_frames": off, "frames": len(errs), "turn_mean_deg": round(m, 1),
         "turn_p90_deg": round(float(np.percentile(errs, 90)), 1)}
    for g, names in GROUPS.items():
        idx = [segs.index(s) for s in names if s in segs]
        if idx:
            r[g + "_mean_deg"] = round(float(np.mean(errs[:, idx])), 1)
    # The same with each segment's steady offset taken out (the bias a one-off calibration removes).
    st = []
    for j, sg in enumerate(segs):
        pairs = [(np.array(tf[k][sg]), np.array(ef[k + off][sg])) for k in range(skip, len(tf)) if 0 <= k + off < len(ef)]
        st.append(steady(pairs))
    st = np.array(st).T
    r["steady_mean_deg"] = round(float(np.mean(st)), 1)
    r["steady_p90_deg"] = round(float(np.percentile(st, 90)), 1)
    for g, names in GROUPS.items():
        idx = [segs.index(s) for s in names if s in segs]
        if idx:
            r["steady_" + g + "_deg"] = round(float(np.mean(st[:, idx])), 1)
    # Heading and root path from the start of the comparison, each in its own first heading.
    k0, e0 = skip, skip + off
    ks = [k for k in range(skip, len(tf)) if 0 <= k + off < len(ef)]
    yt = np.unwrap([truth["yaw"][k] for k in ks])
    ye = np.unwrap([est["yaw"][k + off] for k in ks])
    r["heading_err_deg"] = round(float(np.degrees(np.max(np.abs((yt - yt[0]) - (ye - ye[0]))))), 1)

    def path(clip, idx, y0):
        p0 = np.array(clip["root"][idx[0]])
        c, s = math.cos(-y0), math.sin(-y0)
        out = []
        for i in idx:
            d = np.array(clip["root"][i]) - p0
            out.append([c * d[0] + s * d[2], d[1], -s * d[0] + c * d[2]])
        return np.array(out)

    pt = path(truth, ks, truth["yaw"][ks[0]])
    pe = path(est, [k + off for k in ks], est["yaw"][ks[0] + off])
    dist = np.linalg.norm((pt - pe)[:, [0, 2]], axis=1)
    r["root_path_err_m"] = round(float(np.max(dist)), 3)
    r["root_travel_m"] = [round(float(np.linalg.norm(pt[-1, [0, 2]])), 2), round(float(np.linalg.norm(pe[-1, [0, 2]])), 2)]
    ht, he = np.array([truth["hip_height"][k] for k in ks]), np.array([est["hip_height"][k + off] for k in ks])
    r["hip_height_err_m"] = round(float(np.max(np.abs((ht - ht.mean()) - (he - he.mean())))), 3)
    return r


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--truth", required=True)
    ap.add_argument("--est", required=True)
    ap.add_argument("--video", default="")
    ap.add_argument("--out", default="")
    ap.add_argument("--map", default="")
    ap.add_argument("--film", default="", help="DIR: write each take, cut to its best offset and named for its "
                    "truth, for film.gd (--raw=TRUTH --clean=DIR); --film-from: the folder to cut (the cleaned takes)")
    ap.add_argument("--film-from", default="")
    ap.add_argument("--only", default="", help="a,b: only these takes (by the model's names)")
    a = ap.parse_args()
    names = dict(x.split(":") for x in a.map.split(",") if x)
    res = {}
    for f in sorted(os.listdir(a.est)):
        if not f.endswith(".json") or f in ("report.json", "notes.json"):
            continue
        en = f[:-5]
        if a.only and en not in a.only.split(","):
            continue
        tn = names.get(en, en.split("__")[0])
        tp = os.path.join(a.truth, tn + ".json")
        if not os.path.exists(tp):
            continue
        lead = 15
        cam = os.path.join(a.video, tn, "camera.json") if a.video else ""
        if cam and os.path.exists(cam):
            c = json.load(open(cam))
            lead = int(round(c.get("lead_s", 0.5) * c.get("fps", 30)))
        res[en] = compare(json.load(open(tp)), json.load(open(os.path.join(a.est, f))), lead)
        print("%s: %s" % (en, res[en]))
        if a.film and "offset_frames" in res[en]:
            src = os.path.join(a.film_from or a.est, f)
            c = json.load(open(src))
            o = max(0, res[en]["offset_frames"])
            for k in ("frames", "root", "yaw", "hip_height"):
                c[k] = c[k][o:]
            c["length_s"] = round((len(c["frames"]) - 1) / c["fps"], 2)
            os.makedirs(a.film, exist_ok=True)
            json.dump(c, open(os.path.join(a.film, tn + ".json"), "w"))
    if a.out:
        json.dump(res, open(a.out, "w"), indent=1)


if __name__ == "__main__":
    main()
