"""Build the offline comparison and measurements beside the Realism 07–09 captures."""
import argparse
import json
from pathlib import Path

import numpy as np
from PIL import Image

SHOTS = ("bar", "portrait", "dusk")
FIXED = ("06", "07", "08", "09", "reset")
SIZE = (1280, 720)


def pixels(path):
    with Image.open(path) as image:
        if image.size != SIZE or image.format != "PNG":
            raise ValueError(f"Expected 1280 × 720 PNG for {path.name}")
        return np.array(image.convert("RGB"))


def exposure(rgb):
    # Full-frame display luma, measured on the final eight-bit channels.
    y = rgb @ np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)
    low, median, high = np.percentile(y, [1, 50, 99])
    return {
        "p01": round(float(low), 2),
        "median": round(float(median), 2),
        "p99": round(float(high), 2),
        "dark_pct": round(100 * float((y < 0.08 * 255).mean()), 4),
        "clipped_pixels": int(np.any(rgb == 255, axis=2).sum()),
        "white_pixels": int(np.all(rgb == 255, axis=2).sum()),
    }


def difference(left, right):
    delta = np.abs(left.astype(np.int16) - right)
    return {
        "changed_pixels": int(np.any(delta, axis=2).sum()),
        "mean_abs_rgb": round(float(delta.mean()), 7),
        "max_channel": int(delta.max()),
    }


def measure(folder, shot):
    frames = {s: pixels(folder / f"{shot}-{s}.png") for s in FIXED}
    hero = folder / f"{shot}-hero.png"
    if hero.exists():
        pixels(hero)  # Exclude temporal history from all fixed-frame comparisons.
    pairs = {}
    for index, left in enumerate(FIXED):
        for right in FIXED[index + 1:]:
            pairs[left + "-" + right] = difference(frames[left], frames[right])
    return {
        "hero": hero.exists(),
        "reset_exact": pairs["06-reset"]["changed_pixels"] == 0,
        "exposure": {s: exposure(frame) for s, frame in frames.items()},
        "pairs": pairs,
    }


def generate(folder):
    views = {name: measure(folder, name) for name in SHOTS}
    if any((folder / f"day-{s}.png").exists() for s in FIXED):
        views["day"] = measure(folder, "day")
    clips = [name for name in ("06.mp4", "09.mp4")
             if (folder / name).is_file() and (folder / name).stat().st_size]
    report = {
        "size": SIZE, "views": views, "clips": clips,
        "method": "Full RGB, 8-bit. Display luma uses 0.2126 R + 0.7152 G + 0.0722 B. "
                  "Dark is below 20.4. Clipped counts any channel at 255. White requires all three. "
                  "Mean differences use absolute RGB channel deltas. Reset compares 06 with reset.",
    }
    template = Path(__file__).with_name("viewer79.html").read_text(encoding="utf-8")
    page = template.replace("__METRICS__", json.dumps(report, separators=(",", ":")))
    (folder / "metrics.json").write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    (folder / "index.html").write_text(page, encoding="utf-8")
    for name, view in views.items():
        pairs = view["pairs"]
        print(name, "reset pixels", pairs["06-reset"]["changed_pixels"],
              "mean RGB deltas", {k: pairs[k]["mean_abs_rgb"]
                                  for k in ("06-07", "07-08", "08-09", "06-09")},
              "TAA", view["hero"])
    print("Clips found", len(clips), "·", folder / "index.html")
    return report


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path)
    generate(parser.parse_args().folder)
