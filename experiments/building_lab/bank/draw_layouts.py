#!/usr/bin/env python3
"""The bank's layouts drawn for Sean (#2187): plan, section and street front of each, from what the lab BUILT
(build/bank_<k>_members.json, written by tests/test_building_bank.gd) and its spec, so a drawing can't show what the
building isn't. Writes sheet/layout_<k>.jpg.

    python3 experiments/building_lab/bank/draw_layouts.py"""
import json
import os

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
PAPER, INK, SOFT = (246, 241, 228), (40, 34, 28), (140, 128, 110)
FILL = {"brick": (176, 92, 66), "rubble": (150, 142, 128), "stone": (198, 192, 178), "wood": (206, 170, 118), "iron": (70, 74, 82), "glass": (150, 190, 205), "earth": (214, 200, 170)}
F = "/usr/share/fonts/truetype/dejavu/DejaVuSans%s.ttf"


def font(n, bold=False):
    return ImageFont.truetype(F % ("-Bold" if bold else ""), n)


def box(m):
    """The member's extent in the building's space."""
    h = [sum(abs(m[a][i]) * m["s"][k] for k, a in enumerate("xyz")) / 2 for i in range(3)]
    return [m["c"][i] - h[i] for i in range(3)], [m["c"][i] + h[i] for i in range(3)]


def colour(m, faces):
    f = faces.get(m["id"].split("/")[0], "")
    if m["kind"] == "glass" or m["wood"] == "glass":
        return FILL["glass"]
    if m["id"].startswith(("vault_roof", "pier/")):
        return FILL["brick"]
    if m["wood"] == "stone":
        if "/lintel" in m["id"] or "/sill" in m["id"] or not f:
            return FILL["stone"]
        return FILL[f]
    if m["wood"] == "iron" or "vault_door" in m["id"]:
        return FILL["iron"]
    return FILL["wood"]


def cut(d, ms, faces, axis, at, X, Y, T, skip=()):
    """Every member the plane `axis` = `at` cuts, filled; X, Y the drawing's axes, T the transform."""
    for m in ms:
        if any(s in m["id"] for s in skip):
            continue
        lo, hi = box(m)
        if lo[axis] <= at <= hi[axis]:
            if m["id"].startswith("stair/") and "stringer" in m["id"]:
                continue
            a, b = T(lo[X], lo[Y]), T(hi[X], hi[Y])
            d.rectangle([min(a[0], b[0]), min(a[1], b[1]), max(a[0], b[0]), max(a[1], b[1])], fill=colour(m, faces))


def label(d, xy, text, size=20, bold=False, fill=INK, w=None):
    f = font(size, bold)
    words, lines, cur = text.split(), [], ""
    for t in words:
        if w and d.textlength((cur + " " + t).strip(), font=f) > w and cur:
            lines.append(cur)
            cur = t
        else:
            cur = (cur + " " + t).strip()
    lines.append(cur)
    y = xy[1] - len(lines) * size * 0.6
    for ln in lines:
        d.text((xy[0] - d.textlength(ln, font=f) / 2, y), ln, font=f, fill=fill)
        y += size * 1.2


SHORT = {"lobby": "PUBLIC", "counting": "COUNTING ROOM", "vault": "VAULT", "cashier": "CASHIER", "directors": "DIRECTORS", "passage": "BACK WAY", "well": "DOWN", "back_room": "CLERKS' ROOM",
         "ante": "", "stair_hall": "STAIR UP", "sitting": "SITTING ROOM", "bedroom": "CASHIER'S BED", "upper_hall": "HALL"}


def plan(d, sp, ms, faces, level, y, T, title):
    cut(d, ms, faces, 1, y, 0, 2, T, skip=("stair/front", "stair/yard", "stair/walk", "/door_"))
    if level == "ground":
        for m in ms:
            if m["id"].startswith(("stair/front", "stair/yard", "stair/walk")):
                lo, hi = box(m)
                a, b = T(lo[0], lo[2]), T(hi[0], hi[2])
                d.rectangle([a[0], a[1], b[0], b[1]], outline=SOFT, width=2)
        for m in ms:
            if m["id"].startswith("fit/") and "/panel" not in m["id"] and "/bar" not in m["id"] and "wicket" not in m["id"] and "rail" not in m["id"]:
                lo, hi = box(m)
                a, b = T(lo[0], lo[2]), T(hi[0], hi[2])
                d.rectangle([a[0], a[1], b[0], b[1]], fill=(222, 190, 140), outline=INK)
    for r in sp["rooms"]:
        if r["level"] != level or not SHORT.get(r["id"]):
            continue
        x0, z0, x1, z1 = r["rect"]
        a, b = T(x0, z0), T(x1, z1)
        zz = (a[1] + b[1]) / 2 if r["id"] not in ("lobby",) else a[1] + (b[1] - a[1]) * 0.36
        name = SHORT[r["id"]]
        narrow = b[0] - a[0] < 90
        label(d, ((a[0] + b[0]) / 2, zz), name, 15 if narrow else 19, True, w=b[0] - a[0] - 6)
    d.text((T(0, 0)[0], T(0, 0)[1] - 232), title, font=font(20, True), fill=INK)


def sheet(k):
    sp = json.load(open(os.path.join(HERE, "layout_%s.json" % k)))
    ms = json.load(open(os.path.join(ROOT, "build", "bank_%s_members.json" % k)))["members"]
    faces = {w["id"]: w.get("face", "") for w in sp["walls"]}
    S = 46
    up = any(f["level"] == "upper" for f in sp["rooms"])
    cellar = "cellar" in sp
    W, H = 1240, 1940
    im = Image.new("RGB", (W, H), PAPER)
    d = ImageDraw.Draw(im)
    d.text((40, 24), "%s.  %s" % (k.upper(), sp["name"]), font=font(44, True), fill=INK)
    label(d, (W / 2, 118), sp["idea"], 23, w=W - 80)
    # The front: what faces the street, drawn back to front.
    fy = 690 if up else 560
    tf = lambda x, y: (60 + x * S, fy - y * S)
    d.rectangle([40, fy - 0.0 * S + 2, 60 + 10 * S + 20, fy + 14], fill=FILL["earth"])
    vis = sorted((m for m in ms if box(m)[0][2] < 0.6 and not m["id"].startswith(("floor/", "fit/", "girder", "pier/", "roof/", "west/", "east/", "beam/"))), key=lambda m: -box(m)[0][2])
    for m in vis:
        lo, hi = box(m)
        if hi[1] < -0.05:
            continue
        a, b = tf(lo[0], hi[1]), tf(hi[0], max(lo[1], -0.05))
        d.rectangle([a[0], a[1], b[0], b[1]], fill=colour(m, faces))
        if m["id"].startswith("stair/") or "/lintel" in m["id"] or "/sill" in m["id"]:
            d.rectangle([a[0], a[1], b[0], b[1]], outline=SOFT)
    d.text((60, fy + 22), "The street front (north)", font=font(20, True), fill=INK)
    # The section down the vault door's line, front at the left.
    v = sp["bank"]["vault_door"]["at"]
    ts = lambda z, y: (640 + (z + 2.4) * 34, fy - y * 34)
    zs = [(-2.4, 0), (16, 0)]
    pl = sp["lot"]["ground"]["plane"]
    d.polygon([ts(-2.9, 0.05), ts(0, pl[0]), ts(14, pl[0] + 14 * pl[2]), ts(15.0, pl[0] + 15 * pl[2]), ts(15.0, -2.3), ts(-2.9, -2.3)], fill=FILL["earth"])
    if cellar:
        c = sp["cellar"]["rect"]
        a, b = ts(c[1], 0.9), ts(c[3], sp["cellar"]["floor"])
        d.rectangle([a[0], a[1], b[0], b[1]], fill=PAPER)
    x_cut = 3.6 if not cellar else 4.4      # (3.6: through the street door and the vault's both)
    cut(d, ms, faces, 0, x_cut, 2, 1, ts, skip=("/door_", "fit/", "vault_door/leaf", "vault_door/wheel", "vault_door/day"))
    for m in ms:      # the counter seen beyond the cut
        if m["id"].startswith("fit/counter/top") or m["id"].startswith("fit/counter/rail"):
            lo, hi = box(m)
            a, b = ts(lo[2], hi[1]), ts(hi[2], lo[1] - (1.03 if "top" in m["id"] else 0))
            d.rectangle([a[0], a[1], b[0], b[1]], outline=INK, width=2)
    if not cellar:
        a, b = ts(-2.4, 1.2 + 1.55), ts(v[1], 1.2 + 1.2)
        for i in range(0, 30, 2):
            p = lambda t: (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
            d.line([p(i / 30), p((i + 1) / 30)], fill=(190, 40, 30), width=4)
        label(d, (ts(3.0, 0)[0], a[1] - 30), "seen from the street", 17, fill=(190, 40, 30))
    r = next(r for r in sp["rooms"] if r["id"] == "vault")["rect"]
    vy = 2.3 if not cellar else -0.6
    label(d, (ts((r[1] + r[3]) / 2, 0)[0], ts(0, vy)[1]), "VAULT", 17, True)
    d.text((660, fy + 22), "Cut through the vault (street at left)", font=font(20, True), fill=INK)
    # The plans.
    Z0 = fy + 290
    P = 48 if not (up or cellar) else 46
    ox = 330 if not (up or cellar) else 60
    tp = lambda x, z: (ox + x * P, Z0 + z * P)
    plan(d, sp, ms, faces, "ground", 1.2 + 1.45, tp, "Ground floor (street at the top)")
    if up:
        plan(d, sp, ms, faces, "upper", sp["levels"]["upper"]["top"] + 1.4, lambda x, z: (680 + x * P, Z0 + z * P), "Upstairs")
    if cellar:
        plan(d, sp, ms, faces, "cellar", sp["cellar"]["floor"] + 1.3, lambda x, z: (680 + x * P, Z0 + z * P), "The vault cellar (under the back half)")
    # Scale: ten feet.
    y = Z0 + 14 * P + 190
    d.line([(60, y), (60 + 3.048 * P, y)], fill=INK, width=4)
    d.text((70 + 3.048 * P, y - 13), "10 ft      brick red, rubble grey, dressed stone pale, timber tan, iron dark", font=font(18), fill=INK)
    out = os.path.join(HERE, "sheet")
    os.makedirs(out, exist_ok=True)
    open(os.path.join(out, ".gdignore"), "w").close()
    im = im.crop((0, 0, W, int(y + 30)))
    im.save(os.path.join(out, "layout_%s.jpg" % k), quality=88)
    print("wrote sheet/layout_%s.jpg, %d members" % (k, len(ms)))


if __name__ == "__main__":
    for k in "abc":
        sheet(k)
