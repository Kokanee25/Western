"""Export only matched 07-09 RGB stills and their aggregate measurements."""
import json
import os
from pathlib import Path
import shutil
import sys
import tempfile

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "materials"))
from measure36 import EXTRA, lab, metrics, read, require

STEPS = ("reference", "air", "people", "grade", "reset")


def validate(report):
    require(report.get("complete") and not report.get("faults"), "Capture failed")
    require(report.get("matched_cast") is True and "rosters" not in report and "cast" not in report,
            "Missing cast check or unredacted report")
    require(lab.digest(lab.ORIGINAL) == lab.digest(lab.COPY) == report["spec_sha256"], "Building drift")
    require(report["plan_sha256"] == lab.digest(lab.PLAN), "Plan drift")
    require(report["members"] == 7025 and report["lot"] == "saloon" and report["take"] == "copy",
            "Wrong room")
    require(report["engine"].startswith(("4.7.2-stable", "4.7.2.stable")) and report["gpu"], "Renderer")
    keys = lab.names(True) + EXTRA
    require(set(report["views"]) == set(keys), "Camera set")
    require(set(report["shots"]) == {step + "--" + key for step in STEPS for key in keys}, "Frame set")
    for key in keys:
        row = report["views"][key]
        hour = key.rsplit("_", 1)[-1]
        expected = {"21.5h": ("balanced", 35), "17.6h": ("wick", 8)}.get(hour, ("base", 0))
        require((row["lighting"], row["light_edits"]) == expected, "Lighting mismatch " + key)
        require(row["restored"] and row["placed"] == 10 and row["pieces"] == 26, "Restore or dressing " + key)
        require(row["oil_lamps"] >= 2 and row["treated"] > 0, "Missing lamp or character pass " + key)
    return keys


def export(source, dest):
    r = read(source / "report.json")
    keys = validate(r)
    summary = dict(engine=r["engine"], gpu=r["gpu"], members=r["members"], matched_cast=True, views={})
    require(not dest.exists(), "Use a fresh destination")
    # A partial or malformed set never reaches the public output directory.
    with tempfile.TemporaryDirectory(dir=source) as scratch:
        stage = Path(scratch) / "realism79"
        for step in STEPS:
            (stage / step).mkdir(parents=True)
        for key in keys:
            images = {}
            for step in STEPS:
                filename = step + "--" + key + ".png"
                with Image.open(source / filename) as original:
                    require(original.format == "PNG" and original.size == (1280, 720), filename)
                    image = original.convert("RGB")
                image.info.clear()
                image.save(stage / step / (key + ".png"), compress_level=2)
                images["base" if step == "reference" else step] = image
            values = metrics(images)
            values["reference"] = values.pop("base")
            row = r["views"][key]
            summary["views"][key] = dict(lighting=row["lighting"], restored=True, measurements=values)
        (stage / "results.json").write_text(json.dumps(summary, indent=1, allow_nan=False) + "\n")
        (stage / "verified.json").write_text(json.dumps(dict(views=len(keys), stills=len(keys)*len(STEPS))) + "\n")
        shutil.move(str(stage), str(dest))


if __name__ == "__main__":
    lab.verify()
    export(lab.ROOT / "build/realism79", Path(os.environ["LAB_FILM_OUT"]) / "realism79")
