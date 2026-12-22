#!/usr/bin/env python3
"""Each layout's plan, section and street front, drawn to scale from the members the builder really made
(check_run.gd's build/livery/<id>_members.json) placed on the lot (options/sites.json):

    python3 experiments/building_lab/livery/draw.py [--members=build/livery] [--out=experiments/building_lab/livery/results]

The plan is north up (Main Street at the top), cut 1.2 m over the dirt; the front is seen from Main Street
looking south, so east (the North-South Street) is on the left; the section looks back through the barn.
"""
import json
import math
import os
import sys

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
OPT = os.path.join(HERE, "options")
S = 44
INK, PAPER, RED, BLUE = (32, 26, 20), (246, 241, 230), (176, 44, 30), (40, 80, 150)
WOOD = {"stone": (150, 148, 142), "iron": (70, 70, 74), "glass": (150, 190, 214)}
KIND = {"stud": (214, 188, 142), "post": (128, 84, 48), "beam": (128, 84, 48), "rafter": (178, 122, 78), "joist": (196, 160, 108),
        "sill": (120, 92, 64), "plate": (150, 108, 66), "floor_board": (222, 198, 154), "roof_board": (158, 146, 130),
        "board": (188, 172, 148), "trim": (150, 134, 112), "door": (120, 88, 60), "ledger": (150, 108, 66), "header": (190, 120, 60),
        "furniture_top": (170, 120, 70), "furniture_frame": (150, 104, 60), "ridge": (110, 74, 46)}


def font(size, bold=False):
    name = "DejaVuSans-Bold.ttf" if bold else "DejaVuSans.ttf"
    try:
        return ImageFont.truetype("/usr/share/fonts/truetype/dejavu/" + name, size)
    except OSError:
        return ImageFont.load_default(size)


def corners(m):
    out = []
    for a in (-0.5, 0.5):
        for b in (-0.5, 0.5):
            for c in (-0.5, 0.5):
                out.append([m["at"][i] + m["x"][i] * a * m["size"][0] + m["y"][i] * b * m["size"][1] + m["z"][i] * c * m["size"][2] for i in range(3)])
    return out


def hull(pts):
    pts = sorted(set((round(p[0], 2), round(p[1], 2)) for p in pts))
    if len(pts) < 3:
        return pts

    def half(ps):
        h = []
        for p in ps:
            while len(h) >= 2 and (h[-1][0] - h[-2][0]) * (p[1] - h[-2][1]) - (h[-1][1] - h[-2][1]) * (p[0] - h[-2][0]) <= 0:
                h.pop()
            h.append(p)
        return h
    a, b = half(pts), half(pts[::-1])
    return a[:-1] + b[:-1]


def turned(p, at, deg):
    # Godot's turn about y: +90 takes +x to -z.
    r = math.radians(deg)
    return [at[0] + p[0] * math.cos(r) + p[2] * math.sin(r), p[1], at[1] - p[0] * math.sin(r) + p[2] * math.cos(r)]


def colour(m, f=1.0):
    c = WOOD.get(m["wood"]) or KIND.get(m["kind"], (180, 160, 130))
    return tuple(int(v * f + 246 * (1 - f)) if f < 1 else v for v in c)


def man(d, X, Y, s, fill):
    """A man 1.75 m tall (feet at X, Y), for scale."""
    h = 1.75 * s
    d.ellipse([X - .1 * s, Y - h, X + .1 * s, Y - h + .23 * s], fill=fill)
    d.rectangle([X - .24 * s, Y - h + .05 * s, X + .24 * s, Y - h + .08 * s], fill=fill)
    d.polygon([(X - .22 * s, Y - h + .27 * s), (X + .22 * s, Y - h + .27 * s), (X + .16 * s, Y - .85 * s), (X + .15 * s, Y), (X + .03 * s, Y), (X, Y - .75 * s), (X - .03 * s, Y), (X - .15 * s, Y), (X - .16 * s, Y - .85 * s)], fill=fill)


def horse_side(d, X, Y, s, fill, flip=1):
    p = [(-1.15, 1.35), (-1.0, 1.5), (-.2, 1.42), (.45, 1.55), (.95, 2.1), (1.05, 2.2), (1.45, 1.85), (1.38, 1.7), (1.05, 1.75), (.8, 1.15), (.68, .75), (.66, 0), (.5, 0), (.5, .8), (-.6, .82), (-.8, .6), (-.78, 0), (-.95, 0), (-1.0, .65), (-1.1, 1.0), (-1.2, .5)]
    d.polygon([(X + flip * a * s, Y - b * s) for a, b in p], fill=fill)


def load(members_dir, site):
    out = []
    for b in site["buildings"]:
        with open(os.path.join(members_dir, b["spec"] + "_members.json")) as fh:
            ms = json.load(fh)
        with open(os.path.join(OPT, b["spec"] + ".json")) as fh:
            spec = json.load(fh)
        for m in ms:
            m["c"] = corners(m)
            m["w"] = [turned(p, b["at"], b["turn"]) for p in m["c"]]
        out.append((b, spec, ms))
    return out


def label(d, xy, text, f, fill=INK, pad=3):
    lines = text.split("\n")
    w = max(d.textlength(t, font=f) for t in lines)
    h = f.size * 1.2 * len(lines)
    x, y = xy[0] - w / 2, xy[1] - h / 2
    d.rectangle([x - pad, y - pad, x + w + pad, y + h + pad], fill=PAPER)
    for i, t in enumerate(lines):
        d.text((xy[0] - d.textlength(t, font=f) / 2, y + i * f.size * 1.2), t, font=f, fill=fill)


def plan(site, built, lot):
    W, _, B = lot
    mx, mz, street = 1.2, 1.4, 5.0
    im = Image.new("RGB", (int((W + 2 * mx + 3.4) * S), int((B + street + mz) * S)), PAPER)
    d = ImageDraw.Draw(im)
    P = lambda x, z: ((x + mx) * S, (z + street) * S)
    d.rectangle([P(-mx, -street), P(W + mx + 3.4, 0)], fill=(222, 208, 184))
    d.rectangle([P(W, -street), P(W + mx + 3.4, B + mz)], fill=(222, 208, 184))
    d.rectangle([P(0, 0), P(W, B)], outline=(150, 130, 100), width=2)
    f, fb, fs = font(20), font(23, True), font(17)
    d.text(P(0.2, -4.7), "MAIN STREET (north)", font=fb, fill=(120, 100, 76))
    t = Image.new("RGBA", (520, 32), (0, 0, 0, 0))
    ImageDraw.Draw(t).text((0, 0), "NORTH-SOUTH STREET", font=fb, fill=(120, 100, 76))
    t = t.rotate(-90, expand=True)
    im.paste(t, tuple(int(v) for v in P(W + 2.6, 9)), t)
    for r in site.get("rigs", []):
        rig(d, P, r)
    c = site.get("corral")
    if c:
        x0, z0 = c["at"]
        x1, z1 = x0 + c["size"][0], z0 + c["size"][1]
        d.rectangle([P(x0, z0), P(x1, z1)], fill=(234, 222, 198), outline=(110, 76, 44), width=5)
        label(d, P((x0 + x1) / 2, z1 - 1.4), "corral\n%.0f x %.0f ft" % (c["size"][0] / .3048, c["size"][1] / .3048), f)
    for q in site.get("fences", []):
        d.line([P(*q["from"]), P(*q["to"])], fill=(110, 76, 44), width=5)
    if "gate" in site:
        g = site["gate"]
        d.line([P(g["at"][0] - g["width"] / 2, g["at"][1]), P(g["at"][0] + g["width"] / 2, g["at"][1])], fill=RED, width=3)
        label(d, P(g["at"][0], g["at"][1] - .9), "gate", fs, RED)
    for x, z in site.get("troughs", []):
        d.rectangle([P(x - 1.2, z - .3), P(x + 1.2, z + .3)], fill=(140, 176, 200), outline=INK)
        label(d, P(x, z + .8), "trough", fs)
    for x, z, a in site.get("horses", []):
        horse_top(d, P, x, z, a)
    for b, spec, ms in built:
        for m in ms:
            if m["kind"] in ("floor_board",) and max(p[1] for p in m["c"]) < 0.4:
                d.polygon([P(p[0], p[2]) for p in hull3(m)], fill=(228, 208, 170))
        for m in ms:
            ys = [p[1] for p in m["c"]]
            if min(ys) < 1.2 < max(ys) or ("manger" in m["id"] and m["kind"] == "furniture_top"):
                d.polygon([P(p[0], p[2]) for p in hull3(m)], fill=(200, 150, 90) if "manger" in m["id"] else ((90, 60, 36) if m["kind"] in ("post", "board", "stud") else colour(m)))
        # openings: every outer door in red, windows blue
        for w in spec["walls"]:
            a, e = w["line"]
            L = math.dist(a, e)
            ux, uz = (e[0] - a[0]) / L, (e[1] - a[1]) / L
            for o in w.get("openings", []):
                if o.get("level", "ground") != "ground":
                    continue
                q = [turned([a[0] + ux * s, 0, a[1] + uz * s], b["at"], b["turn"]) for s in (o["at"] - o["width"] / 2, o["at"] + o["width"] / 2)]
                d.line([P(q[0][0], q[0][2]), P(q[1][0], q[1][2])], fill=RED if o["type"] == "door" else BLUE, width=9)
        for o in spec.get("outbuildings", []):
            r = o["rect"]
            q = [turned([x, 0, z], b["at"], b["turn"]) for x, z in ((r[0], r[1]), (r[2], r[1]), (r[2], r[3]), (r[0], r[3]))]
            pts = [P(p[0], p[2]) for p in q]
            d.line(pts + [pts[0]], fill=(150, 110, 70), width=3)
    for bid, sid, k in site.get("stall_horses", []):
        for b, spec, ms in built:
            if b["spec"] == bid:
                x, z, a = stall_place(spec, sid, k)
                p = turned([x, 0, z], b["at"], b["turn"])
                horse_top(d, P, p[0], p[2], a + b["turn"])
    for b, spec, ms in built:
        for r in spec["rooms"]:
            if r["level"] != "ground":
                continue
            q = r["rect"]
            p = turned([(q[0] + q[2]) / 2, 0, (q[1] + q[3]) / 2], b["at"], b["turn"])
            name = {"office": "office", "harness": "harness room,\nHiram's cot", "feed": "feed", "passage": "passage", "wagon_way": "wagon way", "boxes": "3 box stalls"}.get(r["id"])
            if name:
                dx, dz = 0, 0
                if r["id"] == "passage":
                    dx, dz = (0, 2.6) if b["turn"] == 0 else ((-7.2 if spec["id"] == "livery_b" else 0), 0)
                label(d, P(p[0] + dx, p[2] + dz), name, f)
        for o in spec.get("outbuildings", []):
            r = o["rect"]
            p = turned([(r[0] + r[2]) / 2, 0, r[1] + 1.2] if b["turn"] == 0 else [r[0] - .8, 0, (r[1] + r[3]) / 2], b["at"], b["turn"])
            label(d, P(p[0], p[2]), "8 stalls under the shed" if spec["id"] == "livery_c_barn" else "wagon shed", f)
    d.line([P(0.4, B + .8), P(0.4 + 6.096, B + .8)], fill=INK, width=4)
    d.text(P(6.8, B + .5), "20 ft", font=f, fill=INK)
    d.text(P(11.5, B + .5), "red: doors   blue: windows", font=f, fill=INK)
    return im


def hull3(m):
    return [(p[0], 0, p[1]) for p in hull([(q[0], q[2]) for q in m["w"]])]


def horse_top(d, P, x, z, deg):
    r = math.radians(deg)
    pts = [(-1.15, -.2), (-.9, -.29), (.5, -.27), (.9, -.12), (1.35, -.1), (1.35, .1), (.9, .12), (.5, .27), (-.9, .29), (-1.15, .2)]
    d.polygon([P(x + a * math.cos(r) + b * math.sin(r), z - a * math.sin(r) + b * math.cos(r)) for a, b in pts], fill=(112, 70, 40), outline=(60, 36, 20))


def rig(d, P, r):
    kind, x, z, deg = r
    L, w = (3.6, 1.5) if kind == "freight_wagon" else (2.6, 1.3)
    a = math.radians(deg)
    q = [(-L / 2, -w / 2), (L / 2, -w / 2), (L / 2, w / 2), (-L / 2, w / 2)]
    d.polygon([P(x + u * math.cos(a) + v * math.sin(a), z - u * math.sin(a) + v * math.cos(a)) for u, v in q], fill=(196, 176, 140), outline=INK)
    label(d, P(x, z), "wagon" if kind == "freight_wagon" else "rig", font(17))


def stall_place(spec, sid, k):
    s = next(q for q in spec["barn"]["stalls"] if q["id"] == sid)
    w = (s["z"][1] - s["z"][0]) / s["n"]
    z = s["z"][0] + w * (k + .5)
    W = spec["lot"]["width"]
    if s["side"] == "west":
        return 1.85, z, 180
    if s["side"] == "east":
        return W - 1.85, z, 0
    return -1.75, z, 0


def front(site, built, lot):
    W = lot[0]
    top = 9.0
    im = Image.new("RGB", (int((W + 2.4) * S), int((top + 1.0) * S)), (226, 232, 232))
    d = ImageDraw.Draw(im)
    P = lambda x, y: ((W + 1.2 - x) * S, (top - y) * S)
    allm = [m for _, _, ms in built for m in ms]
    for m in sorted(allm, key=lambda m: -min(p[2] for p in m["w"])):
        near = min(p[2] for p in m["w"])
        f = max(.45, 1.0 - max(0.0, near) / 40.0)
        d.polygon([P(*p) for p in hull([(q[0], q[1]) for q in m["w"]])], fill=colour(m, f), outline=tuple(int(v * .72) for v in colour(m, f)))
    for q in site.get("fences", []):
        if abs(q["from"][1] - q["to"][1]) < .1:
            x0, x1 = sorted((q["from"][0], q["to"][0]))
            for y in (.5, .95, 1.4):
                d.rectangle([P(x1, y + .07), P(x0, y - .07)], fill=(140, 108, 74))
            n = max(1, round((x1 - x0) / 2.4))
            for i in range(n + 1):
                x = x0 + (x1 - x0) * i / n
                d.rectangle([P(x + .07, 1.6), P(x - .07, 0)], fill=(110, 80, 52))
    if "gate" in site:
        g = site["gate"]
        for e in (-1, 1):
            x = g["at"][0] + e * g["width"] / 2
            d.rectangle([P(x + .11, g["height"]), P(x - .11, 0)], fill=(110, 80, 52))
        d.rectangle([P(g["at"][0] + g["width"] / 2 + .3, g["height"]), P(g["at"][0] - g["width"] / 2 - .3, g["height"] - .7)], fill=(70, 48, 34))
        ft = font(26, True)
        d.text((P(g["at"][0], 0)[0] - d.textlength(g["text"], font=ft) / 2, P(0, g["height"] - .03)[1]), g["text"], font=ft, fill=PAPER)
    for b, spec, ms in built:
        s = spec["front"].get("sign")
        sm = [m for m in ms if m["id"].startswith("front/sign")]
        if s and sm and b["turn"] == 0:
            c = [P(q[0], q[1]) for m in sm for q in m["w"]]
            cx = (min(p[0] for p in c) + max(p[0] for p in c)) / 2
            y0, y1 = min(p[1] for p in c), max(p[1] for p in c)
            ft = font(max(18, int((y1 - y0) * .8)), True)
            d.text((cx - d.textlength(s, font=ft) / 2, (y0 + y1) / 2 - ft.size * .6), s, font=ft, fill=PAPER)
    ws = site.get("wall_sign")
    if ws:
        d.rectangle([P(ws["at"][0] + 2.4, ws["y"][1]), P(ws["at"][0] - 2.4, ws["y"][0])], fill=(70, 48, 34))
        ft = font(30, True)
        d.text((P(ws["at"][0], 0)[0] - d.textlength(ws["text"], font=ft) / 2, P(0, ws["y"][1] - .05)[1]), ws["text"], font=ft, fill=PAPER)
    d.rectangle([0, P(0, 0)[1], im.width, im.height], fill=(190, 168, 134))
    for x, z in site["men"]:
        man(d, *P(x, 0), S, (40, 34, 30))
    horse_side(d, *P(site["men"][0][0] + 2.2, 0), S, (96, 60, 36))
    d.text((10, 8), "from Main Street, looking south (the North-South Street on the left)", font=font(20), fill=INK)
    return im


def section(site, built, lot, zcut):
    b, spec, ms = built[-1]
    W = spec["lot"]["width"]
    pad = 4.6
    top = 9.0
    im = Image.new("RGB", (int((W + 2 * pad) * S), int((top + 1.0) * S)), PAPER)
    d = ImageDraw.Draw(im)
    P = lambda x, y: ((W + pad - x) * S, (top - y) * S)
    d.rectangle([0, P(0, 0)[1], im.width, im.height], fill=(206, 188, 156))
    sel = [m for m in ms if max(p[2] for p in m["c"]) > zcut and min(p[2] for p in m["c"]) < zcut + 3.2]
    for m in sorted(sel, key=lambda m: -min(p[2] for p in m["c"])):
        near = min(p[2] for p in m["c"])
        cut = near <= zcut
        d.polygon([P(*p) for p in hull([(q[0], q[1]) for q in m["c"]])], fill=colour(m, 1.0 if cut else .5), outline=INK if cut else (150, 136, 116))
    # the hay, a man, a horse in his stall
    loft = spec["levels"]["upper"]["top"]
    lines = spec["barn"]["lines"]
    plate = spec["levels"]["plate"]
    d.polygon([P(W - .2, loft), P(lines[1] + .3, loft), P(lines[1] + .3, loft + 1.5), P(W - .5, plate + .2), P(W - .2, plate - .1)], fill=(214, 186, 104))
    d.polygon([P(.2, loft), P(lines[0] - .3, loft), P(lines[0] - .3, loft + 1.5), P(.5, plate + .2), P(.2, plate - .1)], fill=(214, 186, 104))
    man(d, *P((lines[0] + lines[1]) / 2 + .5, 0), S, (40, 34, 30))
    if spec["id"] == "livery_c_barn":
        horse_side(d, *P(-1.75, .05), S, (112, 70, 40), 1)
        d.text((P(-0.6, 0)[0] - 30, P(0, -.15)[1]), "open stalls", font=font(19), fill=INK)
    else:
        horse_side(d, *P(1.95, .09), S, (112, 70, 40), 1)
        d.text((P(2.2, 0)[0] - 30, P(0, -.15)[1]), "stall", font=font(19), fill=INK)
    f = font(20)
    label(d, P(W / 2, loft + 1.0), "loft (hay)", f)
    label(d, P(W / 2, 2.4), "passage", f)
    ridge = plate + W / 2 * math.tan(math.radians(spec["levels"]["roof_pitch"]))
    d.text((10, 8), "section across the barn: %.0f ft wide, loft floor %.1f ft up, ridge %.0f ft" % (W / .3048, loft / .3048, ridge / .3048), font=font(20), fill=INK)
    return im


def main():
    members, out = "build/livery", os.path.join(HERE, "results")
    for a in sys.argv[1:]:
        if a.startswith("--members="):
            members = a[10:]
        elif a.startswith("--out="):
            out = a[6:]
    with open(os.path.join(OPT, "sites.json")) as fh:
        sites = json.load(fh)
    os.makedirs(out, exist_ok=True)
    for key, z in (("a", 9.4), ("b", 9.4), ("c", 6.9)):
        site = sites[key]
        built = load(members, site)
        p, fr, se = plan(site, built, sites["lot"]), front(site, built, sites["lot"]), section(site, built, sites["lot"], z)
        w = p.width
        rows = [im if im.width == w else im.resize((w, int(im.height * w / im.width))) for im in (fr, p, se)]
        sheet = Image.new("RGB", (w, 60 + sum(r.height + 8 for r in rows)), PAPER)
        ImageDraw.Draw(sheet).text((14, 10), site["title"], font=font(34, True), fill=INK)
        y = 60
        for r in rows:
            sheet.paste(r, (0, y))
            y += r.height + 8
        path = os.path.join(out, "layout_%s.png" % key)
        sheet.save(path)
        print(path, sheet.size)


if __name__ == "__main__":
    main()
