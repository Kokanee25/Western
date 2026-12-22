#!/usr/bin/env python3
"""The sheet Sean picks from (#2190): the three street fronts one under another, each with its letter, from
render_lab.gd's pictures.

    python3 experiments/building_lab/house/compose.py build/house_renders     # sheet/fronts.jpg, sheet/dusk.jpg
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
NAMES = {"a": "A  The upright", "b": "B  The long front", "c": "C  The cottage"}


def main(src):
	for view, out in (("day", "fronts.jpg"), ("dusk", "dusk.jpg")):
		have = [k for k in "abc" if os.path.exists("%s/%s_%s.png" % (src, k, view))]
		if not have:
			continue
		ims = [Image.open("%s/%s_%s.png" % (src, k, view)).convert("RGB") for k in have]
		w, h = ims[0].size
		sheet = Image.new("RGB", (w, (h + 44) * len(ims)), (247, 243, 232))
		d = ImageDraw.Draw(sheet)
		for i, (k, im) in enumerate(zip(have, ims)):
			d.text((14, i * (h + 44) + 7), NAMES[k], fill=(28, 24, 20), font=ImageFont.truetype(FONT, 26))
			sheet.paste(im, (0, i * (h + 44) + 44))
		sheet.save(os.path.join(HERE, "sheet", out), quality=86)
		print("wrote sheet/%s: %s" % (out, ", ".join(have)))


if __name__ == "__main__":
	main(sys.argv[1] if len(sys.argv) > 1 else "build/house_renders")
