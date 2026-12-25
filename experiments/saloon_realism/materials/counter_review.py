"""Compare local counter studies. Keep the review, frames and hashes under build."""
import argparse
import json
from pathlib import Path

from compare import picture, write_page
from measure36 import lab, metrics, require


SHOTS = {
    "brass": "Wick and reservoir", "counter": "Across the counter",
    "side": "From the aisle", "reverse": "Behind the bar",
}
STEPS = {"base": "a", "lamps": "b", "reset": "reset"}


def read_set(folder, tag):
    frames, pictures, hashes = {}, {}, {}
    for key, step in STEPS.items():
        path = folder / f"{tag}-{step}.png"
        frames[key], pictures[key] = picture(path, (1280, 720), "PNG")
        hashes[key] = lab.digest(path)
    require(hashes["base"] != hashes["lamps"], "No finish change " + tag)
    return frames, pictures, hashes


def highlights(frames):
    # Measurements only. Keep all three original Godot images intact.
    brass = (437, 461, 652, 686)
    glass = (458, 34, 622, 388)
    results = {}
    for state, image in frames.items():
        def count(region, cutoff):
            left, top, right, bottom = region
            pixels = image.load()
            return sum(min(pixels[x, y]) >= cutoff
                       for y in range(top, bottom) for x in range(left, right))
        results[state] = {"brass_200": count(brass, 200), "glass_245": count(glass, 245)}
    return results


def generate(root, verify):
    require(root.resolve() != verify.resolve(), "Separate temporal and fixed runs required")
    detail = dict(scope="counter", size=[1280, 720], views={})
    pictures, all_inputs = {}, set()
    for hour in ("night", "dusk"):
        for shot, label in SHOTS.items():
            name, tag = label + " · " + hour, hour + "-" + shot
            reference, _, fixed = read_set(verify, tag)
            require(fixed["base"] == fixed["reset"], "Restore changed " + tag)
            display, pictures[name], rendered = read_set(root, tag)
            require(not set(fixed.values()).intersection(rendered.values()), "Repeated run " + tag)
            for digest in (fixed["base"], rendered["base"]):
                require(digest not in all_inputs, "Repeated view " + tag)
                all_inputs.add(digest)
            control, results = metrics(reference), metrics(display)
            require(control["lamps"]["base"] > 0, "No fixed change " + tag)
            row = dict(sha256=rendered, measurements=results, fixed_sha256=fixed, fixed=control)
            if shot == "brass":
                row["highlights"] = highlights(reference)
            detail["views"][name] = row
            print(tag, "exact reset", "fixed RGB delta", control["lamps"]["base"],
                  "TAA reset delta", results["reset"]["base"], row.get("highlights", ""))
    write_page(root, detail, pictures)
    (root / "counter.json").write_text(json.dumps(detail, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("full", type=Path)
    parser.add_argument("verify", type=Path)
    args = parser.parse_args()
    generate(args.full, args.verify)
