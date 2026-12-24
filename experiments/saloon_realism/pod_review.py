"""Measure the valley captures on the pod. Never export raw reports, cast data or frame dumps."""
import csv
import json
import os
from pathlib import Path
import shutil
import sys

import lab
import walk
from lab import require

SIDES = ("control", "copy")


def stills(source, dest, quick):
    keys = lab.names(quick)
    for side in SIDES:
        r = lab.check_take(source / side, side, keys, quick)
        require(r["engine"].startswith(("4.7.2.stable", "4.7.2-stable")) and r["members"] == 7025,
                "Unexpected engine or member count")
        require(r["cast"]["model"] == lab.T1 and r["cast"]["glb"] and r["cast"]["looks"]
                and all(r["rosters"].values()), "Missing T1 or empty roster")
    lab.compare(source, keys, tour=quick)
    for side in SIDES:
        (dest / side).mkdir(parents=True)
        for key in keys:
            name = key + ".png"
            shutil.copyfile(source / side / name, dest / side / name)
        if quick:
            for i in (0, 59, 119, 120, 179, 239, 240, 299, 359):
                shutil.copyfile(source / side / "tour" / f"{i:04}.png", dest / side / f"pan-{i:04}.png")
    if quick:
        shutil.copyfile(source / "motion.json", dest / "motion.json")
    shutil.copyfile(source / "changes.json", dest / "changes.json")
    return dict(gpu=r["gpu"], engine=r["engine"], members=r["members"], matched_t1_rosters=len(keys),
                tour_frames_per_side=360 if quick else 0)


def route(source, dest):
    from PIL import Image
    summary = walk.compare(*(source / f"walk-{s}.log" for s in SIDES))
    counts = []
    for side in SIDES:
        folder = source / f"walk-{side}"
        with (folder / "feet.csv").open() as f:
            rows = list(csv.DictReader(f))
        require(len(rows) >= 600 and [int(p["frame"]) for p in rows] == list(range(len(rows))),
                "Incomplete live trajectory")
        counts.append(len(rows))
        (dest / side).mkdir(parents=True)
        for i in range(len(rows)):
            frame = folder / f"{i:05}.jpg"
            with Image.open(frame) as im:
                require(im.width > 0 and im.height > 0 and im.format == "JPEG", "Invalid live frame")
                im.load()
            if i % 30 == 0 or i == len(rows) - 1:
                shutil.copyfile(frame, dest / side / frame.name)
    return dict(**summary, frames=counts, fps=30)


if __name__ == "__main__":
    stage, = sys.argv[1:]
    require(stage in ("first", "full", "walk"), "Unknown stage")
    lab.verify()
    require(lab.digest(lab.ORIGINAL) == lab.digest(lab.COPY), "Baseline has changed")
    base = lab.ROOT / "build/realism01"
    out = Path(os.environ["LAB_FILM_OUT"]) / stage
    data = route(base, out) if stage == "walk" else stills(base / stage, out, stage == "first")
    (out / "verified.json").write_text(json.dumps(data, indent=2) + "\n")
