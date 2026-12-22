#!/usr/bin/env python3
"""The three layouts' renders side by side for a phone (#2187): renders/compare.jpg, a row a layout, from render_lab.gd's
PNGs (build/bank_renders/)."""
import os

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "..", "..", "..", "build", "bank_renders")
OUT = os.path.join(HERE, "renders")
F = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 26)
ROWS = [("a", "A. The glass front"), ("b", "B. The vault below"), ("c", "C. The cashier over it")]
W, H = 620, 349
os.makedirs(OUT, exist_ok=True)
open(os.path.join(OUT, ".gdignore"), "w").close()
im = Image.new("RGB", (W * 2 + 8, (H + 44) * 3), (246, 241, 228))
d = ImageDraw.Draw(im)
for i, (k, name) in enumerate(ROWS):
    y = i * (H + 44)
    d.text((12, y + 7), name, font=F, fill=(40, 34, 28))
    d.text((W + 20, y + 7), "from across the street, night", font=F, fill=(120, 105, 88))
    for j, v in enumerate(("front", "sight")):
        im.paste(Image.open(os.path.join(SRC, "%s_%s.png" % (k, v))).convert("RGB").resize((W, H), Image.LANCZOS), (j * (W + 8), y + 44))
im.save(os.path.join(OUT, "compare.jpg"), quality=88)
for k, _ in ROWS:
    Image.open(os.path.join(SRC, "%s_room.png" % k)).convert("RGB").save(os.path.join(OUT, "%s_room.jpg" % k), quality=86)
