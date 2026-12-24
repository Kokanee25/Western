"""Offline checks for the lighting evidence exporter."""
import json
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lighting"))
import measure
import lab
import viewer
import review


class TestLight(unittest.TestCase):
    def test_job(self):
        job = dict(run="557", sha="abc", request="requests/render/saloon-realism-01-t1.txt",
                   branch="claude/saloon-realism-01-runpod", terminated=True, ok=True, exit=0,
                   rate_per_hour=0.2, month_cap=44, pod_minutes=15, cost_estimate=0.05,
                   cloud="COMMUNITY", run_url="test", gpu="test", pod="PRIVATE")
        self.assertNotIn("pod", review.job_summary(job, "557", "abc"))
        for field, value in dict(terminated=False, cost_estimate=0.2, run="548", sha="def",
                                 month_cap=50, cloud="SECURE", rate_per_hour=0.4).items():
            with self.assertRaises(ValueError):
                review.job_summary(dict(job, **{field: value}), "557", "abc")

    def test_measure(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            img = Image.new("RGB", (1280, 720), (42, 42, 42))
            img.save(root / "test.png")
            png = (root / "test.png").read_bytes()
            for side in ("control", "copy"):
                d = root / side
                d.mkdir()
                r = dict(take=side, lot="saloon", members=7025, engine="4.7.2-stable", gpu="test",
                         cast=dict(model=lab.T1, glb="PRIVATE", looks="PRIVATE"),
                         spec_sha256=lab.digest(lab.ORIGINAL), plan_sha256=lab.digest(lab.PLAN),
                         complete=True, sources={k: {} for k in lab.names(True)}, applied={},
                         cameras={}, rosters={}, shots={})
                for key in lab.names(True):
                    h = float(key.rsplit("_", 1)[1][:-1])
                    r["cameras"][key] = ["camera", 66, h]
                    for label in measure.labels(h, side == "copy"):
                        name = label + "--" + key
                        (d / (name + ".png")).write_bytes(png)
                        r["applied"][name] = int(label not in ("base", "cold", "reset"))
                        r["rosters"][name] = ["PRIVATE"]
                        r["shots"][name] = dict(p50=16.5, dark=0, clipped=0)
                (d / "report.json").write_text(json.dumps(r))
            out = root / "public"
            with patch.object(measure, "pans", return_value={}):
                measure.measure(root, out)
            self.assertEqual(lab.read(out / "verified.json")["stills"], 93)
            self.assertEqual(len(list(out.rglob("*.png"))), 93)
            self.assertFalse(any("PRIVATE" in f.read_text() for f in out.rglob("*.json")))
            result = lab.read(out / "results.json")["shots"][lab.HERO]
            self.assertEqual(result["base"]["regions"]["rim"], [42, 0, 0, 0])
            self.assertNotIn("bounce", result)
            img.resize((960, 540)).save(root / "sample.jpg")
            jpg = (root / "sample.jpg").read_bytes()
            for path in out.glob("*/*.png"):
                path.with_suffix(".jpg").write_bytes(jpg)
            pans = {}
            for key in lab.names(True):
                if key.endswith("21.5h"):
                    pans[key] = {v: dict(frames=120, peak_step=1, duplicates=0) for v in measure.PANS}
                    for v in measure.PANS:
                        for i in (0, 60, 119):
                            (out / "pan" / f"{v}--{key}--{i:03}.jpg").write_bytes(jpg)
            (out / "motion.json").write_text(json.dumps(pans))
            checks = review.summarize(out, "test")
            self.assertIn("wick", checks["views"][lab.HERO]["at_or_below_reset"])
            self.assertNotIn("PRIVATE", json.dumps(checks))
            page = root / "index.html"
            viewer.build(out, page)
            html = page.read_text(encoding="utf-8")
            self.assertNotIn("PRIVATE", html)
            self.assertNotIn("/*CAPTURES*/", html)
            self.assertEqual(html.count(viewer.photo(root / "sample.jpg")), 120)
            (out / "base" / (lab.HERO + ".jpg")).write_bytes(b"")
            with self.assertRaises(OSError):
                viewer.collect(out)
            r["rosters"]["shade--" + lab.HERO] = ["wrong"]
            with self.assertRaisesRegex(ValueError, "roster"):
                measure.validate(dict(control=lab.read(root / "control/report.json"), copy=r))

    def test_pan(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            for p in measure.PANS:
                d = root / (p + "--view")
                d.mkdir()
                for i in range(3):
                    Image.new("RGB", (1280, 720), (i * 7,) * 3).save(d / f"{i:04}.png")
            self.assertEqual(measure.pans(root, root, "view", 3)["shade"]["peak_step"], 7)
            for n in (1, 2):
                (d / f"{n:04}.png").write_bytes((d / "0000.png").read_bytes())
            with self.assertRaisesRegex(ValueError, "Frozen"):
                measure.pans(root, root, "view", 3)
