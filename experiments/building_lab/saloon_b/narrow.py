"""The New Occidental 12 ft narrower (#1644; Sean's pick 1B on #1641; docs/reviews/2026-12-building-sizes.md §3.1).

    python3 experiments/building_lab/saloon_b/narrow.py          # once: refuses a spec already narrowed
    python3 tools/props/saloon_b_dress.py                        # then: S1-S3 and S5 from its own (shifted) numbers

Saloon B goes from 54 to 42 ft wide (16.46 to 12.80 m). Spec space: x from the yard (east) wall west to the
North-South Street, z back from Main Street. The west side (the well, the gallery, the corner door, the office,
the stair hall, the side wall, the balcony's side arm) keeps its place in the town: everything there moves 3.66 m
to -x in the building's space, and the building's origin (its east front corner) moves 3.66 m west in the town
(`lot.at`), so the bar, the back bar and the yard wall move 3.66 m west and the corner stays put.

The 3.66 m comes out of three bands, each a map of x (one transform, so walls, floors, posts and props agree):
- front, z < 13.41 (the bar room and, over it, the dance hall and the office): x <= 3.6 (the bar, its drinkers)
  stays; 3.6-10.91 (the open floor) is pressed to 3.6-7.25; past 10.91 (the well and everything west) shifts.
  The east girder (5.49) lands at 4.54, the west girder (10.97, the well's edge) at 7.31: the dance hall 36 to
  24 ft, the bar room 54 to 41 ft (167 m2).
- back, ground floor (z > 13.41): the store room (x <= 6.15, over the cellar) stays; the gaming room and kitchen
  (6.15-12.8) are pressed to 6.15-10.0 (22 to 12.6 ft); the stair hall's corridor (12.8-15.1) to 10.0-11.44; the
  stair and past it shift.
- back, upper floor: room 6 (the dressing room, x <= 2.9) stays; rooms 5, 4, 3 and the stair's well (2.9-15.24)
  are pressed to 2.9-11.58 (the let rooms 13.5 to 9.5 ft).
What a map can't place (the stage, the card tables, the arch, the piano, the lamps on a pier) is set by hand
below, each with its reason. Spec members keep their ids (a mission or a save names them).
"""
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
SPEC = os.path.join(ROOT, "config/buildings/saloon_b.json")
FOLK = os.path.join(ROOT, "config/valley_folk.json")
BAND = os.path.join(ROOT, "config/band.json")
MURDER = os.path.join(ROOT, "config/moments/no_law_murder.json")
VALLEY = os.path.join(ROOT, "config/valley.json")

CUT = 3.66          # 12 ft
OLD_W, NEW_W = 16.46, 12.80
BACK_Z = 13.41      # the bar room's back partition


def lerp_map(pts):
    """A piecewise-linear map through [(x, x')...]; past the last point a plain shift."""
    def f(x):
        if x <= pts[0][0]:
            return x
        for (a, a2), (b, b2) in zip(pts, pts[1:]):
            if x <= b:
                return a2 + (x - a) * (b2 - a2) / (b - a)
        return x - CUT
    return f


F = lerp_map([(3.6, 3.6), (10.91, 10.91 - CUT)])                       # front, both floors
G = lerp_map([(6.15, 6.15), (12.8, 10.0), (15.1, 15.1 - CUT)])       # back, ground floor
U = lerp_map([(2.9, 2.9), (15.24, 15.24 - CUT)])                        # back, upper floor
S = lambda x: x if x <= 0.0 else x - CUT if x >= 16.0 else None         # noqa: E731 (outside: the side wall's line)


def r(v):
    return round(v, 3)


def mx(x, z, upper):
    """x at [x, z] on a floor: the band its z is in."""
    if z < BACK_Z - 0.03 or upper and z < BACK_Z + 0.01:     # (the dance hall's back wall: the front's)
        return r(F(x))
    return r(U(x) if upper else G(x))


def pt(p, upper, z_index=1):
    """An [x, z] or [x, y, z] point."""
    q = list(p)
    q[0] = mx(q[0], q[z_index], upper)
    return q


def main():
    spec = json.load(open(SPEC))
    if abs(float(spec["lot"]["width"]) - OLD_W) > 0.01:
        sys.exit("narrow.py: saloon B is %.2f m wide already, not 16.46: nothing done" % spec["lot"]["width"])

    # --- the lot -------------------------------------------------------------------------------------
    lot = spec["lot"]
    lot["_doc"] = lot["_doc"].replace("'saloon' (x 7.6-24.0)", "'saloon' (x 7.6-20.34)")
    lot["at"][0] = r(lot["at"][0] - CUT)
    lot["width"] = NEW_W
    lot["side_walk"]["at"][0] = NEW_W
    lot["yard"][0] = r(lot["yard"][0] - CUT)
    lot["footprint_with_stair"][2] = r(lot["footprint_with_stair"][2] - CUT)
    spec["_doc"] += " #1644 (Sean's 1B on #1641): 12 ft narrower, 42 x 72 ft (experiments/building_lab/saloon_b/narrow.py)."

    # --- the frame -----------------------------------------------------------------------------------
    fr = spec["frame"]
    fr["truss"]["_doc"] = fr["truss"]["_doc"].replace("54 ft", "42 ft")
    fr["truss"]["purlins"] = [0.3, 2.35, 4.4, 6.45]      # along each slope, the last under the ridge (6.49)
    for g in spec["girders"]["under"]:
        g["x"] = r(G(g["x"]))
    posts = spec["posts"]
    posts["_doc"] = ("8x8 chamfered posts, floor to the girders, each on a pier. The east girder's (x 4.54) at 11, 22, "
                     "33 ft and against the back wall; the west girder's (x 7.31) under the office's wall and the well's "
                     "edge; three under the gallery's beam; two at the stair's well. 'wall' posts stand in a wall's stud "
                     "line under a beam's end. (#1644: 5.49 and 10.97 before the narrowing.)")
    posts["free"] = [pt(p, False) for p in posts["free"]]
    posts["wall"] = [pt(p, False) for p in posts["wall"]]
    posts["wall"] = [[r(NEW_W - 0.075), p[1]] if abs(p[0] - (OLD_W - 0.075 - CUT)) < 0.01 else p for p in posts["wall"]]
    for b in spec["beams"]:
        b["from"] = pt(b["from"], False)
        b["to"] = pt(b["to"], False)

    # --- floors --------------------------------------------------------------------------------------
    for f in spec["floors"]:
        up = f["level"] == "upper"
        x0, z0, x1, z1 = f["rect"]
        if f["id"] in ("hall", "rooms"):
            f["rect"] = [x0, z0, r(U(x1)), z1]
            f["breaks"] = [r(G(x)) for x in f["breaks"]]      # over the ground floor's girders
        else:
            f["rect"] = [mx(x0, z0, up), z0, mx(x1, z0, up), z1]
            if "breaks" in f:
                f["breaks"] = [mx(x, z0, up) for x in f["breaks"]]
        for rr in f.get("rough", []):
            rr[2] = r(G(rr[2]))
    # (the trap's in the store room: x < 6.15, as it was)

    # --- walls ---------------------------------------------------------------------------------------
    walls = {w["id"]: w for w in spec["walls"]}

    def line_x(w, up):
        for p in w["line"]:
            p[0] = mx(p[0], p[1], up) if not (p[0] >= OLD_W - 0.01) else NEW_W

    for w in spec["walls"]:
        up = w.get("level") == "upper"
        a, b = w["line"]
        along_x = abs(a[1] - b[1]) < 0.01          # a wall along x: its openings and runs move with x
        x0 = a[0]
        if along_x:
            zl = a[1]
            if w.get("partition"):
                fx = (lambda x, zl=zl, up=up: mx(x, zl, up))
            else:
                # The outside walls: the front wall in the front band; the back wall in each floor's own.
                fx = (lambda x: F(x)) if zl < 1.0 else None
            for o in w.get("openings", []):
                if fx is None:
                    f2 = U if o.get("level") == "upper" else G
                    o["at"] = r(f2(x0 + o["at"]) - x0)
                else:
                    o["at"] = r(fx(x0 + o["at"]) - fx(x0))
            for run in w.get("inside", []):
                if "from" in run:
                    f2 = (U if run["level"] == "upper" else G) if fx is None else fx
                    run["from"] = r(f2(x0 + run["from"]) - f2(x0))
                    run["to"] = r(f2(x0 + run["to"]) - f2(x0))
            line_x(w, up)
        else:
            line_x(w, up)

    # By hand: the front wall's ground floor, three windows and the corner's void between two piers (each
    # with its girder's wall post: 4.54 and 7.31), its doors and windows above stacked on them.
    fw = walls["front"]
    want = {("window", "ground", 0): (2.74, 2.44), ("window", "ground", 1): (5.95, 2.13), ("window", "ground", 2): (9.0, 1.83),
            ("door", "upper", 0): (2.74, 1.22), ("door", "upper", 1): (5.95, 1.22), ("window", "upper", 0): (9.0, 0.91)}
    seen = {}
    for o in fw["openings"]:
        k = (o["type"], o["level"])
        n = seen.get(k, 0)
        seen[k] = n + 1
        if (k[0], k[1], n) in want:
            o["at"], o["width"] = want[(k[0], k[1], n)]
    # The arch to the gaming room, 5 ft (8 ft before), between the west girder's post (7.31) and the piano.
    for o in walls["bar_back"]["openings"]:
        if o["type"] == "arch":
            o["at"], o["width"] = 8.15, 1.52
    # The kitchen's lunch counter hatch and door in its 14 ft partition.
    for o in walls["kitchen"]["openings"]:
        if o["type"] == "hatch":
            o["at"], o["width"] = 1.9, 1.5
        else:
            o["at"] = 3.3
    # The dance hall's public door at its west end, past the stage's steps (the hall's door is 0.91 now).
    for o in walls["dance_back"]["openings"][1:]:
        if True:
            o["at"], o["width"] = 6.6, 0.91
            o["_doc"] = "#1644: the public door at the hall's west end, clear of the stage's steps (8.43 before)"
    # The back door from the stair hall in its corridor (and its stoop below).
    for o in walls["back"]["openings"]:
        if o["type"] == "door" and o["at"] > 10.0:
            o["at"], o["width"] = 10.72, 0.91        # (the stair's post at 11.48)
    # The rooms' doors: room 6's stays across from the wing's; the others in the middle of their rooms' fronts.
    for o, at in zip(walls["rooms_front"]["openings"], [1.58, 4.25, 7.14, 10.03]):
        o["at"] = at

    # --- the corner, stairs, balcony, gallery --------------------------------------------------------
    c = spec["corner"]
    c["from"][0] = r(c["from"][0] - CUT)
    c["to"][0] = r(c["to"][0] - CUT)
    c["column"]["at"][0] = r(c["column"]["at"][0] - CUT)
    for st in spec["stairs"]:
        if st["id"] == "hall":
            st["head"][0] = r(st["head"][0] - CUT)
            st["posts"] = [[r(p[0] - CUT), p[1]] for p in st["posts"]]
        elif st["id"] == "back_hall":
            st["head"][0] = 10.12
            st["stoop"][0], st["stoop"][2] = 10.12, 11.32
    for bal in spec["balconies"]:
        if bal["id"] != "street":
            continue
        # Six posts along Main Street as before, re-spaced over the shorter front (3.02 m bays, were 3.75).
        xs = [r(0.08 + k * (18.82 - CUT - 0.08) / 5) for k in range(6)]
        front = [p for p in bal["posts"] if abs(p[1] + 2.36) < 0.01]
        for p, x in zip(front, xs):
            p[0] = x
        for p in bal["posts"]:
            if abs(p[0] - 18.82) < 0.01:
                p[0] = r(18.82 - CUT)
        k = 0
        for bm in bal["beams"]:
            a, b = bm
            if abs(a[1] + 2.36) < 0.01 and abs(b[1] + 2.36) < 0.01:
                a[0], b[0] = (0.0 if k == 0 else xs[k]), (xs[k + 1] if k < 4 else r(18.895 - CUT))
                k += 1
            else:
                for p in bm:
                    if p[0] > 16.0:
                        p[0] = r(p[0] - CUT)
        for lg in bal["ledgers"]:
            if lg["wall"] == "front":
                lg["to"] = NEW_W
        for d in bal["decks"]:
            d["rect"] = [r(x - CUT) if i in (0, 2) and x > 16.0 else x for i, x in enumerate(d["rect"])]
        for rl in bal["rails"]:
            for p in rl:
                if p[0] > 16.0:
                    p[0] = r(p[0] - CUT)
    g = spec["galleries"]
    g["well"] = [r(g["well"][0] - CUT), g["well"][1], r(g["well"][2] - CUT), g["well"][3]]
    for rl in g["rails"]:
        for p in rl:
            p[0] = r(p[0] - CUT)

    # --- rooms ---------------------------------------------------------------------------------------
    rooms = {rm["id"]: rm for rm in spec["rooms"]}
    for rm in spec["rooms"]:
        x0, z0, x1, z1 = rm["rect"]
        up = rm["level"] == "upper"
        rm["rect"] = [mx(x0, z0, up), z0, mx(x1, z0, up), z1]
    # (The gaps either side of a partition kept at 5 cm.)
    rooms["bar_room"]["rect"][2] = r(NEW_W - 0.1)
    rooms["stair_hall"]["rect"][0] = 10.05
    rooms["gaming_room"]["rect"][2] = 9.95
    rooms["kitchen"]["rect"][2] = 9.95
    rooms["office"]["rect"][0] = 7.36
    rooms["upper_hall"]["rect"][2] = r(NEW_W - 0.1)
    rooms["room_3"]["rect"] = [8.74, 15.29, 11.53, 21.85]
    rooms["room_4"]["rect"] = [5.84, 15.29, 8.64, 21.85]
    rooms["room_5"]["rect"] = [2.95, 15.29, 5.74, 21.85]
    rooms["bar_room"]["use"] = ("the bar down the yard wall, six card tables (two under the well by the side street's "
                                "windows, three between the girders, one by the front windows), the faro bank by the arch, the piano")

    # --- use points ----------------------------------------------------------------------------------
    hand = {
        # The band on the narrower stage (#1649 takes Payday's band to the Silver Spike).
        "fiddler": [4.3, 5.67, 12.6], "band_2": [4.9, 5.67, 12.7], "band_3": [5.25, 5.67, 12.25],
        "stage_act": [4.05, 5.67, 11.6],
        "piano": [9.8, 0.95, 12.3], "faro_bank": [5.3, 0.95, 11.65],
        "wheel": [7.0, 0.95, 18.4], "gaming_watch": [8.9, 0.95, 15.5], "cook": [8.05, 0.95, 20.8],
        "stair_foot": [10.9, 0.95, 19.0], "upper_hall": [6.0, 4.91, 14.3],
        "dancer_1": [2.6, 4.91, 5.0], "dancer_2": [5.4, 4.91, 4.0], "dancer_3": [2.8, 4.91, 8.6], "dancer_4": [5.6, 4.91, 9.2],
        "dance_rail": [6.75, 4.91, 8.5],
        "room_3_bed": [9.56, 4.91, 20.82], "room_4_bed": [6.48, 4.91, 20.82], "room_5_bed": [3.7, 4.91, 20.87],
    }
    for u in spec["use_points"]:
        if "at" not in u:
            continue
        if u["id"] in hand:
            u["at"] = hand[u["id"]]
        else:
            u["at"] = pt(u["at"], u["at"][1] > 3.0, 2)
            if u["at"][0] > 16.0:
                u["at"][0] = r(u["at"][0] - CUT)

    # --- the bar's fixtures stay; the card tables -----------------------------------------------------
    # Six (O2's "two more", the prop lab's, placed here: #1644): No Law's and its neighbour under the well
    # as they were; the two of the old open floor between the girders; a third there by the faro bank, and one
    # by the front windows under the office, turned off-square (the kit's chairs stand at 15 degrees).
    spec["furniture"] = [
        {"kit": "card_table", "at": [9.44, 7.3], "chairs": 4, "id": "no_law_table"},
        {"kit": "card_table", "at": [9.54, 10.2], "chairs": 4},
        {"kit": "card_table", "at": [5.92, 3.0], "chairs": 4},
        {"kit": "card_table", "at": [5.92, 7.6], "chairs": 4},
        {"kit": "card_table", "at": [5.98, 10.0], "chairs": 4, "facing": 32.0, "_doc": "#1644 (O2's two more, the prop lab's): off-square by the faro bank"},
        {"kit": "card_table", "at": [9.05, 3.6], "chairs": 4, "facing": -8.0, "_doc": "#1644 (O2's two more): by the front windows, under the office"},
    ]

    # --- lamps ---------------------------------------------------------------------------------------
    L = spec["lamps"]
    L["chandelier"]["at"][0] = r(L["chandelier"]["at"][0] - CUT)
    for k in L["kit"]:
        wl = walls.get(k["wall"])
        if k["wall"] in ("side",):
            continue
        if wl is None or abs(wl["line"][0][1] - wl["line"][1][1]) > 0.01:
            continue                                                   # along z: its `at` is a z
        x0 = wl["line"][0][0]
        old = k["at"]
        if k["wall"] == "front":
            k["at"] = {5.95: 7.6, 5.5: 4.2, 5.4: 4.25, 10.6: 7.6}.get(old, old)
        elif k["wall"] == "bar_back":
            k["at"] = {12.6: 9.2, 4.4: 3.8, 7.2: 9.6}.get(old, old)    # the arch moved; by the piano; clear of the post
        elif k["wall"] == "dance_back":
            # (the hall's door and the stage fill its west end: the lamp to the front wall's east pier)
            k["wall"], k["at"] = "front", 1.0
        elif k["wall"] == "rooms_front":
            k["at"] = 8.3
        elif k["wall"] == "back":
            k["at"] = 9.6                                                # the kitchen's, past its window
        elif k["wall"] == "office_e":
            pass
    # A bar room's front lamp sits on the pier between the second and third windows; the dance hall's
    # on the pier between its doors; the walk's two outside on the two piers.

    # --- the stage (#902) narrowed to 10 ft, its steps at its west end -------------------------------
    st = spec["stage"]
    st["rect"] = [2.5, 10.9, 5.6, 13.3]
    for s in st["steps"]:
        if s["id"] == "stage":
            s["head"] = [5.622, 11.25]
            s["going"] = 0.25
    st["backdrop"]["width"] = 2.7
    st["_doc"] += " #1644: 10 x 8 ft in the 24 ft hall (its steps at its west end, the hall's door past them)."

    # --- the dressing the spec holds by hand (the stage's batch); S1-S5 are saloon_b_dress.py's -------
    for e in spec["dressing"]["batches"]["stage"]:
        if e["id"].startswith("foot_"):
            i = int(e["id"][-1])
            e["at"][0] = r(2.8 + 0.625 * i)
    # (The rest of the batches: run tools/props/saloon_b_dress.py, whose numbers this session moved.)

    open(SPEC, "w").write(json.dumps(spec, indent="\t", ensure_ascii=False))
    print("saloon B: %.2f m wide; the bar room %s" % (NEW_W, rooms["bar_room"]["rect"]))
    folk()
    valley()
    print("then: python3 tools/props/saloon_b_dress.py")


def valley():
    """valley.json: the lot 7.6-24.0 becomes 7.6-20.34 and the yard (saloon_annex) starts there: no neighbour moves."""
    text = open(VALLEY).read()
    for a, b in [
        ('"x0": 7.6, "x1": 24.0, "kind": "building", "depth": 21.95', '"x0": 7.6, "x1": 20.34, "kind": "building", "depth": 21.95'),
        ("16.46 x 21.95 m (54 x 72 ft; Sean's answer 6: deeper than the old 17.1)",
         "12.80 x 21.95 m (42 x 72 ft; Sean's answer 6: deeper than the old 17.1; #1644, Sean's 1B on #1641: 12 ft narrower, the yard 12 ft wider)"),
        ("the outside stair in the yard to x 25.3", "the outside stair in the yard to x 21.64"),
        ('"span": [5.16, 24.0], "door_x": 8.9', '"span": [5.16, 20.34], "door_x": 8.9'),
        ('"pad": {"y": 0.15, "x": [7.3, 25.6]', '"pad": {"y": 0.15, "x": [7.3, 21.94]'),
        ('"rect": [19.18, 7.92, 24.06, 21.95]', '"rect": [15.52, 7.92, 20.4, 21.95]'),
        ('{"id": "saloon_annex", "name": "Saloon yard and annex (the picture draws the saloon about 27 m long)", "x0": 24.0,',
         '{"id": "saloon_annex", "name": "Saloon yard and annex (the picture draws the saloon about 27 m long)", "x0": 20.34,'),
        # The balcony's viewpoint: 4 m in from its east end, as it was (x 20 is now its end).
        ('"id": "vp_saloon_balcony", "name": "The saloon\'s upstairs balcony", "at": [20, -8.9]',
         '"id": "vp_saloon_balcony", "name": "The saloon\'s upstairs balcony", "at": [16.3, -8.9]'),
    ]:
        if text.count(a) != 1:
            sys.exit("narrow.py: valley.json has no %r" % a[:60])
        text = text.replace(a, b)
    json.loads(text)
    open(VALLEY, "w").write(text)
    # Then re-bake the ground (both hash valley.json): python3 tools/valley/valley_plan.py --bake and
    # godot --headless -s res://tools/textures/valley_ground_map.gd
    # The yard's passage mouth on Main Street moved with its middle (29.2 -> 27.4): No Law's way out.
    edit_text("config/moments/no_law_murder.json", [('"main@29.2"', '"main@27.4"')])
    # The drunk's piece of the walk (east of the door) inside the shorter lot; the room's way to the cards
    # round the new table by its east aisle (valley_folk.json, gameplay's, data only).
    edit_text(FOLK, [
        ('"sarge_walk": {"lot": "saloon", "at": [13.0, -1.0]', '"sarge_walk": {"lot": "saloon", "at": [10.0, -1.0]'),
        ('"links": ["saloonb_bar_front", "saloonb_cards"]', '"links": ["saloonb_bar_front", "saloonb_cards_e"]'),
        ('"local": [7.94, 0.95, 9.0], "links": ["saloonb_cards_e", "saloonb_room"]', '"local": [7.94, 0.95, 9.0], "links": ["saloonb_cards_e"]'),
        # No Law's yard places on the yard's middle (its passage's line), as they were: the yard is 3.66 m wider.
        ('"nolaw_yard_front": {"at": [5.2, 1.6]', '"nolaw_yard_front": {"at": [7.03, 1.6]'),
        ('"nolaw_yard_mid": {"at": [4.9, 8.0]', '"nolaw_yard_mid": {"at": [6.73, 8.0]'),
    ])
    # Main Street's dressing (art's): the saloon's trough and kegs off the shorter walk's ways, and the
    # yard's things kept where they stood (its x0 moved 3.66 m west).
    # The walk's two keg stacks go (the ways to the door, the drunk's spot and the balcony's viewpoint fill
    # the shorter walk; the yard keeps its kegs).
    text = open("config/valley_street.json").read()
    for al in ("9.0", "9.23"):
        m = re.search(r'\n      \{\n        "kit": "beer_keg",\n        "along": %s,\n[^}]*?\},' % re.escape(al), text)
        if not m:
            sys.exit("narrow.py: valley_street.json has no keg stack at %s" % al)
        text = text[:m.start()] + text[m.end():]
    open("config/valley_street.json", "w").write(text)
    edit_text("config/valley_street.json", [
        ('"rail": 7.4,\n        "along": 7.0,', '"rail": 6.9,\n        "along": 5.4,'),
        ('"trough": 2.4,\n        "along": 14.8,', '"trough": 2.4,\n        "along": 11.4,'),
        ('"kit": "spittoon",\n        "along": 11.6,', '"kit": "spittoon",\n        "along": 8.3,'),
        ('"kit": "whiskey_barrel",\n        "along": 1.0,', '"kit": "whiskey_barrel",\n        "along": 3.96,'),
        ('"kit": "beer_keg",\n        "along": 1.3,', '"kit": "beer_keg",\n        "along": 4.26,'),
        ('"wagon": "buckboard",\n        "along": 9.7,', '"wagon": "buckboard",\n        "along": 13.36,'),
    ])


    # The gunfight lab's saloon B arena (gameplay's, data only; #1644 found it red in CI): the room, your
    # two starts (the corner door's inside, No Law's table's south side) and the gang by the maps.
    edit_text("experiments/gunfight_lab/scenarios.json", [
        ('"room_rect": [0.1, 0.1, 16.36, 13.36]', '"room_rect": [0.1, 0.1, 12.7, 13.36]'),
        ('"player": {"at": [14.06, 0.95, 2.4]', '"player": {"at": [10.4, 0.95, 2.4]'),
        ('"door": {"at": [14.06, 0.95, 2.4]', '"door": {"at": [10.4, 0.95, 2.4]'),
        ('"table": {"at": [12.0, 0.95, 5.2]', '"table": {"at": [8.34, 0.95, 5.2]'),
        ('"lyle": {"at": [7.2, 0.95, 6.6]}', '"lyle": {"at": [4.9, 0.95, 9.0]}'),
        ('"kid": {"at": [9.0, 0.95, 12.0]}', '"kid": {"at": [6.29, 0.95, 12.0]}'),
        ('"camera": {"at": [15.6, 3.6, 1.0], "look": [6.0, 1.0, 8.0]}', '"camera": {"at": [11.94, 3.6, 1.0], "look": [4.8, 1.0, 8.0]}'),
    ])


def edit_text(path, pairs):
    text = open(path).read()
    for a, b in pairs:
        if text.count(a) != 1:
            sys.exit("narrow.py: %s has no single %r" % (path, a[:60]))
        text = text.replace(a, b)
    json.loads(text)
    open(path, "w").write(text)


# --- the folk's places in its space (gameplay's files, data only) ----------------------------------------

FOLK_HAND = {
    # The talkers and the saloon woman by the bar's north end, where the open floor went (#1157's second group).
    "room_talk_a": ([2.55, 0.95, 12.35], [3.35, 12.75]),
    "room_talk_b": ([3.35, 0.95, 12.75], [2.55, 12.35]),
    "room_talk_c": ([3.0, 0.95, 11.75], [2.95, 12.55]),
    "room_bar_end": ([3.95, 0.95, 11.55], [3.2, 10.6]),
    "band_fiddle": ([10.95, 0.95, 12.0], [6.0, 8.0]),
    "saloonb_room": ([4.05, 0.95, 5.4], None),
    "saloonb_cards_e": ([7.9, 0.95, 6.2], None),   # clear of the west girder's post at (7.31, 5.49)     # by the bar, on the cross aisle between the card tables' rows
    "saloonb_piano": ([8.0, 0.95, 11.6], None),     # between the well's tables and the arch, before the piano
    "saloonb_stage_mid": ([4.0, 5.67, 11.6], None),  # on the stage, which keeps its east end
}


def _fmt(v):
    return "[" + ", ".join(repr(round(float(x), 3)) for x in v) + "]"


def _sub(text, name, field, new, multiline=False):
    """In `text`, the first `"field": [...]` after `"name": {` set to `new` (the file's own layout kept)."""
    import re
    pat = re.compile(r'("%s": \{[^\n]*?"%s": )\[[^\]]*\]' % (re.escape(name), field)) if not multiline else \
        re.compile(r'("%s": \{\s*"%s": )\[[^\]]*\]' % (re.escape(name), field), re.S)
    out, n = pat.subn(lambda m: m.group(1) + _fmt(new), text, count=1)
    if n != 1:
        sys.exit("narrow.py: %s's %s not found" % (name, field))
    return out


def folk():
    """valley_folk.json, band.json, no_law_murder.json (gameplay's: data only, edited in place)."""
    text = open(FOLK).read()
    d = json.loads(text)
    text = text.replace('"hall_table": [13.1, 7.3]', '"hall_table": [9.44, 7.3]')
    for block in ("places", "spots"):
        for name, p in d[block].items():
            if not isinstance(p, dict) or p.get("hall") != "saloon" or "local" not in p:
                continue
            loc = p["local"]
            if name in FOLK_HAND:
                new, faces = FOLK_HAND[name]
            elif loc[0] > 16.0:
                new, faces = [r(loc[0] - CUT)] + loc[1:], None
            elif loc[0] > 0.0:
                new = pt(loc, loc[1] > 3.0, 2)
                faces = pt(p["faces"], loc[1] > 3.0) if "faces" in p else None
            else:
                continue
            if new != loc:
                text = _sub(text, name, "local", new)
            if faces is not None and faces != p.get("faces"):
                text = _sub(text, name, "faces", faces)
    text = text.replace('"hall_rect": {"hall": "saloon", "rect": [0.1, 0.1, 16.36, 13.36]',
                        '"hall_rect": {"hall": "saloon", "rect": [0.1, 0.1, %g, 13.36]' % r(NEW_W - 0.1))
    text = text.replace("before the piano corner (the upright at [12.4, 12.98])", "before the piano corner (the upright at [9.8, 12.98]; #1644)")
    json.loads(text)
    open(FOLK, "w").write(text)

    text = open(BAND).read()
    text = _sub(text, "fiddle", "local", [10.95, 0.95, 12.0])                 # the ordinary night's, by the piano
    text = _sub(text, "bones", "local", [5.25, 5.67, 13.0], multiline=True)     # Payday's on the 10 ft stage
    text = _sub(text, "tambourine", "local", [4.6, 5.67, 12.05], multiline=True)
    json.loads(text)
    open(BAND, "w").write(text)

    text = open(MURDER).read()
    text = text.replace('"n": [[11.3, 5.9], [11.6, 9.0]]', '"n": [[7.64, 5.9], [7.94, 9.0]]')
    json.loads(text)
    open(MURDER, "w").write(text)


if __name__ == "__main__":
    main()
