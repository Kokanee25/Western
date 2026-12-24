"""Run with python3 -m unittest discover -s experiments/saloon_realism/tests."""
import json
import sys
import tempfile
import unittest
from pathlib import Path
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import lab


class LabTest(unittest.TestCase):
    def test_archive(self):
        lab.verify()
        self.assertEqual(lab.names(True)[0], lab.HERO)
        for name in lab.names():
            with Image.open(lab.HERE / "archive" / (name + ".jpg")) as im:
                self.assertEqual((im.format, im.size), ("JPEG", (960, 540)))
                im.load()

    def test_compare(self):
        with tempfile.TemporaryDirectory() as temp:
            out = Path(temp)
            keys = lab.names(True)
            for mode, src in [("control", lab.ORIGINAL), ("copy", lab.COPY)]:
                folder = out / mode
                folder.mkdir()
                report = dict(lot="saloon", take=mode, spec_sha256=lab.digest(src), plan_sha256=lab.digest(lab.PLAN),
                              engine="fixture", gpu="fixture", shots={k: dict(p50=0, dark=1) for k in keys})
                (folder / "report.json").write_text(json.dumps(report))
                for k in keys:
                    level = 9 if k == lab.HERO and mode == "copy" else 0
                    Image.new("RGB", (1280, 720), (level,)*3).save(folder / (k + ".png"))
            lab.compare(out, keys)
            rows = lab.read(out / "changes.json")
            self.assertEqual([r["mean_abs_rgb"] for r in rows], [9] + [0]*6)
            self.assertNotIn("__DATA__", (out / "index.html").read_text(encoding="utf-8"))
            report["gpu"] = "different"
            (out / "copy/report.json").write_text(json.dumps(report))
            with self.assertRaisesRegex(ValueError, "Mismatch in gpu"):
                lab.compare(out, keys)
            with self.assertRaisesRegex(ValueError, "Incomplete"):
                lab.check_take(out / "copy", "copy", lab.names(), False)
