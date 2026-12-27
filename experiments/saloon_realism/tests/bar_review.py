"""Verify full-size local bar comparison frames and assemble the offline viewer."""
import argparse
import json
from pathlib import Path
import shutil

from PIL import Image, ImageChops, ImageStat

VIEWS = ("service", "rye", "stock", "dusk", "front")
STATES = ("old", "wood", "new", "reset", "hero")


def compare(a, b):
    delta = ImageChops.difference(a, b)
    channels = delta.split()
    peak = ImageChops.lighter(ImageChops.lighter(channels[0], channels[1]), channels[2])
    hist = peak.histogram()
    return {
        "mean_channel_error": round(sum(ImageStat.Stat(delta).mean) / 3, 7),
        "changed": sum(hist[1:]),
        "above_five": sum(hist[6:]),
        "max_channel_error": peak.getextrema()[1],
    }


def verify(folder):
    report = {"size": [1280, 720], "views": {}}
    for view in VIEWS:
        frames = {}
        for state in STATES:
            with Image.open(folder / f"{view}-{state}.png") as im:
                if im.size != (1280, 720) or im.format != "PNG":
                    raise ValueError(f"Wrong capture {view}-{state}")
                frames[state] = im.convert("RGB")
        result = {f"{a}_{b}": compare(frames[a], frames[b])
                  for a, b in (("old", "wood"), ("wood", "new"), ("old", "new"), ("old", "reset"))}
        for key in ("old_wood", "wood_new"):
            if result[key]["mean_channel_error"] <= result["old_reset"]["mean_channel_error"]:
                raise ValueError(f"{view} {key} does not exceed reset variation")
        report["views"][view] = result
        print(view, "wood", result["old_wood"]["changed"], "stock", result["wood_new"]["changed"],
              "reset", result["old_reset"]["changed"], "over 5", result["old_reset"]["above_five"])
    return report


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path)
    parser.add_argument("proof", type=Path)
    args = parser.parse_args()
    values = verify(args.folder)
    (args.folder / "measurements.json").write_text(json.dumps(values, indent=2) + "\n", encoding="utf-8")
    shutil.copyfile(args.proof, args.folder / "labels.png")
    shutil.copyfile(Path(__file__).with_name("bar_review.html"), args.folder / "index.html")
