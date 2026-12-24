"""Exercise the pod exporter without a GPU or real cast data."""
import json
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import lab
import pod_review


class ExportTest(unittest.TestCase):
    def test_full(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            out = root / "results"
            keys = lab.names()
            image = Image.new("RGB", (1280, 720), (40, 30, 20))
            image.save(root / "test.png")
            for side in pod_review.SIDES:
                folder = root / side
                folder.mkdir()
                report = dict(take=side, lot="saloon", engine="4.7.2-stable (official)", gpu="test", members=7025,
                              cast=dict(model=lab.T1, glb="private", looks="private"),
                              rosters={k: ["private"] for k in keys}, plan_sha256=lab.digest(lab.PLAN),
                              spec_sha256=lab.digest(lab.ORIGINAL), shots={k: dict(dark=0, p50=40) for k in keys})
                (folder / "report.json").write_text(json.dumps(report))
                for k in keys:
                    (folder / (k + ".png")).write_bytes((root / "test.png").read_bytes())
            data = pod_review.stills(root, out, False)
            self.assertEqual(data["matched_t1_rosters"], 59)
            self.assertNotIn("private", json.dumps(data) + (out / "changes.json").read_text())
            self.assertEqual(len(list(out.rglob("*.png"))), 118)
            self.assertFalse(list(out.rglob("report.json")))
            report["cast"]["model"] = "stock"
            (folder / "report.json").write_text(json.dumps(report))
            with self.assertRaisesRegex(ValueError, "Missing T1"):
                pod_review.stills(root, out, False)

    def test_incomplete_route(self):
        with tempfile.TemporaryDirectory() as temp, patch("walk.compare", return_value={}):
            root = Path(temp)
            (root / "walk-control").mkdir()
            (root / "walk-control/feet.csv").write_text("frame,tick\n0,1\n")
            with self.assertRaisesRegex(ValueError, "Incomplete live"):
                pod_review.route(root, root / "out")
