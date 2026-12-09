#!/usr/bin/env python3
"""Footfall's sheet (#1760): the false-colour views tools/footfall.gd wrote (docs/screenshots/footfall/), side by
side with their names, the street at the top (the building's z 0, its front). Default: saloon B's and the
undertaker's ground floors and the undertaker's cellar.
  python3 tools/footfall_sheet.py [--floors=saloon_b_ground,undertaker_ground] [--out=docs/screenshots/footfall/sheet.png]
"""
import sys
from PIL import Image, ImageDraw

args = dict(a[2:].split("=", 1) for a in sys.argv[1:] if a.startswith("--") and "=" in a)
floors = args.get("floors", "saloon_b_ground,saloon_b_upper,undertaker_ground,undertaker_cellar").split(",")
out = args.get("out", "docs/screenshots/footfall/sheet.png")
ims = [Image.open(f"docs/screenshots/footfall/{f}.png").convert("RGB") for f in floors]
pad, top = 24, 56
W = sum(i.width for i in ims) + pad * (len(ims) + 1)
H = max(i.height for i in ims) + top + pad + 40
s = Image.new("RGB", (W, H), (245, 242, 235))
d = ImageDraw.Draw(s)
x = pad
for f, im in zip(floors, ims):
    d.text((x, 12), f.replace("_", " "), fill=(20, 20, 20))
    d.text((x, 30), "front (street) ^   10 cm a cell", fill=(90, 90, 90))
    s.paste(im, (x, top))
    x += im.width + pad
# the ramp
ramp = [(13, 13, 51), (25, 64, 178), (25, 178, 102), (242, 217, 38), (217, 25, 13)]
rx, ry = pad, H - 30
for i in range(300):
    t = i / 299 * (len(ramp) - 1)
    k = min(int(t), len(ramp) - 2)
    u = t - k
    c = tuple(int(ramp[k][j] + (ramp[k + 1][j] - ramp[k][j]) * u) for j in range(3))
    d.line([(rx + i, ry), (rx + i, ry + 12)], fill=c)
d.text((rx + 310, ry), "none -> worn deepest; grey: walls, bar, tables, chairs (a man's width); black: no room", fill=(20, 20, 20))
s.save(out)
print(out, s.size)
