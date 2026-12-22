#!/usr/bin/env python3
"""The livery's three layouts (#2189), each a real spec the game's builder builds (FORMAT.md), so what they
cost and whether they stand is measured, not guessed:

    python3 experiments/building_lab/livery/make_spec.py      # writes options/<a|b|c>*.json and options/sites.json

Lab only: nothing here is in config/buildings or the valley until Sean picks one. The barn frame's own parts
(full-height posts and purlins, stalls, the hay hoist) are `livery_barn.gd`'s, under the spec's `barn` key.

Space: a building's own (x along its front, z back from it, metres); a site's: the lot's, x east from the
lot's west line (world -34.0), z back from Main Street's front line, so a site x is valley_folk's `at` x.
Sizes: README.md "Research" (stall, passage, loft and frame numbers with their sources).
"""
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "options")
FT = 0.3048

LOT_W, LOT_D, LOT_BACK = 26.4, 22.0, 38.1     # config/valley.json town.south `livery`; town.lot_depth

# --- the barn's levels (one section for all three) ---
FOUND_TOP = -0.08                 # flat stones let into the dirt; the sill's top 2 cm over it: a horse steps over nothing
SILL = [0.15, 0.10]
SILL_TOP = FOUND_TOP + SILL[1]
BT = 0.025
FLOOR = round(SILL_TOP + 0.14 + BT, 3)        # the rooms' plank floor on 2x6s, one step up from the dirt
JB = 3.05                         # 10 ft to the loft's joists
LJ = [0.076, 0.254]               # 3x10 (README.md: Harney's framed barn), at 24 in
LOFT = round(JB + LJ[1] + BT, 3)  # 3.329
PLATE = 4.55                      # 4 ft of wall over the loft's floor
PITCH = 30.0                      # ~7/12: sheds the snow
STALL = 5 * FT
BAY = 2 * STALL                   # a post every two stalls
POST = 0.18                       # 7x7
BEAM = [0.18, 0.26]
END = 0.31                        # the end posts, clear of the gable's studs and the first joist


def frame():
    return {
        "_doc": "A barn frame: full-height 7x7 posts on stones either side of the passage carry the loft's beams at 10 ft and the "
                "roof's purlins; outer walls studded at 24 in, sill to plate, boarded upright with battens. Roof 2x6 at 24 in on the "
                "plates and purlins.",
        "stacked": True,
        "_girts": "2x6s let into the studs outside, what upright boards are nailed to (livery_barn.gd)",
        "girts": [0.09, 1.4, 3.05, 4.6, 6.1, 7.4],
        "foundation": {"wood": "stone", "thick": 0.3, "bottom": -0.4, "top": FOUND_TOP, "piece": 1.5},
        "sill": {"section": SILL, "wood": "framing"},
        "pier": {"size": 0.4, "wood": "stone"},
        "girder": {"section": [0.15, 0.10], "wood": "framing", "pier_every": 1.5},
        "joist": {"section": [0.05, 0.14], "spacing": 0.61, "wood": "framing"},
        "loft_joist": {"section": LJ, "spacing": 0.61, "wood": "framing"},
        "floor_board": {"width": 0.25, "thick": BT, "wood": "floor"},
        "stud": {"section": [0.05, 0.10], "spacing": 0.61, "wood": "framing"},
        "plate": {"height": 0.1}, "ribbon": {"section": [0.05, 0.15]}, "header": {"height": 0.15},
        "post": {"section": [POST, POST], "wood": "framing"}, "beam": {"section": BEAM, "wood": "framing"},
        "bracket": {"reach": 0.3, "thick": 0.08}, "wall_post": {"section": [0.15, 0.1]},
        "rafters": {"rafter": [0.05, 0.15], "spacing": 0.61, "ridge": [0.025, 0.19], "collar": [0.05, 0.10], "collar_every": 3,
                    "collar_down": 0.25, "eave": 0.35},
        "truss": {"_doc": "unused; the builder's eave helpers read it", "tie": [0.05, 0.15], "principal": [0.0, 0.0],
                  "queen": [0.0, 0.0], "purlin": [0.0, 0.0], "rafter": [0.05, 0.15], "rafter_spacing": 0.61, "at": [0.0, 1.0], "purlins": []},
    }


def materials():
    return {
        "wear": {"use": 1.0, "dings": 0.0},
        "floor": "wood:int_floor", "wall_boards": "int_boards", "timber": "wood:int_timber", "woodwork": "wood:int_timber",
        "trim_outside": "weathered_pine", "roof": "weathered_pine", "rough": "framing", "deck": "weathered_pine",
        "finishes": {
            "boards": {"use": {"entry": "rough_pine_batten", "age": "old", "role": "wall"}},
            "rough": {"use": {"entry": "hewn_pine_log", "age": "old", "role": "wall"}},
            "floor": {"use": {"entry": "floor_fir_worn", "age": "old", "role": "floor"}},
            "framing": {"use": {"entry": "rough_pine_batten", "age": "few", "role": "wall"}}},
        "surfaces": [["/siding/", "boards"], ["/batten", "boards"], ["roof/board", "rough"], ["shed/", "rough"], ["/door_", "rough"],
                     ["front/sign", "-"], ["front/letters", "-"], ["/trim_", "rough"], ["front/corner", "rough"], ["front/cap", "rough"],
                     ["front/cornice", "rough"], ["stall/", "rough"], ["/window_", "rough"], ["floor/ground", "floor"], ["floor/", "framing"]],
    }


def win(at, w=0.76, h=0.76, sill=1.5, level="ground", lights=4):
    return {"type": "window", "level": level, "at": round(at, 3), "width": w, "height": h, "sill": sill, "lights": lights}


def bigdoor(at, w=3.35, h=2.75):
    return {"type": "door", "level": "ground", "at": round(at, 3), "width": w, "height": h, "sill": round(SILL_TOP - FLOOR, 3),
            "leaves": 2, "leaf": "outward", "thick": 0.05, "header": 0.28, "style": "batten"}


def hay(at, w=1.37, h=1.83):
    return {"type": "door", "level": "upper", "at": round(at, 3), "width": w, "height": h, "leaves": 2, "leaf": "outward",
            "header": 0.15, "style": "batten", "hay": True}


def door(at, w=0.9, h=2.03, leaf="inward", hinge="start"):
    return {"type": "door", "level": "ground", "at": round(at, 3), "width": w, "height": h, "leaf": leaf, "hinge": hinge, "style": "batten"}


SIDING = {"siding": "vertical", "wood": "weathered_pine", "battens": True}


def barn(oid, what, side, aisle, zlines, D, front_top, west_ops, east_ops, front_ops, back_ops, stalls, rooms, partitions, floors,
         runs, chutes, ladder, hoist, sheds=(), sign="", hall_posts=True, lamps=(), use_points=()):
    """A gabled barn `side` + `aisle` + `side` wide, D deep, posts at `zlines` on both passage lines."""
    W = round(2 * side + aisle, 3)
    lx = [side, round(side + aisle, 3)]
    slots = []
    for i, x in enumerate(lx):
        for k, z in enumerate(zlines):
            h = POST / 2 + 0.02
            slots.append({"id": "slot%d_%d" % (i, k), "slot": True, "rect": [round(x - h, 3), round(z - h, 3), round(x + h, 3), round(z + h, 3)]})
    opens = slots + [{"id": c[0], "rect": c[1], "leaves": 0} for c in chutes]
    fr = {"id": "front", "line": [[0, 0], [W, 0]], "out": "-z", "top": front_top, "outside": SIDING, "inside": [], "ribbon": False,
          "openings": front_ops}
    spec = {
        "_doc": what + " Written by experiments/building_lab/livery/make_spec.py (#2189): edit it there.",
        "format": 1, "id": oid,
        "identity": {"owner": "Hiram Yount, livery man (docs/story/people.json `liveryman`)", "trade": "livery, feed and boarding stable",
                     "means": "sixty dollars in a coffee tin and the last of the stable's price owed at the bank",
                     "age_and_repair": "raised by the man before him about 1879; sound, grey, nothing painted but the sign"},
        "lot": {"at": [0, 0, 0], "facing": 0, "width": W, "depth": D, "walk": False},
        "levels": {"ground": {"top": FLOOR, "dirt": True}, "upper": {"top": LOFT}, "plate": PLATE,
                   "false_front": front_top if not isinstance(front_top, str) else 0.0, "roof_pitch": PITCH,
                   "roof_from": 0.1 if not isinstance(front_top, str) else -0.4, "roof_to": round(D + 0.4, 3)},
        "frame": frame(), "girders": {"runs": runs},
        "floors": floors + [{"id": "loft", "level": "upper", "joist": "loft_joist", "joists": "x", "rect": [0.1, 0.1, round(W - 0.1, 3), round(D - 0.1, 3)],
                             "breaks": lx, "openings": opens}],
        "walls": [fr,
                  {"id": "back", "line": [[0, D], [W, D]], "out": "+z", "top": "gable", "outside": SIDING, "inside": [], "ribbon": False, "openings": back_ops},
                  {"id": "west", "line": [[0, 0], [0, D]], "out": "-x", "top": "plate", "outside": SIDING, "inside": [], "openings": west_ops},
                  {"id": "east", "line": [[W, 0], [W, D]], "out": "+x", "top": "plate", "outside": SIDING, "inside": [], "openings": east_ops}] + partitions,
        "stairs": [], "fixtures": [], "furniture": [],
        "ladders": [ladder] if ladder else [],
        "outbuildings": list(sheds), "front": {"sign": sign, "sign_from": round((front_top if not isinstance(front_top, str) else 0) - 2.0, 3), "sign_width": 6.4},
        "rooms": rooms, "lamps": {"kit": list(lamps)}, "use_points": list(use_points),
        "light": {"fill": [0.62, 0.6, 0.57], "window_day": 9.0, "day_fill": 0.2},
        "materials": materials(), "inside_finish": {},
        "barn": {"lines": lx, "posts": zlines, "post": POST, "beam": BEAM, "purlin": [0.15, 0.2], "stalls": stalls, "hoist": hoist},
        "sources": ["experiments/building_lab/livery/README.md \"Research\""],
    }
    return spec, W


def part(pid, a, b, ops, gap=0.02):
    return {"id": pid, "partition": True, "level": "ground", "line": [[round(a[0], 3), round(a[1], 3)], [round(b[0], 3), round(b[1], 3)]],
            "gap": gap, "inside": [{"side": "+", "finish": "boards"}], "openings": ops}


def up(uid, use, who, at, look):
    return {"id": uid, "use": use, "who": who, "at": at, "look": look}


def runs_for(x0, x1, zs):
    return [{"z": z, "x": [x0, x1]} for z in zs]


SIDE, AISLE = 9.5 * FT, 13 * FT      # 9 ft 6 in stalls (their mangers in them) either side of a 13 ft passage: 32 ft
W32 = round(2 * SIDE + AISLE, 3)
P = 0.16                             # a room's partition stands this far off the posts' line


def room_floor(fid, x0, x1, z0, z1):
    return {"id": fid, "level": "ground", "joists": "z", "rect": [round(x0, 3), round(z0, 3), round(x1, 3), round(z1, 3)], "breaks": []}


def option_a():
    """The drive-through: one barn mid-lot, Main Street's doors to the yard's, a stall row each side."""
    z0 = 12 * FT
    D = round(z0 + 6 * BAY, 3)       # 72 ft
    L = [END] + [round(z0 + k * BAY, 3) for k in range(6)] + [round(D - END, 3)]
    z = lambda k: z0 + k * BAY       # the k-th post line past the office
    xw, xe = SIDE - P, SIDE + AISLE + P
    west = [win(1.8, 0.76, 0.9, 1.0)] + [win(z(k) + BAY / 2, 0.6, 0.45, 2.0, lights=1) for k in range(6)]
    east = [win(1.8, 0.76, 0.9, 1.0), win(z(0) + 1.5, 0.76, 0.9, 1.0)] + [win(z(k) + BAY / 2, 0.6, 0.45, 2.0, lights=1) for k in range(1, 6)]
    mid = W32 / 2
    front = [bigdoor(mid), win(1.35, 0.76, 1.2, 0.85), win(W32 - 1.35, 0.76, 1.2, 0.85), hay(mid), win(1.6, 0.6, 0.6, 1.0, "upper"), win(W32 - 1.6, 0.6, 0.6, 1.0, "upper")]
    back = [bigdoor(mid), hay(mid)]
    stalls = [
        {"id": "west_box", "side": "west", "z": [z(0), z(1)], "kind": "box"},
        {"id": "west", "side": "west", "z": [z(1), z(5)], "kind": "standing", "n": 8},
        {"id": "west_end", "side": "west", "z": [z(5), D - 0.12], "kind": "box"},
        {"id": "east", "side": "east", "z": [z(2), z(5)], "kind": "standing", "n": 6},
        {"id": "east_end", "side": "east", "z": [z(5), D - 0.12], "kind": "box"}]
    parts = [part("office_side", (xw, 0.1), (xw, z(0) - P), [door(2.2)]),
             part("office_back", (0.1, z(0) - P), (xw, z(0) - P), []),
             part("harness_side", (xe, 0.1), (xe, z(1) - P), [door(2.2, hinge="end")]),
             part("harness_back", (xe, z(1) - P), (W32 - 0.1, z(1) - P), []),
             part("feed_side", (xe, z(1) + P), (xe, z(2) - P), [door(1.4, 1.1)]),
             part("feed_back", (xe, z(2) - P), (W32 - 0.1, z(2) - P), [])]
    floors = [room_floor("ground_office", 0.12, xw + 0.06, 0.12, z(0) - 0.1),
              room_floor("ground_harness", xe - 0.06, W32 - 0.12, 0.12, z(2) - 0.1)]
    runs = runs_for(0.16, xw + 0.06, [0.4, 1.9, 3.4]) + runs_for(xe - 0.06, W32 - 0.16, [0.42, 1.92, 3.42, 5.0, 6.5, 8.0, 9.5])
    rooms = [
        {"id": "office", "level": "ground", "rect": [0.1, 0.1, round(xw, 3), round(z(0) - P, 3)], "use": "hire, board, the slate and the ledger"},
        {"id": "harness", "level": "ground", "rect": [round(xe, 3), 0.1, round(W32 - 0.1, 3), round(z(1) - P, 3)], "use": "harness and saddles; Hiram's cot and stove"},
        {"id": "feed", "level": "ground", "rect": [round(xe, 3), round(z(1) + P, 3), round(W32 - 0.1, 3), round(z(2) - P, 3)], "use": "oats, corn, bran, the cutter"},
        {"id": "passage", "level": "ground", "rect": [round(SIDE, 3), 0.1, round(SIDE + AISLE, 3), round(D - 0.1, 3)], "use": "drive through; saddle and hitch"},
        {"id": "stalls_west", "level": "ground", "rect": [0.1, round(z(0), 3), round(SIDE, 3), round(D - 0.1, 3)], "use": "8 standing stalls, 2 box stalls"},
        {"id": "stalls_east", "level": "ground", "rect": [round(SIDE + AISLE, 3), round(z(2), 3), round(W32 - 0.1, 3), round(D - 0.1, 3)], "use": "6 standing stalls, 1 box stall"},
        {"id": "loft", "level": "upper", "rect": [0.1, 0.1, round(W32 - 0.1, 3), round(D - 0.1, 3)], "use": "hay; Wiley's bed at the back"}]
    chutes = [("chute_w%d" % k, [0.35, round(z(k) + 1.2, 3), 0.95, round(z(k) + 1.85, 3)]) for k in (1, 2, 3, 4)] + \
             [("chute_e%d" % k, [round(W32 - 0.95, 3), round(z(k) + 1.2, 3), round(W32 - 0.35, 3), round(z(k) + 1.85, 3)]) for k in (2, 3, 4)] + \
             [("ladder_hole", [round(SIDE + 0.12, 3), round(z(0) - 0.55, 3), round(SIDE + 0.95, 3), round(z(0) + 0.35, 3)])]
    ladder = {"id": "loft", "inside": True, "at": [round(SIDE + 0.3, 3), round(z(0) - 0.1, 3)], "face": "+x", "from": 0.0, "to": LOFT, "width": 0.45}
    shed = [{"id": "shed", "kind": "open_lean_to", "wall": "west", "rect": [-4.0, 9.4, 0.0, 21.6], "high": 3.3, "low": 2.35,
             "posts": [[-3.9, 9.6], [-3.9, 12.6], [-3.9, 15.5], [-3.9, 18.5], [-3.9, 21.4]]}]
    ups = [up("clerk", "clerk", "liveryman", [1.3, FLOOR, 1.7], [2.7, 1.7]), up("mend", "mend_harness", "liveryman", [xe + 0.9, FLOOR, 1.3], [xe + 2, 1.3]),
           up("measure", "measure_feed", "liveryman", [xe + 1.2, FLOOR, z(1) + 1.6], [xe + 2.5, z(1) + 1.6]),
           up("saddle", "saddle_horse", "liveryman", [mid, 0.02, z(2)], [mid, 0]), up("fork_w", "fork_stall", "drifter", [2.2, 0.09, z(1) + 0.76], [0, z(1) + 0.76]),
           up("fork_e", "fork_stall", "drifter", [W32 - 2.2, 0.09, z(2) + 0.76], [W32, z(2) + 0.76]), up("bed", "sleep", "drifter", [1.8, LOFT, D - 1.6], [4, D - 1.6]),
           up("hay_door", "watch", "drifter", [mid, LOFT, 0.75], [mid, -5])]
    spec, _ = barn("livery_a", "A, the drive-through: a 32 x 72 ft barn in the middle of the lot, false front, doors at both ends.", SIDE, AISLE, L, D,
                   7.9, west, east, front, back, stalls, rooms, parts, floors, runs, chutes, ladder, {"walls": ["front", "back"], "x": mid, "y": round(LOFT + 1.83 + 0.15 + 0.09, 3)}, shed,
                   "LIVERY", use_points=ups)
    site = {"title": "A. The drive-through", "buildings": [{"spec": "livery_a", "at": [8.0, 0.0], "turn": 0}],
            "corral": {"at": [18.6, 7.0], "size": [7.6, 24.0], "gate_at": 2.4},
            "fences": [{"from": [0.1, 0.3], "to": [2.2, 0.3]}, {"from": [6.4, 0.3], "to": [7.9, 0.3]}, {"from": [17.9, 0.3], "to": [26.2, 0.3]}, {"from": [26.2, 0.3], "to": [26.2, 7.0]}],
            "troughs": [[21.6, 5.6]], "rigs": [["buckboard", 4.0 + 1.9, 17.2, 90]],
            "horses": [[20.4, 12.0, 30], [23.6, 17.0, 200], [22.0, 24.0, 100]],
            "stall_horses": [["livery_a", "west", 1], ["livery_a", "west", 4], ["livery_a", "west", 6], ["livery_a", "east", 0], ["livery_a", "east", 3]],
            "men": [[12.9, -1.5]]}
    return [spec], site


def option_b():
    """Broadside: the barn along Main Street to the corner, the passage its length, a wagon way across it."""
    z0 = 12 * FT
    n = 7
    D = round(z0 + n * BAY, 3)       # 82 ft
    L = [END] + [round(z0 + k * BAY, 3) for k in range(n)] + [round(D - END, 3)]
    z = lambda k: z0 + k * BAY
    xw, xe = SIDE - P, SIDE + AISLE + P
    mid = W32 / 2
    cross = z(3) + BAY / 2           # the wagon way's middle
    # local west is Main Street, local east the yard, the front the North-South Street
    west = [win(1.8, 0.9, 1.3, 0.8)] + [win(z(k) + BAY / 2, 0.6, 0.45, 2.0, lights=1) for k in (0, 1, 2, 4, 5, 6)] + [bigdoor(cross, 2.44)]
    east = [win(1.8, 0.76, 0.9, 1.0), win(z(0) + 1.5, 0.76, 0.9, 1.0)] + [win(z(k) + BAY / 2, 0.6, 0.45, 2.0, lights=1) for k in (1, 2, 4, 5, 6)] + [bigdoor(cross, 2.44)]
    front = [bigdoor(mid), win(1.35, 0.76, 1.2, 0.85), win(W32 - 1.35, 0.76, 1.2, 0.85), hay(mid)]
    back = [bigdoor(mid), hay(mid)]
    stalls = [
        {"id": "west_a", "side": "west", "z": [z(0), z(3)], "kind": "standing", "n": 6},
        {"id": "west_b", "side": "west", "z": [z(4), z(6)], "kind": "standing", "n": 4},
        {"id": "west_end", "side": "west", "z": [z(6), D - 0.12], "kind": "box"},
        {"id": "east_a", "side": "east", "z": [z(2), z(3)], "kind": "standing", "n": 2},
        {"id": "east_b", "side": "east", "z": [z(4), z(6)], "kind": "standing", "n": 4},
        {"id": "east_end", "side": "east", "z": [z(6), D - 0.12], "kind": "box"}]
    parts = [part("office_side", (xw, 0.1), (xw, z(0) - P), [door(2.2)]),
             part("office_back", (0.1, z(0) - P), (xw, z(0) - P), []),
             part("harness_side", (xe, 0.1), (xe, z(1) - P), [door(2.2, hinge="end")]),
             part("harness_back", (xe, z(1) - P), (W32 - 0.1, z(1) - P), []),
             part("feed_side", (xe, z(1) + P), (xe, z(2) - P), [door(1.4, 1.1)]),
             part("feed_back", (xe, z(2) - P), (W32 - 0.1, z(2) - P), [])]
    floors = [room_floor("ground_office", 0.12, xw + 0.06, 0.12, z(0) - 0.1), room_floor("ground_harness", xe - 0.06, W32 - 0.12, 0.12, z(2) - 0.1)]
    runs = runs_for(0.16, xw + 0.06, [0.4, 1.9, 3.4]) + runs_for(xe - 0.06, W32 - 0.16, [0.42, 1.92, 3.42, 5.0, 6.5, 8.0, 9.5])
    rooms = [
        {"id": "office", "level": "ground", "rect": [0.1, 0.1, round(xw, 3), round(z(0) - P, 3)], "use": "hire and board, on the corner: a window on each street"},
        {"id": "harness", "level": "ground", "rect": [round(xe, 3), 0.1, round(W32 - 0.1, 3), round(z(1) - P, 3)], "use": "harness and saddles; Hiram's cot and stove"},
        {"id": "feed", "level": "ground", "rect": [round(xe, 3), round(z(1) + P, 3), round(W32 - 0.1, 3), round(z(2) - P, 3)], "use": "oats, corn, bran, the cutter"},
        {"id": "passage", "level": "ground", "rect": [round(SIDE, 3), 0.1, round(SIDE + AISLE, 3), round(D - 0.1, 3)], "use": "end to end; saddle and hitch"},
        {"id": "wagon_way", "level": "ground", "rect": [0.1, round(z(3), 3), round(W32 - 0.1, 3), round(z(4), 3)], "use": "Main Street to the yard, across the passage"},
        {"id": "stalls_street", "level": "ground", "rect": [0.1, round(z(0), 3), round(SIDE, 3), round(D - 0.1, 3)], "use": "10 standing stalls, 1 box stall"},
        {"id": "stalls_yard", "level": "ground", "rect": [round(SIDE + AISLE, 3), round(z(2), 3), round(W32 - 0.1, 3), round(D - 0.1, 3)], "use": "6 standing stalls, 1 box stall"},
        {"id": "loft", "level": "upper", "rect": [0.1, 0.1, round(W32 - 0.1, 3), round(D - 0.1, 3)], "use": "hay; Wiley's bed at the west end"}]
    chutes = [("chute_w%d" % k, [0.35, round(z(k) + 1.2, 3), 0.95, round(z(k) + 1.85, 3)]) for k in (0, 1, 2, 4, 5)] + \
             [("chute_e%d" % k, [round(W32 - 0.95, 3), round(z(k) + 1.2, 3), round(W32 - 0.35, 3), round(z(k) + 1.85, 3)]) for k in (2, 4, 5)] + \
             [("ladder_hole", [round(SIDE + 0.12, 3), round(z(0) - 0.55, 3), round(SIDE + 0.95, 3), round(z(0) + 0.35, 3)])]
    ladder = {"id": "loft", "inside": True, "at": [round(SIDE + 0.3, 3), round(z(0) - 0.1, 3)], "face": "+x", "from": 0.0, "to": LOFT, "width": 0.45}
    ups = [up("clerk", "clerk", "liveryman", [1.3, FLOOR, 1.7], [2.7, 1.7]), up("mend", "mend_harness", "liveryman", [xe + 0.9, FLOOR, 1.3], [xe + 2, 1.3]),
           up("measure", "measure_feed", "liveryman", [xe + 1.2, FLOOR, z(1) + 1.6], [xe + 2.5, z(1) + 1.6]),
           up("saddle", "saddle_horse", "liveryman", [mid, 0.02, z(2)], [mid, 0]), up("way", "stand", "liveryman", [1.6, 0.02, cross], [-2, cross]),
           up("fork_w", "fork_stall", "drifter", [2.2, 0.09, z(1) + 0.76], [0, z(1) + 0.76]),
           up("fork_e", "fork_stall", "drifter", [W32 - 2.2, 0.09, z(2) + 0.76], [W32, z(2) + 0.76]), up("bed", "sleep", "drifter", [1.8, LOFT, D - 1.6], [4, D - 1.6]),
           up("hay_door", "watch", "drifter", [mid, LOFT, 0.75], [mid, -5])]
    spec, _ = barn("livery_b", "B, broadside: a 32 x 82 ft barn along Main Street to the corner, its gable to the North-South Street.", SIDE, AISLE, L, D,
                   "gable", west, east, front, back, stalls, rooms, parts, floors, runs, chutes, ladder, {"walls": ["front", "back"], "x": mid, "y": round(LOFT + 1.83 + 0.15 + 0.09, 3)}, use_points=ups)
    site = {"title": "B. Broadside on the corner", "buildings": [{"spec": "livery_b", "at": [26.2, 0.1], "turn": -90}],
            "corral": {"at": [10.0, 14.5], "size": [16.0, 20.0], "gate_at": 2.4},
            "fences": [{"from": [0.3, 9.9], "to": [0.3, 34.5]}], "troughs": [[14.0, 12.6]], "rigs": [["buckboard", 5.2, 13.2, 0], ["freight_wagon", 5.2, 18.5, 0]],
            "horses": [[14.0, 20.0, 30], [18.6, 24.0, 200], [22.0, 18.0, 100]],
            "stall_horses": [["livery_b", "west_a", 1], ["livery_b", "west_a", 4], ["livery_b", "west_b", 2], ["livery_b", "east_a", 0], ["livery_b", "east_b", 2]],
            "men": [[12.0, -1.5]], "wall_sign": {"at": [18.9, -0.02], "y": [3.1, 3.95], "text": "LIVERY"}}
    return [spec], site


def option_c():
    """The wagon yard: a gate on Main Street, a small office front on the corner, a hay barn across the back
    with an open shed of stalls along its yard side."""
    side, aisle = 7 * FT, 10 * FT
    W = round(2 * side + aisle, 3)   # 24 ft
    n = 5
    D = round(n * BAY, 3)            # 50 ft
    L = [END] + [round(k * BAY, 3) for k in range(1, n)] + [round(D - END, 3)]
    z = lambda k: k * BAY
    xe = side + aisle + P
    mid = W / 2
    west = [win(z(k) + BAY / 2, 0.6, 0.45, 2.0, lights=1) for k in range(1, 5)] + [door(1.5, 1.2)]
    east = [win(z(k) + BAY / 2, 0.6, 0.45, 2.0, lights=1) for k in range(5)]
    front = [bigdoor(mid, 2.75), hay(mid, 1.22, 1.52)]
    back = [bigdoor(mid, 2.75), hay(mid, 1.22, 1.52)]
    stalls = [{"id": "box_a", "side": "east", "z": [z(1), z(2)], "kind": "box"}, {"id": "box_b", "side": "east", "z": [z(2), z(3)], "kind": "box"},
              {"id": "box_c", "side": "east", "z": [z(3), z(4)], "kind": "box"},
              {"id": "shed", "side": "west_out", "z": [z(1), z(5) - 0.1], "kind": "standing", "n": 8}]
    parts = [part("feed_side", (xe, 0.1), (xe, z(1) - P), [door(1.4, 1.1)]), part("feed_back", (xe, z(1) - P), (W - 0.1, z(1) - P), [])]
    floors = [room_floor("ground_feed", xe - 0.06, W - 0.12, 0.12, z(1) - 0.1)]
    runs = runs_for(xe - 0.06, W - 0.16, [0.4, 1.6, 2.85])
    rooms = [
        {"id": "feed", "level": "ground", "rect": [round(xe, 3), 0.1, round(W - 0.1, 3), round(z(1) - P, 3)], "use": "oats, corn, bran, the cutter"},
        {"id": "passage", "level": "ground", "rect": [0.1, 0.1, round(side + aisle, 3), round(D - 0.1, 3)], "use": "the hire rigs under cover; saddle and hitch"},
        {"id": "boxes", "level": "ground", "rect": [round(side + aisle, 3), round(z(1), 3), round(W - 0.1, 3), round(D - 0.1, 3)], "use": "3 box stalls"},
        {"id": "loft", "level": "upper", "rect": [0.1, 0.1, round(W - 0.1, 3), round(D - 0.1, 3)], "use": "hay; Wiley's bed at the west end"}]
    chutes = [("ladder_hole", [round(side + 0.12, 3), round(z(1) - 0.55, 3), round(side + 0.95, 3), round(z(1) + 0.35, 3)]),
              ("hay_hole", [round(mid - 0.6, 3), round(z(3) + 0.8, 3), round(mid + 0.6, 3), round(z(3) + 2.0, 3)])]
    ladder = {"id": "loft", "inside": True, "at": [round(side + 0.3, 3), round(z(1) - 0.1, 3)], "face": "+x", "from": 0.0, "to": LOFT, "width": 0.45}
    shed = [{"id": "shed", "kind": "open_lean_to", "wall": "west", "rect": [-3.2, 0.1, 0.0, round(D - 0.1, 3)], "high": 3.2, "low": 2.35,
             "posts": [[-3.1, round(0.25 + k * (D - 0.5) / 5, 3)] for k in range(6)]}]
    ups = [up("measure", "measure_feed", "liveryman", [xe + 0.7, FLOOR, 1.4], [xe + 2, 1.4]), up("saddle", "saddle_horse", "liveryman", [mid, 0.02, z(2)], [mid, 0]),
           up("box", "tend_horse", "liveryman", [W - 1.2, 0.02, z(1) + 1.5], [W, z(1) + 1.5]), up("bed", "sleep", "drifter", [1.6, LOFT, D - 1.6], [4, D - 1.6])]
    hb, _ = barn("livery_c_barn", "C, the wagon yard: its hay barn, 24 x 50 ft across the back of the yard, eight open stalls under a shed on the yard side.", side, aisle, L, D,
                 "gable", west, east, front, back, stalls, rooms, parts, floors, runs, chutes, ladder, {"walls": ["front"], "x": mid, "y": round(LOFT + 1.52 + 0.15 + 0.09, 3)}, shed, use_points=ups)
    # the office front: 20 x 24 ft, one storey under a false front
    HW, HD = 6.096, 7.315
    fl = round(SILL_TOP + 0.14 + BT, 3)
    f = frame()
    hz = 3.66
    house = {
        "_doc": "C, the wagon yard: the office front on the corner, 20 x 24 ft: the office, the harness room behind it. Written by experiments/building_lab/livery/make_spec.py (#2189).",
        "format": 1, "id": "livery_c_house", "identity": hb["identity"],
        "lot": {"at": [0, 0, 0], "facing": 0, "width": HW, "depth": HD, "walk": False},
        "levels": {"ground": {"top": fl}, "upper": {"top": 3.0}, "plate": 2.85, "false_front": 4.9, "roof_pitch": PITCH, "roof_from": 0.1, "roof_to": round(HD + 0.35, 3)},
        "frame": dict(f, rafters=dict(f["rafters"], collar_every=2)),
        "girders": {"z": [1.83, 3.66, 5.49]},
        "floors": [{"id": "ground", "level": "ground", "rect": [0.12, 0.12, round(HW - 0.12, 3), round(HD - 0.12, 3)], "joists": "z"}],
        "walls": [
            {"id": "front", "line": [[0, 0], [HW, 0]], "out": "-z", "top": 4.9, "outside": SIDING, "inside": [], "ribbon": False,
             "openings": [door(1.5), win(4.1, 1.0, 1.4, 0.75)]},
            {"id": "back", "line": [[0, HD], [HW, HD]], "out": "+z", "top": "gable", "outside": SIDING, "inside": [], "ribbon": False, "openings": [door(1.5)]},
            {"id": "west", "line": [[0, 0], [0, HD]], "out": "-x", "top": "plate", "outside": SIDING, "inside": [], "ribbon": False, "openings": [win(1.9, 0.76, 0.9, 1.0), win(5.4, 0.76, 0.9, 1.0)]},
            {"id": "east", "line": [[HW, 0], [HW, HD]], "out": "+x", "top": "plate", "outside": SIDING, "inside": [], "ribbon": False, "openings": [win(1.9, 0.76, 0.9, 1.0), win(5.4, 0.76, 0.9, 1.0)]},
            {"id": "cross", "partition": True, "level": "ground", "line": [[0.1, hz], [HW - 0.1, hz]], "gap": 0.45, "inside": [{"side": "+", "finish": "boards"}], "openings": [door(3.0)]}],
        "stairs": [], "fixtures": [], "furniture": [], "ladders": [], "outbuildings": [], "front": {"sign": "LIVERY", "sign_from": 3.3, "sign_width": 3.6},
        "rooms": [{"id": "office", "level": "ground", "rect": [0.1, 0.1, HW - 0.1, hz], "use": "hire, board, the slate and the ledger"},
                  {"id": "harness", "level": "ground", "rect": [0.1, hz, HW - 0.1, HD - 0.1], "use": "harness and saddles; Hiram's cot and stove"}],
        "lamps": {"kit": []}, "use_points": [up("clerk", "clerk", "liveryman", [3.6, fl, 2.4], [1.5, 0]), up("mend", "mend_harness", "liveryman", [4.4, fl, 5.4], [6, 5.4])],
        "light": hb["light"], "materials": materials(), "inside_finish": {}, "sources": hb["sources"]}
    site = {"title": "C. The wagon yard", "buildings": [{"spec": "livery_c_house", "at": [20.2, 0.0], "turn": 0}, {"spec": "livery_c_barn", "at": [21.0, 14.6], "turn": -90}],
            "corral": {"at": [6.0, 23.2], "size": [20.0, 12.0], "gate_at": 2.4},
            "fences": [{"from": [0.2, 0.2], "to": [10.6, 0.2]}, {"from": [15.2, 0.2], "to": [20.1, 0.2]}, {"from": [0.2, 0.2], "to": [0.2, 22.0]}, {"from": [26.2, 7.5], "to": [26.2, 22.0]}],
            "gate": {"at": [12.9, 0.2], "width": 4.4, "height": 4.2, "text": "LIVERY"}, "troughs": [[8.0, 6.0]],
            "rigs": [["freight_wagon", 4.2, 4.6, 20], ["buckboard", 17.2, 5.6, -70]], "horses": [[12.0, 27.0, 30], [18.0, 30.0, 200]],
            "stall_horses": [["livery_c_barn", "shed", 1], ["livery_c_barn", "shed", 3], ["livery_c_barn", "shed", 4], ["livery_c_barn", "shed", 6]],
            "men": [[12.9, -1.5]]}
    return [house, hb], site


def main():
    os.makedirs(OUT, exist_ok=True)
    sites = {"_doc": "Each layout on its lot (site metres: x east from the lot's west line, z back from Main Street's front line). make_spec.py's.",
             "lot": [LOT_W, LOT_D, LOT_BACK]}
    for key, fn in (("a", option_a), ("b", option_b), ("c", option_c)):
        specs, site = fn()
        for s in specs:
            with open(os.path.join(OUT, s["id"] + ".json"), "w") as fh:
                json.dump(s, fh, indent=1)
                fh.write("\n")
        sites[key] = site
    with open(os.path.join(OUT, "sites.json"), "w") as fh:
        json.dump(sites, fh, indent=1)
        fh.write("\n")


if __name__ == "__main__":
    main()
