"""Privacy, placement and validation checks for the Realism 03–06 capture."""
import json
import math
from pathlib import Path
import sys
import tempfile
import unittest

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "materials"))
import measure36 as m
import compare
import review36
import lamp_export
from measure36 import lab


def sample():
    result = dict(engine="4.7.2-stable", gpu="test", lot="saloon", take="copy",
                  cast=dict(model=lab.T1, glb="PRIVATE", looks="PRIVATE"),
                  members=7025, complete=True, faults=[], views={}, shots={}, rosters={},
                  spec_sha256=lab.digest(lab.COPY), plan_sha256=lab.digest(lab.PLAN))
    for key in lab.names(True) + m.EXTRA:
        lighting, edits = ("base", 0)
        if key.endswith("21.5h"):
            lighting, edits = "balanced", 35
        elif key.endswith("17.6h"):
            lighting, edits = "wick", 8
        view = dict(lighting=lighting, light_edits=edits, restored=True, placed=10, pieces=26, states={})
        result["views"][key] = view
        values = {}
        for state, groups in zip(m.STATES, [[], ["timber"], ["chair", "card_table", "baize"],
                                            ["brass", "glass", "chimney"], [], []]):
            values.update({k: 1 for k in groups})
            view["states"][state] = dict(values) if state != "reset" else {}
            result["shots"][state + "--" + key] = {}
            result["rosters"][state + "--" + key] = ["PRIVATE"]
    return result


class TestMaterials(unittest.TestCase):
    def test_lamp_export(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            report = sample()
            for key, row in report["views"].items():
                row["states"] = dict(dressed={}, lamps=dict(oil_lamp=2, reflector_lamp=24), reset={})
                report["rosters"]["lamps--"+key] = ["PRIVATE"]
                report["shots"]["lamps--"+key] = {}
            for stage in lamp_export.STATES:
                image = Image.new("RGB", (1280, 720), "white" if stage == "lamps" else "black")
                path = root / "private.png"
                image.save(path)
                for key in report["views"]:
                    (root / (stage+"--"+key+".png")).write_bytes(path.read_bytes())
            (root / "report.json").write_text(json.dumps(report))
            dest = root / "public"
            lamp_export.export(root, dest)
            self.assertEqual(len(list(dest.rglob("*.png"))), 30)
            self.assertFalse(any("PRIVATE" in f.read_text() for f in dest.glob("*.json")))
            stats = lab.read(dest / "results.json")["views"][lab.HERO]["measurements"]
            self.assertEqual(stats["lamps"]["step"], 255)
            self.assertEqual(stats["reset"]["base"], 0)
            report["rosters"]["lamps--"+lab.HERO] = ["changed"]
            (root / "report.json").write_text(json.dumps(report))
            with self.assertRaisesRegex(ValueError, "Cast drift"):
                lamp_export.export(root, root / "bad")
            self.assertFalse((root / "bad").exists())

    def test_fail_closed(self):
        r = sample()
        m.validate(r)
        for field, value in [("lighting", "wick"), ("light_edits", 34), ("restored", False),
                             ("placed", 9), ("pieces", 25)]:
            mutated = sample()
            mutated["views"][lab.HERO][field] = value
            with self.assertRaises(ValueError):
                m.validate(mutated)
        r["views"][lab.HERO]["states"]["fittings"].pop("glass")
        with self.assertRaisesRegex(ValueError, "surface"):
            m.validate(r)
        r = sample()
        r["rosters"]["dressed--" + lab.HERO] = ["wrong"]
        with self.assertRaisesRegex(ValueError, "roster"):
            m.validate(r)

    def test_export(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            r = sample()
            (root / "report.json").write_text(json.dumps(r))
            for i, state in enumerate(m.STATES):
                path = root / "source.png"
                Image.new("RGB", (1280, 720), (0 if state == "reset" else i*10,)*3).save(path)
                data = path.read_bytes()
                for key in r["views"]:
                    (root / (state + "--" + key + ".png")).write_bytes(data)
            out = root / "result"
            m.measure(root, out)
            self.assertEqual(len(list(out.rglob("*.png"))), 60)
            self.assertFalse(any("PRIVATE" in f.read_text() for f in out.glob("*.json")))
            rows = lab.read(out / "results.json")["views"][lab.HERO]["measurements"]
            self.assertEqual(rows["dressed"], dict(base=40, step=10, changed_pct=100))
            self.assertEqual(rows["reset"]["base"], 0)
            (root / ("fittings--" + lab.HERO + ".png")).unlink()
            with self.assertRaises(FileNotFoundError):
                m.measure(root, root / "broken")

    def test_local_comparison(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            for i, state in enumerate(m.STATES):
                for prefix in ("", "bar-"):
                    if prefix and state == "furniture":
                        continue
                    value = 0 if state == "reset" else i * 10
                    Image.new("RGB", (1152, 648), (value,)*3).save(root / (prefix + state + ".png"))
            compare.generate(root, True)
            html = (root / "index.html").read_text(encoding="utf-8")
            self.assertEqual(html.count("data:image/png;base64,"), 11)
            bar = lab.read(root / "bench.json")["views"]["Service counter"]["measurements"]
            self.assertEqual(bar["fittings"]["step"], 20)
            self.assertNotIn("furniture", bar)
            (root / "reset.png").write_bytes((root / "timber.png").read_bytes())
            with self.assertRaisesRegex(ValueError, "Restore changed"):
                compare.bench(root)

    def test_valley_comparison(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            record = sample()
            record["matched_t1"] = True
            (root / "verified.json").write_text(json.dumps(dict(views=10, stills=60)))
            photo = root / "photo.jpg"
            example = Image.new("RGB", (960, 540), "black")
            example.paste("white", (400, 220, 500, 320))
            example.save(photo)
            payload = photo.read_bytes()
            photo.unlink()
            for state in m.STATES:
                (root / state).mkdir()
                for key, row in record["views"].items():
                    (root / state / (key + ".jpg")).write_bytes(payload)
                    row["surfaces"] = row["states"]["dressed"]
                    row.setdefault("measurements", {})[state] = dict(
                        base=0 if state == "base" else 2.13, step=0 if state == "base" else 1, changed_pct=15)
            (root / "results.json").write_text(json.dumps(record))
            report = review36.summarize(root, "test")
            self.assertNotIn("PRIVATE", json.dumps(report))
            self.assertEqual(len(report["views"][lab.HERO]["steps_at_or_below_reset"]), 4)
            self.assertEqual(len(report["jpeg_detail_checks"]), 6)
            self.assertEqual(report["jpeg_detail_checks"]["table_day"]["step"], 0)
            with self.assertRaisesRegex(ValueError, "Renderer"):
                review36.summarize(root, "wrong GPU")
            extra = root / "raw.png"
            extra.write_bytes(payload)
            with self.assertRaisesRegex(ValueError, "Unexpected"):
                review36.summarize(root, "test")
            extra.unlink()
            compare.generate(root, False)
            html = (root / "index.html").read_text(encoding="utf-8")
            self.assertEqual(html.count("data:image/jpeg;base64,"), 60)
            self.assertFalse("PRIVATE" in html)
            data = json.loads(html.split('type="application/json">', 1)[1].split("</script>", 1)[0])
            dusk = data["info"]["views"]["From door · 17:36 · Wick"]
            self.assertEqual(dusk["measurements"]["timber"]["base"], 2.13)
            (root / "dressed" / (lab.HERO + ".jpg")).unlink()
            with self.assertRaises(FileNotFoundError):
                compare.valley(root)

    def test_support_and_spacing(self):
        # Check rotated kit bounding boxes, the existing deck, stakes, lamps and drinks.
        # This is a static test. It cannot establish what happens when someone sits down.
        entries = lab.read(lab.HERE / "variant/dressing.json")
        self.assertEqual(len({e["id"] for e in entries}), 10)
        spec = lab.read(lab.ORIGINAL)
        reserved = [(x, z, 0.076) for x, z in spec["lamps"]["on_bar"]]
        for old in spec["dressing"]["batches"]["S1"]:
            if old["id"].startswith(("bar_glass_", "bar_bottle", "deck_1", "chips_1")):
                x, _, z = old["at"]
                reserved.append((x, z, 0.075))
        for item in entries:
            x, y, z = item["at"]
            kit = lab.read(lab.ROOT / "assets/props/kit" / (item["kit"] + ".json"))
            w, _, d = kit["size"] if "size" in kit else kit["members"][0]["size"]
            r = math.hypot(w, d) / 2
            angle = math.radians(item["facing"])
            c, s = abs(math.cos(angle)), abs(math.sin(angle))
            dx, dz = (w*c + d*s)/2, (w*s + d*c)/2
            if x > 8:
                self.assertEqual(y, 0.761)
                self.assertLess(math.hypot(x-9.1, z-10.55) + r, 0.54)
            else:
                self.assertEqual(y, 1.095)
                self.assertGreater(x-dx, 2.11)
                self.assertLess(x+dx, 2.95)
                self.assertTrue(4.15 < z-dz and z+dz < 10.15)
            for a, b, radius in reserved:
                self.assertGreater(math.hypot(x-a, z-b), r+radius, item["id"])
            reserved.append((x,z,r))
