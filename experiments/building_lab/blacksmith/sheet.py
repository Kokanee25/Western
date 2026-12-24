#!/usr/bin/env python3
"""The layouts' sheet (#2188): each one's plan on the lot, its section through the forge and its street front,
to one scale, from make_layouts.py's specs and the members the builder made of them
(build/<layout>_members.json, written by tests/test_building_blacksmith.gd). Everything is drawn as you stand
in the street looking south: the street at the foot of the plan, west on your right, so the front stands
straight over its plan.

    python3 experiments/building_lab/blacksmith/sheet.py [OUT_DIR]     (sheet/ beside this file)
"""
import json
import math
import os
import sys

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
sys.path.insert(0, os.path.join(ROOT, "tools", "buildings"))
from xray import corners, font, hull  # noqa: E402

S = 46            # pixels a metre
LOT_W, LOT_D = 24.8, 16.0
WALK = 2.4        # the walk's depth
PAPER, INK, GREY = (247, 243, 233), (32, 26, 20), (150, 142, 128)
EARTH_C, PLANK, ROAD, YARD = (214, 194, 160), (226, 205, 160), (232, 222, 202), (240, 233, 216)
FIT = {"stone": (168, 160, 150), "iron": (92, 96, 104), "wood": (186, 142, 90), "leather": (150, 96, 60)}
QUIET = {"tools", "swage", "tyres", "bender", "drill", "chest", "stove"}  # drawn, not named: too small to read on a phone
LAYOUTS = [("a", ["layout_a"]), ("b", ["layout_b"]), ("c", ["layout_c", "layout_c_office"])]


def load(name):
    spec = json.load(open(os.path.join(HERE, name + ".json")))
    path = os.path.join(ROOT, "build", name + "_members.json")
    members = json.load(open(path))["members"] if os.path.exists(path) else []
    return spec, members


def look(m):
    i, w = m["id"], m["wood"]
    if m["kind"] == "glass":
        return (150, 176, 190)
    if w == "stone" or i.startswith(("chimney/", "foundation/", "pier/")):
        return (158, 150, 140)
    if "/chink/" in i:
        return (222, 214, 198)
    if "/log/" in i:
        return (150, 124, 96)
    if "sign" in i:
        return (58, 44, 36)
    if m["kind"] == "roof_board" or i.startswith("roof/ridge_cap"):
        return (146, 140, 132)
    if m["kind"] == "door":
        return (118, 86, 58)
    if "/siding" in i or "/gable/" in i or m["kind"] == "board":
        return (170, 146, 116)
    if m["kind"] == "trim":
        return (136, 112, 86)
    if m["kind"] in ("floor_board", "joist"):
        return (206, 176, 128)
    return (196, 160, 112)


def shade(c, k):
    return tuple(max(0, min(255, int(v * k + 255 * (1 - k) if k < 1 else v))) for v in c)


def man(d, x, y, px):
    """A man of 1.75 m, for scale: his feet at (x, y)."""
    h = 1.75 * px
    c = (60, 52, 46)
    d.ellipse([x - h * .065, y - h, x + h * .065, y - h * .86], fill=c)
    d.line([x - h * .13, y - h * .965, x + h * .13, y - h * .965], fill=c, width=max(2, int(h * .03)))
    d.rounded_rectangle([x - h * .12, y - h * .84, x + h * .12, y - h * .46], radius=int(h * .04), fill=c)
    d.rectangle([x - h * .1, y - h * .48, x - h * .015, y], fill=c)
    d.rectangle([x + h * .015, y - h * .48, x + h * .1, y], fill=c)


def section_x(spec):
    ch = spec.get("chimneys", {}).get("list", [])
    return float(ch[0]["at"][0]) if ch else float(spec["lot"]["width"]) * 0.5


class Sheet:
    def __init__(self, key, names):
        self.parts = [load(n) for n in names]
        self.key = key
        self.w = int((LOT_W + 3.0) * S)

    def lot_x(self, spec, x):
        """Sheet x of a spec's x: west on the right."""
        return (LOT_W + 1.5 - (float(spec["lot"]["place"][0]) + x)) * S

    def front(self, h_m=9.6):
        im = Image.new("RGB", (self.w, int(h_m * S)), PAPER)
        d = ImageDraw.Draw(im)
        g = int((h_m - 0.9) * S)
        d.rectangle([0, g, self.w, im.height], fill=ROAD)
        d.line([0, g, self.w, g], fill=INK, width=2)
        todo = []
        for spec, members in self.parts:
            back = float(spec["lot"]["place"][1])
            up = 0.0
            for f in spec.get("fittings", []):
                if f["at"][0] < 0 or f["at"][0] > float(spec["lot"]["width"]) or f["at"][1] < 0:
                    x, z = f["at"]
                    w, dd, h = f["size"]
                    todo.append((-(back + z - dd / 2), [(self.lot_x(spec, x - w / 2), g - f["y"] * S), (self.lot_x(spec, x + w / 2), g - f["y"] * S),
                                                      (self.lot_x(spec, x + w / 2), g - (f["y"] + h) * S), (self.lot_x(spec, x - w / 2), g - (f["y"] + h) * S)], FIT[f["wood"]]))
            for m in members:
                pts = corners(m)
                z = min(p[2] for p in pts)
                if max(p[1] for p in pts) < 0.02:
                    continue
                poly = hull([(round(self.lot_x(spec, p[0]), 1), round(g - (p[1] + up) * S, 1)) for p in pts])
                todo.append((-(back + z), poly, look(m)))
        for spec, _ in self.parts:
            # The rooms seen through the front's doors are dark, the fire deep in the big ones.
            back, top = float(spec["lot"]["place"][1]), float(spec["levels"]["ground"]["top"])
            for o in next(w for w in spec["walls"] if w["id"] == "front")["openings"]:
                if o["type"] != "door":
                    continue
                a, b = (self.lot_x(spec, o["at"] + k * o["width"] / 2) for k in (1, -1))
                y0, y1 = g - (top + o.get("sill", 0)) * S, g - (top + o.get("sill", 0) + o["height"]) * S
                todo.append((-(back + 0.4), [(a, y0), (b, y0), (b, y1), (a, y1)], (46, 36, 30)))
                fire = next((f["at"][0] for f in spec["fittings"] if f["id"] == "forge"), None)
                if fire and abs(fire - o["at"]) < o["width"] / 2:
                    x, y, r = self.lot_x(spec, fire), g - 1.05 * S, 0.24 * S
                    for k, c in ((1.9, (92, 50, 30)), (1.0, (236, 124, 44))):
                        todo.append((-(back + 0.4) + 0.001 * (2 - k), [(x + k * r * math.cos(t * 0.3), y + k * r * 0.6 * math.sin(t * 0.3)) for t in range(21)], c))
        todo.sort(key=lambda t: t[0])
        for z, poly, c in todo:
            if len(poly) > 2:
                far = 1.0 if z > -(max(float(s["lot"]["place"][1]) for s, _ in self.parts) + 2.0) else 0.8
                d.polygon(poly, fill=shade(c, far), outline=shade(tuple(int(v * 0.72) for v in c), far))
        for spec, _ in self.parts:
            self._sign(d, spec, g)
            wk = spec.get("walk", {})
            for k in ("plank", "ramp"):
                if k in wk:
                    a, b = (self.lot_x(spec, v) for v in wk[k])
                    d.rectangle([min(a, b), g - (0.3 if k == "plank" else 0.18) * S, max(a, b), g], fill=PLANK if k == "plank" else EARTH_C, outline=INK)
            self.man_at = self.lot_x(spec, (spec.get("walk", {}).get("ramp", [0, 1])[1]) + 0.35)
        man(d, self.lot_x(self.parts[0][0], self.parts[0][0]["walk"]["ramp"][0] - 0.6), g, S)
        return im

    def _sign(self, d, spec, g):
        f = spec["front"]
        text = f.get("sign_text") or f.get("sign")
        if not text:
            return
        w = float(spec["lot"]["width"])
        y, wide = (sum(f["gable_sign"]["y"]) / 2, f["gable_sign"]["width"]) if "gable_sign" in f else (f["sign_from"] + 0.65, f["sign_width"])
        size = 8
        while font(size + 1, True).getlength(text) < wide * S * 0.86 and size < 46:
            size += 1
        d.text((self.lot_x(spec, w / 2), g - y * S), text, fill=(238, 228, 204), font=font(size, True), anchor="mm")

    def section(self, h_m=8.2):
        """Cut front to back through the forge, seen from the west: the street on the left."""
        im = Image.new("RGB", (int((LOT_D + 5.5) * S), int(h_m * S)), PAPER)
        d = ImageDraw.Draw(im)
        g = int((h_m - 0.7) * S)
        X = lambda z: (z + 3.6) * S
        d.rectangle([0, g, im.width, im.height], fill=ROAD)
        d.line([0, g, im.width, g], fill=INK, width=2)
        spec, members = self.parts[0]
        back = float(spec["lot"]["place"][1])
        cut = section_x(spec)
        depth = float(spec["lot"]["depth"])
        d.rectangle([X(back), g - 0.18 * S, X(back + depth), g], fill=EARTH_C)
        todo = []
        for m in members:
            pts = corners(m)
            x0, x1 = min(p[0] for p in pts), max(p[0] for p in pts)
            if x1 < cut or max(p[1] for p in pts) < 0.02:
                continue
            poly = hull([(round(X(back + p[2]), 1), round(g - p[1] * S, 1)) for p in pts])
            here = x0 <= cut + 0.02
            todo.append((x0 if not here else -1.0, poly, look(m), here))
        for f in spec.get("fittings", []):
            x, z = f["at"]
            w, dd, h = f["size"]
            if 0 < x < float(spec["lot"]["width"]) and x + w / 2 > cut - 0.3 and 0 < z < depth:
                poly = [(X(back + z - dd / 2), g - f["y"] * S), (X(back + z + dd / 2), g - f["y"] * S), (X(back + z + dd / 2), g - (f["y"] + h) * S), (X(back + z - dd / 2), g - (f["y"] + h) * S)]
                todo.append((x - w / 2, poly, FIT[f["wood"]], None))
        todo.sort(key=lambda t: -t[0])
        for z, poly, c, here in todo:
            if len(poly) > 2:
                k = 1.0 if here else 0.9 if here is None else 0.55
                d.polygon(poly, fill=shade(c, k), outline=INK if here else shade(tuple(int(v * 0.8) for v in c), k))
        an = next((f for f in spec["fittings"] if f["id"] == "anvil"), None)
        if an:
            man(d, X(back + an["at"][1] + 0.55), g - 0.18 * S, S)
        d.text((X(-3.4), g + 6), "street", fill=INK, font=font(18))
        d.text((X(LOT_D) + 8, g + 6), "rear", fill=INK, font=font(18))
        return im

    def plan(self):
        """The lot, the street at the foot: x from the east edge (left) to the west (right)."""
        top, foot = 1.0, WALK + 1.6
        im = Image.new("RGB", (self.w, int((LOT_D + top + foot) * S)), PAPER)
        d = ImageDraw.Draw(im)
        Z = lambda z: (LOT_D + top - z) * S
        d.rectangle([0, Z(-0.0), self.w, im.height], fill=ROAD)
        d.rectangle([1.5 * S, Z(LOT_D), (1.5 + LOT_W) * S, Z(0)], fill=YARD, outline=GREY, width=2)
        for spec, _ in self.parts:
            self._plan_of(d, spec, Z)
        f = font(17)
        d.text((self.w / 2, im.height - 14), "MAIN STREET (you stand here, looking south)", fill=INK, font=f, anchor="ms")
        d.text((1.5 * S + 6, Z(LOT_D) + 6), "rear lane behind", fill=GREY, font=f)
        d.text((8, Z(8)), "E", fill=INK, font=font(24, True), anchor="lm")
        d.text((self.w - 8, Z(8)), "W", fill=INK, font=font(24, True), anchor="rm")
        return im

    def _plan_of(self, d, spec, Z):
        back = float(spec["lot"]["place"][1])
        W, D = float(spec["lot"]["width"]), float(spec["lot"]["depth"])
        X = lambda x: self.lot_x(spec, x)
        z = lambda v: Z(back + v)

        def box(x0, z0, x1, z1, **kw):
            d.rectangle([min(X(x0), X(x1)), min(z(z0), z(z1)), max(X(x0), X(x1)), max(z(z0), z(z1))], **kw)
        dirt = bool(spec["lot"].get("ground"))
        box(0, 0, W, D, fill=EARTH_C if dirt else PLANK)
        for f in spec["floors"]:
            box(*f["rect"], fill=PLANK)
        for o in spec.get("outbuildings", []):
            box(*o["rect"], fill=(226, 212, 184), outline=GREY, width=2)
            for p in o.get("posts", []):
                box(p[0] - .09, p[1] - .09, p[0] + .09, p[1] + .09, fill=INK)
        wk = spec.get("walk", {})
        for k, c in (("plank", PLANK), ("ramp", EARTH_C)):
            if k in wk:
                a, b = wk[k]
                r = [min(X(a), X(b)), Z(0), max(X(a), X(b)), Z(-WALK)]
                d.rectangle(r, fill=c, outline=INK)
                d.text(((r[0] + r[2]) / 2, (r[1] + r[3]) / 2), "plank walk" if k == "plank" else "earth ramp", fill=INK, font=font(15), anchor="mm")
        # Hearth and stack under the fittings, then the walls over all.
        for f in spec.get("fittings", []):
            x, y = f["at"]
            w, dd, _h = f["size"]
            if f["id"] == "hood":
                continue
            box(x - w / 2, y - dd / 2, x + w / 2, y + dd / 2, fill=FIT[f["wood"]], outline=INK)
        for c in spec.get("chimneys", {}).get("list", []):
            s = float(c["size"]) / 2
            box(c["at"][0] - s, c["at"][1] - s, c["at"][0] + s, c["at"][1] + s, fill=(130, 70, 52), outline=INK)
        for w in spec["walls"]:
            t = 0.17 if w.get("log") else 0.11
            (x0, z0), (x1, z1) = w["line"]
            if w.get("partition"):
                r = [min(x0, x1) - .05, min(z0, z1) - .05, max(x0, x1) + .05, max(z0, z1) + .05]
            else:
                r = {"-z": [x0, z0, x1, z0 + t], "+z": [x0, z0 - t, x1, z0], "-x": [x0, z0, x0 + t, z1], "+x": [x0 - t, z0, x0, z1]}[w["out"]]
            box(*r, fill=INK)
            along_x = abs(x1 - x0) > 0.01
            for o in w["openings"]:
                a, b = o["at"] - o["width"] / 2, o["at"] + o["width"] / 2
                q = [x0 + a, r[1], x0 + b, r[3]] if along_x else [r[0], z0 + a, r[2], z0 + b]
                box(*q, fill=(150, 190, 214) if o["type"] == "window" else (252, 238, 200))
        for f in spec.get("fittings", []):
            if f.get("label") and f["id"] not in QUIET:
                self._label(d, X(f["at"][0]), z(f["at"][1]), f["label"], 16, FIT[f["wood"]] if f["size"][0] > 1.1 else None)
        for r in spec["rooms"]:
            q = r["rect"]
            name = r["id"].upper()
            at = r.get("label_at", [(q[0] + q[2]) / 2, (q[1] + q[3]) / 2])
            self._label(d, X(at[0]), z(at[1]), name, 20, None, True)

    @staticmethod
    def _label(d, x, y, text, size, bg, bold=False):
        f = font(size, bold)
        w = f.getlength(text) / 2
        d.rounded_rectangle([x - w - 3, y - size * .62, x + w + 3, y + size * .62], radius=4, fill=(250, 246, 236))
        d.text((x, y), text, fill=INK, font=f, anchor="mm")

    def sheet(self):
        fr, pl, se = self.front(), self.plan(), self.section()
        n = sum(len(m) for _, m in self.parts)
        im = Image.new("RGB", (self.w, 74 + fr.height + pl.height + 44 + se.height + 10), PAPER)
        d = ImageDraw.Draw(im)
        d.text((18, 12), self.parts[0][0]["title"], fill=INK, font=font(34, True))
        d.text((18, 52), "%s members, about %d MB" % (format(n, ","), round(n * 17 / 1024)) if n else "", fill=INK, font=font(18))
        im.paste(fr, (0, 74))
        im.paste(pl, (0, 74 + fr.height))
        y = 74 + fr.height + pl.height
        d.text((18, y + 10), "Cut front to back through the forge, seen from the west", fill=INK, font=font(20, True))
        im.paste(se, ((self.w - se.width) // 2, y + 44))
        return im, fr, pl


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "sheet")
    os.makedirs(out, exist_ok=True)
    cols = []
    for key, names in LAYOUTS:
        s = Sheet(key, names)
        im, fr, pl = s.sheet()
        im.save(os.path.join(out, "layout_%s.png" % key))
        top = Image.new("RGB", (im.width, 74 + fr.height + pl.height), PAPER)
        top.paste(im.crop((0, 0, im.width, top.height)))
        cols.append(top)
    # Side by side (a phone turned on its side), and one over the other is the three sheets above.
    k = 0.62
    small = [c.resize((int(c.width * k), int(c.height * k)), Image.LANCZOS) for c in cols]
    side = Image.new("RGB", (sum(c.width for c in small) + 24 * 2, max(c.height for c in small)), (255, 255, 255))
    x = 0
    for c in small:
        side.paste(c, (x, 0))
        x += c.width + 24
    side.save(os.path.join(out, "side_by_side.png"))
    print("wrote %s (%s)" % (out, side.size))


if __name__ == "__main__":
    main()
