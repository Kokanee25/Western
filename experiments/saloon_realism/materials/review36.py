"""Verify the downloaded stills against the submitted job and preserve the pod's PNG metrics."""
import argparse
import json
from pathlib import Path
import re
import subprocess
import sys

from PIL import Image, ImageChops, ImageStat

import compare
from measure36 import EXTRA, STATES, lab, read, require

sys.path.insert(0, str(lab.HERE / "lighting"))
from review import job_summary


def detail_checks(folder):
    """Screen-space checks in the published 960 × 540 JPEGs, separate from the PNG metrics."""
    result = {}
    for name, key, box, before, after in (
        ("table_day", "near_table_16h", (182, 149, 810, 512), "timber", "furniture"),
        ("table_night", "near_table_21.5h", (182, 149, 810, 512), "timber", "furniture"),
        ("chimney", "service_21.5h", (820, 160, 918, 363), "furniture", "fittings"),
        ("counter", "service_21.5h", (414, 320, 755, 453), "base", "timber"),
        ("book", "service_21.5h", (328, 289, 583, 437), "fittings", "dressed"),
        ("floor", "bar_room_from_door_12h", (226, 426, 512, 540), "base", "timber"),
    ):
        pieces = {}
        for stage in {before, after, "base", "reset"}:
            with Image.open(folder / stage / (key + ".jpg")) as img:
                pieces[stage] = img.convert("RGB").crop(box)
        def delta(a, b):
            diff = ImageChops.difference(pieces[a], pieces[b])
            return round(sum(ImageStat.Stat(diff).mean) / 3, 2)
        result[name] = dict(key=key, box=box, before=before, after=after,
                            step=delta(after, before), reset=delta("base", "reset"))
    return result


def summarize(folder, gpu):
    report = read(folder / "results.json")
    source = report["views"]
    keys = lab.names(True) + EXTRA
    require(report["gpu"] == gpu and report["engine"].startswith(("4.7.2-stable", "4.7.2.stable")),
            "Renderer mismatch")
    require(report["matched_t1"] is True and report["members"] == 7025, "Scene mismatch")
    require(read(folder / "verified.json") == dict(stills=60, views=10), "Wrong publication count")
    require(set(keys) == set(source), "Camera list mismatch")
    expected = {folder / state / (key + ".jpg") for key in keys for state in STATES}
    actual = {f for f in folder.rglob("*") if f.is_file()}
    require(actual == expected | {folder / "results.json", folder / "verified.json"}, "Unexpected files")
    views = {}
    for key in keys:
        row = source[key]
        hour = key.rsplit("_", 1)[-1]
        light = {"21.5h": "balanced", "17.6h": "wick"}.get(hour, "base")
        require(row["restored"] and row["lighting"] == light, "Lighting or restore " + key)
        groups = ("timber", "card_table", "chair", "baize", "glass", "chimney", "brass")
        require(all(row["surfaces"].get(g, 0) > 0 for g in groups), "Missing surfaces " + key)
        values = row["measurements"]
        require(set(values) == set(STATES), "Missing measurement")
        require(values["base"]["base"] == values["base"]["step"] == 0, "Bad original")
        restore = values["reset"]["base"]
        measured, jpeg = {}, {}
        for state in STATES:
            stats = values[state]
            require(0 <= stats["changed_pct"] <= 100 and 0 <= stats["base"] <= 255
                    and 0 <= stats["step"] <= 255, "Range " + key)
            measured[state] = {k: stats[k] for k in ("base", "step", "changed_pct")}
            with Image.open(folder / state / (key + ".jpg")) as image:
                require(image.format == "JPEG" and image.size == (960, 540), "Preview format")
                gray = image.convert("L")
                histogram = gray.histogram()
                require(ImageStat.Stat(gray).stddev[0] > 1, "Flat preview " + key)
                jpeg[state] = dict(mean=round(ImageStat.Stat(gray).mean[0], 2),
                                   dark_pct=round(100*sum(histogram[:6])/sum(histogram), 3),
                                   bright_pct=round(100*sum(histogram[250:])/sum(histogram), 3))
        views[key] = dict(lighting=light, restored=True, surfaces={g: row["surfaces"][g] for g in groups},
                          png=measured, jpeg_luma=jpeg,
                          steps_at_or_below_reset=[s for s in STATES[1:-1] if measured[s]["step"] <= restore])
    return dict(engine=report["engine"], matched_t1=True, members=7025, views=views,
                jpeg_detail_checks=detail_checks(folder))


def review(root, run, request, dest):
    require(root.name == "saloon-realism-01-t1", "Wrong request folder")
    job = job_summary(read(root / "job.json"), run, request)
    revision = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=root, text=True).strip()
    require(re.fullmatch("[a-f0-9]{40}", revision), "Invalid results revision")
    require(not subprocess.check_output(["git", "--no-lazy-fetch", "status", "--porcelain", "--", "."],
                                        cwd=root), "Dirty job folder")
    folder = root / "realism36"
    summary = dict(job=job, gpu_revision=revision, **summarize(folder, job["gpu"]))
    compare.generate(folder, False, dest)
    (dest / "verified-gpu.json").write_text(json.dumps(summary, indent=2) + "\n", encoding="utf-8")
    for name, view in summary["views"].items():
        print(name, *(view["png"][s]["step"] for s in STATES[1:-1]),
              "reset", view["png"]["reset"]["base"], "check", view["steps_at_or_below_reset"])


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path, help="Clean published saloon-realism-01-t1 folder")
    parser.add_argument("run", help="Workflow number")
    parser.add_argument("request", help="Request commit")
    parser.add_argument("dest", type=Path, help="Local review destination outside the checkout")
    args = parser.parse_args()
    review(args.root.resolve(), args.run, args.request, args.dest.resolve())
