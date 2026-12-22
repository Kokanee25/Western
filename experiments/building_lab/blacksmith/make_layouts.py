#!/usr/bin/env python3
"""Writes the blacksmith & farrier's three layouts (#2188, lot 15) for the building lab to compare:
layout_a.json, layout_b.json, layout_c.json and layout_c_office.json, beside this file. Never edit those
by hand. The research the sizes come from is README.md's; `python3 make_layouts.py`, then sheet.py draws
them and tests/test_building_blacksmith.gd builds, counts and checks them.

A spec's x runs from the west corner of its block, z back from its front, y up from the street. `place` is
the block's west front corner on the lot (metres from the lot's west line, and back from the front line).
The earth floor is made up to 0.18 m, flush with the sills, a 12 cm step below the plank floor's 0.30 (the
walk's height); `lot.ground.plane` lifts the lab's ground to it. `fittings` are the shop's stand-ins (what ChatGPT's props
and the built forge replace): boxes for the plan and the lab's renders, ignored by the builder.
"""
import json
import math
import os

HERE = os.path.dirname(os.path.abspath(__file__))
FT = 0.3048
FLOOR = 0.30        # the plank floor: the lot's walk (config/valley.json, h 0.3)
EARTH = 0.18        # the made-up earth floor, flush with the sill's top: a step below the planks


def ft(feet, inches=0):
    return round((feet + inches / 12) * FT, 3)


def frame(depth, eave=0.35):
    """The light frame all three share: rough full sizes, 24 in centres."""
    return {
        "_doc": "Rough-sawn full sizes at 24 in, on sills on a dry rubble footing; commons with a collar tie on every pair (Hodgson 1883; checked by the builder's own load analysis).",
        "stacked": True,
        "foundation": {"wood": "stone", "thick": 0.3, "bottom": -0.3, "top": 0.04, "piece": 1.5},
        "sill": {"section": [0.15, 0.135], "wood": "framing", "_doc": "6x6 hewn a little flat; at the big doors it is the threshold, the earth rammed up flush with it"},
        "pier": {"size": 0.3, "wood": "stone"},
        "girder": {"section": [0.1, 0.135], "wood": "framing", "pier_every": 1.2},
        "joist": {"section": [0.05, 0.1], "spacing": 0.406, "wood": "framing", "_doc": "2x4 sleepers at 16 in, a girder under them every 2 m or less"},
        "floor_board": {"width": 0.2, "thick": 0.025, "wood": "floor"},
        "stud": {"section": [0.05, 0.1], "spacing": 0.61, "wood": "framing", "tall": {"section": [0.05, 0.15], "walls": ["west", "east"]}},
        "plate": {"height": 0.1}, "ribbon": {"section": [0.025, 0.15]}, "header": {"height": 0.25},
        "post": {"section": [0.15, 0.15], "wood": "framing"}, "beam": {"section": [0.15, 0.2], "wood": "framing"},
        "bracket": {"reach": 0.3, "thick": 0.08}, "wall_post": {"section": [0.15, 0.1]},
        "rafters": {"rafter": [0.05, 0.15], "spacing": 0.61, "ridge": [0.025, 0.2], "collar": [0.05, 0.15],
                    "collar_every": 1, "collar_down": 0.6, "eave": eave},
        "truss": {"_doc": "unused; the builder's eave helpers read its rafter", "tie": [0.05, 0.15], "principal": [0, 0], "queen": [0, 0],
                  "purlin": [0, 0], "rafter": [0.05, 0.15], "rafter_spacing": 0.61, "at": [0.0, depth], "purlins": []},
    }


SIDING = {"siding": "vertical", "battens": True, "wood": "weathered_pine"}


def door(at, w, h, **kw):
    """A plank door; one onto the earth floor (`earth`) goes down to it, 12 cm under the plank level."""
    if kw.pop("earth", False):
        kw["sill"], h = round(EARTH - FLOOR, 3), round(h + FLOOR - EARTH, 3)
    return dict({"type": "door", "level": "ground", "at": at, "width": w, "height": h, "leaf": "outward", "style": "batten"}, **kw)


def big_doors(at, w=ft(8), h=ft(8, 6)):
    """A pair of plank leaves hung to fold back outside, wide and high enough for a led horse or a buggy."""
    return door(at, w, h, leaves=2, header=0.3, earth=True)


def window(at, w=0.9, h=1.1, sill=1.05, lights=4, **kw):
    return dict({"type": "window", "level": "ground", "at": at, "width": w, "height": h, "sill": sill, "lights": lights}, **kw)


def wall(id, line, out, top, openings, **kw):
    return dict({"id": id, "line": line, "out": out, "top": top, "ribbon": False, "outside": dict(SIDING), "inside": [], "openings": openings}, **kw)


def sleepers(id, rect, girders):
    """A plank room's floor: sleepers front to back, cut over its girders."""
    return {"id": id, "level": "ground", "rect": [round(v, 3) for v in rect], "joists": "z", "breaks": [round(z, 3) for z in girders], "look": "wood:int_floor"}


def runs(*rs):
    return {"runs": [{"z": round(z, 3), "x": [round(a, 3), round(b, 3)]} for z, a, b in rs]}


def partition(id, line, openings, finish=(), **kw):
    for o in openings:
        o.setdefault("header", 0.15)
    return dict({"id": id, "partition": True, "level": "ground", "line": line, "bearing": False, "openings": openings,
                 "inside": [{"side": s, "finish": f} for s, f in finish]}, **kw)


MATERIALS = {
    "wear": {"use": 0.8, "dings": 0.0, "_why": "six years of coal smoke, hot iron and horses"},
    "finishes": {
        "boards": {"use": {"entry": "rough_pine_batten", "age": "old", "role": "wall"}, "_why": "raw board and batten, never painted (the railroad saloon's class)"},
        "roof": {"use": {"entry": "shingle_pine", "age": "old", "role": "wall"}},
        "rough": {"use": {"entry": "hewn_pine_log", "age": "old", "role": "wall"}},
        "logs": {"use": {"entry": "hewn_pine_log", "age": "old", "role": "wall"}},
        "floor": {"use": {"entry": "floor_fir_worn", "age": "old", "role": "floor"}},
        "framing": {"use": {"entry": "rough_pine_batten", "age": "few", "role": "wall"}},
        "stone": {"use": {"entry": "fieldstone_rubble", "age": "few", "role": "wall"}},
    },
    "surfaces": [["chimney/", "stone"], ["foundation/", "stone"], ["pier/", "stone"], ["/chink/", "-"], ["/log/", "logs"], ["/buck/", "logs"],
                 ["/siding/", "boards"], ["/batten", "boards"], ["/gable/", "boards"], ["roof/board", "roof"], ["/roof/", "roof"], ["/door_", "rough"], ["/trim_", "rough"],
                 ["/post", "framing"], ["floor/", "floor"], ["sill/", "framing"], ["/stud", "framing"], ["/plate", "framing"],
                 ["roof/rafter", "framing"], ["roof/collar", "framing"]],
    "trim_outside": "weathered_pine", "roof": "weathered_pine", "deck": "weathered_pine", "rough": "framing",
    "floor": "wood:int_floor", "wall_boards": "int_boards", "woodwork": "wood:int_timber", "timber": "wood:int_timber",
}
SOURCES = ["experiments/building_lab/blacksmith/README.md: the period sources, with links."]


def spec(id, width, depth, place, plate, pitch, walls, rooms, **kw):
    out = {
        "_doc": "Written by experiments/building_lab/blacksmith/make_layouts.py (#2188); never by hand. A layout to choose from, not yet a building in the game.",
        "format": 1, "id": id,
        "identity": {"owner": "the blacksmith & farrier", "trade": "horses shod, tyres set, drill steel drawn and tempered, the town's iron mended", "means": "a working man's",
                     "age_and_repair": "the first shop of 1876, kept standing, never painted", "clues": []},
        "lot": {"node": "blacksmith", "side": "south", "at": [0, 0, 0], "facing": 0, "width": width, "depth": depth, "place": place,
                "ground": {"plane": [EARTH, 0.0, 0.0], "_doc": "the earth floor, made up to the walk"}},
        "levels": {"ground": {"top": FLOOR, "dirt": True}, "upper": {"top": round(plate + 0.1, 3), "_doc": "no loft over the shop: open to its rafters for the smoke and the heat"},
                   "plate": plate, "false_front": 0.0, "roof_pitch": pitch, "roof_from": -0.3, "roof_to": depth + 0.3, "roof_tight": True},
        "use": {"years": 6, "clean": 0.0},
        "frame": frame(depth), "girders": {}, "floors": [], "walls": walls, "stairs": [], "ceilings": [],
        "front": {"sign": ""}, "rooms": rooms, "use_points": [], "light": {"fill": [0.6, 0.57, 0.52], "window_day": 8.0, "day_fill": 0.12},
        "lamps": {"kit": []}, "furniture": [], "fixtures": [], "materials": MATERIALS, "sources": SOURCES,
    }
    del out["ceilings"]
    out.update(kw)
    return out


def use(id, who, what, x, z, look, y=EARTH):
    return {"id": id, "use": what, "who": who, "at": [x, y, z], "look": look}


def fit(id, label, x, z, w, d, h, wood="iron", y=EARTH, facing=0, **kw):
    """A stand-in: its middle on the floor, its width across, depth back and height."""
    return dict({"id": id, "label": label, "at": [x, z], "size": [w, d, h], "y": y, "facing": facing, "wood": wood}, **kw)


def forge_set(x, z, flip=1):
    """The forge against the wall behind it, the bellows beside it (`flip` 1: on the east), the anvil, the tub.
    Practical Blacksmithing I pp. 33-34: a brick forge 48 x 48 in and 28 high; 'best 36-inch bellows' p. 74 (91 cm wide,
    about twice that long); Holmstrom pp. 33-34 (late): six feet from the fire's middle to the anvil's."""
    return [
        fit("forge", "forge", x, z, 1.22, 1.22, 0.72, "stone"),
        fit("hood", "", x, z + 0.2, 1.42, 0.8, 0.75, "iron", y=EARTH + 1.45),
        fit("bellows", "bellows", x + flip * 1.6, z + 0.1, 1.83, 0.91, 0.5, "leather", y=EARTH + 0.75),
        fit("anvil", "anvil", x, z - 1.83, 0.63, 0.3, 0.76, "iron"),
        fit("tub", "slack tub", x - flip * 1.05, z - 0.45, 0.6, 0.6, 0.55, "wood"),
        fit("tools", "tongs", x - flip * 1.05, z - 1.5, 0.81, 0.48, 0.81, "iron"),
    ]


# --- A: the gable smithy ------------------------------------------------------------------------------

def layout_a():
    W, D = ft(24), ft(40)
    plate = round(FLOOR + ft(9), 3)   # PB1 72-74: a country shop of 24 x 44 ft with 9 ft walls
    back = ft(27)                     # the shop's back partition, the forge against it
    off_x, off_z = 4.45, 3.1          # the office's west and back walls
    mid = 4.3                         # his room | the coal and iron
    r_w = W - 0.1
    doors_x = 2.35
    walls = [
        wall("front", [[0, 0], [W, 0]], "-z", "gable", [big_doors(doors_x), door(5.05, 0.86, 2.03, leaf="inward", _doc="the office's, off the plank step"), window(6.45, 0.9, 1.2, 0.95)]),
        wall("back", [[0, D], [W, D]], "+z", "gable", [door(5.35, 1.1, 2.1, earth=True, _doc="coal and iron in from the rear lane"), window(2.1, 0.75, 0.9, 1.2)]),
        wall("west", [[0, 0], [0, D]], "-x", "plate", [door(3.6, 2.2, 2.3, leaves=2, header=0.3, earth=True, _doc="to the shoeing shed: a horse in under cover"), window(6.6, 1.2, 0.9, 1.15, 6), window(back + 1.7, 0.75, 0.9, 1.2)]),
        wall("east", [[W, 0], [W, D]], "+x", "plate", [window(1.6, 0.75, 0.9, 1.2), window(5.1, 1.2, 0.9, 1.15, 6, _doc="over the vise bench"), door(6.75, 0.95, 2.1, leaf="outward", earth=True, _doc="to the tyre yard")]),
        partition("office_w", [[off_x, 0.1], [off_x, off_z]], [], [("+", "boards"), ("-", "rough")], gap=0.0),
        partition("office_b", [[off_x + 0.05, off_z], [W - 0.1, off_z]], [door(1.0, 0.8, 2.0, leaf="inward", style="batten")], [("-", "boards"), ("+", "rough")]),
        partition("shop_back", [[0.1, back], [W - 0.1, back]], [door(0.75, 0.8, 2.0, leaf="outward"), door(6.5, 1.0, 2.1, leaf="outward")], [("+", "boards"), ("-", "rough")]),
        partition("room_e", [[mid, back + 0.05], [mid, D - 0.1]], [], [("-", "boards"), ("+", "rough")]),
    ]
    floors = [
        sleepers("office", [off_x - 0.05, 0.1, W - 0.1, off_z + 0.05], [1.6]),
        sleepers("room", [0.1, back - 0.05, mid + 0.05, D - 0.1], [back + 1.25, back + 2.5]),
        sleepers("store_sill", [mid + 0.05, back - 0.05, W - 0.1, back + 0.15], []),  # what the store's partition stands on
    ]
    girders = runs((1.6, off_x - 0.05, W - 0.1), (off_z, off_x - 0.05, W - 0.1), (back, 0.1, W - 0.1), (back + 1.25, 0.1, mid + 0.05), (back + 2.5, 0.1, mid + 0.05))
    rooms = [
        {"id": "shop", "level": "ground", "rect": [0.1, 0.1, r_w, back], "label_at": [2.3, 3.6], "use": "the forge, the anvil, the bench: an earth floor"},
        {"id": "office", "level": "ground", "rect": [off_x + 0.05, 0.1, r_w, off_z], "label_at": [5.6, 0.6], "use": "the plank office: the day book, the drills counted in and out"},
        {"id": "room", "level": "ground", "rect": [0.1, back + 0.05, mid - 0.05, D - 0.1], "label_at": [2.1, D - 1.0], "use": "his room behind the forge wall: a bed, a chest, the warmth"},
        {"id": "store", "level": "ground", "rect": [mid + 0.05, back + 0.05, r_w, D - 0.1], "label_at": [5.6, back + 0.7], "use": "the coal and the bar iron, in off the rear lane"},
    ]
    fx, fz = 3.2, back - 0.67
    pts = [
        use("anvil", "smith", "work", fx, fz - 1.2, [fx, 0.0]),
        use("bellows", "helper", "work", fx + 1.6, fz - 0.75, [fx + 1.6, 9.0]),
        use("bench", "smith", "work", 6.1, 5.1, [7.3, 5.1]),
        use("wait", "customer", "stand", 1.3, 2.6, [3.4, 7.0]),
        use("desk", "smith", "sit", 5.6, 1.6, [6.6, 1.6], FLOOR),
        use("bed", "smith", "sleep", mid - 1.4, back + 1.95, [mid - 0.55, back + 1.95], FLOOR),
        use("coal", "helper", "fetch", 5.45, back + 1.7, [6.4, 11.0]),
    ]
    fits = forge_set(fx, fz) + [
        fit("bench", "vise bench", 6.85, 5.1, 0.65, 2.0, 0.85, "wood"),
        fit("drill", "post drill", 6.95, 3.5, 0.45, 0.4, 1.7, "iron"),
        fit("steel", "drill steel", 0.45, 5.0, 0.45, 0.9, 1.6, "iron"),
        fit("swage", "swage block", 5.0, 5.0, 0.5, 0.5, 0.75, "iron"),
        fit("desk", "desk", 6.75, 1.7, 0.7, 1.2, 1.05, "wood", FLOOR),
        fit("counter", "", 4.9, 2.3, 0.45, 1.1, 0.95, "wood", FLOOR),
        fit("bed", "bed", mid - 0.52, back + 1.95, 0.9, 1.9, 0.5, "wood", FLOOR),
        fit("chest", "chest", 0.55, D - 1.1, 0.5, 0.9, 0.5, "wood", FLOOR),
        fit("coalbin", "coal", 6.45, back + 2.6, 1.3, 1.5, 0.9, "wood"),
        fit("bars", "bar iron", 4.75, D - 1.9, 0.6, 2.6, 1.6, "iron"),
        fit("stocks", "shoeing stocks", -2.1, 4.9, 0.9, 2.1, 2.2, "wood"),
        fit("shoes", "shoe rack", -0.35, 1.5, 0.4, 1.3, 1.5, "wood"),
        fit("grind", "grindstone", 8.4, 3.4, 0.9, 0.5, 1.0, "wood"),
        fit("tyre", "tyre plate", 10.6, 6.2, 1.6, 1.6, 0.12, "stone"),
        fit("bender", "tyre bender", 8.5, 9.0, 0.8, 0.5, 1.1, "iron"),
        fit("tyres", "old tyres", 9.0, 11.2, 1.3, 0.5, 1.2, "iron"),
    ]
    ch = [{"id": "forge", "at": [fx, back + 0.58], "size": 0.62, "over_ridge": 0.75, "_doc": "a rubble stack behind the partition, his room's warmth: the forge's hood throats into it"}]
    lean = [{"id": "shoeing", "kind": "lean_to", "open": True, "wall": "west", "rect": [-ft(13, 6), 0.3, 0.0, ft(24)], "high": 2.88, "low": 2.4, "floor": "dirt",
             "posts": [[-ft(13, 6) + 0.1, 0.4], [-ft(13, 6) + 0.1, ft(8, 4)], [-ft(13, 6) + 0.1, ft(16, 2)], [-ft(13, 6) + 0.1, ft(24) - 0.1]], "post_wood": "juniper"}]
    pts.append(use("shoe", "smith", "work", -2.9, 3.0, [-2.1, 5.0]))
    return spec("smith_layout_a", W, D, [10.05, 0.0], plate, 39.8, walls, rooms, title="A. The gable smithy", floors=floors,
                girders=girders, chimneys={"wood": "stone", "list": ch}, outbuildings=lean, use_points=pts, fittings=fits,
                front={"sign": "", "sign_text": "BLACKSMITH", "gable_sign": {"y": [3.5, 4.1], "width": 4.6}},
                walk={"plank": [off_x - 0.4, W + 0.2], "ramp": [doors_x - 1.4, doors_x + 1.4]})


# --- B: everything under one roof, a false front --------------------------------------------------------

def layout_b():
    W, D = ft(30), ft(38)
    plate = round(FLOOR + ft(10), 3)
    off_x, off_z = 6.15, 3.1
    back = ft(28)
    mid = 4.6
    walls = [
        wall("front", [[0, 0], [W, 0]], "-z", 6.0, [big_doors(1.5, 2.3), big_doors(4.35, 2.3), door(6.75, 0.86, 2.03, leaf="inward"), window(8.2, 1.0, 1.3, 0.9)]),
        wall("back", [[0, D], [W, D]], "+z", "gable", [door(6.6, 1.1, 2.1, earth=True), window(2.3, 0.75, 0.9, 1.2)]),
        wall("west", [[0, 0], [0, D]], "-x", "plate", [window(1.9, 1.2, 0.9, 1.6, 6), window(5.2, 1.2, 0.9, 1.6, 6), window(back + 1.6, 0.75, 0.9, 1.2)]),
        wall("east", [[W, 0], [W, D]], "+x", "plate", [window(1.6, 0.75, 0.9, 1.2), window(5.0, 1.2, 0.9, 1.15, 6), door(7.3, 1.8, 2.3, leaves=2, header=0.3, earth=True)]),
        partition("office_w", [[off_x, 0.1], [off_x, off_z]], [], [("+", "boards"), ("-", "rough")]),
        partition("office_b", [[off_x + 0.05, off_z], [W - 0.1, off_z]], [door(0.8, 0.8, 2.0, leaf="inward")], [("-", "boards"), ("+", "rough")]),
        partition("shop_back", [[0.1, back], [W - 0.1, back]], [door(0.75, 0.8, 2.0, leaf="outward"), door(7.6, 1.1, 2.1, leaf="outward")], [("+", "boards"), ("-", "rough")]),
        partition("room_e", [[mid, back + 0.05], [mid, D - 0.1]], [], [("-", "boards"), ("+", "rough")]),
    ]
    for w in walls:
        if w.get("partition"):
            w["gap"] = 0.0
    floors = [
        sleepers("office", [off_x - 0.05, 0.1, W - 0.1, off_z + 0.05], [1.6]),
        sleepers("room", [0.1, back - 0.05, mid + 0.05, D - 0.1], [back + 1.25, back + 2.5]),
        sleepers("store_sill", [mid + 0.05, back - 0.05, W - 0.1, back + 0.15], []),  # what the store's partition stands on
    ]
    girders = runs((1.6, off_x - 0.05, W - 0.1), (off_z, off_x - 0.05, W - 0.1), (back, 0.1, W - 0.1), (back + 1.25, 0.1, mid + 0.05), (back + 2.5, 0.1, mid + 0.05))
    r_w = W - 0.1
    rooms = [
        {"id": "shop", "level": "ground", "rect": [0.1, 0.1, r_w, back], "label_at": [4.2, 3.0], "use": "one room open to the trusses: horses shod on the west, iron worked on the east"},
        {"id": "office", "level": "ground", "rect": [off_x + 0.05, 0.1, r_w, off_z], "label_at": [7.4, 0.6], "use": "the plank office"},
        {"id": "room", "level": "ground", "rect": [0.1, back + 0.05, mid - 0.05, D - 0.1], "label_at": [2.3, D - 0.9], "use": "his room behind the forge wall"},
        {"id": "store", "level": "ground", "rect": [mid + 0.05, back + 0.05, r_w, D - 0.1], "label_at": [6.6, back + 0.7], "use": "the coal and the bar iron"},
    ]
    fx, fz = 3.6, back - 0.67
    fits = forge_set(fx, fz) + [
        fit("bench", "vise bench", W - 0.45, 5.0, 0.65, 2.0, 0.85, "wood"),
        fit("drill", "post drill", W - 0.35, 3.5, 0.45, 0.4, 1.7, "iron"),
        fit("steel", "drill steel", 6.4, 3.45, 0.9, 0.45, 1.6, "iron"),
        fit("swage", "swage block", 6.6, 5.6, 0.5, 0.5, 0.75, "iron"),
        fit("desk", "desk", W - 0.5, 1.7, 0.7, 1.2, 1.05, "wood", FLOOR),
        fit("counter", "", 6.6, 2.2, 0.45, 1.1, 0.95, "wood", FLOOR),
        fit("bed", "bed", mid - 0.52, back + 1.95, 0.9, 1.9, 0.5, "wood", FLOOR),
        fit("chest", "chest", 0.55, D - 1.0, 0.5, 0.9, 0.5, "wood", FLOOR),
        fit("coalbin", "coal", W - 0.85, back + 2.1, 1.3, 1.5, 0.9, "wood"),
        fit("bars", "bar iron", mid + 0.5, D - 1.5, 0.6, 2.4, 1.6, "iron"),
        fit("stocks", "shoeing stocks", 1.2, 4.6, 0.9, 2.1, 2.4, "wood"),
        fit("shoes", "shoe rack", 0.4, 2.3, 0.4, 1.3, 1.5, "wood"),
        fit("grind", "grindstone", W + 1.1, 3.4, 0.9, 0.5, 1.0, "wood"),
        fit("tyre", "tyre plate", W + 3.3, 6.2, 1.6, 1.6, 0.12, "stone"),
        fit("bender", "tyre bender", W + 1.1, 9.2, 0.8, 0.5, 1.1, "iron"),
        fit("tyres", "old tyres", W + 1.6, 11.0, 1.3, 0.5, 1.2, "iron"),
    ]
    pts = [
        use("anvil", "smith", "work", fx, fz - 1.2, [fx, 0.0]), use("bellows", "helper", "work", fx + 1.6, fz - 0.75, [fx + 1.6, 9.0]),
        use("bench", "smith", "work", W - 1.2, 5.0, [W, 5.0]), use("shoe", "smith", "work", 2.5, 4.0, [1.45, 4.6]), use("wait", "customer", "stand", 4.4, 2.6, [3.9, 7.0]),
        use("desk", "smith", "sit", 7.6, 1.6, [8.6, 1.6], FLOOR), use("bed", "smith", "sleep", mid - 1.4, back + 1.95, [mid - 0.55, back + 1.95], FLOOR),
        use("coal", "helper", "fetch", 6.6, back + 1.5, [8.0, 11.0]),
    ]
    ch = [{"id": "forge", "at": [fx, back + 0.58], "size": 0.62, "over_ridge": 0.75}]
    s = spec("smith_layout_b", W, D, [8.2, 0.0], plate, 26.57, walls, rooms, title="B. Under one roof", floors=floors, girders=girders,
             chimneys={"wood": "stone", "list": ch}, use_points=pts, fittings=fits,
             front={"sign": "BLACKSMITH", "sign_from": 4.1, "sign_width": 6.4},
             walk={"plank": [off_x - 0.35, W + 0.2], "ramp": [0.2, 5.65]})
    s["levels"]["false_front"] = 6.0
    s["levels"]["roof_from"] = 0.0
    s["frame"]["rafters"]["collar_every"] = 0
    s["frame"]["trusses"] = {
        "_doc": "Five queen-post trusses under the commons (Hodgson 1883, Tredgold: 25-30 ft spans), the church's: 6x8 ties and principals, 6x6 queens, 4x6 purlins. A chain hoist or a wheel can hang from a tie.",
        "at": [0.3, 3.05, 5.79, 8.53, 11.28], "tie": [0.14, 0.19], "principal": [0.14, 0.19], "queen": [0.14, 0.14], "straining": [0.14, 0.14],
        "purlin": [0.09, 0.14], "purlins": [1.55, 3.0], "clear": 0.2}
    return s


# --- C: the Swede's log shop set back behind an open yard ------------------------------------------------

def layout_c():
    W, D = ft(20), ft(24)
    log = {"thick": 0.17, "course": 0.27, "chink": 0.06, "inset": 0.012, "over": 0.14, "piece": 6.5, "buck": 0.05, "wood": "framing",
           "chink_wood": "painted_white", "lap": 0.06, "gable_wood": "weathered_pine"}
    sill_top = EARTH
    plate = round(sill_top + 9 * 0.27, 3)
    walls = [
        wall("front", [[0, 0], [W, 0]], "-z", "gable", [door(3.05, 2.4, 2.25, leaves=2, leaf="inward")], log=True),
        wall("back", [[0, D], [W, D]], "+z", "gable", [door(0.95, 0.86, 1.99, leaf="inward")], log=True),
        wall("west", [[0, 0], [0, D]], "-x", "plate", [door(3.2, 1.8, 2.15, leaves=2, leaf="inward", _doc="to the shoeing shed"), window(5.6, 0.9, 0.75, 1.1)], log=True),
        wall("east", [[W, 0], [W, D]], "+x", "plate", [window(2.6, 1.0, 0.75, 1.1, 6), window(5.2, 0.9, 0.75, 1.1)], log=True),
    ]
    rooms = [{"id": "shop", "level": "ground", "rect": [0.2, 0.2, W - 0.2, D - 0.2], "label_at": [2.6, 2.6], "use": "the old forge: one dark log room, an earth floor"}]
    fx, fz = 3.1, D - 0.8
    fits = forge_set(fx, fz) + [
        fit("bench", "vise bench", W - 0.6, 2.7, 0.65, 2.0, 0.85, "wood"),
        fit("drill", "post drill", 0.5, 1.2, 0.45, 0.4, 1.7, "iron"),
        fit("steel", "drill steel", W - 0.55, 4.5, 0.45, 0.9, 1.6, "iron"),
        fit("swage", "swage block", 1.2, 4.6, 0.5, 0.5, 0.75, "iron"),
        fit("stocks", "shoeing stocks", -2.1, 3.8, 0.9, 2.1, 2.1, "wood"),
        fit("shoes", "shoe rack", -0.35, 1.2, 0.4, 1.3, 1.5, "wood"),
        fit("bars", "bar iron", W + 0.7, 3.4, 0.6, 2.6, 1.6, "iron"),
        fit("coalbin", "coal", W + 1.1, 6.3, 1.6, 1.5, 0.9, "wood"),
        fit("tyre", "tyre plate", 1.2, -3.0, 1.6, 1.6, 0.12, "stone"),
        fit("bender", "tyre bender", 5.3, -1.4, 0.8, 0.5, 1.1, "iron"),
        fit("grind", "grindstone", -2.8, -1.6, 0.9, 0.5, 1.0, "wood"),
        fit("tyres", "old tyres", 6.9, -0.6, 1.3, 0.5, 1.2, "iron"),
    ]
    pts = [use("anvil", "smith", "work", fx, fz - 1.2, [fx, 0.0]), use("bellows", "helper", "work", fx + 1.55, fz - 0.8, [fx + 1.55, 9.0]),
           use("bench", "smith", "work", W - 1.35, 2.7, [W, 2.7]), use("shoe", "smith", "work", -3.0, 2.4, [-2.1, 3.6])]
    s = spec("smith_layout_c", W, D, [9.35, 5.4], plate, 39.8, walls, rooms, title="C. The Swede's log shop", use_points=pts, fittings=fits,
             outbuildings=[
                 {"id": "shoeing", "kind": "lean_to", "open": True, "wall": "west", "rect": [-ft(13), 0.2, 0.0, D - 0.2], "high": 2.62, "low": 2.2, "floor": "dirt",
                  "posts": [[-ft(13) + 0.1, 0.3], [-ft(13) + 0.1, 2.5], [-ft(13) + 0.1, 4.75], [-ft(13) + 0.1, D - 0.3]], "post_wood": "juniper"},
                 ],
             chimneys={"wood": "stone", "list": [{"id": "forge", "at": [fx, D + 0.45], "size": 0.75, "over_ridge": 0.75, "fieldstone": {"course": 0.22, "stack": 0.62, "from": 1.9},
                                                  "_doc": "rough fieldstone up the back gable's outside, the hood throating through the logs"}]},
             walk={"ramp": [1.6, 4.5]})
    s["frame"]["log_wall"] = log
    s["frame"]["foundation"] = {"wood": "stone", "thick": 0.17, "bottom": -0.3, "top": 0.0, "piece": 1.2}
    s["levels"]["ground"]["top"] = EARTH + 0.005
    s["frame"]["sill"] = {"section": [0.17, EARTH], "wood": "framing"}
    s["frame"]["rafters"].update({"rafter": [0.05, 0.14], "collar_every": 1})
    s["frame"]["stud"].pop("tall")
    s["frame"].pop("stacked")
    return s


def layout_c_office():
    W, D = ft(12), ft(24)
    plate = round(FLOOR + ft(9), 3)
    bk = 3.3
    walls = [
        wall("front", [[0, 0], [W, 0]], "-z", "gable", [door(0.85, 0.86, 2.03, leaf="inward"), window(2.45, 1.1, 1.2, 0.9)]),
        wall("back", [[0, D], [W, D]], "+z", "gable", [window(1.8, 0.75, 0.9, 1.2)]),
        wall("west", [[0, 0], [0, D]], "-x", "plate", [door(bk + 1.0, 0.8, 1.98, leaf="inward", _doc="his own door, to the shop across the yard")]),
        wall("east", [[W, 0], [W, D]], "+x", "plate", [window(1.7, 0.75, 0.9, 1.2)]),
        partition("room_f", [[0.1, bk], [W - 0.1, bk]], [door(2.7, 0.76, 1.98, leaf="outward")], [("+", "boards"), ("-", "boards")]),
    ]
    rooms = [{"id": "office", "level": "ground", "rect": [0.1, 0.1, W - 0.1, bk - 0.05], "label_at": [1.5, 2.4], "use": "the plank office"},
             {"id": "room", "level": "ground", "rect": [0.1, bk + 0.05, W - 0.1, D - 0.1], "label_at": [1.4, 4.2], "use": "his room behind it: a bed, a chest, a small stove (not on the forge wall)"}]
    fits = [fit("desk", "desk", W - 0.5, 1.7, 0.7, 1.2, 1.05, "wood", FLOOR), fit("bed", "bed", 2.9, 5.9, 0.9, 1.9, 0.5, "wood", FLOOR),
            fit("chest", "chest", 0.55, 6.4, 0.5, 0.9, 0.5, "wood", FLOOR), fit("stove", "stove", 0.6, bk + 2.6, 0.5, 0.5, 0.8, "iron", FLOOR)]
    pts = [use("desk", "smith", "sit", 2.3, 1.7, [3.4, 1.7], FLOOR), use("bed", "smith", "sleep", 1.7, 5.5, [2.9, 5.9], FLOOR)]
    s = spec("smith_layout_c_office", W, D, [17.0, 0.0], plate, 30.0, walls, rooms, title="C. The office at the walk", use_points=pts, fittings=fits,
             floors=[sleepers("ground", [0.1, 0.1, W - 0.1, D - 0.1], [1.7, bk, 5.2])],
             girders=runs((1.7, 0.1, W - 0.1), (bk, 0.1, W - 0.1), (5.2, 0.1, W - 0.1)),
             front={"sign": "", "sign_text": "BLACKSMITH", "gable_sign": {"y": [2.75, 3.2], "width": 3.2}},
             walk={"plank": [-0.2, W + 0.2]})
    s["lot"].pop("ground")
    return s


def on_the_ground(s):
    """The stand-ins out in the yard stand on the lot's own ground, not at the shop's made-up floor."""
    floors = [[0, 0, s["lot"]["width"], s["lot"]["depth"]]] + [o["rect"] for o in s.get("outbuildings", [])]
    for f in s["fittings"]:
        x, z = f["at"]
        if not any(r[0] <= x <= r[2] and r[1] <= z <= r[3] for r in floors):
            f["y"] = 0.0
    return s


def main():
    for name, s in (("layout_a", layout_a()), ("layout_b", layout_b()), ("layout_c", layout_c()), ("layout_c_office", layout_c_office())):
        on_the_ground(s)
        with open(os.path.join(HERE, name + ".json"), "w") as f:
            json.dump(s, f, indent=1)
            f.write("\n")
        print("%s: %.2f x %.2f m, at %s on the lot, %d walls" % (name, s["lot"]["width"], s["lot"]["depth"], s["lot"]["place"], len(s["walls"])))


if __name__ == "__main__":
    main()
