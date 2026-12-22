#!/usr/bin/env python3
"""The bank's three layouts (#2187) as building specs: writes layout_a.json, layout_b.json and layout_c.json here.
Never hand-edit those; change this and run it:

    python3 experiments/building_lab/bank/make_spec.py

Space (FORMAT.md, as the jail's): a south-side lot, facing 0, so x runs EAST from the west front corner (world x 42.0),
z runs south from the front wall's outer face (world z 10.05), y up from the ground at the walk's street edge by the door
(world -0.526, the bake at x 47, z 7.65). Every outer wall's line is its OUTER face.

Sizes: 33 x 46 ft (10.0 x 14.0 m), the lot's; the floor 1.2 m up, valley.json's walk. Brick walls 13 in (a brick and a
half; the 1883 Silverton sheet marks its bank's walls 12 in), rubble 18 in at the back, the vault's 3 ft (Lake City's
bank, 1877). README.md has the sources."""
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))
W, D = 10.0, 14.0
FLOOR = 1.2
BT = 0.022                      # floor boards
J = 0.235                       # 2x10 joists
RJ = 0.286                      # 3x12 roof and upper joists
BR = 0.33                       # 13 in brick
UJ = 0.337                      # 3x14, the upper floor over the banking room
RB = 0.46                       # 18 in rubble
SET = 0.12                      # a set-off or a ledge
JB = round(FLOOR - BT - J, 3)   # the ground joists' underside
GB = round(JB - 0.2, 3)         # the girders'
DEEP = -9


def r3(v):
    return round(v, 3)


def win(at, w, h, sill, lights=2, bars=False, level="ground", **k):
    return dict({"type": "window", "level": level, "at": r3(at), "width": w, "height": h, "sill": sill, "lights": lights,
                 "bars": bars}, **k)


def door(at, w=0.91, h=2.13, level="ground", **k):
    return dict({"type": "door", "level": level, "at": r3(at), "width": w, "height": h, "leaf": "inward"}, **k)


def shell(front, west, east, back, ceil, top, steps, two=None, pocket=0.0):
    """The four outer walls. `ceil` is the roof joists' underside; the front's ledge `pocket` lower, for a beam's end. `two`: the upper floor joists' underside (layout C)."""
    def prof(t, bears_floor, drop=0.0):
        p = [[DEEP, -(t + SET), 0], [JB if bears_floor else GB, -t, 0]]
        if two:
            # The first storey a brick thicker; its top the ledge the upper floor's joists sit on.
            p = [[DEEP, -(t + SET + 0.1), 0], [JB if bears_floor else GB, -(t + 0.1), 0], [two, -t, 0]]
        p.append([r3(ceil - drop), -(t - SET), 0])
        return p
    ft = BR + (0.1 if two else 0)
    bt = RB + (0.1 if two else 0)
    return [
        {"id": "front", "line": [[0, 0], [W, 0]], "out": "-z", "stone": True, "face": "brick", "top": top, "profile": prof(BR, False, pocket),
         "ends": [None, None], "openings": front, "parapet_steps": steps},
        {"id": "west", "line": [[0, ft], [0, D - bt]], "out": "-x", "stone": True, "face": "brick", "top": top, "profile": prof(BR, True),
         "ends": ["front", "back"], "openings": west},
        {"id": "east", "line": [[W, ft], [W, D - bt]], "out": "+x", "stone": True, "face": "brick", "top": top, "profile": prof(BR, True),
         "ends": ["front", "back"], "openings": east},
        {"id": "back", "line": [[0, D], [W, D]], "out": "+z", "stone": True, "face": "rubble", "top": r3(top - 0.35), "profile": prof(RB, False),
         "ends": [None, None], "openings": back},
    ]


def brick_wall(id_, a, b, out, t, top, ends, openings=(), profile=None, **k):
    return dict({"id": id_, "line": [a, b], "out": out, "partition": True, "stone": True, "face": "brick", "level": "ground", "bearing": True,
                 "thick": t, "top": r3(top), "profile": profile or [[DEEP, -t, 0]], "ends": list(ends), "openings": list(openings)}, **k)


def studs(id_, a, b, openings, level="ground", gap=0.15, doc=""):
    return {"_doc": doc, "id": id_, "line": [a, b], "partition": True, "level": level, "bearing": False, "gap": gap,
            "inside": [{"side": "-", "finish": "boards"}, {"side": "+", "finish": "boards"}], "openings": list(openings)}


def floor(id_, rect, girders=(), joists="x", level="ground", **k):
    return dict({"id": id_, "level": level, "rect": [r3(v) for v in rect], "joists": joists, "girders": list(girders), "look": "wood:int_floor"}, **k)


def lamp(room, wall, at, height=1.6, side=None, level="ground", **k):
    d = {"room": room, "kit": "reflector_lamp", "wall": wall, "level": level, "at": at, "height": height, "energy": 1.2, "lit": [16, 20]}
    if side:
        d["side"] = side
    d.update(k)
    return d


def use(id_, what, who, x, z, look, y=FLOOR):
    return {"id": id_, "use": what, "who": who, "at": [x, y, z], "look": look}


def kit(name, x, z, facing=0.0, level="ground"):
    return {"kit": name, "at": [x, z], "facing": facing, "level": level}


def stand_in(id_, rect, h, wood="dark_trim", level="ground"):
    """A new prop's size as a plain box (the plan's set list has the prop)."""
    return {"id": id_, "rect": [r3(v) for v in rect], "h": h, "wood": wood, "level": level}


def base(letter, name, idea, plate, roof, upper=None):
    sp = {
        "_doc": "The bank, layout %s: %s (#2187; written by make_spec.py, never by hand). A lab layout for Sean's pick, not the game's: "
                "bank_building.gd builds what the stone builder can't yet (README, 'What the builder needs')." % (letter, name),
        "format": 1, "id": "bank_%s" % letter.lower(), "name": name, "idea": idea,
        "use": {"years": 3, "clean": 0.8, "_doc": "swept every morning before the doors open"},
        "identity": {"owner": "the Bank of Salt Creek (the name, and the Baron's two-thirds of it, are proposed: CANON's Person OK list, #1438)",
                     "trade": "the mines' payroll, the Baron's money, notes on the creek's ground",
                     "means": "the best brick in town, so the money looks safe", "age": "three years", "repair": "sound: the back wall cheaper than the front"},
        "lot": {"valley_lot": "bank", "side": "south", "at": [42.0, -0.526, 10.05], "facing": 0, "width": W, "depth": D,
                "yard": [0.0, 0.0, W, 38.1], "yard_name": "BANK YARD", "footprint": [[0, 0, W, D]], "walk": False, "walk_x": [0, W], "walk_h": FLOOR,
                "ground": {"_doc": "the bake (2026-12-22): corners -0.048, -0.109, -0.496, -0.557; the lane's edge -1.27, -1.33", "plane": [-0.048, -0.0061, -0.032]}},
        "levels": {"ground": {"top": FLOOR}, "upper": {"top": upper or roof}, "plate": plate, "false_front": 0.0, "roof_pitch": 0.0},
        "frame": {
            "stone_wall": {"masonry": "fired_brick", "wood": "stone", "thick": BR, "course": 0.6, "piece": 1.5, "footing_below": 0.9,
                           "lintel": {"height": 0.3, "bear": 0.25}, "sill": {"height": 0.12, "proj": 0.05}, "coping": {"height": 0.12, "proj": 0.1},
                           "dress": {"lintel": 0.03, "coping_len": [0.8, 1.4], "coping_jitter": 0.002}},
            "pier": {"size": 0.4, "wood": "stone"},
            "girder": {"section": [0.15, 0.2], "wood": "framing", "pier_every": 1.83},
            "joist": {"section": [0.05, J], "spacing": 0.406, "wood": "framing"},
            "roof_joist": {"section": [0.075, RJ], "spacing": 0.406, "wood": "framing"},
            "close_joist": {"section": [0.05, J], "spacing": 0.33, "wood": "framing"},
            "floor_board": {"width": 0.14, "thick": BT, "wood": "floor"},
            "stud": {"section": [0.05, 0.1], "spacing": 0.406, "wood": "framing"},
            "plate": {"height": 0.1}, "ribbon": {"section": [0.025, 0.15]}, "header": {"height": 0.15},
            "roof_board": {"width": 0.14, "thick": 0.025, "wood": "framing"},
            "post": {"section": [0.2, 0.2], "wood": "framing"}, "beam": {"section": [0.25, 0.3], "wood": "framing"},
            "tin": {"thick": 0.003, "sheet": [1.32, 2.44], "wood": "iron"},
            "truss": {"tie": [0.05, 0.14], "principal": [0, 0], "queen": [0, 0], "purlin": [0, 0], "rafter": [0.05, 0.14], "rafter_spacing": 0.61,
                      "at": [0, D], "purlins": []},
        },
        "girders": {"x": []},
        "front": {"sign_text": "BANK"},
        "inside_finish": {"boards": "judged", "skirting": 0.2},
        "light": {"fill": [0.62, 0.6, 0.57], "window_day": 7.0, "day_fill": 0.1},
        "fixtures": [], "furniture": [],
        "materials": {"wear": {"use": 0.4, "dings": 0.0}, "finishes": {
            "doors": {"use": {"entry": "fine_walnut_tg", "age": "few", "role": "wall"}},
            "floor": {"use": {"entry": "floor_fir_worn", "age": "few", "role": "floor"}},
            "framing": {"use": {"entry": "rough_pine_batten", "age": "few", "role": "wall"}},
            "trim": {"use": {"entry": "painted_green_trim", "age": "few"}},
            "inside": {"use": {"entry": "painted_pale_tg", "age": "few"}}},
            "surfaces": [["/casing", "trim"], ["/skirt", "trim"], ["/window_", "trim"], ["/m/board/", "inside"], ["/p/board/", "inside"], ["/door_", "doors"],
                         ["floor/roof", "framing"], ["floor/", "floor"]],
            "floor": "wood:int_floor", "wall_boards": "int_boards", "woodwork": "wood:int_timber", "timber": "wood:int_timber",
            "trim_outside": "painted_green", "roof": "weathered_pine", "stone": {"want": {"entry": "rubble_stone", "age": "few"}, "inside_age": "few", "trial": True}},
        "sources": ["README.md, 'What the period says'"],
    }
    return sp


def steps(door_x, width, back_x, back_w=1.2):
    """The granite walk (2.4 m, valley.json) in three stones with six risers at the door; the back door's stoop and steps."""
    a, b = door_x - width / 2, door_x + width / 2
    out = [{"id": "front", "head": [r3(a), -2.4], "dir": "+z", "width": width, "from": 0.0, "to": "ground", "risers": 6, "going": 0.3, "wood": "stone",
            "stoop": [r3(a), -2.4, r3(b), 0.0]}]
    if a > 0.3:
        out.append({"id": "walk_w", "head": [0, -2.4], "dir": "+z", "width": 1.0, "from": 0.0, "to": "ground", "risers": 1, "going": 0.3, "wood": "stone", "stoop": [0.0, -2.4, r3(a), 0.0]})
    if b < W - 0.3:
        out.append({"id": "walk_e", "head": [0, -2.4], "dir": "+z", "width": 1.0, "from": 0.0, "to": "ground", "risers": 1, "going": 0.3, "wood": "stone", "stoop": [r3(b), -2.4, W, 0.0]})
    out.append({"_doc": "the back door: a stoop and eight risers down to the yard, the ground 0.52 m under the street edge's", "id": "yard",
                "head": [r3(back_x - back_w / 2), r3(D + 1.2)], "dir": "-z", "width": back_w, "from": -0.54, "to": "ground", "risers": 9, "going": 0.26, "wood": "stone",
                "stoop": [r3(back_x - back_w / 2), D, r3(back_x + back_w / 2), r3(D + 1.2)]})
    return out


def one_storey(letter, name, idea):
    roof = 5.8                                   # the tin's boards; 14 ft clear under the joists
    ceil = r3(roof - BT - RJ)
    sp = base(letter, name, idea, ceil, roof)
    sp["levels"]["ceiling"] = ceil
    return sp, ceil, 6.75


# (In A and C the wickets stand clear of the line from the street door to the vault's: their boards would hide it.)
# --- A: the glass front ------------------------------------------------------------------------------------------------
def layout_a():
    sp, ceil, top = one_storey("A", "The glass front", "One storey. The vault's door faces the street door down the room: the town watches its own money.")
    sx = 6.2                                     # the spine wall's west face
    big = dict(w=1.5, h=2.5, sill=0.6, lights=2)
    sp["walls"] = shell(
        [door(4.1, 1.5, 3.1, transom=0.65, double=True), win(1.75, **big), win(8.1, **big)],
        [win(6.7 - BR, 0.9, 1.5, 1.9, bars=True)],
        [win(6.5 - BR, 1.0, 2.1, 0.8, bars=True), win(11.2 - BR, 1.0, 2.1, 0.8, bars=True)],
        [door(5.45, 0.95, 2.13, strapped=True), win(8.1, 0.9, 1.5, 1.4, bars=True)], ceil, top, [[0, 0.7, 7.05], [2.6, 5.6, 7.55], [9.3, W, 7.05]], pocket=0.3)
    sp["walls"] += [
        brick_wall("pier", [sx, 4.2], [sx, 4.55], "-x", BR, ceil - 0.3, [None, None], profile=[[DEEP, -(BR + 0.1), 0.1], [JB, -BR, 0]]),
        brick_wall("spine", [sx, 4.55], [sx, D - RB], "-x", BR, ceil, [None, "back"], [door(6.6 - 4.55), door(12.4 - 4.55)],
                   [[DEEP, -(BR + 0.1), 0.1], [JB, -BR, 0]]),
        studs("office_front", [sx + BR, 4.25], [W - BR, 4.25], [door(0.75), win(2.2, 1.1, 1.1, 1.05)], doc="the cashier's glazed front: he sees the street door from his desk"),
        studs("office_back", [sx + BR, 8.9], [W - BR, 8.9], [door(0.75)], doc="the cashier's office | the directors' room"),
        brick_wall("vault_n", [BR, 9.3], [4.7, 9.3], "-z", 0.9, 3.7, ["west", None], [door(3.25 - BR, 0.95, 2.05, kind="vault")]),
        brick_wall("vault_e", [4.7, 10.2], [4.7, D - RB], "+x", 0.9, 3.7, [None, "back"], profile=[[DEEP, -0.9, 0.1], [JB, -0.9, 0]]),
        brick_wall("vault_w", [BR, 10.2], [BR, D - RB], "-x", 0.57, 3.7, [None, "back"], profile=[[DEEP, -0.57, -SET], [JB, -0.57, 0]]),
        brick_wall("vault_s", [0.9, D - RB], [3.8, D - RB], "+z", 0.45, 3.7, [None, None], profile=[[DEEP, -0.45, -SET], [GB, -0.45, 0]]),
    ]
    sp["floors"] = [
        floor("lobby", [BR, BR, W - BR, 4.2], [3.3, sx + 0.165]), floor("counting", [BR, 4.2, sx, 9.3], [3.3]),
        floor("offices", [sx + BR, 4.2, W - BR, D - RB]), floor("passage", [4.7, 9.3, sx, D - RB]),
        {"id": "vault", "level": "ground", "rect": [0.9, 10.2, 3.8, r3(D - RB - 0.45)], "kind": "flags", "flag": 0.7},
        floor("roof", [0.23, 0.23, W - 0.23, D - 0.36], [sx + 0.165], level="upper", joist="roof_joist"),
    ]
    sp["bank"] = {
        "beams": [{"id": "lobby", "a": [sx + 0.165, 0.23], "b": [sx + 0.165, 4.54], "top": ceil}],
        "vault_roof": {"rect": [0.36, 9.33, 4.67, r3(D - RB - 0.03)], "from": 3.7, "thick": 0.46},
        "counters": [{"id": "counter", "line": [[BR, 4.35], [5.2, 4.35]], "wickets": [1.83, 4.26]}, {"id": "gate", "line": [[5.2, 4.35], [sx, 4.35]], "gate": True}],
        "vault_door": {"at": [3.25, 9.3], "face": "-z"}, "door_x": 4.1,
    }
    sp["stairs"] = steps(4.1, 3.0, 5.45)
    sp["rooms"] = [
        {"id": "lobby", "level": "ground", "rect": [BR, BR, W - BR, 4.3], "use": "the public's side: the counter's two wickets, a writing shelf, the bench, the stove"},
        {"id": "counting", "level": "ground", "rect": [BR, 4.4, sx, 9.3], "use": "the counting room: the teller's cage, the bookkeeper's high desk under the west window, the vault's door at its end"},
        {"id": "vault", "level": "ground", "rect": [0.9, 10.2, 3.8, 13.09], "use": "the walk-in vault: 3 ft of brick, a safe inside it, the payroll on its shelves"},
        {"id": "cashier", "level": "ground", "rect": [sx + BR, 4.3, W - BR, 8.85], "use": "the cashier's office: his desk facing the glazed front, notes and mortgages"},
        {"id": "directors", "level": "ground", "rect": [sx + BR, 8.95, W - BR, D - RB], "use": "the directors' room: a table for six, where the Baron signs"},
        {"id": "passage", "level": "ground", "rect": [4.7, 9.3, sx, D - RB], "use": "the back way: coal, the wash-stand, the barred door to the yard"}]
    sp["use_points"] = [
        use("teller_1", "work", "teller", 2.16, 5.1, [2.16, 3.0]), use("teller_2", "work", "teller", 4.59, 5.1, [4.59, 3.0]), use("customer_1", "wait", "townsman", 2.16, 3.5, [2.16, 5.0]),
        use("customer_2", "wait", "townsman", 4.59, 3.5, [4.59, 5.0]), use("books", "work", "bookkeeper", 1.4, 7.0, [0.4, 7.0]), use("cashier_desk", "work", "cashier", 8.4, 6.4, [8.4, 4.4]),
        use("directors_1", "sit", "the Baron", 8.1, 10.4, [8.1, 11.6]), use("vault_in", "work", "cashier", 2.4, 11.4, [2.4, 12.8]), use("back_door", "stand", "porter", 5.45, 11.5, [5.45, 13.4])]
    sp["lamps"] = {"kit": [
        lamp("lobby", "west", 2.0), lamp("lobby", "east", 2.6), lamp("counting", "west", 7.9, shadows=True, _doc="the vault's lamp: beside its door, burning all night so the street sees it", lit=[16, 7]),
        lamp("cashier", "east", 7.4), lamp("directors", "east", 9.4), lamp("passage", "spine", 6.7, side="-")]}
    sp["views"] = {"sight": [4.1, 1.65, -6.0]}
    sp["furniture"] = [kit("box_stove", 9.0, 3.5), kit("wall_bench", 9.4, 1.5, 270), kit("spittoon", 6.7, 3.0), kit("roll_top_desk", 9.2, 5.0, 270), kit("chair", 8.45, 5.0, 90),
                       kit("bookcase", 8.7, 8.65, 180), kit("table", 8.1, 11.6), kit("chair", 8.1, 12.4, 180), kit("chair", 7.2, 11.6, 90), kit("chair", 9.0, 11.6, 270)]
    sp["bank"]["stand_ins"] = [stand_in("writing_shelf", [0.34, 1.0, 0.72, 2.4], 1.1), stand_in("books_desk", [0.36, 5.8, 1.02, 7.6], 1.2), stand_in("safe", [1.3, 12.3, 2.24, 13.05], 1.85),
                                stand_in("press_stand", [5.45, 7.5, 6.1, 8.2], 0.95)]
    return sp


# --- B: the vault below ------------------------------------------------------------------------------------------------
def layout_b():
    sp, ceil, top = one_storey("B", "The vault below", "One storey over a vault cellar. A long counter; the way to the money is behind the cage and down a stair.")
    cx = 5.6                                     # the counter's line
    bx = 6.1                                     # the beam's and its columns', at the counter's front
    zc = 9.05                                    # the cross wall's front face
    sx = 6.0                                     # the back spine's west face
    CF = -1.6
    sp["frame"]["stone_wall"]["footing_below"] = 1.45
    big = dict(w=1.5, h=2.5, sill=0.6, lights=2)
    sp["walls"] = shell(
        [door(7.9, 1.2, 3.1, transom=0.65), win(1.7, **big), win(4.3, **big)],
        [win(3.6 - BR, 0.9, 1.5, 1.9, bars=True), win(6.8 - BR, 0.9, 1.5, 1.9, bars=True)],
        [win(5.0 - BR, 1.0, 2.1, 0.8, bars=True), win(11.4 - BR, 1.0, 2.1, 0.8, bars=True)],
        [door(4.9, 0.95, 2.13, strapped=True), win(8.1, 0.9, 1.5, 1.4, bars=True)], ceil, top, [[0, 0.7, 7.05], [3.5, 6.5, 7.55], [9.3, W, 7.05]], pocket=0.3)
    sp["walls"] += [
        brick_wall("cross", [BR, zc], [W - BR, zc], "-z", BR, ceil, ["west", "east"], [door(1.0 - BR, 0.85), door(4.9 - BR), door(7.2 - BR)],
                   [[DEEP, -(BR + 0.1), 0.1], [GB, -BR, 0], [r3(ceil - 0.3), -BR, -SET]]),
        brick_wall("spine", [sx, zc + BR], [sx, D - RB], "-x", BR, ceil, ["cross", "back"], [], [[DEEP, -(BR + 0.1), 0.2], [0.6, -(BR + 0.1), 0.1], [JB, -BR, 0]]),
        brick_wall("well", [1.55, zc + BR], [1.55, D - RB], "-x", 0.3, FLOOR, ["cross", "back"], [dict(door(3.62, 0.8, 2.0), level="cellar")],
                   [[DEEP, -0.3, 0], [JB, -0.2, -0.1]]),
        studs("well_up", [1.7, zc + BR], [1.7, D - RB], [], doc="the stair down | the clerks' room"),
        brick_wall("vault_w", [3.0, zc + BR], [3.0, D - RB], "-x", 0.6, 0.6, ["cross", "back"], [dict(door(2.1, 0.95, 2.0, kind="vault"), level="cellar")]),
    ]
    sp["levels"]["cellar"] = {"floor": CF, "top": r3(CF + 0.08)}
    sp["floors"] = [
        floor("front", [BR, BR, W - BR, zc], [3.3, bx]), floor("landing", [BR + 0.02, zc + BR, 1.64, 10.1]),
        floor("over_vault", [1.76, zc + BR, sx, D - RB], joist="close_joist"), floor("office", [sx + BR, zc + BR, W - BR, D - RB]),
        floor("roof_front", [0.23, 0.23, W - 0.23, zc + 0.165], [bx], level="upper", joist="roof_joist"),
        floor("roof_back", [0.23, zc + 0.165, W - 0.23, D - 0.36], [sx + 0.165], level="upper", joist="roof_joist"),
    ]
    sp["bank"] = {
        "beams": [{"id": "counter", "a": [bx, 0.23], "b": [bx, zc + 0.11], "top": ceil, "posts": [3.4, 6.3]}],
        "vault_roof": {"rect": [3.03, zc + BR + 0.12, sx - 0.02, r3(D - RB - 0.12)], "from": 0.6, "thick": 0.25},
        "cellar_flags": {"rect": [0.45, zc + BR + 0.1, sx, D - RB - 0.12], "top": CF},
        "counters": [{"id": "counter", "line": [[cx, BR], [cx, 7.7]], "wickets": [2.67, 4.37, 5.97]}, {"id": "gate", "line": [[cx, 7.7], [cx, zc]], "gate": True}],
        "vault_door": {"at": [3.0, 11.48], "face": "-x", "y": CF}, "door_x": 7.9,
        "cellar_stair": {"head": [0.5, 10.1], "dir": "-z", "width": 0.95, "risers": 14, "going": 0.18}}
    sp["cellar"] = {"rect": [BR, zc + BR, sx, D - RB], "floor": CF, "stair": {"head": [0.5, 10.1], "dir": "-z", "width": 0.95, "risers": 14, "going": 0.18, "rail": "none"},
                    "_doc": "valley.json has it at world x 44-50, 7-13 m back, 2.5 m under the floor; here x 42.3-48.0, 9.4-13.5 m back, 2.8 m under: the ground floor's cross wall and spine run down as its walls"}
    sp["stairs"] = steps(7.9, 2.4, 4.9)
    sp["rooms"] = [
        {"id": "lobby", "level": "ground", "rect": [cx + 0.35, BR, W - BR, zc], "use": "the public's side: a long aisle past three wickets, the bench along the east wall, the stove"},
        {"id": "counting", "level": "ground", "rect": [BR, BR, cx - 0.35, zc], "use": "the counting room in the front windows: the long counter's back, the day safe on show, the bookkeeper's desk"},
        {"id": "well", "level": "ground", "rect": [BR, zc + BR, 1.55, D - RB], "use": "the stair down to the vault, behind its own door"},
        {"id": "back_room", "level": "ground", "rect": [1.76, zc + BR, sx, D - RB], "use": "the clerks' room: coats, the wash-stand, coal, the barred door to the yard"},
        {"id": "cashier", "level": "ground", "rect": [sx + BR, zc + BR, W - BR, D - RB], "use": "the cashier's office at the aisle's end: the door every borrower walks to"},
        {"id": "ante", "level": "cellar", "rect": [1.85, zc + BR, 3.0, D - RB], "use": "the lamp-lit space before the vault's door"},
        {"id": "vault", "level": "cellar", "rect": [3.6, zc + BR, sx, D - RB], "use": "the vault: the payroll and the Baron's boxes; its south wall is the building's back wall"}]
    sp["use_points"] = [
        use("teller_1", "work", "teller", 4.8, 3.0, [7.0, 3.0]), use("teller_2", "work", "teller", 4.8, 4.7, [7.0, 4.7]), use("customer_1", "wait", "townsman", 6.7, 3.0, [5.0, 3.0]),
        use("customer_2", "wait", "townsman", 6.7, 4.7, [5.0, 4.7]), use("books", "work", "bookkeeper", 1.4, 6.8, [0.4, 6.8]), use("cashier_desk", "work", "cashier", 7.5, 11.0, [9.0, 11.0]),
        use("clerks", "stand", "clerk", 3.8, 11.4, [4.9, 13.4]), use("well", "stand", "cashier", 1.0, 9.76, [1.0, 11.0]),
        use("ante", "stand", "cashier", 2.4, 11.9, [3.2, 11.48], CF + 0.08), use("vault_in", "work", "cashier", 4.7, 11.4, [5.8, 11.4], CF + 0.08)]
    sp["lamps"] = {"kit": [
        lamp("lobby", "east", 2.2), lamp("lobby", "east", 7.0), lamp("counting", "west", 1.8), lamp("counting", "west", 5.0, shadows=True, lit=[16, 7], _doc="over the day safe, all night"),
        lamp("cashier", "east", 9.6), lamp("back_room", "spine", 1.0, side="-")]}
    sp["views"] = {"sight": [7.9, 1.65, -6.0]}
    sp["furniture"] = [kit("box_stove", 9.0, 4.4), kit("wall_bench", 9.4, 2.4, 270), kit("spittoon", 9.2, 1.0), kit("roll_top_desk", 9.2, 11.0, 270), kit("chair", 8.45, 11.0, 90),
                       kit("bookcase", 6.6, 12.6, 90), kit("washstand", 5.6, 11.0, 270)]
    sp["bank"]["stand_ins"] = [stand_in("writing_shelf", [9.28, 5.6, 9.66, 7.4], 1.1), stand_in("books_desk", [0.36, 5.8, 1.02, 7.6], 1.2), stand_in("safe", [0.5, 1.9, 1.24, 2.84], 1.85),
                                stand_in("press_stand", [0.4, 4.4, 1.0, 5.1], 0.95)]
    return sp


# --- C: the cashier over it --------------------------------------------------------------------------------------------
def layout_c():
    up, roof = 5.35, 8.75
    two = r3(up - BT - UJ)
    ceil = r3(roof - BT - RJ)
    sp = base("C", "The cashier over it", "Two storeys, as most Colorado banks of the time were: a stair with its own street door, the cashier's rooms over the vault.",
              ceil, roof, up)
    sp["levels"]["roof"] = {"top": roof}
    sp["levels"]["ceiling"] = two
    sp["frame"]["flat_roof"] = {"board_kind": "board"}
    sp["frame"]["upper_joist"] = {"section": [0.075, UJ], "spacing": 0.305, "wood": "framing"}
    t1 = BR + 0.1                                # the first storey's brick
    b1 = RB + 0.1
    sx = 7.6                                     # the stair hall wall's west face
    big = dict(w=1.45, h=2.35, sill=0.6, lights=2)
    upw = dict(w=0.95, h=1.95, sill=0.65, lights=2, level="upper")
    sp["walls"] = shell(
        [door(4.0, 1.4, 2.95, transom=0.6, double=True), door(8.75, 0.95, 2.95, transom=0.6), win(1.75, **big), win(6.2, **big),
         win(1.75, **upw), win(4.0, **upw), win(6.2, **upw), win(8.75, **upw)],
        [win(6.5 - t1, 0.9, 1.4, 1.8, bars=True), win(3.0 - t1, **upw), win(7.2 - t1, **upw), win(11.5 - t1, **upw)],
        [win(8.0 - t1, 0.8, 1.5, 1.3, bars=True), win(11.5 - t1, **upw)],
        [door(6.0, 0.95, 2.13, strapped=True), win(8.75, 0.8, 1.5, 1.3, bars=True), win(2.4, **upw), win(5.8, **upw)], ceil, 9.75, [[0, 0.7, 10.05], [3.3, 6.7, 10.45], [9.3, W, 10.05]], two)
    sp["walls"] += [
        brick_wall("hall", [sx, t1], [sx, D - b1], "-x", BR, ceil, ["front", "back"],
                   [door(10.3 - t1), door(12.2 - t1, level="upper"), door(7.6 - t1, level="upper")],
                   [[DEEP, -(BR + 0.1), 0.1], [JB, -BR, 0], [two, -(BR - 0.1), 0], [up, -(BR - 0.1), 0]]),
        brick_wall("vault_n", [t1, 9.4], [4.8, 9.4], "-z", 0.9, 3.7, ["west", None], [door(3.4 - t1, 0.95, 2.05, kind="vault")]),
        brick_wall("vault_e", [4.8, 10.3], [4.8, D - b1], "+x", 0.9, 3.7, [None, "back"], profile=[[DEEP, -0.9, 0.1], [JB, -0.9, 0]]),
        brick_wall("vault_w", [t1, 10.3], [t1, D - b1], "-x", 0.47, 3.7, [None, "back"], profile=[[DEEP, -0.47, -SET], [JB, -0.47, 0]]),
        brick_wall("vault_s", [0.9, D - b1], [3.9, D - b1], "+z", 0.35, 3.7, [None, None], profile=[[DEEP, -0.35, -SET], [GB, -0.35, 0]]),
        studs("back_office", [4.8, 9.35], [sx, 9.35], [door(1.5)], doc="the counting room | the cashier's office"),
        studs("up_front", [BR, 5.0], [sx, 5.0], [door(6.4, level="upper")], level="upper", doc="the directors' room | the sitting room"),
        studs("up_back", [BR, 9.6], [sx, 9.6], [door(3.6, level="upper")], level="upper", doc="the sitting room | the bedroom"),
    ]
    sp["floors"] = [
        floor("bank", [t1, t1, sx, 9.4], [2.9, 5.2]), floor("office", [4.8, 9.4, sx, D - b1]), floor("hall", [sx + BR, t1, W - t1, D - b1]),
        {"id": "vault", "level": "ground", "rect": [0.9, 10.3, 3.9, r3(D - b1 - 0.35)], "kind": "flags", "flag": 0.7},
        floor("upper", [BR + 0.01, BR + 0.01, sx + 0.1, D - RB - 0.01], level="upper", joist="upper_joist"),
        floor("upper_hall", [sx + BR - 0.1, 6.71, W - BR - 0.01, D - RB - 0.01], level="upper", joist="upper_joist"),
        floor("roof", [0.23, 0.23, W - 0.23, D - 0.36], [sx + 0.115], level="roof", joist="roof_joist")]
    sp["bank"] = {
        "vault_roof": {"rect": [0.46, 9.43, 4.77, r3(D - b1 - 0.03)], "from": 3.7, "thick": 0.46},
        "counters": [{"id": "counter", "line": [[t1, 4.35], [6.3, 4.35]], "wickets": [1.76, 4.11]}, {"id": "gate", "line": [[6.3, 4.35], [sx, 4.35]], "gate": True}],
        "vault_door": {"at": [3.4, 9.4], "face": "-z"}, "door_x": 4.0}
    sp["stairs"] = steps(4.0, 2.8, 6.0) + [{"id": "up", "head": [sx + BR + 0.05, 6.75], "dir": "+z", "width": 1.45, "from": "ground", "to": "upper", "risers": 21, "going": 0.245,
                                            "rail": "none", "wood": "framing", "look": "wood:int_timber",
                                            "posts": [[8.03, 3.6], [9.38, 3.6], [8.03, 5.1], [9.38, 5.1], [8.03, 6.66], [9.38, 6.66]]}]
    sp["rooms"] = [
        {"id": "lobby", "level": "ground", "rect": [t1, t1, sx, 4.3], "use": "the public's side: two wickets, the writing shelf, the bench, the stove"},
        {"id": "counting", "level": "ground", "rect": [t1, 4.4, sx, 9.3], "use": "the counting room: the cage, the bookkeeper's desk, the vault's door at its end"},
        {"id": "vault", "level": "ground", "rect": [0.9, 10.3, 3.9, 13.09], "use": "the walk-in vault: 3 ft of brick, the bedroom floor over it"},
        {"id": "cashier", "level": "ground", "rect": [4.8, 9.4, sx, D - b1], "use": "the cashier's office, on the way to the yard door"},
        {"id": "stair_hall", "level": "ground", "rect": [sx + BR, t1, W - t1, D - b1], "use": "the stair with its own street door; behind it the coal and the way through to the cashier"},
        {"id": "directors", "level": "upper", "rect": [BR, BR, sx, 4.95], "use": "the directors' room over the street: the Baron's window"},
        {"id": "sitting", "level": "upper", "rect": [BR, 5.05, sx, 9.55], "use": "the cashier's sitting room"},
        {"id": "bedroom", "level": "upper", "rect": [BR, 9.65, sx, D - RB], "use": "the cashier's bedroom, over the vault: he hears it"},
        {"id": "upper_hall", "level": "upper", "rect": [sx + BR, 6.75, W - BR, D - RB], "use": "the head of the stair"}]
    sp["use_points"] = [
        use("teller_1", "work", "teller", 2.19, 5.1, [2.19, 3.0]), use("teller_2", "work", "teller", 4.54, 5.1, [4.54, 3.0]), use("customer_1", "wait", "townsman", 2.19, 3.5, [2.19, 5.0]),
        use("books", "work", "bookkeeper", 1.4, 6.6, [0.4, 6.6]), use("cashier_desk", "work", "cashier", 6.6, 11.6, [6.0, 9.6]), use("vault_in", "work", "cashier", 2.4, 11.4, [2.4, 12.8]),
        use("directors_1", "sit", "the Baron", 4.0, 2.4, [4.0, 0.4], up), use("sitting_1", "sit", "cashier", 3.0, 7.2, [5.0, 7.2], up), use("bed", "sleep", "cashier", 4.8, 11.6, [2.0, 11.6], up),
        use("stair_door", "stand", "townsman", 8.75, 11.0, [8.75, 13.4]), use("stair_head", "stand", "cashier", 8.75, 9.0, [8.75, 11.0], up)]
    sp["lamps"] = {"kit": [
        lamp("lobby", "west", 1.7), lamp("lobby", "hall", 2.0, side="-"), lamp("counting", "west", 7.9, shadows=True, lit=[16, 7], _doc="the vault's lamp, all night"),
        lamp("cashier", "hall", 11.6, side="-"), lamp("stair_hall", "east", 10.0, lit=[16, 23]), lamp("directors", "west", 4.0, level="upper"),
        lamp("sitting", "west", 5.4, level="upper", lit=[17, 22]), lamp("bedroom", "west", 9.9, level="upper", lit=[20, 23])]}
    sp["views"] = {"sight": [4.0, 1.65, -6.0]}
    sp["furniture"] = [kit("box_stove", 7.1, 3.6), kit("wall_bench", 7.3, 1.9, 270), kit("spittoon", 6.9, 0.9), kit("roll_top_desk", 7.15, 12.6, 270), kit("chair", 6.6, 12.8, 90),
                       kit("table", 3.0, 2.4, 0, "upper"), kit("chair", 3.0, 3.2, 180, "upper"), kit("chair", 2.1, 2.4, 90, "upper"), kit("table", 3.8, 7.9, 0, "upper"),
                       kit("chair", 3.8, 8.7, 180, "upper"), kit("iron_cot", 1.0, 11.5, 0, "upper"), kit("washstand", 5.5, 10.0, 0, "upper")]
    sp["bank"]["stand_ins"] = [stand_in("writing_shelf", [0.44, 1.0, 0.82, 2.4], 1.1), stand_in("books_desk", [0.46, 5.6, 1.12, 7.4], 1.2), stand_in("safe", [1.3, 12.3, 2.24, 13.04], 1.85),
                                stand_in("press_stand", [6.9, 7.6, 7.5, 8.3], 0.95)]
    return sp


if __name__ == "__main__":
    for k, f in (("a", layout_a), ("b", layout_b), ("c", layout_c)):
        p = os.path.join(HERE, "layout_%s.json" % k)
        json.dump(f(), open(p, "w"), indent=1)
        open(p, "a").write("\n")
        print("wrote", os.path.relpath(p))
