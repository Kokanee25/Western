"""Verify paired local lamp renders and generate a portable comparison without modifying the frames."""
import argparse
from pathlib import Path
import json

from compare import picture, write_page
from measure36 import lab, metrics, require


def generate(root):
    detail = dict(scope="lamps", size=[1280, 720], views={})
    pictures = {}
    for key, name in (("Counter close-up", "portrait"), ("Counter", "bar"), ("Hanging and wall fixtures", "kit")):
        images, hashes, pictures[key] = {}, {}, {}
        for label, state in (("base", "before"), ("lamps", "lit"), ("off", "off"), ("reset", "reset")):
            path = root / (name + "-" + state + ".png")
            images[label], pictures[key][label] = picture(path, (1280, 720), "PNG")
            hashes[label] = lab.digest(path)
        require(hashes["base"] == hashes["reset"], "Restore changed " + key)
        require(len(set(hashes.values())) == 3, "Missing lamp state " + key)
        detail["views"][key] = dict(sha256=hashes, measurements=metrics(images))
    write_page(root, detail, pictures)
    (root / "lamps.json").write_text(json.dumps(detail, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path)
    generate(parser.parse_args().root)
