#!/usr/bin/env python3
"""The three layouts side by side, for Sean's phone (#2189): the street view and the inside view (render.gd, downscaled
to results/*.jpg) over the street front and the plan (draw.py).
  python3 experiments/building_lab/livery/sheet.py [--renders=build/livery_renders]"""
import os, sys
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
RES = os.path.join(HERE, "results")
W, GAP, PAPER = 620, 14, (246, 241, 230)
FRONT, PLAN = (0, 0, 1416, 556), (0, 556, 1416, 2516)  # draw.py's street front and plan, in its pixels

src = next((a.split("=", 1)[1] for a in sys.argv[1:] if a.startswith("--renders=")), None)
cols = []
for k in "abc":
    sheet = Image.open(os.path.join(RES, f"layout_{k}.png")).convert("RGB")
    parts = [sheet.crop(FRONT)]
    for v in ("corner", "inside"):
        jpg = os.path.join(RES, f"{k}_{v}.jpg")
        if src and os.path.exists(os.path.join(src, f"{k}_{v}.png")):
            im = Image.open(os.path.join(src, f"{k}_{v}.png")).convert("RGB")
            im.thumbnail((800, 800))
            im.save(jpg, quality=86)
        if os.path.exists(jpg):
            parts.append(Image.open(jpg))
    parts.append(sheet.crop(PLAN))
    cols.append([p.resize((W, round(p.height * W / p.width)), Image.LANCZOS) for p in parts])
h = max(sum(p.height + 8 for p in c) for c in cols)
out = Image.new("RGB", (3 * W + 4 * GAP, h + 2 * GAP), PAPER)
for i, c in enumerate(cols):
    y = GAP
    for p in c:
        out.paste(p, (GAP + i * (W + GAP), y))
        y += p.height + 8
path = os.path.join(RES, "side_by_side.jpg")
out.save(path, quality=86)
print(path, out.size, os.path.getsize(path) // 1024, "KB")
