"""Every take in a folder retargeted onto the game's rig, as it was captured: no trimming of its
feet, no foot hold (tools/mocap/mocap_clean.gd does the cleaning after). The Blender half of
tools/mocap/clean_takes.sh (#1413; docs/MOCAP.md "Cleaning takes"). Headless Blender (bpy):

    $BPY tools/mocap/retarget_takes.py assets/mocap/raw/2026-12-14 --work=build/mocap/2026-12-14 [--only=a,b]

Each <name>.fbx|.bvh|.glb|.gltf becomes <work>/raw/<name>.json (and .glb, the record), through
tools/blender/retarget_motion.py's retarget (Rokoko's, Move's, Mixamo's, SMPL's, CMU's and
Uthana's skeletons are read by name). notes.json beside the takes may give a take its `rest`
(a file of the same character, for files without one), `credit`, `trim` (the still ends' share,
default 0.03), `strike` and `event` (as retarget_motion.py takes them), `take` (the source file
when its name isn't <name>.<ext>), `cut` [from, to] s of a long take to keep, `level_soles`: false (the feet's roll
left as the source's rest frame gives it; #1728), and `calibrate`: false
(the rig's fixed turns, config/mocap_rig_calibration.json, left in; --no-calibration for every take). Prints one line
a take; writes <work>/retarget.json (the bones matched, what was cut). Written for this project.
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, "tools", "blender"))
import retarget_motion as rm  # noqa: E402

KINDS = (".fbx", ".bvh", ".glb", ".gltf")


def opt(name, default, argv):
    for a in argv:
        if a.startswith("--%s=" % name):
            return a.split("=", 1)[1]
    return default


def cut_seconds(clip, a_s, b_s):
    fps = clip["fps"]
    n = len(clip["frames"])
    a = max(0, min(n - 1, int(round(a_s * fps))))
    b = max(a, min(n - 1, int(round(b_s * fps))))
    rm._cut(clip, a, b)


def one(path, name, work, rig, note, calibrate=True):
    names, rest, frames, src_fps = rm.read_source(path, note.get("rest"), os.path.join(work, "converted"))
    clip, notes = rm.retarget(names, rest, frames, rig, name, calibrate and note.get("calibrate", True),
                             note.get("level_soles", True))
    notes["source_fps"] = src_fps
    notes["frames_in"] = len(frames)
    if note.get("cut"):
        cut_seconds(clip, *note["cut"])
        notes["cut_s"] = note["cut"]
    th = float(note.get("trim", 0.03))
    notes["trimmed"] = rm.trim(clip, th) if th > 0 else (0, 0)
    strikes = [s for s in str(note.get("strike", "")).split(",") if s]
    events = {}
    for spec in [e for e in str(note.get("event", "")).split(",") if e]:
        k, v = spec.split(":", 1)
        if v == "auto":
            marks = rm.strike_marks(clip, strikes[0] if strikes else "foot_r")
            events[k] = marks["strike"]
            if k == "strike":
                events.update({kk: vv for kk, vv in marks.items() if kk != "strike"})
        elif v == "hands_high":
            events[k] = rm.hands_high(clip)
        else:
            events[k] = float(v)
    out = os.path.join(work, "raw")
    rm.write_json(clip, os.path.join(out, name + ".json"), os.path.basename(path), strikes, events, note.get("credit", ""))
    try:
        rm.write_gltf(clip, rig, os.path.join(out, name + ".glb"))
    except Exception as e:  # the JSON is what's cleaned and played; the glTF is the record
        notes["gltf_error"] = str(e)[:200]
    return clip, notes


def main(argv):
    pos = [a for a in argv if not a.startswith("--")]
    if not pos:
        sys.exit(__doc__)
    src = pos[0]
    work = opt("work", os.path.join(ROOT, "build", "mocap", os.path.basename(os.path.normpath(src))), argv)
    only = [s for s in opt("only", "", argv).split(",") if s]
    notes_all = {}
    if os.path.exists(os.path.join(src, "notes.json")):
        notes_all = json.load(open(os.path.join(src, "notes.json")))
    rig = rm.load_rig()
    takes = {}
    for f in sorted(os.listdir(src)):
        if f.lower().endswith(KINDS):
            takes[os.path.splitext(f)[0]] = os.path.join(src, f)
    for name, note in notes_all.items():  # a take named by its notes (a cut of a longer file)
        if isinstance(note, dict) and note.get("take"):
            takes[name] = os.path.join(src, note["take"])
    report = {}
    failed = 0
    for name, path in sorted(takes.items()):
        if only and name not in only:
            continue
        note = notes_all.get(name, {}) if isinstance(notes_all.get(name), dict) else {}
        if note.get("skip"):
            continue
        try:
            clip, notes = one(path, name, work, rig, note, "--no-calibration" not in argv)
        except SystemExit as e:
            print("%s: FAILED %s" % (name, e))
            failed += 1
            continue
        report[name] = {k: v for k, v in notes.items()}
        print("%s: %d frames (%.1f s), %s matched, %s missing, scale %.2f" % (
            name, len(clip["frames"]), (len(clip["frames"]) - 1) / clip["fps"], len(notes["bones"]),
            ",".join(notes.get("missing", [])) or "none", notes.get("scale", 1.0)))
    os.makedirs(work, exist_ok=True)
    with open(os.path.join(work, "retarget.json"), "w") as f:
        json.dump(report, f, indent=1, sort_keys=True, default=str)
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:])
