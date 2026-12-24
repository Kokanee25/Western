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
    def test_scene_audit(self):
        with tempfile.TemporaryDirectory() as temp:
            out = Path(temp)
            keys = lab.names(True)
            for side, path in (("control", lab.ORIGINAL), ("copy", lab.COPY)):
                (out / side).mkdir()
                r = dict(take=side, lot="saloon", engine="4.7.2-stable (official)", members=1,
                         spec_sha256=lab.digest(path), plan_sha256=lab.digest(lab.PLAN),
                         cast=dict(model=lab.T1, glb="test", looks="test"),
                         rosters={k: ["actor"] for k in keys},
                         scene_audit={k: dict(camera="pose", fov=66, hour=12, lights=1, light_hash="x") for k in keys})
                report = out / side / "report.json"
                report.write_text(json.dumps(r))
            self.assertEqual(lab.audit_summary(out, True)["matched_cameras"], 7)
            r["scene_audit"][lab.HERO]["light_hash"] = "y"
            report.write_text(json.dumps(r))
            self.assertEqual(lab.audit_summary(out, True)["different_light_states"], [lab.HERO])
            r["scene_audit"][lab.HERO]["fov"] = 74
            report.write_text(json.dumps(r))
            with self.assertRaisesRegex(ValueError, "Camera mismatch"):
                lab.audit_summary(out, True)

    def test_tour(self):
        with tempfile.TemporaryDirectory() as temp:
            out = Path(temp)
            for side, mode in enumerate(("control", "copy")):
                folder = out / mode / "tour"
                folder.mkdir(parents=True)
                for i in range(6):
                    value = 70 * (i // 2) + i % 2 + (side if i == 3 else 0)
                    Image.new("RGB", (1280, 720), (value,) * 3).save(folder / f"{i:04}.png")
            pans = lab.motion_metrics(out, 2)
            self.assertEqual([p["mean_abs_rgb"] for p in pans], [0, 0.5, 0])
            self.assertEqual(pans[1]["peak_frame"], 3)
            self.assertEqual(pans[1]["largest_step_rgb"], [1, 2])
            (folder / "0005.png").write_bytes((folder / "0004.png").read_bytes())
            with self.assertRaisesRegex(ValueError, "Frozen pan at bar"):
                lab.motion_metrics(out, 2)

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
            report["cast"] = {"model": lab.T1}
            with self.assertRaisesRegex(ValueError, "Incomplete T1 roster"):
                (out / "copy/report.json").write_text(json.dumps(report))
                lab.check_take(out / "copy", "copy", keys, False)
            report["rosters"] = {k: ["barkeep"] for k in keys}
            (out / "copy/report.json").write_text(json.dumps(report))
            with self.assertRaisesRegex(ValueError, "Mismatch in cast"):
                lab.compare(out, keys)
            control = lab.read(out / "control/report.json")
            control.update(cast=report["cast"], rosters={k: ["fiddler"] for k in keys})
            (out / "control/report.json").write_text(json.dumps(control))
            with self.assertRaisesRegex(ValueError, "Mismatch in rosters"):
                lab.compare(out, keys)
            report["gpu"] = "different"
            (out / "copy/report.json").write_text(json.dumps(report))
            with self.assertRaisesRegex(ValueError, "Mismatch in gpu"):
                lab.compare(out, keys)
            with self.assertRaisesRegex(ValueError, "Incomplete"):
                lab.check_take(out / "copy", "copy", lab.names(), False)
