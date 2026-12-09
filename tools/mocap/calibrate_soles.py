"""A rig family's usual sole roll (#1728), for its takes that never stand a foot flat (a run on its
forefoot): each take's own roll is read by tools/blender/retarget_motion.py's level_soles_of where
the capture stands a foot flat; this runs the retarget over a family's takes and writes the median
into config/mocap_rig_calibration.json "soles" (`detect`: a bone only that family has). Headless
Blender's Python (bpy):

    $BPY tools/mocap/calibrate_soles.py --family=cmu --detect=LHipJoint build/cmu/*.bvh

CMU's subjects each have their own (6-27 degrees onto the outside edge), so the median is a fallback,
not a calibration: a take with flat stances always uses its own. Written for this project.
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, "tools", "blender"))
import numpy as np  # noqa: E402
import retarget_motion as rm  # noqa: E402


def main(argv):
    fam = rm.opt("family", None, argv)
    detect = rm.opt("detect", None, argv)
    files = [a for a in argv if not a.startswith("--")]
    if not fam or not detect or not files:
        sys.exit("calibrate_soles: --family=NAME --detect=BONE FILES...")
    rig = rm.load_rig()
    work = os.path.join(ROOT, "build", "calibrate_soles")
    per = {}
    for path in files:
        names, rest, frames, _ = rm.read_source(path, None, work)
        if detect not in names:
            print("%s: not this family (no %s)" % (path, detect))
            continue
        _, notes = rm.retarget(names, rest, frames, rig, os.path.basename(path))
        got = {k: v for k, v in (notes.get("soles_rolled_deg") or {}).items() if isinstance(v, (int, float))}
        per[os.path.basename(path)] = got
        print("%s: %s" % (os.path.basename(path), got))
    cal = json.load(open(rm.CALIBRATION)) if os.path.exists(rm.CALIBRATION) else {}
    soles = cal.setdefault("soles", {"_doc": "Each rig family's usual sole roll (degrees, about the foot's length; "
                                             "tools/mocap/calibrate_soles.py, #1728): used only for a take that never "
                                             "stands a foot flat."})
    entry = {"detect": detect, "takes": len(per)}
    for k in ("foot_l", "foot_r"):
        v = [p[k] for p in per.values() if k in p]
        if v:
            entry[k] = round(float(np.median(v)), 1)
            entry[k + "_range"] = [min(v), max(v)]
    soles[fam] = entry
    with open(rm.CALIBRATION, "w") as f:
        json.dump(cal, f, indent=1)
        f.write("\n")
    print("%s: %s" % (fam, entry))


if __name__ == "__main__":
    main(sys.argv[1:])
