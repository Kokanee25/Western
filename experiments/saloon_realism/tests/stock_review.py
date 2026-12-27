"""Check the five local shelf and mirror comparisons and prepare the offline viewer."""
import argparse
import json
from pathlib import Path
import shutil

from PIL import Image

from bar_review import compare

SIZE = (1280, 720)
VIEWS = ("service", "stock", "dusk", "front", "sash")
FIXED = ("old", "shelf", "new", "reset")
PREVIEWS = ("before", "hero")
WINDOW = (144, 174, 282, 329)


def read_frame(path):
    if not path.is_file():
        raise ValueError(f"Missing capture {path.name}")
    with Image.open(path) as im:
        if im.format != "PNG" or im.size != SIZE:
            raise ValueError(f"Invalid capture {path.name}, expected a {SIZE[0]} × {SIZE[1]} PNG")
        return im.convert("RGB")


def window_stats(frame):
    # Display luma, rounded to eight bits before thresholding. Right and bottom are exclusive.
    crop = frame.crop(WINDOW).convert("L", (0.2126, 0.7152, 0.0722, 0))
    hist = crop.histogram()
    count = sum(hist)
    return {
        "peak_luma": crop.getextrema()[1],
        "mean_luma": round(sum(i * n for i, n in enumerate(hist)) / count, 5),
        "share_above_160": round(sum(hist[161:]) / count, 7),
    }


def verify(folder, reference=None):
    report = {"size": list(SIZE), "views": {}}
    for view in VIEWS:
        for state in PREVIEWS:
            # Decode both temporal previews, but keep them out of the fixed measurements.
            read_frame(folder / f"{view}-{state}.png").close()
        frames = {state: read_frame(folder / f"{view}-{state}.png") for state in FIXED}
        results = {f"{a}_{b}": compare(frames[a], frames[b])
                   for a, b in (("old", "shelf"), ("shelf", "new"), ("old", "new"), ("old", "reset"))}
        for key in ("old_shelf", "shelf_new", "old_new"):
            if results[key]["mean_channel_error"] <= results["old_reset"]["mean_channel_error"]:
                raise ValueError(f"{view} {key} does not exceed reset variation")
        if reference is not None and view != "sash":
            prior = read_frame(reference / f"{view}-new.png")
            results["reference_old"] = compare(prior, frames["old"])
        if view == "dusk":
            report["dusk_window"] = {"box": list(WINDOW), "shelf": window_stats(frames["shelf"]),
                                     "new": window_stats(frames["new"])}
        report["views"][view] = results
    return report


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path)
    parser.add_argument("--reference", type=Path, help="Previous bar09-c capture folder")
    args = parser.parse_args()
    try:
        report = verify(args.folder, args.reference)
    except (OSError, ValueError) as error:
        parser.error(str(error))
    (args.folder / "measurements.json").write_bytes((json.dumps(report, indent=2) + "\n").encode())
    shutil.copyfile(Path(__file__).with_name("stock_review.html"), args.folder / "index.html")
    for name, result in report["views"].items():
        print(name, *(f"{key} {delta['changed']}" for key, delta in result.items()))
    print("Dusk window", report["dusk_window"])
