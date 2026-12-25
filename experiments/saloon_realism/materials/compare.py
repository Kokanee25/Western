"""Build one portable, script-only comparison page from known public or local views."""
import argparse
import base64
import json
from pathlib import Path

from PIL import Image

from measure36 import EXTRA, STATES, lab, metrics, read, require


def picture(path, size, kind):
    raw = path.read_bytes()
    with Image.open(path) as im:
        require(im.size == size and im.format == kind, "Invalid view " + path.name)
        rgb = im.convert("RGB")
    uri = "data:image/" + kind.lower() + ";base64," + base64.b64encode(raw).decode("ascii")
    return rgb, uri


def bench(root):
    details = dict(scope="isolated", size=[1152, 648], views={})
    pictures = {}
    for key, prefix in (("Card table", ""), ("Service counter", "bar-")):
        images, hashes, pictures[key] = {}, {}, {}
        for state in STATES:
            if prefix and state == "furniture":
                continue
            path = root / (prefix + state + ".png")
            images[state], pictures[key][state] = picture(path, (1152, 648), "PNG")
            hashes[state] = lab.digest(path)
        require(hashes["base"] == hashes["reset"], "Restore changed " + key)
        measures = metrics(images)
        for state in images:
            require(state == "base" or measures[state]["step"] > 0, "No visible change " + key + " " + state)
        details["views"][key] = dict(measurements=measures, sha256=hashes)
    return details, pictures


def valley(root):
    require(read(root / "verified.json") == dict(views=10, stills=60), "Incomplete set")
    results = read(root / "results.json")
    require(results["matched_t1"] and results["members"] == 7025, "Wrong cast or building")
    keys = lab.names(True) + EXTRA
    require(set(keys) == set(results["views"]), "Wrong views")
    details = dict(scope="valley", size=[960, 540], measured_size=[1280, 720], views={})
    pictures = {}
    for key in keys:
        row = results["views"][key]
        hour = key.rsplit("_", 1)[-1]
        expected = {"17.6h": "wick", "21.5h": "balanced"}.get(hour, "base")
        require(row["restored"] and row["lighting"] == expected, "Invalid controls " + key)
        label = key.rsplit("_", 1)[0].replace("bar_room_", "").replace("_", " ").capitalize()
        time = {"12h": "12:00", "16h": "16:00", "17.6h": "17:36", "21.5h": "21:30"}[hour]
        name = label + " · " + time + " · " + ("Daylight" if expected == "base" else expected.capitalize())
        pictures[name] = {}
        measures = {}
        for state in STATES:
            path = root / state / (key + ".jpg")
            _, pictures[name][state] = picture(path, tuple(details["size"]), "JPEG")
            measures[state] = {k: float(row["measurements"][state][k]) for k in ("base", "step", "changed_pct")}
        details["views"][name] = dict(measurements=measures)
    return details, pictures


def generate(root, local, dest=None):
    detail, pictures = bench(root) if local else valley(root)
    write_page(dest or root, detail, pictures)


def write_page(dest, detail, pictures):
    dest.mkdir(parents=True, exist_ok=True)
    template = Path(__file__).with_suffix(".html").read_text(encoding="utf-8")
    data = json.dumps(dict(info=detail, pictures=pictures), allow_nan=False).replace("<", "\\u003c")
    page = template.replace("/*REVIEW_DATA*/", data)
    if detail["scope"] == "isolated":
        (dest / "bench.json").write_text(json.dumps(detail, indent=2) + "\n", encoding="utf-8")
    (dest / "index.html").write_text(page, encoding="utf-8")
    print("Compared", sum(map(len, pictures.values())), "stills in", dest / "index.html")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path, help="bench PNG folder or verified realism36 folder")
    parser.add_argument("--bench", action="store_true", help="Isolated local setup")
    args = parser.parse_args()
    generate(args.root, args.bench)
