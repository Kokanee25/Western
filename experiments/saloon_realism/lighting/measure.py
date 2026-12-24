"""Measure uncompressed Realism 02 frames on the pod. Keep cast and raw motion private."""
import json
import os
from pathlib import Path
import shutil
import sys

from PIL import Image, ImageChops, ImageStat

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import lab
from lab import read, require

DAY = ["bounce", "fill", "windows"]
EVENING = ["reach", "wick", "bar", "bar_falloff", "wheel", "wheel_falloff", "shade", "bar_shade"]
PANS = ["base", "shade", "balanced"]
# Fractions of the pinned field of view. Same boxes for every rendition of a shot.
BOXES = {
    "from_door": {"curtain": (.305, .36, .493, .605), "stairs": (.025, .39, .189, .88)},
    "bar": {"foreground": (.645, .45, .862, .81), "counter": (.52, .75, .93, .966)},
    "tables": {"rim": (.35, .645, .57, .815), "fiddler": (.09, .39, .27, .63),
               "players": (.55, .49, .71, .65)},
}


def labels(h, copy):
    result = ["cold"] if h == 12 else []
    result.append("base")
    if copy:
        if h >= 17:
            result.extend(EVENING)
        result.extend(DAY if h < 18 else ["night_fill"])
        result.extend(["balanced", "restrained"])
    return result + ["reset"]


def load_frame(path):
    with Image.open(path) as img:
        require(img.size == (1280, 720) and img.format == "PNG", "Bad capture " + path.name)
        return img.convert("RGB")


def error(left, right):
    return round(sum(ImageStat.Stat(ImageChops.difference(left, right)).mean) / 3, 5)


def zones(img, key):
    result = {}
    for name, bounds in BOXES[key.removeprefix("bar_room_").rsplit("_", 1)[0]].items():
        crop = img.crop(tuple(round(x * n) for x, n in zip(bounds, img.size * 2)))
        lum = crop.convert("L", (0.2126, 0.7152, 0.0722, 0))
        stats = ImageStat.Stat(lum)
        hist = lum.histogram()
        result[name] = [round(stats.mean[0], 2), round(stats.stddev[0], 2),
                        round(100 * sum(hist[:21]) / sum(hist), 2), round(100 * sum(hist[245:]) / sum(hist), 2)]
    return result


def validate(reports):
    require(lab.digest(lab.ORIGINAL) == lab.digest(lab.COPY), "Spec drift")
    for side, r in reports.items():
        require(r["lot"] == "saloon" and r["take"] == side and r["members"] == 7025, "Unexpected building")
        require(r["engine"].startswith(("4.7.2-stable", "4.7.2.stable")) and r["gpu"], "Unexpected engine")
        require(r["spec_sha256"] == lab.digest(lab.ORIGINAL) and r["plan_sha256"] == lab.digest(lab.PLAN),
                "Changed spec or camera plan")
        require(r["cast"]["model"] == lab.T1 and r["cast"]["glb"] and r["cast"]["looks"], "Missing T1")
        require(set(r["cameras"]) == set(lab.names(True)), "Changed cameras")
        for key in lab.names(True):
            h = float(key.rsplit("_", 1)[1][:-1])
            require(r["cameras"][key][2] == h, "Wrong hour")
            for label in labels(h, side == "copy"):
                name = label + "--" + key
                require(name in r["shots"] and r["rosters"][name]
                        and r["rosters"][name] == reports["control"]["rosters"]["base--" + key],
                        "Missing view or varied T1 roster at " + name)
    for field in ("cast", "cameras", "gpu", "engine"):
        require(reports["control"][field] == reports["copy"][field], "Mismatch in " + field)


def pans(folder, dest, key, frames=120):
    previous = {}
    series = {p: [] for p in PANS}
    shifts = {p: [] for p in PANS[1:]}
    for i in range(frames):
        for p in PANS:
            file = folder / (p + "--" + key) / f"{i:04}.png"
            img = load_frame(file)
            if p == "base":
                base = img
            else:
                shifts[p].append(error(base, img))
            if i:
                series[p].append(error(previous[p], img))
            previous[p] = img
            if i in (0, frames // 2, frames - 1):
                shutil.copyfile(file, dest / f"{p}--{key}--{i:03}.png")
    out = {}
    for p, steps in series.items():
        require(max(steps) > 0, "Frozen pan " + p)
        out[p] = dict(frames=frames, duplicates=steps.count(0), peak_step=max(steps),
                      peak_index=steps.index(max(steps)) + 1, mean_step=round(sum(steps) / len(steps), 4),
                      versus_base=round(sum(shifts[p]) / frames, 4) if p in shifts else 0)
    return out


def measure(source, dest):
    reports = {s: read(source / s / "report.json") for s in ("control", "copy")}
    validate(reports)
    r = reports["copy"]
    issues = [s + " capture incomplete" for s, report in reports.items()
              if not report.get("complete") or report.get("faults")]
    summary = dict(engine=r["engine"], gpu=r["gpu"], members=r["members"], matched_t1=True,
                   schema=["mean_luma", "std_luma", "dark_pct", "bright_pct"], issues=issues, shots={})
    dest.mkdir(parents=True, exist_ok=False)
    for key in lab.names(True):
        h = float(key.rsplit("_", 1)[1][:-1])
        original = load_frame(source / "control" / ("base--" + key + ".png"))
        base = load_frame(source / "copy" / ("base--" + key + ".png"))
        rows = {}
        for side, report in reports.items():
            for label in labels(h, side == "copy"):
                name = label + "--" + key
                file = source / side / (name + ".png")
                img = load_frame(file)
                out_label = label if side == "copy" else "original-" + label
                target = dest / out_label
                target.mkdir(exist_ok=True)
                shutil.copyfile(file, target / (key + ".png"))
                m = report["shots"][name]
                n = report["applied"].get(name, 0)
                if side == "copy" and not n and label not in ("cold", "base", "reset"):
                    issues.append("no source " + name)
                rows[out_label] = dict(original=error(original, img), base=error(base, img),
                                       edits=n, median=m["p50"], dark_pct=round(m["dark"] * 100, 2),
                                       clipped_pct=round(m["clipped"] * 100, 3), regions=zones(img, key))
        summary["shots"][key] = rows
    (dest / "sources.json").write_text(json.dumps(r["sources"], indent=1) + "\n")
    (dest / "results.json").write_text(json.dumps(summary, indent=1) + "\n")
    motion = dest / "pan"
    motion.mkdir()
    shots = {key: pans(source / "copy/motion", motion, key)
             for key in lab.names(True) if key.endswith("_21.5h")}
    (dest / "motion.json").write_text(json.dumps(shots, indent=1) + "\n")
    require(not issues, "Inspect results.json for missing or unstable lights")
    (dest / "verified.json").write_text(json.dumps(dict(stills=sum(map(len, summary["shots"].values())),
                                                        pans=len(shots) * len(PANS), frames=120)) + "\n")


if __name__ == "__main__":
    lab.verify()
    measure(lab.ROOT / "build/realism02", Path(os.environ["LAB_FILM_OUT"]) / "realism02")
