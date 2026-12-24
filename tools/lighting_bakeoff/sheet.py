#!/usr/bin/env python3
"""#1870: the bake-off's stills side by side for a phone: one JPEG a view, the methods stacked and named, and the pans
stacked into one film. python3 tools/lighting_bakeoff/sheet.py DIR OUT [--prefix=saloon] (DIR: one lot's results)."""
import glob
import os
import subprocess
import sys

from PIL import Image, ImageDraw, ImageFont

NAMES = {"A": "A  RoomLight (today)", "B": "B  Baked lightmaps", "C": "C  VoxelGI", "Crebaked": "C  VoxelGI, voxelised again"}
ORDER = ["A", "B", "C", "Crebaked"]
WIDE = 900


def font(px):
    for f in glob.glob("/usr/share/fonts/truetype/*/*Sans-Bold.ttf") + glob.glob("/usr/share/fonts/truetype/*/*Bold*.ttf"):
        return ImageFont.truetype(f, px)
    return ImageFont.load_default(px)


def stack(title, shots, out):
    ims = [(n, Image.open(p).convert("RGB")) for n, p in shots]
    h = round(WIDE * ims[0][1].height / ims[0][1].width)
    o = Image.new("RGB", (WIDE, 56 + len(ims) * (h + 6)), (24, 22, 20))
    d = ImageDraw.Draw(o)
    d.text((14, 10), title, font=font(30), fill=(236, 226, 206))
    y = 56
    for n, im in ims:
        o.paste(im.resize((WIDE, h), Image.LANCZOS), (0, y))
        f = font(26)
        w = d.textlength(n, font=f)
        d.rectangle((0, y, w + 24, y + 40), fill=(24, 22, 20))
        d.text((12, y + 5), n, font=f, fill=(236, 226, 206))
        y += h + 6
    o.save(out, quality=86)
    print(out)


def main():
    a = [x for x in sys.argv[1:] if not x.startswith("--")]
    prefix = next((x[9:] for x in sys.argv if x.startswith("--prefix=")), os.path.basename(a[0].rstrip("/")))
    src, dst = a
    os.makedirs(dst, exist_ok=True)
    views = {}
    for p in sorted(glob.glob(src + "/*_*_*.jpg") + glob.glob(src + "/*_*_*.png")):
        state, view, m = os.path.splitext(os.path.basename(p))[0].split("_")
        if m in ORDER:
            views.setdefault((state, view), {})[m] = p
    for (state, view), got in views.items():
        stack(f"{prefix}: {view}, {state}", [(NAMES[m], got[m]) for m in ORDER if m in got], f"{dst}/{prefix}_{state}_{view}.jpg")
    # E, the mix: VoxelGI for the room as built, RoomLight once it's shot open (levels matched, so no jump in brightness).
    for view in ("wide", "window"):
        a, b = views.get(("built", view), {}).get("C"), views.get(("broken", view), {}).get("A")
        if a and b:
            stack(f"{prefix}: {view}, the mix", [("E  as built: VoxelGI", a), ("E  shot open: RoomLight", b)], f"{dst}/{prefix}_mix_{view}.jpg")
    pans = [f"{src}/pan_{m}.mp4" for m in "ABC" if os.path.exists(f"{src}/pan_{m}.mp4")]
    if len(pans) > 1:
        fc = "".join(f"[{i}]scale=720:-2,drawtext=text='{'ABC'[i]}':x=16:y=12:fontsize=40:fontcolor=white:box=1:boxcolor=black@0.6[v{i}];" for i in range(len(pans)))
        fc += "".join(f"[v{i}]" for i in range(len(pans))) + f"vstack={len(pans)}"
        subprocess.run(["ffmpeg", "-v", "error", "-y"] + sum((["-i", p] for p in pans), []) + ["-filter_complex", fc, "-crf", "23", "-pix_fmt", "yuv420p", "-movflags", "+faststart", f"{dst}/{prefix}_pan.mp4"], check=True)
        print(f"{dst}/{prefix}_pan.mp4")


main()
