"""Measure the full-resolution, fixed history Godot service lamp comparison."""
import argparse
import json
from pathlib import Path

import numpy as np
from PIL import Image

STATES = ("polished", "worn", "bounce", "out", "relit", "reset")
REGIONS = {
    "foot_and_reservoir": (359, 485, 591, 709),
    "lower_bowl": (408, 562, 543, 584),
    "counter": (610, 571, 837, 694),
    "cheek": (1021, 93, 1053, 111),
}


def measure(folder):
    result = {}
    for shot in ("bar", "close"):
        frames = {}
        for state in STATES:
            with Image.open(folder / f"{shot}-{state}.png") as image:
                if image.size != (1280, 720):
                    raise ValueError("Requires the 1280 by 720 fixed run")
                frames[state] = np.array(image.convert("RGB"))
        counts = {}
        for first, second in (("polished", "reset"), ("bounce", "relit"),
                              ("polished", "worn"), ("worn", "bounce"), ("bounce", "out")):
            n = int(np.any(frames[first] != frames[second], axis=2).sum())
            counts[first + "_" + second] = n
            if (n == 0) != (second in {"reset", "relit"}):
                raise ValueError(f"Unexpected difference in {shot} {first}/{second} ({n} pixels)")
        result[shot] = counts
    # Display-referred values on the close shot. These are not physical light units.
    result["close_samples"] = {}
    for name, (left, top, right, bottom) in REGIONS.items():
        samples = {}
        for key, rgb in frames.items():
            patch = rgb[top:bottom, left:right]
            luma = patch @ [0.2126, 0.7152, 0.0722]
            samples[key] = {
                "median": round(float(np.median(luma)), 2),
                "bright": int((patch.min(axis=2) >= 200).sum()),
            }
        result["close_samples"][name] = samples
    return result


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path)
    print(json.dumps(measure(parser.parse_args().folder), indent=2))
