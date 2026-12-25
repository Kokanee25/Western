"""Measure adjacent material states before compression. Keep the raw T1 report on the pod."""
import json
import os
from pathlib import Path
import shutil
import sys

from PIL import Image, ImageChops, ImageStat

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import lab
from lab import read, require

STATES = ("base", "timber", "furniture", "fittings", "dressed", "reset")
EXTRA = ["near_table_16h", "near_table_21.5h", "service_21.5h"]


def metrics(images):
    base = previous = images["base"]
    result = {}
    for state, im in images.items():
        require(im.size == base.size, "Different image sizes")
        delta = ImageChops.difference(im, previous)
        rgb = ImageStat.Stat(ImageChops.difference(im, base))
        hist = delta.convert("L").histogram()
        result[state] = dict(base=round(sum(rgb.mean)/3, 5),
                             step=round(sum(ImageStat.Stat(delta).mean)/3, 5),
                             changed_pct=round(100*sum(hist[6:])/sum(hist), 3))
        previous = im
    return result


def validate_room(r):
    require(lab.digest(lab.ORIGINAL) == lab.digest(lab.COPY) == r["spec_sha256"], "Spec changed")
    require(r["plan_sha256"] == lab.digest(lab.PLAN), "Camera plan changed")
    require(r["engine"].startswith(("4.7.2-stable", "4.7.2.stable")) and bool(r["gpu"]), "Renderer")
    require(r["members"] == 7025 and r["lot"] == "saloon" and r["take"] == "copy", "Wrong saloon")
    require(r["cast"]["model"] == lab.T1 and r["cast"]["glb"] and r["cast"]["looks"], "Missing T1")
    require(r.get("complete") and not r.get("faults"), "See private capture checks")
    require(set(r["views"]) == set(lab.names(True) + EXTRA), "Camera count")
    for key, view in r["views"].items():
        hour = key.rsplit("_", 1)[-1]
        expected = {"21.5h": ("balanced", 35), "17.6h": ("wick", 8)}.get(hour, ("base", 0))
        require((view["lighting"], view["light_edits"]) == expected, "Lighting mismatch " + key)
        require(view["restored"] and view["placed"] == 10 and view["pieces"] == 26, "Dressing or reset " + key)


def validate(r):
    validate_room(r)
    for key, view in r["views"].items():
        expected_groups = [(), ("timber",), ("chair", "card_table", "baize"),
                           ("glass", "brass", "chimney"), (), ()]
        previous = {}
        for state, groups in zip(STATES, expected_groups):
            name = state + "--" + key
            require(name in r["shots"] and r["rosters"][name]
                    and r["rosters"][name] == r["rosters"]["base--" + key], "T1 roster " + key)
            counts = view["states"][state]
            require(all(counts.get(group, 0) > 0 for group in groups), "Missing surface " + name)
            if state in ("base", "reset"):
                require(not counts, "Unclean baseline " + name)
            else:
                require(all(counts.get(k, 0) >= v for k, v in previous.items()), "Edit lost " + name)
            previous = counts


def measure(source, dest):
    r = read(source / "report.json")
    validate(r)
    result = dict(gpu=r["gpu"], engine=r["engine"], members=r["members"], matched_t1=True, views={})
    dest.mkdir(parents=True, exist_ok=False)
    for key, view in r["views"].items():
        images = {}
        for state in STATES:
            path = source / (state + "--" + key + ".png")
            with Image.open(path) as img:
                require(img.format == "PNG" and img.size == (1280, 720), "Wrong capture " + path.name)
                images[state] = img.convert("RGB")
            target = dest / state
            target.mkdir(exist_ok=True)
            shutil.copyfile(path, target / (key + ".png"))
        result["views"][key] = dict(lighting=view["lighting"], restored=True,
                                    surfaces=view["states"]["dressed"], measurements=metrics(images))
    (dest / "results.json").write_text(json.dumps(result, indent=1) + "\n")
    (dest / "verified.json").write_text(json.dumps(dict(views=len(result["views"]), stills=60)) + "\n")


if __name__ == "__main__":
    lab.verify()
    measure(lab.ROOT / "build/realism36", Path(os.environ["LAB_FILM_OUT"]) / "realism36")
