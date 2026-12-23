"""Sign-writer's painted lettering for a false front's board, drawn rather than painted by the image
model, so the words are spelt exactly and cost nothing (#1897: the undertaker's board was blank, no
painted letters existed for UNDERTAKER; the blind player's first complaint).

The letters set in DejaVu Serif Bold (the font letter_sign.py and gold_leaf.py use; its licence lets
its glyphs be drawn into an image), line under line, in white lead with a dark drop shade down and
right, as the sign-writers' manuals give it for light letters on a dark board (Atkinson, "Sign
Painting", 1909: "shade to the right and below"). The paint a little uneven, the brush's strokes
along the letters, and worn thinner at the board's lower edge where the weather beats.

    python3 tools/textures/painted_letters.py [--sheet]

Writes assets/textures/letters_<id>.png (RGBA, alpha where there's no paint), TEXELS a metre, and
its size to assets/textures/textures.json (kind `lettering`): SignArt.letters finds it by the
front's `sign` text, and the spec builder cuts the board to it.
"""
import argparse
import json
from pathlib import Path
import sys

import numpy as np
from PIL import Image, ImageFilter

sys.path.insert(0, str(Path(__file__).resolve().parent))
from gold_leaf import line_mask  # noqa: E402  (the same setting of a line in the same font)

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/textures"
INDEX = OUT / "textures.json"
SHEET = ROOT / "docs/screenshots/textures/painted_letters.png"
TEXELS = 192  # a metre, as the factory's painted letters

# id (the sign's text, lower case, spaces to _): lines (text, cap height in metres), the gap, the tracking.
LETTERS = {
    "undertaker": {"lines": [["UNDERTAKER", 0.5], ["COFFINS · CASKETS · CABINET MAKING", 0.14]],
                   "gap": 0.1, "track": [0.08, 0.14]},
    # The smithy's gable board (#2188). The trade alone: no source read gives an 1880s Colorado smith's wording.
    "blacksmith": {"lines": [["BLACKSMITH", 0.34]], "gap": 0.1, "track": [0.1]},
}
PAINT = np.array([226, 222, 206], float)   # white lead, a few years on the board
SHADE = np.array([58, 50, 42], float)


def letters(spec: dict, seed: int = 11) -> Image.Image:
    masks = [line_mask(t, int(round(cap * TEXELS)), spec["track"][i]) for i, (t, cap) in enumerate(spec["lines"])]
    cap0 = int(round(spec["lines"][0][1] * TEXELS))
    gap = int(round(spec["gap"] * TEXELS))
    pad = 10
    W = max(m.shape[1] for m in masks) + pad * 2
    H = sum(m.shape[0] for m in masks) + gap * (len(masks) - 1) + pad * 2
    paint = np.zeros((H, W), float)
    y = pad
    for m in masks:
        x = (W - m.shape[1]) // 2
        paint[y:y + m.shape[0], x:x + m.shape[1]] = np.maximum(paint[y:y + m.shape[0], x:x + m.shape[1]], m / 255.0)
        y += m.shape[0] + gap
    sh = max(2, cap0 // 14)
    shade = np.zeros_like(paint)
    shade[sh:, sh:] = paint[:-sh, :-sh]
    shade = np.asarray(Image.fromarray((shade * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3))) / 255.0
    rng = np.random.default_rng(seed)
    # The brush along the strokes (streaks across x), the coat uneven, thinner toward the bottom.
    streak = 1.0 + 0.05 * np.sin(np.arange(H)[:, None] * 0.9 + rng.normal(0, 1.0, (1, W)) * 0.3)
    blot = np.asarray(Image.fromarray((rng.random((H // 6 + 1, W // 6 + 1)) * 255).astype(np.uint8)).resize((W, H), Image.BILINEAR)) / 255.0
    wear = np.linspace(1.0, 0.9, H)[:, None]
    tone = streak * (0.93 + 0.1 * blot) * wear
    rgb = np.broadcast_to(SHADE, (H, W, 3)).copy()
    rgb = np.where(paint[..., None] > 0.5, PAINT * tone[..., None], rgb)
    a = np.maximum(paint, shade * 0.95)
    # A few flakes off the paint, the board showing (alpha out).
    flakes = (np.asarray(Image.fromarray((rng.random((H // 3 + 1, W // 3 + 1)) * 255).astype(np.uint8)).resize((W, H), Image.NEAREST)) > 250)
    a = np.where(flakes, 0.0, a)
    out = np.dstack([np.clip(rgb, 0, 255), a * 255]).astype(np.uint8)
    return Image.fromarray(out, "RGBA")


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--sheet", action="store_true")
    args = ap.parse_args()
    index = json.loads(INDEX.read_text())
    for lid, spec in LETTERS.items():
        img = letters(spec)
        name = "letters_" + lid
        img.save(OUT / (name + ".png"))
        index[name] = {"kind": "lettering", "metres": [round(img.width / TEXELS, 3), round(img.height / TEXELS, 3)],
                       "texels": [img.width, img.height], "strips": 0, "palette": []}
        print("wrote %s.png %dx%d (%.2f x %.2f m)" % (name, img.width, img.height, img.width / TEXELS, img.height / TEXELS))
        if args.sheet:
            SHEET.parent.mkdir(parents=True, exist_ok=True)
            bg = Image.new("RGBA", img.size, (30, 24, 20, 255))
            bg.alpha_composite(img)
            bg.convert("RGB").save(SHEET)
    INDEX.write_text(json.dumps(index, indent=1) + "\n")


if __name__ == "__main__":
    main()
