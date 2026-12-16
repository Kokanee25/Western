#!/usr/bin/env python3
"""The room walker's sheets (#1849): from docs/walks/<building>/walk.json (tools/walk_rooms.gd), a
floor plan per level with the floor the player reached coloured and each problem numbered, and the
numbered list, in docs/walks/<building>/.

    python3 tools/walk_sheet.py [--only=doctor,store] [--dir=build/walks] [--to=docs/walks]

Plans (plan_<level>.png): the street at the top (the building's z runs down the page), 40 px a metre.
Green: floor he walked to (pale: only stooped). Magenta: walked to, but he can't walk back out
(stuck). Red: floor he could stand on but never reached. Grey: no room for his body (walls,
furniture, props). Rooms outlined from the spec, named; the numbers are the problems in problems.md.
"""
import json
import math
import os
import sys

from PIL import Image, ImageDraw, ImageFont

PX = 40  # a metre
COL = {
    "reached": (88, 170, 88), "low": (170, 215, 150), "stuck": (205, 60, 190), "unreached": (220, 60, 50),
    "bg": (70, 70, 74), "room": (255, 255, 255), "foot": (20, 20, 20), "mark": (255, 220, 40),
}


def font(size):
    for f in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", "/usr/share/fonts/dejavu/DejaVuSans-Bold.ttf"):
        if os.path.exists(f):
            return ImageFont.truetype(f, size)
    return ImageFont.load_default()


def level_of(levels, y):
    name = "outside"
    for n, ly in levels:
        if ly <= y + 0.6:
            name = n
    return name


def plan_levels(w):
    """The levels with floor on them, low to high; the ground's plan carries the outside too."""
    names = []
    for s in w["spots"]:
        lv = level_of(w["levels"], s[1])
        if lv == "outside":
            lv = "ground"
        if lv not in names:
            names.append(lv)
    order = [n for n, _ in w["levels"]]
    return sorted(names, key=lambda n: order.index(n) if n in order else -1)


def foot_reached(w, s):
    """Is the floor at a stair's foot walked to? (From the spots: a --stairs rerun doesn't walk.)"""
    fx, fy, fz = s["foot"]
    hx, _, hz = s["head"]
    d = math.hypot(hx - fx, hz - fz) or 1.0
    ax, az = fx - (hx - fx) / d * 0.25, fz - (hz - fz) / d * 0.25
    best = None
    for x, y, z, got, *_ in w["spots"]:
        if abs(y - fy) > 0.5:
            continue
        dd = math.hypot(x - ax, z - az)
        if dd < 0.5 and (best is None or dd < best[0]):
            best = (dd, got)
    return bool(best and best[1])


def problems(w):
    """The numbered problems: [(kind, text, level, (x, z) or None)]."""
    out = []
    lvls = w["levels"]
    for r in w["rooms"]:
        cx, cz = (r["rect"][0] + r["rect"][2]) / 2, (r["rect"][1] + r["rect"][3]) / 2
        if r["stand_m2"] <= 0.0:
            out.append(("room", f"{r['id']} ({r['level']}): no floor his body fits on at all ({r['floor_m2']} m2 of room)", r["level"], (cx, cz)))
        elif not r["reached"]:
            out.append(("room", f"{r['id']} ({r['level']}): can't be reached ({r['stand_m2']} m2 to stand on)", r["level"], (cx, cz)))
    for s in w["stuck"]:
        # (outside, the lab's set stops a few metres out: a yard runs on past it, not stuck)
        if s["m2"] >= 0.1 and s["room"]:
            out.append(("stuck", f"stuck: {s['m2']} m2 he can walk into but not out of ({s['room'] or 'outside'}, {s['level']})",
                        s["level"], (s["at"][0], s["at"][2])))
    for u in w["use_points"]:
        if not u["reached"]:
            why = "nowhere to stand near it" if u["nearest_stand_m"] < 0 or u["nearest_stand_m"] > 0.9 else f"nearest floor walked to {u['nearest_reached_m']} m away"
            out.append(("use", f"use point {u['id']} ({u['use']}, {u['who']}, {u['room'] or '?'}) not reached: {why}",
                        level_of(lvls, u["at"][1]), (u["at"][0], u["at"][2])))
    for d in w["doors"]["narrow"]:
        wh = d.get("where") or []
        out.append(("door", f"door in {d['wall']} ({d['level']}, at {d['at']}): {d['clear']} m clear, the body needs {d['need']:.2f}",
                    d["level"], (wh[0], wh[2]) if len(wh) == 3 else None))
    for d in w["doors"]["swing_failures"]:
        h = d.get("hinge") or []
        out.append(("swing", f"door {d['leaf']}: its swing meets {d['met']}", "ground", (h[0], h[2]) if len(h) == 3 else None))
    for s in w["stairs"]:
        # (ok by the walker's own tolerance; held tighter here: on the step's height, within a quarter metre)
        for k, want in (("up", s["head"]), ("down", s["foot"])):
            e = s[k]
            e["ok"] = e["short_m"] < 0.25 and abs(e["end"][1] - want[1]) < 0.15
        bad = []
        if not s["up"]["ok"]:
            bad.append(f"up stops {s['up']['short_m']} m short")
        if not s["down"]["ok"]:
            bad.append(f"down stops {s['down']['short_m']} m short")
        if not foot_reached(w, s):
            bad.append("its foot isn't reached")
        if bad:
            out.append(("stair", f"stair {s['id']} (rise {s['rise']} m): " + ", ".join(bad), level_of(lvls, s["foot"][1]),
                        (s["foot"][0], s["foot"][2])))
    eaves = {}
    for b in w["blockers"]:
        if not b["room"]:
            continue
        roof = b["names"] and all(any(k in n for k in ("roof", "rafter", "eave", "plate")) for n in b["names"])
        if roof:
            eaves[b["room"]] = eaves.get(b["room"], 0.0) + b["m2"]
            continue
        if b["m2"] < 0.5:
            continue
        what = ", ".join(b["names"][:4]) if b["names"] else "nothing on the straight way: round a corner or between pieces"
        out.append(("cut", (f"{b['m2']} m2 of {b['room']} ({b['level']}) cut off, {b['gap_m']} m from floor he reached; in the way: {what}" if b["gap_m"] >= 0
                     else f"{b['m2']} m2 of {b['room']} ({b['level']}) cut off: no floor he walked to on its level"),
                    b["level"], (b["at"][0], b["at"][2])))
    w["_eaves"] = eaves
    return out


def draw_level(w, level, probs, path):
    ox, oz = w["origin"]
    sx, sz = w["size"]
    cell = w["cell"]
    W, H = int(sx * PX), int(sz * PX) + 30
    im = Image.new("RGB", (W, H), COL["bg"])
    d = ImageDraw.Draw(im)
    lvls = w["levels"]

    def px(x, z):
        return (x - ox) * PX, (z - oz) * PX + 30

    # Several floors in one cell (a stair over a floor): the reached one wins.
    cells = {}
    for x, y, z, got, low, back, *_ in w["spots"]:
        lv = level_of(lvls, y)
        if lv == "outside":
            lv = "ground"
        if lv != level:
            continue
        k = (round((x - ox) / cell), round((z - oz) / cell))
        c = COL["unreached"]
        if got and not back:
            c = COL["stuck"]
        elif got:
            c = COL["low"] if low else COL["reached"]
        old = cells.get(k)
        if old is None or old == COL["unreached"]:
            cells[k] = c
    h = cell * PX / 2
    for (i, j), c in cells.items():
        x, z = ox + i * cell, oz + j * cell
        cx, cz = px(x, z)
        d.rectangle([cx - h, cz - h, cx + h, cz + h], fill=c)
    # The footprint and the rooms.
    fw, fd = w.get("footprint", [None, None])
    f_small = font(11)
    for r in w["rooms"]:
        if r["level"] != level:
            continue
        x0, z0, x1, z1 = r["rect"]
        a, b = px(x0, z0), px(x1, z1)
        d.rectangle([a, b], outline=COL["room"], width=1)
        d.text((a[0] + 3, a[1] + 2), r["id"], fill=COL["room"], font=f_small)
    # The start.
    if w.get("start"):
        s = px(w["start"][0], w["start"][2])
        d.ellipse([s[0] - 6, s[1] - 6, s[0] + 6, s[1] + 6], outline=(255, 255, 255), width=2)
    # The problems.
    f_n = font(14)
    for n, (kind, text, lv, at) in enumerate(probs, 1):
        if lv != level or at is None:
            continue
        p = px(at[0], at[1])
        d.ellipse([p[0] - 10, p[1] - 10, p[0] + 10, p[1] + 10], fill=COL["mark"], outline=(0, 0, 0))
        t = str(n)
        tw = d.textlength(t, font=f_n)
        d.text((p[0] - tw / 2, p[1] - 8), t, fill=(0, 0, 0), font=f_n)
    d.rectangle([0, 0, W, 28], fill=(30, 30, 30))
    d.text((6, 6), f"{w['building']} - {level} (street at top; 1 m = {PX} px)", fill=(255, 255, 255), font=font(14))
    im.save(path)


def write(dirpath, to):
    w = json.load(open(os.path.join(dirpath, "walk.json")))
    os.makedirs(to, exist_ok=True)
    probs = problems(w)
    levels = plan_levels(w)
    for lv in levels:
        draw_level(w, lv, probs, os.path.join(to, f"plan_{lv}.png"))
    a = w["cell"] ** 2
    lines = [f"# {w['building']}: the walker's numbers (#1849)", "",
             f"Walked with the player's own body (radius {w['body']['radius']} m, {w['body']['height']} m standing, "
             f"step {w['body']['step']} m, floors to {w['body']['floor_deg']:.0f} degrees) on a {w['cell']} m grid from the street door: "
             f"{w['spot_count'] * a:.1f} m2 of floor to stand on, {w['reached_count'] * a:.1f} m2 reached "
             f"({w['steps_tried']} steps walked, {w['ms']['all'] / 1000:.0f} s). Plans: " + ", ".join(f"`plan_{lv}.png`" for lv in levels) + ".", "",
             "| Room | Level | Floor m2 | Stand m2 | Reached m2 | Cut off m2 |", "|---|---|---|---|---|---|"]
    for r in w["rooms"]:
        lines.append(f"| {r['id']} | {r['level']} | {r['floor_m2']} | {r['stand_m2']} | {r['reached_m2']} | {r['unreached_m2']} |")
    if w.get("_eaves"):
        lines += ["", "Under the eaves (too low even stooped, not counted as problems): " +
                  ", ".join(f"{k} {v:.1f} m2" for k, v in w["_eaves"].items()) + "."]
    lines += ["", "## Problems (the numbers on the plans)", ""]
    if not probs:
        lines.append("None found.")
    for n, (kind, text, lv, at) in enumerate(probs, 1):
        lines.append(f"{n}. *{kind}* {text}")
    open(os.path.join(to, "problems.md"), "w").write("\n".join(lines) + "\n")
    return w["building"], len(probs)


def main():
    base = "build/walks"
    to = "docs/walks"
    only = None
    for a in sys.argv[1:]:
        if a.startswith("--dir="):
            base = a[6:]
        elif a.startswith("--to="):
            to = a[5:]
        elif a.startswith("--only="):
            only = a[7:].split(",")
    for name in sorted(os.listdir(base)):
        if only and name not in only:
            continue
        if os.path.exists(os.path.join(base, name, "walk.json")):
            b, n = write(os.path.join(base, name), os.path.join(to, name))
            print(f"sheet {b}: {n} problems")


if __name__ == "__main__":
    main()
