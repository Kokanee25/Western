#!/usr/bin/env python3
"""The FOV sheet (#1851): the GPU runner's shots (SRC/fov/<view>_<deg>.jpg or .png) into docs/screenshots/fov/:
one sheet a view (the four settings side by side, labelled with degrees vertical and across) and the shots
themselves, 960 wide.

    python3 experiments/fov/make_sheet.py requests/render/out/fov-sheet-1851
"""
import glob
import math
import os
import sys

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "docs", "screenshots", "fov")
VIEWS = [("doctor", "The doctor at his door, 2 m"), ("cards", "Across the card table, seated"),
         ("street", "Main Street, looking west"), ("sheriff", "The sheriff on the road, 4 m"),
         ("barroom", "The bar room from its door")]
DEGS = [75, 65, 60, 55]


def across(v, aspect=16 / 9):
    return math.degrees(2 * math.atan(math.tan(math.radians(v / 2)) * aspect))


def find(src, view, deg):
    for f in glob.glob(os.path.join(src, "**", f"{view}_{deg}.*"), recursive=True):
        if f.lower().endswith((".jpg", ".jpeg", ".png")):
            return f
    return None


def font(size):
    for f in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", "/usr/share/fonts/dejavu/DejaVuSans-Bold.ttf"):
        if os.path.exists(f):
            return ImageFont.truetype(f, size)
    return ImageFont.load_default()


def main():
    src = sys.argv[1]
    os.makedirs(OUT, exist_ok=True)
    w, h = 960, 540
    made = []
    for view, title in VIEWS:
        tiles = []
        for d in DEGS:
            f = find(src, view, d)
            if f is None:
                print(f"missing {view}_{d}")
                continue
            im = Image.open(f).convert("RGB").resize((w, h), Image.LANCZOS)
            im.save(os.path.join(OUT, f"{view}_{d}.jpg"), quality=85)
            tiles.append((d, im))
        if not tiles:
            continue
        # 2 x 2: big enough to read on a phone.
        bar = 44
        sheet = Image.new("RGB", (w * 2, (h + bar) * 2 + 56), (24, 22, 20))
        dr = ImageDraw.Draw(sheet)
        dr.text((16, 12), f"{title}: vertical / across at 16:9", fill=(240, 230, 210), font=font(30))
        for i, (d, im) in enumerate(tiles):
            x, y = (i % 2) * w, 56 + (i // 2) * (h + bar)
            sheet.paste(im, (x, y + bar))
            label = f"{d}° ({across(d):.0f}° across)" + ("  today" if d == 75 else "")
            dr.text((x + 14, y + 6), label, fill=(255, 214, 120), font=font(28))
        path = os.path.join(OUT, f"sheet_{view}.jpg")
        sheet.save(path, quality=82)
        made.append(path)
    print("\n".join(made))


if __name__ == "__main__":
    main()
