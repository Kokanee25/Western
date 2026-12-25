"""Allow only three lamp states from each validated camera into a fresh output folder."""
import json
import os
from pathlib import Path
import shutil

from PIL import Image

from measure36 import lab, metrics, read, require, validate_room

STATES = ("dressed", "lamps", "reset")
KINDS = {"oil_lamp", "reflector_lamp", "hanging_lamp", "hanging_lamp_shaded"}


def export(source, dest):
    r = read(source / "report.json")
    validate_room(r)
    summary = dict(engine=r["engine"], gpu=r["gpu"], matched_t1=True, members=r["members"], views={})
    paths = []
    for key, row in r["views"].items():
        counts = row["states"]
        require(set(counts) == set(STATES) and not counts["dressed"] and not counts["reset"], "Bad controls")
        families = counts["lamps"]
        require(set(families) <= KINDS and families.get("oil_lamp", 0) >= 2 and
                families.get("reflector_lamp", 0) and all(type(n) is int and n > 0 for n in families.values()),
                "Check lamp placement")
        images = {}
        for stage in STATES:
            identifier = stage + "--" + key
            cast = r["rosters"].get(identifier)
            require(identifier in r["shots"] and cast and cast == r["rosters"]["dressed--" + key], "Cast drift")
            path = source / (identifier + ".png")
            with Image.open(path) as image:
                require(image.format == "PNG" and image.size == (1280, 720), "Image format")
                images["base" if stage == "dressed" else stage] = image.convert("RGB")
            paths.append((path, dest / stage / (key + ".png")))
        measures = metrics(images)
        summary["views"][key] = dict(lighting=row["lighting"], restored=True, counts=families,
                                    measurements={stage: measures["base" if stage == "dressed" else stage]
                                                  for stage in STATES})
    require(len(paths) == 30, "Wrong lamp frame count")
    dest.mkdir(parents=True, exist_ok=False)
    for src, target in paths:
        target.parent.mkdir(exist_ok=True)
        shutil.copyfile(src, target)
    (dest / "results.json").write_text(json.dumps(summary, indent=1, allow_nan=False) + "\n")
    (dest / "verified.json").write_text(json.dumps(dict(views=10, stills=30)) + "\n")


if __name__ == "__main__":
    lab.verify()
    export(lab.ROOT / "build/lamp05", Path(os.environ["LAB_FILM_OUT"]) / "lamp05")
