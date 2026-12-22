#!/usr/bin/env python3
"""The three layouts' drawings from their specs (#2190): each one's ground floor, upper floor and long section to
one scale, the street at the top of every plan (B turned as it stands), in sheet/plans_<x>.png and side by side
in sheet/plans.png.

    python3 experiments/building_lab/house/draw.py
"""
import json
import os
import sys

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
S = 46          # pixels a metre
PAPER, INK, RED, BLUE, GREY, TAN = (247, 243, 233), (28, 23, 18), (176, 52, 36), (52, 98, 176), (150, 140, 124), (226, 212, 184)
NAMES = {"a": "A  The upright", "b": "B  The long front", "c": "C  The cottage"}
ROOM = {"office": "his desk", "upper_hall": "landing", "front_chamber": "bedroom", "back_chamber": "spare room", "east_chamber": "bedroom",
	"west_chamber": "spare room", "front_bed": "bedroom", "back_bed": "spare room", "wash": "wash room", "dining": "dining room"}


def font(size, bold=False):
	return ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans%s.ttf" % ("-Bold" if bold else ""), size)


def one(key):
	sp = json.load(open(os.path.join(HERE, "specs", "house_%s.json" % key)))
	lot, lv = sp["lot"], sp["levels"]
	w, back = float(lot["width"]), float(lot["footprint_with_stair"][3])
	turned = float(lot["facing"]) == -90
	pw, ph = (back, w) if turned else (w, back)     # the plan on paper: across the street, back from it

	im = Image.new("RGB", (int(2 * 7.6 * S + 170) if not turned else int(12.4 * S + 110), 1335), PAPER)
	d = ImageDraw.Draw(im)
	d.text((40, 18), NAMES[key], fill=INK, font=font(30, True))
	d.text((40, 58), "%.0f x %.0f ft, %s" % (float(lot["depth" if turned else "width"]) / 0.3048, float(lot["width" if turned else "depth"]) / 0.3048,
		"one storey and a loft" if lv["plate"] < 4 else "two storeys") + ", kitchen behind" * (key == "a") + ", kitchen at the end" * (key == "b")
		+ ", wash room behind" * (key == "c"), fill=INK, font=font(17))

	def plan(level, ox, oy, title):
		def P(x, z):
			return (ox + (back - z) * S, oy + x * S) if turned else (ox + x * S, oy + z * S)

		def rect(r, **kw):
			(a, b), (c, e) = P(r[0], r[1]), P(r[2], r[3])
			d.rectangle([min(a, c), min(b, e), max(a, c), max(b, e)], **kw)
		d.text((ox, oy - 30 - ((2.5 if turned else 1.9) * S if level == "ground" else 0)), title, fill=INK, font=font(17, True))
		if level == "ground":
			pr = sp.get("side_porch", {}).get("rect") or [0, -1.8, w, 0]
			rect(pr, fill=TAN, outline=GREY)
			a, b = P((pr[0] + pr[2]) / 2, (pr[1] + pr[3]) / 2)
			d.text((a, b), "porch", fill=GREY, font=font(14), anchor="mm")
		for rm in sp["rooms"]:
			if rm["level"] == level:
				rect(rm["rect"], fill=(255, 252, 244))
		for st in sp["stairs"]:
			inside = st["from"] == "ground"
			if (level == "upper" and not inside):
				continue
			n, g = int(st["risers"]) - 1, float(st["going"])
			hx, hz = st["head"]
			ax = st["dir"][1]
			sg = 1 if st["dir"][0] == "+" else -1
			for i in range(n):
				t0, t1 = -sg * i * g, -sg * (i + 1) * g
				box = [hx + min(t0, t1), hz, hx + max(t0, t1), hz + float(st["width"])] if ax == "x" else [hx, hz + min(t0, t1), hx + float(st["width"]), hz + max(t0, t1)]
				rect(box, outline=GREY, fill=(238, 230, 212))
		for wl in sp["walls"]:
			(x0, z0), (x1, z1) = wl["line"]
			part = wl.get("partition", False)
			if part and wl["level"] != level:
				continue
			if not part and level == "upper" and wl["id"].startswith("lean"):
				continue
			t = 0.1
			if part:
				box = [x0 - (t / 2 if x0 == x1 else 0), z0 - (t / 2 if z0 == z1 else 0), x1 + (t / 2 if x0 == x1 else 0), z1 + (t / 2 if z0 == z1 else 0)]
			else:
				ox_, oz_ = {"-z": (0, t), "+z": (0, -t), "-x": (t, 0), "+x": (-t, 0)}[wl["out"]]
				box = [min(x0, x0 + ox_), min(z0, z0 + oz_), max(x1, x1 + ox_), max(z1, z1 + oz_)]
			rect(box, fill=INK)
			for o in wl["openings"]:
				if o.get("level", wl.get("level", "ground")) != level:
					continue
				a, b = float(o["at"]) - float(o["width"]) / 2, float(o["at"]) + float(o["width"]) / 2
				ob = [x0 + a, box[1], x0 + b, box[3]] if z0 == z1 else [box[0], z0 + a, box[2], z0 + b]
				rect(ob, fill=(170, 200, 236) if o["type"] == "window" else (255, 252, 244), outline=BLUE if o["type"] == "window" else RED)
		for c in sp["chimneys"]["list"]:
			x, z = c["at"]
			rect([x - 0.17, z - 0.17, x + 0.17, z + 0.17], fill=RED)
		for rm in sp["rooms"]:
			if rm["level"] == level:
				r = rm["rect"]
				a, b = P((r[0] + r[2]) / 2, (r[1] + r[3]) / 2)
				if rm["id"] in ("hall", "upper_hall") and not turned:
					a = P(0.68, 0)[0]
				if rm["id"] in ("hall", "upper_hall") and turned:
					a = P(0, 4.75)[0]
				name = ROOM.get(rm["id"], rm["id"])
				d.text((a, b - 8), name, fill=INK, font=font(14, True), anchor="mm")
				if min(r[2] - r[0], r[3] - r[1]) > 1.9 and "hall" not in rm["id"]:
					d.text((a, b + 10), "%.0f x %.0f ft" % ((r[2] - r[0]) / 0.3048, (r[3] - r[1]) / 0.3048), fill=INK, font=font(12), anchor="mm")

	top = 238 if turned else 210
	plan("ground", 50, top, "GROUND FLOOR  (street at the top)")
	two = lv["plate"] > 4
	if two:
		plan("upper", 50 if turned else int(50 + 7.4 * S), int(top + 7.4 * S) if turned else top, "UPSTAIRS")

	# The section, cut front to back (B: along the street, through its rooms).
	base = 1335 - 60
	ox = 50 + (2.0 * S if not turned else 0)

	def Q(z, y):
		return (ox + ((back - z) if turned else z) * S * 0.86, base - (y + 1.0) * S * 0.86)
	g = lot["ground"]["plane"]
	f = sp["frame"]
	plate, up = lv["plate"], lv["upper"]["top"]
	dp = float(lot["depth"])
	ridge = plate + w / 2 * 0.75
	d.text((50, base - (ridge + 2.3) * S * 0.86), "SECTION  (%s)" % ("along the street" if turned else "street on the left"), fill=INK, font=font(17, True))

	def bar(z0, y0, z1, y1, **kw):
		(a, b), (c, e) = Q(z0, y0), Q(z1, y1)
		d.rectangle([min(a, c), min(b, e), max(a, c), max(b, e)], **kw)
	lean = [o for o in sp["outbuildings"] if o["kind"] == "lean_to"][0]
	d.line([Q(-1.9 if not turned else -0.6, 0), Q(back + 0.8, g[2] * (back + 0.8))], fill=(120, 96, 60), width=5)
	bar(0, plate, dp, ridge, fill=(233, 224, 205), outline=INK)
	bar(0, 0.6, dp, plate, fill=(255, 252, 244), outline=INK, width=3)
	d.polygon([Q(dp, 0.6), Q(dp, lean["high"]), Q(back, lean["low"]), Q(back, 0.6)], fill=(255, 252, 244), outline=INK, width=3)
	bar(0, 0.6 - 0.26, back, 0.6, fill=INK)
	if two:
		bar(0, up - 0.26, dp, up, fill=INK)
	bar(0, plate, dp, plate + 0.2, fill=INK)
	if not turned:
		d.line([Q(-1.8, 0), Q(-1.8, 3.0)], fill=INK, width=4)
		d.line([Q(-2.1, 3.1), Q(0, 3.6)], fill=INK, width=5)
		bar(-1.8, 0.45, 0, 0.6, fill=GREY)
	for c in sp["chimneys"]["list"]:
		z = c["at"][1]
		bar(z - 0.17, -0.3, z + 0.17, ridge + 0.7, fill=RED)
	for y0, h in [(0.6, f["foundation"]["top"])] and [(0.6, 2.743)] + ([(up, plate - up)] if two else []):
		a, b = Q(dp * 0.27, y0 + h / 2)
		d.text((a, b), "%.0f ft %.0f in" % (int(h / 0.3048 + 0.01), round((h / 0.3048 % 1) * 12) % 12), fill=INK, font=font(13), anchor="mm")
	a, b = Q(dp * 0.5, ridge)
	d.text((a, b - 14), "ridge %.0f ft over the floor" % ((ridge - 0.6) / 0.3048), fill=INK, font=font(13), anchor="mm")
	a, b = 50, 1335 - 26
	d.line([(a, b), (a + 10 * 0.3048 * S, b)], fill=INK, width=4)
	d.text((a + 10 * 0.3048 * S + 8, b), "10 ft (plans)", fill=INK, font=font(12), anchor="lm")
	os.makedirs(os.path.join(HERE, "sheet"), exist_ok=True)
	im.save(os.path.join(HERE, "sheet", "plans_%s.png" % key))
	return im


if __name__ == "__main__":
	ims = [one(k) for k in "abc"]
	out = Image.new("RGB", (sum(i.width for i in ims) + 20 * (len(ims) - 1), max(i.height for i in ims)), (255, 255, 255))
	x = 0
	for i in ims:
		out.paste(i, (x, 0))
		x += i.width + 20
	out.save(os.path.join(HERE, "sheet", "plans.png"))
	print("wrote sheet/plans.png %s" % (out.size,))
