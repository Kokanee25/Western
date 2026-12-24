"""Build a portable A/B viewer from published JPEGs and uncompressed measurements."""
import argparse
import base64
import json
from pathlib import Path

from PIL import Image

import measure
from lab import HERO, names, read, require

ROOMS = {"from_door": "Doorway", "bar": "Behind the bar", "tables": "Under the stairs"}


def photo(path):
    with Image.open(path) as img:
        require(img.format == "JPEG" and img.width * 9 == img.height * 16, "Bad preview " + path.name)
        img.load()
    return base64.b64encode(path.read_bytes()).decode("ascii")


def collect(root):
    results = read(root / "results.json")
    motion = read(root / "motion.json")
    require(results["matched_t1"] and results["members"] == 7025, "Unmatched capture")
    require(set(results["shots"]) == set(names(True)), "Unexpected camera set")
    views = []
    for key in [HERO] + [k for k in names(True) if k != HERO]:
        room, hour = key.removeprefix("bar_room_").rsplit("_", 1)
        h = float(hour[:-1])
        m = round(60 * h)
        rows = results["shots"][key]
        expected = measure.labels(h, True) + ["original-" + v for v in measure.labels(h, False)]
        require(set(rows) == set(expected), "Missing lighting test for " + key)
        shots = {v: photo(root / v / (key + ".jpg")) for v in expected}
        pan = {}
        if h == 21.5:
            for v in measure.PANS:
                require(motion[key][v]["frames"] == 120, "Short pan")
                pan[v] = [photo(root / "pan" / f"{v}--{key}--{i:03}.jpg") for i in (0, 60, 119)]
        views.append(dict(room=ROOMS[room], time=f"{m // 60:02}:{m % 60:02}", images=shots,
                          rows=rows, boxes=measure.BOXES[room], pan=pan, motion=motion.get(key)))
    return dict(views=views, issues=results["issues"], gpu=results["gpu"], engine=results["engine"])


def build(root, output):
    data = json.dumps(collect(root), separators=(",", ":")).replace("<", r"\u003c")
    template = Path(__file__).with_name("viewer.html").read_text(encoding="utf-8")
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(template.replace("/*CAPTURES*/", data), encoding="utf-8")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path, help="Published realism02 folder")
    parser.add_argument("output", type=Path, help="Local HTML file")
    args = parser.parse_args()
    build(args.root, args.output)
