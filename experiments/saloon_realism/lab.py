"""Realism 01. Verify pinned inputs, record isolated A/B takes and review them locally."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import subprocess

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
ORIGINAL = ROOT / "config/buildings/saloon_b.json"
COPY = HERE / "variant/saloon_b.json"
PLAN = HERE / "plan.json"
HERO = "bar_room_tables_21.5h"
T1 = "private/sean_metahuman_t1_lod1"
DRIVER = "res://experiments/saloon_realism/capture.gd"
GODOT = os.environ.get("GODOT", "godot")


def read(path):
    return json.loads(path.read_bytes())


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def require(ok, message):
    if not ok:
        raise ValueError(message)


def names(quick=False):
    result = []
    rooms = read(PLAN)["lighting"]["plan"]["rooms"]
    for room, spec in rooms.items():
        if quick and room != "bar_room":
            continue
        for shot in spec["shots"]:
            for hour in shot["hours"]:
                result.append(f"{room}_{shot['name']}_{hour:g}h")
    require(len(set(result)) == len(result) == (7 if quick else 59), "Camera count or duplicate key")
    return [HERO] + [name for name in result if name != HERO]


def verify():
    pinned = read(HERE / "lock.json")
    for filename, expected in pinned["sha256"].items():
        require(digest(ROOT / filename) == expected, f"Reference drift in {filename}")
    require(read(COPY)["id"] == "saloon_b", "Wrong building")
    require(set(names()) == set(read(HERE / "archive/report.json")["shots"]), "Incomplete report")
    require(read(PLAN)["lighting"]["plan"]["lot"] == "saloon", "Wrong lot")
    print("Verified 59 archived views and locked inputs. Copy identical to original:", digest(ORIGINAL) == digest(COPY))


def reference(out):
    """Build a portable viewer for the archived run, never a substitute for an A/B take."""
    import shutil
    out.mkdir(parents=True, exist_ok=False)
    shots = read(HERE / "archive/report.json")["shots"]
    rooms = read(PLAN)["lighting"]["plan"]["rooms"]
    frames = []
    for name in names():
        room = next(r for r in rooms if name.startswith(r + "_"))
        camera, hour = name[len(room)+1:-1].rsplit("_", 1)
        h, m = divmod(round(float(hour) * 60), 60)
        label = f"{room.replace('_', ' ').title()} · {camera.replace('_', ' ')} · {h:02}:{m:02}"
        src = name + ".jpg"
        shutil.copyfile(HERE / "archive" / src, out / src)
        frames.append(dict(src=src, label=label, dark=shots[name]["dark"], p50=shots[name]["p50"]))
    html = (HERE / "reference.html.in").read_text(encoding="utf-8")
    (out / "index.html").write_text(html.replace("__DATA__", json.dumps(frames)), encoding="utf-8")


def run(cmd):
    print("Running", *map(str, cmd), flush=True)
    subprocess.run(cmd, cwd=ROOT, check=True)


def probe():
    for mode, path, extra in [("control", ORIGINAL, []), ("copy", COPY, ["--copy"])]:
        for quick in (False, True):
            args = ["--quick"] if quick else []
            proc = subprocess.run([GODOT, "--headless", "--path", ".", "-s", DRIVER, "--",
                                   "--probe", *extra, *args], cwd=ROOT, capture_output=True, text=True)
            expected = f"REALISM01 {mode} {len(names(quick))} {digest(path)}"
            require(proc.returncode == 0 and expected in proc.stdout and "SCRIPT ERROR" not in proc.stderr,
                    proc.stdout + proc.stderr)
            print(expected)
    verify()


def prepare_t1():
    """Use the existing Studio import. Its public-build fallback exits zero even without T1."""
    base = ROOT / "assets/people/private"
    files = [base / ("sean_metahuman_t1" + ext) for ext in (".glb", "_lod1.json")]
    def ready():
        return all(p.is_file() and p.stat().st_size for p in files)
    if not ready() or not (base / "sean_metahuman_t1.glb.import").exists():
        import shutil
        bash = shutil.which("bash")
        if os.name == "nt":
            git_bash = Path(os.environ.get("ProgramFiles", "C:/Program Files")) / "Git/bin/bash.exe"
            if git_bash.exists():
                bash = str(git_bash)
        require(bash, "Use Git Bash to run tools/characters/fetch_private.sh sean_metahuman_t1")
        run([bash, "tools/characters/fetch_private.sh", "sean_metahuman_t1"])
    require(ready(), "T1 unavailable. Connect the private Studio checkout or use the existing Studio-enabled runner.")


def check_take(folder, mode, keys, tour):
    report = read(folder / "report.json")
    require(report["lot"] == "saloon" and report["take"] == mode, "Wrong take")
    require(report["plan_sha256"] == digest(PLAN), "Camera plan changed")
    require(report["spec_sha256"] == digest(COPY if mode == "copy" else ORIGINAL), "Building changed")
    require(set(report["shots"]) == set(keys), "Incomplete or mismatched shot list")
    if report.get("cast", {}).get("model") == T1:
        rosters = report.get("rosters", {})
        require(set(rosters) == set(keys) and rosters.get(HERO), "Incomplete T1 roster")
    for key in keys:
        with (folder / (key + ".png")).open("rb") as f:
            header = f.read(24)
        require(header[:8] == b"\x89PNG\r\n\x1a\n" and header[16:24] == b"\0\0\x05\0\0\0\x02\xd0",
                f"Invalid 1280x720 frame {key}")
    if tour:
        require(report.get("tour_frames") == 360, "Incomplete camera tour")
        require(all((folder / "tour" / f"{i:04}.png").is_file() for i in range(360)), "Tour frame missing")
    return report


def motion_metrics(out, length=120):
    """Compare uncompressed frames. Never count the two cuts as motion."""
    from PIL import Image, ImageChops, ImageStat

    def error(a, b):
        return round(sum(ImageStat.Stat(ImageChops.difference(a, b)).mean) / 3, 4)

    pans = []
    for cut, view in enumerate(("door", "tables", "bar")):
        previous = []
        differences = []
        motion = [[], []]
        for i in range(cut * length, (cut + 1) * length):
            pair = []
            for side, mode in enumerate(("control", "copy")):
                with Image.open(out / mode / "tour" / f"{i:04}.png") as frame:
                    require(frame.size == (1280, 720), f"Wrong size at {mode} frame {i}")
                    pair.append(frame.convert("RGB"))
                if previous:
                    motion[side].append(error(previous[side], pair[side]))
            differences.append(error(*pair))
            previous = pair
        require(all(max(m) > 0 for m in motion), f"Frozen pan at {view}")
        pans.append(dict(view=view, frames=length, mean_abs_rgb=round(sum(differences) / length, 4),
                         peak_abs_rgb=max(differences), peak_frame=cut * length + differences.index(max(differences)),
                         largest_step_rgb=[max(m) for m in motion], duplicate_steps=[m.count(0) for m in motion]))
    return pans


def compare(out, keys, tour=False):
    from PIL import Image, ImageChops, ImageStat
    reports = [check_take(out / mode, mode, keys, tour) for mode in ("control", "copy")]
    for key in ("gpu", "engine", "plan_sha256"):
        require(reports[0][key] == reports[1][key], "Mismatch in " + key)
    for key in ("cast", "rosters"):
        require(reports[0].get(key) == reports[1].get(key), "Mismatch in " + key)
    rows = []
    for name in keys:
        with Image.open(out / "control" / (name + ".png")) as a, Image.open(out / "copy" / (name + ".png")) as b:
            diff = ImageChops.difference(a.convert("RGB"), b.convert("RGB"))
            error = sum(ImageStat.Stat(diff).mean) / 3
        before, after = [r["shots"][name] for r in reports]
        rows.append(dict(name=name, mean_abs_rgb=round(error, 4), dark_pct=[round(100*s["dark"], 2)
                         for s in (before, after)], median=[s["p50"] for s in (before, after)]))
    (out / "changes.json").write_text(json.dumps(rows, indent=2) + "\n")
    if tour:
        (out / "motion.json").write_text(json.dumps(motion_metrics(out), indent=2) + "\n")
    template = (HERE / "review.html.in").read_text(encoding="utf-8")
    (out / "index.html").write_text(template.replace("__DATA__", json.dumps(rows)), encoding="utf-8")
    print("Open", out / "index.html")


def audit_summary(out, quick=False):
    keys = names(quick)
    reports = []
    for side, spec in (("control", ORIGINAL), ("copy", COPY)):
        r = read(out / side / "report.json")
        require(r["take"] == side and r["lot"] == "saloon", "Wrong scene")
        require(r["engine"].startswith(("4.7.2-stable", "4.7.2.stable")) and r["members"] > 0,
                "Engine or building mismatch")
        require(r["plan_sha256"] == digest(PLAN) and r["spec_sha256"] == digest(spec), "Inputs changed")
        require(r["cast"]["model"] == T1 and r["cast"]["glb"] and r["cast"]["looks"], "Missing T1")
        require(set(keys) == set(r["scene_audit"]) == set(r["rosters"]) and all(r["rosters"].values()),
                "Incomplete scene audit")
        reports.append(r)
    a, b = reports
    for k in ("engine", "members", "cast", "rosters"):
        require(a[k] == b[k], f"Scene mismatch in {k}")
    lights_changed = []
    for key in keys:
        left, right = a["scene_audit"][key], b["scene_audit"][key]
        require(all(left[k] == right[k] for k in ("camera", "fov", "hour")), f"Camera mismatch at {key}")
        if left["light_hash"] != right["light_hash"] or left["lights"] != right["lights"]:
            lights_changed.append(key)
    counts = [len(ids) for ids in a["rosters"].values()]
    return dict(kind="headless scene comparison", engine=a["engine"], members=a["members"],
                matched_cameras=len(keys), matched_rosters=len(keys), min_actors=min(counts), max_actors=max(counts),
                lead_light_counts=[r["scene_audit"][HERO]["lights"] for r in reports],
                different_light_states=lights_changed)


def audit(out, quick):
    prepare_t1()
    out.mkdir(parents=True, exist_ok=False)
    for side in ("control", "copy"):
        flags = (["--copy"] if side == "copy" else []) + (["--quick"] if quick else [])
        run([GODOT, "--headless", "--fixed-fps", "60", "--path", ".", "-s", DRIVER, "--",
             "--audit", f"--out={out / side}", *flags])
    verify()
    print(json.dumps(audit_summary(out, quick), indent=2))


def encode_tour(folder):
    # Some Windows FFmpeg builds ship OpenH264 without x264.
    encoders = subprocess.check_output(["ffmpeg", "-hide_banner", "-encoders"], text=True)
    available = {line.split()[1] for line in encoders.splitlines() if line.strip().startswith("V") and len(line.split()) > 1}
    require(available & {"libx264", "libopenh264"}, "FFmpeg needs libx264 or libopenh264")
    codec = ["libx264", "-crf", "16"] if "libx264" in available else ["libopenh264", "-b:v", "6500k"]
    movie = folder / "tour.mp4"
    run(["ffmpeg", "-nostdin", "-loglevel", "error", "-framerate", "30", "-i",
         folder / "tour/%04d.png", "-frames:v", "360", "-c:v", *codec, "-pix_fmt", "yuv420p",
         "-movflags", "+faststart", movie])
    stream = json.loads(subprocess.check_output([
        "ffprobe", "-v", "error", "-select_streams", "v:0", "-count_frames", "-show_entries",
        "stream=width,height,nb_read_frames,avg_frame_rate", "-of", "json", movie]))["streams"][0]
    require((stream["width"], stream["height"], stream["nb_read_frames"], stream["avg_frame_rate"])
            == (1280, 720, "360", "30/1"), f"Unexpected tour: {stream}")


def record(out, quick, tour, stock=False):
    if not stock:
        prepare_t1()
    keys = names(quick)
    out.mkdir(parents=True, exist_ok=False)
    for mode in ("control", "copy"):
        folder = out / mode
        folder.mkdir()
        flags = (["--copy"] if mode == "copy" else []) + (["--quick"] if quick else []) + (["--tour"] if tour else [])
        if stock:
            flags.append("--stock")
        run([GODOT, "--path", ".", "--rendering-driver", "vulkan", "--fixed-fps", "60",
             "-s", DRIVER, "--", f"--out={folder}", *flags])
        result = check_take(folder, mode, keys, tour)
        require(result["cast"]["model"] == ("stock" if stock else T1), "Wrong cast for capture")
        if tour:
            encode_tour(folder)
    verify()
    compare(out, keys, tour)


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("action", choices=["verify", "probe", "record", "compare", "reference", "audit"])
    p.add_argument("--stock", action="store_true", help="Record with the normal game casting rules instead of forcing T1")
    p.add_argument("--quick", action="store_true", help="Seven bar-room stills instead of all 59")
    p.add_argument("--tour", action="store_true", help="Also make the 12-second nighttime camera tour")
    p.add_argument("--out", type=Path, help="New output folder for record, existing one for compare")
    args = p.parse_args()
    verify()
    if args.action == "probe":
        probe()
    elif args.action == "audit":
        if not args.out or args.stock or args.tour:
            p.error("Specify a new --out directory for the T1 scene audit. Omit --stock and --tour.")
        audit(args.out.resolve(), args.quick)
    elif args.action == "reference":
        if not args.out:
            p.error("Specify --out")
        reference(args.out.resolve())
    elif args.action in ("record", "compare"):
        if not args.out:
            p.error("Specify --out")
        if args.action == "record":
            record(args.out.resolve(), args.quick, args.tour, args.stock)
        else:
            compare(args.out.resolve(), names(args.quick), args.tour)
