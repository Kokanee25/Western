#!/usr/bin/env python3
"""Writes config/buildings/undertaker.json (#1174, the building lab's step 2) from the numbers below.

RECIPE.md (saloon B): "write the spec with a script while its numbers move, then keep only the JSON".
The frame's common parts (sill, joists, studs, plates, rafters) are the doctor's (a one-storey balloon
frame under common rafters, Bell 1858, Woodward 1865, Hodgson 1883); what's the undertaker's own is
here. Run: python3 experiments/building_lab/undertaker/make_spec.py
"""
import copy
import json
import math
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
DOC = json.loads((ROOT / "config/buildings/doctor.json").read_text())
FT = 0.3048

# --- the shell (#1857, Sean's plan B on #1864: 40 x 50 ft, one storey, low loft, a false front) -------
# The 1882 shop was 32 x 50 ft (Sean, #1171); re-planned 8 ft wider into the yard for the longest front window (the
# outlaws' coffins stood up and a body laid out on show). Its west wall stays on the junk alley; its EAST corner (the
# building's x 0) moves 2.438 m into the yard, so what stood still in the world is at x + E in the new building.
W = round(40 * FT, 3)          # 12.192 across the front (building x from its EAST corner westward)
E = round(W - 32 * FT, 3)      # 2.438: the old east corner's x
D = round(50 * FT, 3)          # 15.24 front to back
FLOOR = 1.15                   # the walk's top (valley.json undertaker walk.h)
BOARD = 0.022
JOIST = 0.235
SILL = 0.15
FOUND_TOP = round(FLOOR - BOARD - JOIST - SILL, 3)   # 0.743
PLATE = round(FLOOR + 11 * FT, 3)                     # 11 ft to the ceiling: 4.503
UPPER = round(PLATE + JOIST + BOARD, 3)               # the loft's boards
PITCH = 26.57                                         # 6/12: a low loft
FALSE_FRONT = 7.6
CELLAR_FLOOR = -1.6                                   # its flags' top at -1.52 (2.41 m clear to the joists)
FLAGS_TOP = round(CELLAR_FLOOR + 0.08, 3)
CEL_Z0 = round(25 * FT, 3)                            # 7.62: the cellar under the back half
T = 0.45                                              # the foundation's thickness
# Two girders on the partitions' lines (each carries its wall and the loft's summer beam over it): the floor's 2x10
# joists span 4.37, 3.5 and 4.32 m, inside the Wood Handbook's 4.47 m for Douglas fir 2x10 at 16 in (40 lb/ft2, L/360).
GIRDERS = [4.37, 7.87]  # each on a floor board's middle (its wall's studs on one board over the joists' ends)
SPLIT_X = 4.37                 # the viewing room (east, by the yard) | the showroom (west), a bearing wall
BODY_X = 7.87                  # the workroom (east) | the body room and the stock room (west), a bearing wall
FRONT_Z = 6.2                  # the front rooms' back wall (the workroom's front)
WORK_Z1 = 11.9                 # the workroom's back wall (his room and the stock room behind)
# The body room (#1857: "the hatch away from doors and the walk, where a body can be lowered"): the trap in its middle,
# a coffin's length along z, 0.95 m and more clear all round; the cellar stair boxed along the alley wall, going down
# toward the back from the room's front, so the trap and the stair are apart and neither is on a walk.
TRAP = [8.92, 8.2, 9.76, 10.5]           # (its long edges on board joints: the rows step 0.14 from x 0.1)
STAIR_HEAD = [10.94, 8.0]      # its top tread's edge and its east side (it goes down toward +z); 0.8 wide to x 11.74
STAIR_RISERS, STAIR_GOING = 12, 0.24
STAIR_HOLE = [10.94, 8.0, 11.74, 10.4]   # the floor's opening over it, long enough for 2 m of headroom going down
BOX_X = 10.86                  # the well's rail along its open side (the body room's edge)
SIDE_DOOR_Z = 10.36            # the workroom's side door to the yard ramp (its middle)
BULK_Z = [12.8, 13.8]          # the bulkhead's passage through the east wall: behind the ramp, clear of its foot
CELLAR_POSTS = [[4.37, 11.43], [7.87, 11.43]]  # one post a girder, abreast of the embalming table (#1897: the back pair at z 12.55 stood at the corners of the way from the bulkhead)
EMBALM_AT = (6.12, 12.15)      # the embalming table's middle, along x beside the way in from the bulkhead (#1897: a body carried straight in and set across onto it; the posts beside its ends)
# The yard's ground over the lot (README's probe: falls east ~0.12 m in 22 m, rises 0.6 m front to
# back), as a plane in the building's space: y = a + b x + c z (x west, z back), y 0 the walk's street edge.
# (The plane's a moves with the origin: 0.0055 m a metre east of the old corner.)
PLANE = [round(-0.0055 * E, 4), 0.0055, 0.034]
LOT_EAST = round(-(128.0 - (115.784 + E)), 3)   # -9.778: the lot's east edge (world x 128) in the building's x

def gy(x, z):
    return PLANE[0] + PLANE[1] * x + PLANE[2] * z


def r3(v):
    return round(v, 3)


def boards(level="ground"):
    return {"level": level, "finish": "boards"}


spec = {
    "_doc": "The undertaker and cabinetmaker's (#1141, Sean's brief; #1174 steps 2-6; the building lab's fifth). Format 1 (../../experiments/building_lab/FORMAT.md) with what a cellar of rooms needs (each marked NEW, built in step 3). Target sheet: experiments/building_lab/undertaker/sheet/ (Sean OK 2026-11-23, #1173); Sean's answers on #1171: white clapboard, near-black trim; a 32 x 50 ft one-storey false-front shop with a low loft on the lot's WEST half (re-planned 40 x 50 ft, #1857/#1864: the showroom and its long street window, the viewing room, the body room with the corpse trap and the railed stair well, the workroom, his room and the stock room; the cellar one open room), the yard east with a wagon gate and the hearse shed at its back; the cellar under the back half by a steep stair down from the body room and by bulkhead doors in the yard against the east wall. Sizes from this spec only, never off the pictures (README's list of where the sheet strays). Written by make_spec.py. SPACE: on its north-side lot the building faces south (facing 180), so its x runs from its EAST corner (the yard's) westward, its z back (north) from the front wall's outer stud face; the side walls are named by what they face, 'yard' (east) and 'alley' (west).",
    "format": 1,
    # How dusty its rooms are, its age and how it's kept (#1576 SunShafts.dust_of; WearContext, #1631): kept here so a
    # regenerated spec keeps it (U14's dropped the hand-added line).
    "use": {"years": 20, "clean": 0.25, "_doc": "How dusty its rooms are (#1576 SunShafts.dust_of; the wear context's age and clean, docs/briefs/material-layers.md): twenty years of sawdust and lime in the workroom; the front rooms dusted for the mourners."},
    "id": "undertaker",
    "identity": {
        "owner": "the town's undertaker and cabinetmaker, a quiet careful man who came up from Denver with a wagon of tools in 1880; he makes the town's furniture and its coffins, and buries its dead",
        "trade": "an undertaker and cabinetmaker (undertakers made the coffins): he sells coffins and furniture from the showroom, shows the dead to the street in his long window, lays them out in the viewing room, builds coffins in the workroom, lowers the bodies through the body room's trap to the cellar (one room: the embalming table, the ice, the coffins), drives the hearse, and lives in the back room",
        "means": "modest and steady: a frame shop of sawn lumber put up by himself in 1880, painted white with black trim as his trade wants, the cellar dug and walled before the frame went up",
        "age_and_repair": "two years: the paint fresh in front and dusty at the foot, the yard side splashed; the workroom floor worn pale to the side door and the hatch; the cellar's lime wash stained with damp",
        "clues": ["a small polished pine coffin on a stand in the window, black blinds half drawn", "planks seasoning in the loft and against the workroom wall", "a short plank ramp from the side door to the yard: coffins go out that way", "sawdust trodden up from the cellar's stair onto the workroom floor", "the hearse's shed door hanging open on the yard, the horse in its stall"],
        "class": "common",
        "built": 1880,
        "now": 1882,
    },
    "lot": {
        "_doc": "valley.json town.north 'undertaker' (x 106.0-128.0, 22 m = 72 ft, depth 18): the building on the lot's WEST 40 ft against the junk alley (#1857: 32 ft till Sean's plan B, #1864) (alley_n8, its siding's face 3 cm inside the lot's line, world x 106.03), the yard east of it to the lot's edge (world 128.0) where Main Street ends. The front wall's face on the town's front line (z -10.05). Its floor is its walk's top (walk.h 1.15 over the ground at the walk's street edge, ValleyTown), `at`'s y the ground there. No pad (Sean's walk 'on posts 1.15 m over the dirt'): the ground under it rises ~0.6 m front to back and falls ~0.1 m west to east (`ground.plane`, README's probe, checked by the test against ValleyTerrain); the foundation shows 0.75 m at the front, ~0.25 at the back.",
        "valley_lot": "undertaker",
        "side": "north",
        "at": [r3(115.784 + E), -0.4, -10.05],
        "facing": 180,
        "width": W,
        "depth": D,
        "yard": [LOT_EAST, 0.0, 0.0, 18.0],
        "ground": {"plane": PLANE, "_doc": "the yard's ground (building space): y = a + b x + c z; the side fence, the ramp, the bulkhead and the hearse shed stand on it"},
        "footprint_with_stair": [LOT_EAST, -0.3, W, 18.0],
        "walk_h": FLOOR,
        "yard_name": "YARD",
        "yard_front": {
            "_doc": "the walk ends at the building (valley.json undertaker walk.span); a picket fence on the front line with a wagon gate 10 ft wide on 4x4 posts (the hearse out to Main Street), a board fence down the yard's east edge where the street ends",
            "fence_z": 0.0,
            "gate": [-8.45, -5.4],
            "side_fence": {"_doc": "a 6 ft board fence down the yard's east edge, from the front line to the lot's back, its posts on the rising ground (lot.ground.plane)", "x": r3(LOT_EAST + 0.1), "z": [0.0, 18.0], "h": 1.8},
        },
    },
    "levels": {
        "_doc": "One storey: the floor at the walk's top (1.15 m: the street's low end); 11 ft to the ceiling; the loft's 2x10 joists on the plates, boarded (a low loft for seasoning coffin boards, under a 6/12 roof: 2 m at the ridge); the false front 7.6 m over the walk's street edge, hiding the gable. The cellar's floor 1.6 m under the street edge's ground (its flags' top -1.52: 2.41 m clear to the joists, 2.26 under the girders: 'cold and low').",
        "cellar": {"floor": CELLAR_FLOOR, "top": FLAGS_TOP},
        "ground": {"top": FLOOR},
        "upper": {"top": UPPER},
        "plate": PLATE,
        "false_front": FALSE_FRONT,
        "roof_pitch": PITCH,
        "roof_from": 0.05,
        "roof_to": r3(D + 0.35),
    },
    "frame": copy.deepcopy(DOC["frame"]),
    "girders": {"_doc": "Two lines front to back under the floor's joists (spans 4.37, 3.5, 4.32 m), on stone piers at 6 ft, under the two bearing partitions; in the cellar on a post each, abreast of the embalming table (#1857: one open room; #1897: the way from the bulkhead clear): 8x10 for their 3.6 m spans.", "x": GIRDERS},
}
fr = spec["frame"]
fr["_doc"] = "A balloon-framed one-storey shop (Bell 1858; Woodward 1865, 'Balloon Frames'): 2x4 studs at 16 in from the sill to a doubled plate, the floor's 2x10 joists on the sills and two girders, the false front's studs run up to its cornice, a roof of common rafters (Hodgson 1883) tied by the loft's joists, which break over two summer beams on posts (a 32 ft span). Dressed sizes, metres [width, depth]; spans to checks.gd's sizing (the Wood Handbook's figures, 40 lb/ft2, L/360). The cellar's walls rubble stone in lime, 18 in."
fr["foundation"].update({"_doc": "rubble stone laid in lime mortar, 18 in thick, 2 ft under the street edge's ground; where it walls the cellar, down to the cellar's floor", "top": FOUND_TOP, "bottom": -0.6})
fr["girder"]["pier_every"] = 1.83
fr["ceiling_joist"]["_doc"] = "the loft's floor joists, 2x10 at 16 in across the building on the plates, broken over the two summer beams (spans 3.25 m), each spiked to a rafter's foot: the roof's tie"
fr["rafters"].update({"_doc": "2x6 at 24 in, 6/12, birdsmouthed on the plates, against a 1x8 ridge board, a collar on every second pair; 1x6 boards across them; 12 in eaves at the sides; the front's gable behind the false front.", "collar_down": 0.1})

fr = spec["frame"]
fr["_doc"] = "A balloon-framed one-storey shop (Bell 1858; Woodward 1865, 'Balloon Frames'): 2x4 studs at 16 in from the sill to a doubled plate, the floor's 2x10 joists on the sills and two girders, the false front's studs run up to its cornice, a roof of common rafters (Hodgson 1883) tied by the loft's joists, which break over two summer beams on the bearing partitions and posts (a 40 ft span, #1857). Dressed sizes, metres [width, depth]; spans to checks.gd's sizing (the Wood Handbook's figures, 40 lb/ft2, L/360). The cellar's walls rubble stone in lime, 18 in."
fr["foundation"].update({"_doc": "rubble stone laid in lime mortar, 18 in thick, 2 ft under the street edge's ground; where it walls the cellar, down to the cellar's floor", "top": FOUND_TOP, "bottom": -0.6})
fr["girder"]["pier_every"] = 1.83
fr["girder"]["section"] = [0.2, 0.25]  # 8x10 (#1897: a post a girder in the cellar, its spans 3.6 m)
fr["ceiling_joist"]["_doc"] = "the loft's floor joists, 2x10 at 16 in across the building on the plates, broken over the two summer beams (spans to 4.3 m), each spiked to a rafter's foot: the roof's tie"
fr["rafters"].update({"_doc": "2x6 at 24 in, 6/12, birdsmouthed on the plates, against a 1x8 ridge board, a collar on every second pair; 1x6 boards across them; 12 in eaves at the sides; the front's gable behind the false front.", "collar_down": 0.1})

# --- the cellar (#1857: one open room; Sean 2026-12-10 "no way to move a body around it") -----------
spec["cellar"] = {
    "_doc": "Under the back half (25 ft back to the back wall), 40 x 25 ft inside the house's foundation, rubble walls lime-washed, stone flags: ONE open room (#1857, Sean: the three plank rooms left no way to carry a body round). Four posts under the girders. The stair comes down the west wall from the body room's box (12 risers of 0.22 on 0.24 goings, 43 degrees), its foot by the table; the trap beside it (a body lowered on the hoist lands clear of everything); the bulkhead's passage in the east wall behind the ramp. The embalming table in the middle, a walk all round it; the stores along the walls.",
    "rect": [0.0, CEL_Z0, W, D],
    "posts": CELLAR_POSTS,
    "flag": 1.0,
    "courses": True,
    "_courses": "#1502: the flags laid in courses of their own depths, each flag its own length, the joints broken (a 1 m grid read as tiles)",
    "dig": True,
    "_dig": "NEW (CellarDig): in the valley the ground under it and the bulkhead's areaway is dug to its floor (Ground's dug tiles), the cut's edge inside the walls' stone",
    "stair": {"head": STAIR_HEAD, "dir": "-z", "width": 0.8, "risers": STAIR_RISERS, "going": STAIR_GOING, "rail": "both",
              "_doc": "#1857: down toward the back along the alley wall, a rail round its well on the floor (along BOX_X and across its foot end), a rail each side of the stair"},
}
# The bulkhead (src/structures/bulkhead.gd): the stone areaway against the yard wall, its steps
# down from the yard to the cellar's floor and the pair of slanted doors over it, standing open.
grade = r3(gy(-1.2, sum(BULK_Z) / 2))
spec["bulkhead"] = {
    "_doc": "The cellar's outside door in the yard against the east wall, as the New England hatchway: a stone areaway (cheek walls and an end wall of the cellar's rubble, from its floor to a course over the yard), wooden steps down it (10 risers), a timber lintel over the passage through the foundation, and on the cheeks a pair of slanted plank doors on a frame, high at the house wall, low at the yard, hinged at the cheeks and standing open. Coffins in and out without the house's stair. (#1857: behind the side door's ramp, its foot clear of the pit.)",
    "wall": "yard",
    "z": BULK_Z,
    "out": 2.45,
    "grade": grade,
    "cheek": 0.3,
    "risers": 10,
    "going": 0.24,
    "high": r3(FOUND_TOP - 0.02),
    "low": r3(grade + 0.2),
    "lintel": 0.2,
    "open": True,
    "wood": "rough",
}
spec["side_ramp"] = {
    "_doc": "The workroom's side door 'at grade (a short ramp)' (Sean, #1171): a plank ramp from the door's sill down to the yard, 1 in 5 (a coffin on a hand truck), on two stringers notched over the sill and footed on a stone in the yard; cleats across it for the feet. The hearse stands at its foot.",
    "wall": "yard",
    "at": SIDE_DOOR_Z,
    "width": 1.6,
    "run": r3((FLOOR - gy(-2.0, SIDE_DOOR_Z)) * 5.0),
    "dir": "-x",
    "wood": "rough",
}

spec["floors"] = [
    {"id": "ground", "level": "ground", "rect": [0.1, 0.1, r3(W - 0.1), r3(D - 0.1)], "joists": "x", "look": "wood:int_floor",
     "openings": [
         {"id": "trap", "rect": TRAP, "hatch": 2, "shut": True, "_doc": "#1857: the body room's trap over the cellar, a coffin's length along z, its two leaves shut flush in the floor (opened to lower a body on the hoist)"},
         {"id": "stair", "rect": STAIR_HOLE, "_doc": "#1857: the cellar stair's well, boxed on its open side"},
     ],
     "blocking": [{"z": [r3(SPLIT_X - 0.07), r3(SPLIT_X + 0.07)], "sole": True, "_doc": "#1857: the sole the viewing room's bearing wall stands on, over the east girder (the hotel's, #1220: its door's studs on one board bent it)"},
                  {"z": [r3(BODY_X - 0.07), r3(BODY_X + 0.07)], "sole": True, "_doc": "#1857: the sole the body room's and stock room's bearing walls stand on, over the west girder"},
                  [0.15, 0.2], [r3(W - 0.2), r3(W - 0.15)]]},  # (#1897 blind review: solid blocks between the joists' ends over the side walls' stone: the cellar saw daylight through each bay)
    {"_doc": "the loft over the whole building on frame.ceiling_joist (2x10), boarded: coffin boards seasoning; its scuttle in the workroom's ceiling", "id": "attic", "level": "upper", "rect": [0.02, 0.1, r3(W - 0.02), r3(D - 0.1)], "joists": "x", "joist": "ceiling_joist",
     "openings": [{"id": "scuttle", "rect": [5.6, 10.4, 6.4, 11.0], "leaves": 1}], "breaks": GIRDERS},
]
# Posts on the girders through slots in the floor, between its joists (joists at 0.145 + 0.406 k).
GP = lambda z: {"z": z, "girder": True, "size": 0.1}
spec["summer_beams"] = [
    {"_doc": "the loft's joists break over two summer beams (6x10 cased in the ceiling) on the girders' lines: over the bearing partitions where they stand (the viewing room's wall; the body room's and stock room's), on 4x4 posts through slots in the floor on the girders elsewhere (one by the workroom's front wall, one in its middle, one in his room, one in the showroom), let into the back wall",
     "id": "loft_e", "x": SPLIT_X, "z": [0.1, r3(D - 0.1)], "section": [0.15, 0.235], "posts": [GP(6.438), GP(9.686), GP(13.34), [r3(D - 0.15), 0.1]]},
    {"id": "loft_w", "x": BODY_X, "z": [0.1, r3(D - 0.1)], "section": [0.15, 0.235], "posts": [[0.05, 0.1], GP(6.438), [r3(D - 0.15), 0.1]], "_post_doc": "#1857: its middle post on the body room's wall line behind the showroom's back wall (at z 4.9 it stood in the showroom on the way from the viewing room's door to the body room's: the film's walker caught on it, the blind player named it)"},
]

spec["ceilings"] = copy.deepcopy(DOC["ceilings"])
spec["inside_finish"] = {
    "_doc": DOC["inside_finish"]["_doc"],
    "boards": "judged",
    "skirting": 0.2,
    # #928: the cellar's rubble walls whitewashed inside (the library's rubble_whitewash, PL2), from its
    # flags to the foundation's top; outside, the foundation the plain rubble (rubble_stone, S1).
    "regions": [{"id": "cellar", "rect": [r3(T + 0.01), r3(CEL_Z0 + T / 2 + 0.01), r3(W - T - 0.01), r3(D - T - 0.01)],
                 "y": [FLAGS_TOP, FOUND_TOP], "finish": "rubble_whitewash"}],
}

# --- walls ------------------------------------------------------------------------------------------
LAP = {"siding": "lap", "wood": "painted_white", "exposure": 0.1}
ins = lambda a, b: [{"level": "ground", "from": a, "to": b, "finish": "boards"}, {"level": "upper", "from": a, "to": b, "finish": "rough"}]
# (#1707: the side walls' inside in three stretches, the workroom's its own (s1): its wide white boards, `inside_work`)
ins3 = lambda a, b: [{"level": "ground", "from": a, "to": FRONT_Z, "finish": "boards"}, {"level": "ground", "from": FRONT_Z, "to": WORK_Z1, "finish": "boards"},
                     {"level": "ground", "from": WORK_Z1, "to": b, "finish": "boards"}, {"level": "upper", "from": a, "to": b, "finish": "rough"}]
win = lambda at, w, h, sill, lights=4, **k: dict({"type": "window", "level": "ground", "at": at, "width": w, "height": h, "sill": sill, "lights": lights}, **k)
PART = [{"side": "-", "finish": "boards"}, {"side": "+", "finish": "boards"}]
DOOR_X = 6.95   # the street doors clear of loft_w's front post (x 7.9); valley.json walk.door_x 111.272
SHOW_WIN = [8.7, 11.8]  # the showroom's long street window (#1864: the upright coffins and a body laid out on show)
spec["walls"] = [
    {"_doc": "The front, to the street: the false front's studs to its cornice; a pair of glazed doors (4 ft 6 in) under a transom into the showroom; the showroom's long window west of them (#1857/#1864: 3.1 m, its sill low, the coffins stood up behind the glass and a body laid out in front of them), a smaller one east of them; the viewing room's, its drapes drawn.",
     "id": "front", "line": [[0, 0], [W, 0]], "out": "-z", "top": FALSE_FRONT, "outside": LAP, "inside": ins(0.1, r3(W - 0.1)),
     "openings": [
         {"type": "door", "level": "ground", "at": DOOR_X, "width": 1.37, "height": 2.67, "glazed": True, "transom": 0.4, "leaves": 2, "_doc": "the street doors: a glazed pair, a transom light over them"},
         win(2.15, 1.52, 2.13, 0.46, drawn=0.85, _doc="the viewing room's window (its drapes drawn: the share of its sky they keep out, RoomLight)"),
         win(5.25, 1.22, 2.13, 0.46, _doc="the showroom's small window east of the doors"),
         win(r3(sum(SHOW_WIN) / 2), r3(SHOW_WIN[1] - SHOW_WIN[0]), 2.23, 0.3, 6, _doc="the showroom's long window: the dead shown to the street (Sean, #1806, #1864)"),
     ], "ribbon": False},
    {"_doc": "The back, to the back lot: the stock room's door (goods in) and his room's window; the loft's small window in the gable.",
     "id": "back", "line": [[0, D], [W, D]], "out": "+z", "top": "gable", "outside": LAP, "inside": ins(0.1, r3(W - 0.1)),
     "openings": [
         {"type": "door", "level": "ground", "at": 8.5, "width": 0.86, "height": 2.03, "leaf": "inward"},
         win(3.0, 0.76, 1.37, 0.84),
         win(r3(W / 2), 0.61, 0.76, 0.5, 2, level="upper", _doc="the loft's window over the back lot"),
     ], "ribbon": False},
    {"_doc": "The east side, to his yard: the viewing room's window (drapes drawn), the workroom's window and its wide side door (a pair of plank leaves, 5 ft) at the ramp's head, his room's window. The bulkhead against its foundation behind the ramp (`bulkhead`).",
     "id": "yard", "line": [[0, 0], [0, D]], "out": "-x", "top": "plate", "outside": LAP, "inside": ins3(0.1, r3(D - 0.1)),
     "openings": [
         win(3.0, 0.91, 1.83, 0.66, drawn=0.85, _doc="the viewing room's yard window (its drapes drawn)"),
         win(7.8, 0.91, 1.83, 0.66),
         {"type": "door", "level": "ground", "at": SIDE_DOOR_Z, "width": 1.52, "height": 2.29, "leaves": 2, "_doc": "the workroom's side door: two plank leaves, opening in"},
         win(13.6, 0.76, 1.37, 0.84),
     ], "ribbon": False},
    {"_doc": "The west side, to the junk alley: the showroom's window, the body room's (light over the trap), the stock room's.",
     "id": "alley", "line": [[W, 0], [W, D]], "out": "+x", "top": "plate", "outside": LAP, "inside": ins3(0.1, r3(D - 0.1)),
     "openings": [win(3.0, 0.76, 1.52, 0.76, drawn=0.3, _doc="the showroom's alley window (drapes tied back, the blind a third down)"), win(7.3, 0.91, 1.83, 0.66), win(13.6, 0.76, 1.37, 0.84)], "ribbon": False},
    # The ground floor's partitions (#1857).
    {"_doc": "the viewing room's wall, on the east girder's line: it carries the loft's joists over the front rooms; its door opposite the bier's middle (#1857 walk-through: a coffin carried straight in and onto it, and out again; behind the rows it could not turn)", "id": "view_w", "line": [[SPLIT_X, 0.1], [SPLIT_X, r3(FRONT_Z - 0.05)]], "partition": True, "level": "ground", "bearing": True,
     "inside": PART, "openings": [{"type": "door", "at": 2.6, "width": 1.22, "height": 2.13, "leaves": 2, "leaf": "outward", "_doc": "#1857: a pair of parlour doors (4 ft) opening into the showroom, the coffin carried in between them; one leaf swung into the viewing room stood in the walk round the bier"}]},
    {"_doc": "the workroom's front wall across the width: the showroom's door, a coffin's width (the viewing room's door to the workroom shut up after the blind walk-through, #1857: the family heard the shop and walked into it); the body room's to the showroom (#1857 walk-through: a coffin up from the trap goes straight through to the viewing room, not round by the workroom's two doors)", "id": "work_f", "line": [[0.1, FRONT_Z], [r3(W - 0.1), FRONT_Z]], "partition": True, "level": "ground", "bearing": False,
     "inside": PART, "openings": [{"type": "door", "at": 6.5, "width": 1.07, "height": 2.13}, {"type": "door", "at": 8.6, "width": 1.22, "height": 2.13, "hinge": "end", "_doc": "4 ft: a coffin and its bearers; its leaf hung on its west jamb, off the line from the viewing room's door (#1857: the film's walker caught on it)"}]},
    {"_doc": "the body room's wall, on the west girder's line (it carries the loft's joists): its door near the front, a coffin's width, from the workroom", "id": "body_e", "line": [[BODY_X, r3(FRONT_Z + 0.05)], [BODY_X, r3(WORK_Z1 - 0.05)]], "partition": True, "level": "ground", "bearing": True,
     "inside": PART, "openings": [{"type": "door", "at": 0.85, "width": 1.22, "height": 2.13, "_doc": "4 ft: a body on its board and its bearers"}]},
    {"_doc": "the back rooms' wall: his room's door from the workroom (at 4.2, off the line from the street doors through the showroom's: #1857's blind walk-through saw his cookstove from the street), the stock room's from the body room, clear of the trap", "id": "work_b", "line": [[0.1, WORK_Z1], [r3(W - 0.1), WORK_Z1]], "partition": True, "level": "ground", "bearing": False,
     "inside": PART, "openings": [{"type": "door", "at": 4.2, "width": 0.86, "height": 2.03}, {"type": "door", "at": 9.9, "width": 0.86, "height": 2.03}]},
    {"_doc": "his room | the stock room, on the west girder's line", "id": "back_x", "line": [[BODY_X, r3(WORK_Z1 + 0.05)], [BODY_X, r3(D - 0.1)]], "partition": True, "level": "ground", "bearing": True,
     "inside": PART, "openings": []},
]

spec["stairs"] = [
    {"_doc": "the stock room's back step: three risers to the back lot", "id": "back", "head": [8.5, r3(D + 0.9)], "dir": "-z", "width": 1.2, "from": r3(gy(8.5, D + 1.0)), "to": FLOOR, "risers": 3, "going": 0.28, "wood": "painted_white", "stoop": [7.9, D, 9.1, r3(D + 0.9)], "ground_block": True},
]
spec["front"] = {
    "_doc": "the false front: a plain cornice in black, the sign board across it over the walk's awning (2.9 m over the walk): UNDERTAKER, and smaller the cabinetmaking",
    "sign": "UNDERTAKER",
    "sign_from": 4.9,
    "sign_to": 6.75,
    "sign_width": 6.4,
}
C = FLAGS_TOP
CY = r3(CELLAR_FLOOR + 0.08 - FLOOR)  # the cellar's flags, over the ground floor
CROOM = [r3(T + 0.02), r3(CEL_Z0 + T / 2), r3(W - T - 0.02), r3(D - T - 0.02)]   # the cellar's room inside its stone
spec["rooms"] = [
    {"id": "showroom", "level": "ground", "rect": [r3(SPLIT_X + 0.05), 0.1, r3(W - 0.1), r3(FRONT_Z - 0.05)], "use": "#1857: the dead shown to the street in its long window (coffins stood up, a body laid out); coffins and caskets on trestles for the bereaved to choose, from a pine box to a fine casket; his desk in its back corner; a settee for the families"},
    {"id": "viewing", "level": "ground", "rect": [0.1, 0.1, r3(SPLIT_X - 0.05), r3(FRONT_Z - 0.05)], "use": "#1857: the dead laid out for viewing in an open coffin on a draped bier at the room's middle, a walk all round it; a row of chairs along the front wall and two rows behind the bier; the drapes drawn, one lamp and the candles"},
    {"id": "workroom", "level": "ground", "rect": [0.1, r3(FRONT_Z + 0.05), r3(BODY_X - 0.05), r3(WORK_Z1 - 0.05)], "use": "coffins built: the long bench and its vise, planks, a coffin half made on trestles, the glue pot on the stove; the side door to the yard and its ramp (coffins and the dead in and out)"},
    {"id": "body_room", "level": "ground", "rect": [r3(BODY_X + 0.05), r3(FRONT_Z + 0.05), r3(BOX_X - 0.05), r3(WORK_Z1 - 0.05)], "use": "#1857: the trap in its floor, the hoist's wall jib over it (#1897), a body lowered to the cellar and a coffin brought up; the cellar stair boxed along its alley wall"},
    {"id": "stock_room", "level": "ground", "rect": [r3(BODY_X + 0.05), r3(WORK_Z1 + 0.05), r3(W - 0.1), r3(D - 0.1)], "use": "#1857: his stock: coffins made up on a rack, boards; the back door (goods in from the back lot)"},
    {"id": "his_room", "level": "ground", "rect": [0.1, r3(WORK_Z1 + 0.05), r3(BODY_X - 0.05), r3(D - 0.1)], "use": "his room: his bed, a stove, a table and chair, his clothes on pegs"},
    {"id": "loft", "level": "upper", "rect": [0.1, 0.1, r3(W - 0.1), r3(D - 0.1)], "use": "coffin boards seasoning on bearers; a place to look over the yard from the back window"},
    {"id": "cellar", "level": "cellar", "rect": CROOM, "use": "#1857: one room: the embalming table in its middle under the lamp, a walk all round it; the stair's foot and the trap's landing at its west end, the bulkhead's passage in its east wall; along the walls the coffin rack, the ice bin and the corpse cooler, the cooling board, the fluids and shrouds, the safety coffin"},
]
spec["well_rails"] = [[[BOX_X, STAIR_HOLE[1]], [BOX_X, r3(STAIR_HOLE[3] + 0.06)]], [[BOX_X, r3(STAIR_HOLE[3] + 0.06)], [r3(W - 0.15), r3(STAIR_HOLE[3] + 0.06)]]]
spec["use_points"] = [
    {"id": "desk", "use": "work", "who": "undertaker", "at": [11.3, FLOOR, 4.95], "look": [11.3, 6.0], "_doc": "at his desk in the showroom's back corner"},
    {"id": "choose", "use": "buy", "who": "anyone", "at": [8.5, FLOOR, 2.2], "look": [8.5, 3.4], "_doc": "the bereaved among the coffins"},
    {"id": "watch_street", "use": "watch", "who": "anyone", "at": [DOOR_X, FLOOR, 0.9], "look": [DOOR_X, -8.0]},
    {"id": "families", "use": "sit", "who": "anyone", "prop": "settee", "at": [4.95, FLOOR, 4.75], "look": [6.5, 4.75], "_doc": "on the settee against the viewing room's wall"},
    {"id": "view", "use": "stand", "who": "anyone", "at": [2.25, FLOOR, 3.55], "look": [2.25, 2.6], "_doc": "beside the bier"},
    {"id": "mourn_1", "use": "sit", "who": "anyone", "prop": "chair_f1", "at": [0.75, FLOOR, 0.6], "look": [1.5, 2.6], "_doc": "the row along the viewing room's front wall"},
    {"id": "mourn_2", "use": "sit", "who": "anyone", "prop": "row1_2", "at": [1.5, FLOOR, 4.95], "look": [2.2, 2.6], "_doc": "a chair in the first row behind the coffin"},
    {"id": "bench", "use": "work", "who": "undertaker", "at": [1.45, FLOOR, 8.2], "look": [0.55, 8.2], "tool": "bench", "_doc": "planing at the long bench under the yard window"},
    {"id": "carcass", "use": "work", "who": "undertaker", "at": [2.8, FLOOR, 8.1], "look": [2.8, 7.3], "_doc": "fitting the coffin half made on its trestles"},
    {"id": "side_door", "use": "watch", "who": "anyone", "at": [1.0, FLOOR, SIDE_DOOR_Z], "look": [-6.0, SIDE_DOOR_Z]},
    {"id": "trap", "use": "work", "who": "undertaker", "at": [9.35, FLOOR, 7.6], "look": [9.35, 9.4], "_doc": "#1857: at the trap's end, the hoist's fall in his hands"},
    {"id": "stock", "use": "work", "who": "undertaker", "at": [10.6, FLOOR, 13.3], "look": [10.6, 14.35], "_doc": "#1857: at the stock rack, a coffin off it for the hearse"},
    {"id": "eat", "use": "eat", "who": "undertaker", "prop": "chair", "at": [3.5, FLOOR, 12.55], "look": [3.5, 13.2]},
    {"id": "stove", "use": "work", "who": "undertaker", "at": [5.0, FLOOR, 13.95], "look": [5.0, 15.0]},
    {"id": "bed", "use": "sleep", "who": "undertaker", "prop": "bed", "at": [1.3, FLOOR, 14.6], "look": [1.3, 13.0]},
    {"id": "loft_store", "use": "stand", "who": "anyone", "at": [6.1, UPPER, 7.5], "look": [6.1, 3.0]},
    {"id": "loft_window", "use": "shoot", "who": "anyone", "at": [6.1, UPPER, 14.6], "look": [6.1, 30.0]},
    {"id": "coffins", "use": "work", "who": "undertaker", "at": [4.6, C, 9.75], "look": [4.6, 8.6], "_doc": "at the coffin rack on the cellar's front wall"},
    {"id": "stair_foot", "use": "stand", "who": "anyone", "at": [11.34, C, 11.2], "look": [6.1, 11.43]},
    {"id": "embalm", "use": "work", "who": "undertaker", "at": [6.12, C, 11.5], "look": [6.12, 12.15], "_doc": "at the embalming table's south side, the pump behind him"},
    {"id": "cool", "use": "work", "who": "undertaker", "at": [3.0, C, 13.7], "look": [3.0, 14.4]},
    {"id": "ice", "use": "work", "who": "undertaker", "at": [1.9, C, 9.6], "look": [0.95, 9.6], "_doc": "at the ice bin"},
]
spec["lamps"] = {
    "_doc": "kit lamps hung on the walls, a room each (#824), lit by the clock; in the cellar (#1857: one room) three on its stone walls (`inset`: their backs on the stone's face, 0.4 m in from the wall's line): those a player stands in cast shadows",
    "kit": [
        {"room": "showroom", "kit": "reflector_lamp", "wall": "alley", "level": "ground", "at": 4.6, "height": 1.55, "energy": 1.3, "reach": 7.0, "shadows": True, "lit": [17, 22]},
        {"room": "showroom", "kit": "reflector_lamp", "wall": "view_w", "side": "+", "level": "ground", "at": 4.3, "height": 1.6, "energy": 1.0, "reach": 6.0, "lit": [17, 22]},
        {"room": "viewing", "kit": "reflector_lamp", "wall": "yard", "level": "ground", "at": 4.6, "height": 1.75, "energy": 0.6, "reach": 5.0, "shadows": True, "lit": [16, 6], "_doc": "the one lamp kept lit by the dead all night, turned low, past the coffin's foot on the mourners' side"},
        {"room": "workroom", "kit": "reflector_lamp", "wall": "yard", "level": "ground", "at": 8.8, "height": 1.6, "energy": 1.4, "reach": 8.0, "shadows": True, "lit": [17, 21]},
        {"room": "workroom", "kit": "reflector_lamp", "wall": "body_e", "side": "-", "level": "ground", "at": 3.4, "height": 1.6, "energy": 1.0, "reach": 6.0, "lit": [17, 21]},
        {"room": "body_room", "kit": "reflector_lamp", "wall": "body_e", "side": "+", "level": "ground", "at": 3.9, "height": 1.6, "energy": 0.9, "reach": 5.0, "shadows": True, "lit": [17, 21]},
        {"room": "stock_room", "kit": "reflector_lamp", "wall": "back_x", "side": "+", "level": "ground", "at": 1.5, "height": 1.5, "energy": 0.6, "reach": 4.0, "lit": [17, 21]},
        {"room": "his_room", "kit": "reflector_lamp", "wall": "work_b", "side": "+", "level": "ground", "at": 3.0, "height": 1.5, "energy": 0.9, "lit": [19, 23]},
        {"room": "cellar", "kit": "reflector_lamp", "wall": "yard", "level": "cellar", "at": 11.6, "height": 1.5, "inset": 0.4, "energy": 0.9, "reach": 6.0, "shadows": True, "lit": [0, 24], "_doc": "over the cooler, by the bulkhead's passage"},
        {"room": "cellar", "kit": "reflector_lamp", "wall": "back", "level": "cellar", "at": 6.1, "height": 1.2, "inset": 0.4, "energy": 0.95, "reach": 5.5, "shadows": True, "lit": [0, 24], "smoky": 0.7, "_doc": "#1187: hung low behind the table, the wick high and smoking: a deeper flame, a halo in the cellar's air and soot up the stone over it"},
        {"room": "cellar", "kit": "reflector_lamp", "wall": "alley", "level": "cellar", "at": 12.3, "height": 1.5, "inset": 0.4, "energy": 0.8, "reach": 5.5, "shadows": True, "lit": [0, 24], "_doc": "at the stair's foot"},
    ],
}
spec["light"] = copy.deepcopy(DOC["light"])
spec["light"].update({"window_day": 9.0, "day_fill": 0.14})
spec["light"]["cellar_fill"] = {"energy": 0.035, "colour": [1.0, 0.82, 0.62], "_doc": "#1502: the cellar's own fill (SpecBuilding's CellarAmbient probe), one level day and night: no window lights it, and the house's day fill (0.14) lit its rooms flat by noon, its lamps lighting nothing. Low, so each lamp lights its room; whitewash (#928) will bounce more"}
spec["light"]["bounce"] = {"rays": 10, "rooms": True, "levels": ["cellar"], "cap": 10, "tint": 0.5, "fill": True, "_fill_doc": "B2 (#1611): each probe's fill (the house's, the cellar's CellarAmbient) from its own lamps' light, its albedo and enclosure; cellar_fill its floor's base", "_doc": "#1574 (docs/briefs/bounce-light.md B1): RoomLight's bounce by room: each of the `levels`' rooms (the cellar's: upstairs, ten rays a lamp put the showroom_coffins view's render CPU from 6.52 to 7.44 ms, over budget already) keeps its own bounces, at most `cap`, its partitions stopping their reach; a lamp casts `rays` (eight round, up and down) and each hit gives back at the albedo its surface is drawn in, `tint` of its colour (warm off wood, grey off stone). The cellar's dark corners lit by what its lamps light, cellar_fill held"}
spec["light"]["cellar_haze"] = {"density": 0.05, "albedo": [0.62, 0.6, 0.55], "_doc": "#1187: the cellar's close air, damp and the lamps' smoke (a FogVolume over its rooms, flags to joists: CellarHaze); RoomLight's gunsmoke still thickens the house's RoomHaze"}

# --- the yard: the hearse shed (outbuildings kind `shed`) -------------------------------------------
# #1857 (plan B): the yard 9.8 m wide (was 12.2). The gate, the lane up the yard and the shed's doors on one line (x -6.9),
# so the hearse comes in from Main Street, stops at the ramp's foot, goes on to the shed: the team is taken out at its
# doors and led to the stall, the hearse run in by hand and run out the same way facing the gate (`replan/hearse.py`).
SHED = [-9.26, 12.0, -3.7, 17.6]
spec["outbuildings"] = [
    {"_doc": "The hearse shed at the yard's back, board and batten on a light frame (posts, girts, rafters), a gable roof, open-floored on the yard's dirt; wide double doors to the yard (standing open) on the gate's line for the box hearse, a stall on its west side for the hearse horses behind a plank side (Sean, #1171: 'a glass-sided box hearse, a stall'; #1857: 5.6 m wide, was 6.6).",
     "kind": "shed", "id": "hearse_shed", "rect": SHED, "eave": 2.9, "pitch": 30.0, "barge": True, "door": {"at": -6.96, "width": 2.6, "height": 2.5}, "stall": {"x": -5.5, "z": [13.0, 17.4]}, "wood": "rough",
     "ground": [r3(gy(SHED[0], SHED[1])), r3(gy(SHED[2], SHED[3]))]},
]
spec["materials"] = copy.deepcopy(DOC["materials"])
mt = spec["materials"]
mt["_doc"] = "Each surface takes its finish from the library by name (spec_building.gd finish()): a finish's `want` the moment the library has it passed at that age, until then its `use`. White lead on narrow clapboard (painted_white_lap, passed); the near-black trim Sean asked for has no library entry yet (painted_black_trim wanted; drawn in dark walnut till it passes). Inside, pale painted boards in the front rooms; the workroom and cellar rough."
mt["wear"] = {"use": 0.6, "dings": 0.0, "_why": "#901 (dents off until the judges like them): a workroom's feet and hand trucks to the side door and hatch; the front rooms kept"}
mt["finishes"]["trim"] = {"want": {"entry": "painted_black_trim", "age": "few"}, "use": {"entry": "fine_walnut_tg", "age": "few", "role": "wall"}, "_why": "near-black trim (Sean, #1171): cornice, casings, corner boards, sash and doors"}
mt["finishes"]["exterior"]["_why"] = "white lead on narrow clapboard, two years old (Sean, #1171)"
mt["surfaces"] = [s for s in mt["surfaces"] if s[0] not in ("lane/door_", "floor/attic/board", "back_porch/board", "back_porch/roof_board")]
mt["surfaces"][mt["surfaces"].index(["yard/door_", "trim"]) + 1:mt["surfaces"].index(["yard/door_", "trim"]) + 1] = [["alley/door_", "trim"]]
mt["finishes"]["inside_work"] = {"want": {"entry": "painted_white_wide", "age": "few"}, "use": {"entry": "painted_pale_tg", "age": "few", "role": "wall"},
                                 "_why": "#1707: the workroom's walls whitewash-white on wide plain boards of mixed widths, as Sean's reference (the body room's walls and the stair's box too, #1857)"}
extra = [["yard/in_ground/s1/", "inside_work"], ["alley/in_ground/s1/", "inside_work"], ["work_f/p/", "inside_work"], ["work_b/m/", "inside_work"], ["body_e/", "inside_work"], ["floor/attic/board", "floor"], ["bulkhead/", "rough"], ["side_ramp/", "rough"], ["hearse_shed/", "rough"], ["cellar/", "rough"]]
# (the yard's and cellar's own first: their doors' leaves would else take "/door_"'s pale inside paint)
mt["surfaces"] = [e for e in extra if e[0] not in ("floor/attic/board",)] + mt["surfaces"] + [["floor/attic/board", "floor"], ["floor/ground/trap/leaf", "floor"]]  # (#1897 blind review: the trap's leaves took the plain grey floor wood, "a texture fault")
mt["stone"] = {"want": {"entry": "rubble_stone", "age": "few"}, "inside_age": "few", "_why": "the foundation's rubble outside (S1); the cellar's walls lime-washed rubble inside (the sheet's; inside_finish.regions 'cellar', PL2: #928)"}
# --- the dressing: the BLOCKOUT (#1857, Sean on #1864: "a very thorough walk-through before any dressing") --------
# Only what each room's use needs, where plan B puts it, to walk and rehearse the building's moments with: the coffins on
# show, the bier and the chairs, the bench and a coffin half made, the trap's room, the cellar's table and its stores.
# The prop lab's dressing (U0-U22, every small thing) waits in replan/old_dressing_u22.py, in the old plan's
# coordinates, to be re-placed into these rooms after Sean has seen the walk-through.
TR = 0.56   # a trestle's top: what a coffin stands on


def upright(id, kit, x, z, use=""):
    """A coffin stood up on its foot, its lid to the street: the kit's stood-up make (`<kit>_upright`, tools/props/
    undertaker.py, #1897: tilted up by `tilt` its feet stayed on its bottom board and it went over as the building settled),
    its back at `z`."""
    e = {"id": id, "kit": kit + "_upright", "at": [x, 0.0, z], "facing": 90}
    if use:
        e["use"] = use
    return e


WIN_Z = 1.25   # the upright coffins' backs (their lids 0.46 nearer the glass, clear of the window's sheeted body; #1897 blind review: at 1.6 they stood in the walk)
U0 = [
    {"id": "desk", "kit": "roll_top_desk", "at": [11.3, 0.0, 5.75], "facing": 180, "use": "his desk in the showroom's back corner"},
    {"id": "settee", "kit": "settee", "at": [4.75, 0.0, 4.75], "facing": 90, "use": "a settee for the families, against the viewing room's wall"},
    {"id": "bed", "kit": "plank_bed", "at": [1.3, 0.0, 14.6], "facing": 90, "use": "his bed along the back wall"},
    {"id": "cookstove", "kit": "cookstove", "at": [5.0, 0.0, 14.6], "facing": 180, "use": "his cookstove against the back wall"},
    {"id": "table", "kit": "table", "fit": [0.9, 0.75, 0.6], "at": [3.5, 0.0, 13.2], "facing": 0},
    {"id": "chair", "kit": "chair", "at": [3.5, 0.0, 12.55], "facing": 0},
]
# The viewing room's chairs (#1857 walk-through): a row along the front wall facing the coffin's side, two rows behind
# it facing it too; the coffin comes in on its long axis through the door opposite its middle, the way round it clear.
for k in range(4):
    U0.append({"id": "chair_f%d" % (k + 1), "kit": "chair", "at": [r3(0.75 + 0.9 * k), 0.0, 0.55], "facing": 0})
for r, rz in enumerate([4.95, 5.6]):
    for k in range(3):  # (three a row: the workroom's door behind them clear)
        U0.append({"id": "row%d_%d" % (r + 1, k + 1), "kit": "chair", "at": [r3(0.7 + 0.8 * k), 0.0, rz], "facing": 180})
U1 = [
    # The street window (#1806, #1864): three coffins stood up behind the glass and a body laid out before them.
    upright("window_1", "coffin_hex", 9.25, WIN_Z, "stood up in the window"),
    upright("window_2", "coffin_rect", 10.25, WIN_Z),
    upright("window_3", "coffin_pine", 11.25, WIN_Z),
    {"id": "window_body", "kit": "sheeted_board", "at": [10.25, 0.0, 0.45], "facing": 0, "use": "a body laid out under a sheet, shown to the street"},
    # The showroom's range on trestles, the entry from the street doors (x 6.95-8.32) left clear to the workroom's door.
    {"id": "display_1", "kit": "trestles", "at": [5.6, 0.0, 4.95], "facing": 90},
    {"id": "display_1_coffin", "kit": "coffin_pine", "at": [5.6, TR, 4.95], "facing": 90, "use": "the plainest: a pine box"},
    {"id": "display_2", "kit": "trestles", "at": [9.6, 0.0, 3.4], "facing": 90},
    {"id": "display_2_coffin", "kit": "coffin_hex", "at": [9.6, TR, 3.4], "facing": 90, "use": "a stained coffin"},
    {"id": "display_3", "kit": "trestles", "at": [11.0, 0.0, 3.4], "facing": 90},
    {"id": "display_3_coffin", "kit": "casket_open", "at": [11.0, TR, 3.4], "facing": 90, "use": "the best: a casket shown open"},
    # The viewing room: the bier at the middle, the open coffin on it.
    {"id": "bier", "kit": "bier", "at": [2.25, 0.0, 2.6], "facing": 0, "use": "the viewing room's bier, its black drape"},
    {"id": "bier_coffin", "kit": "coffin_hex_open", "at": [2.25, r3(TR + 0.03), 2.6], "facing": 0, "use": "the coffin open for viewing"},
    # The workroom.
    {"id": "bench", "kit": "workbench", "at": [0.55, 0.0, 7.8], "facing": 90, "use": "his long bench with its vise, under the yard window (#1857 walk-through: the floor clear from the side door to the body room's)"},
    {"id": "carcass_trestles", "kit": "trestles", "at": [2.8, 0.0, 7.3], "facing": 0},
    {"id": "carcass", "kit": "coffin_pine", "at": [2.8, TR, 7.3], "facing": 0, "use": "a coffin half made on its trestles"},
    {"id": "glue_stove", "kit": "box_stove", "at": [6.9, 0.0, 11.3], "facing": 0, "use": "the workroom's stove"},
    {"id": "planks", "kit": "plank_stack", "at": [2.6, 0.0, 11.6], "facing": 0, "use": "his seasoning boards against the back wall"},
    # The stock room.
    {"id": "stock_rack", "kit": "coffin_rack", "at": [10.6, 0.0, 14.35], "facing": 0, "use": "his stock: coffins made up on a rack"},
    # The cellar (one room).
    {"id": "embalming_table", "kit": "embalming_table", "at": [EMBALM_AT[0], CY, EMBALM_AT[1]], "facing": 0, "use": "the embalming table in the room's middle, its long side to the way in from the bulkhead (#1897: the body carried straight in and set across onto it; 0.6 m clear to work at both sides), its drain to the pail at the west end"},
    {"id": "pail", "kit": "zinc_pail", "at": [r3(EMBALM_AT[0] + 0.8), CY, EMBALM_AT[1]], "facing": 0},
    {"id": "pump", "kit": "embalming_pump", "at": [6.12, CY, 10.55], "facing": 0, "use": "the hand pump, its tubes and jars on a stand"},
    {"id": "cooling_board", "kit": "sheeted_board", "at": [3.0, CY, 14.4], "facing": 0, "use": "the cooling board against the back wall, a body under a sheet"},
    {"id": "fluids", "kit": "fluids_shelf", "at": [5.3, CY, 14.6], "facing": 180, "use": "the embalmer's shelf: jars and bottles of fluids"},
    {"id": "shrouds", "kit": "shroud_shelf", "at": [6.4, CY, 14.6], "facing": 180, "use": "shrouds folded on a shelf"},
    {"id": "carboy_1", "kit": "carboy", "at": [7.3, CY, 14.45], "facing": 0, "use": "a carboy of fluid"},
    {"id": "carboy_2", "kit": "carboy", "at": [7.75, CY, 14.45], "facing": 0},
    {"id": "ice_bin", "kit": "ice_bin", "at": [0.95, CY, 9.6], "facing": 90, "use": "the ice bin, blocks packed in sawdust"},
    {"id": "cooler", "kit": "corpse_cooler", "at": [0.85, CY, 11.45], "facing": 90, "use": "the corpse cooler along the east wall"},
    {"id": "rack", "kit": "coffin_rack", "at": [4.6, CY, 8.55], "facing": 0, "use": "a coffin rack on the front wall"},
    {"id": "safety", "kit": "safety_coffin", "at": [11.25, CY, 13.4], "facing": 90, "use": "the safety coffin with its bell on a frame (a sample)"},
]
# --- the dressing (#1897, Sean: "then go on to the dressing (the drain, vent, water pipe, cellar light, the hoist over the
# trap)"): the prop lab's U0-U22 pieces (replan/old_dressing_u22.py) re-placed room by room into plan B, every moment's
# way kept clear (replan/walkthrough.py reads every batch), and the cellar's services new (U23's kits, tools/props/undertaker.py).
YARD = lambda x, z: r3(gy(x, z) - FLOOR)   # the yard's dirt, in the dressing's y (over the floor)
LANTERN_Y = r3(FLOOR - BOARD - JOIST - FLOOR - 0.01 - 0.52)   # hung by its ring 1 cm under a ground joist's underside (a GlassProp's hook, #1474)
RACK = (4.6, 8.55)        # the cellar's coffin rack (U1)
STOCK = (10.6, 14.35)     # the stock room's rack (U1)
TIER = [0.34, 0.94]       # the rack's tiers' tops
RACK_TOP = 1.54
PUMP_TOP = 0.65
HOIST_Z = r3((TRAP[1] + TRAP[3]) * 0.5)
U2 = [
    # The cellar's services (#1897, Sean's list).
    {"id": "drain", "kit": "floor_drain", "at": [r3(EMBALM_AT[0] + 1.33), CY, EMBALM_AT[1]], "facing": 0, "use": "the drain: a grating over a dry well past the table's drain end, the pail emptied down it"},
    {"id": "table_lantern", "kit": "iron_lantern", "at": [EMBALM_AT[0], LANTERN_Y, 12.325], "facing": 0, "light": 0.12, "lit": [0, 24], "energy": 0.9, "reach": 6.5, "shadows": True,
     "use": "the cellar's light over the embalming table, hung from a joist (its reach the room's half-length and more: in the open room its bounces land on the walls)"},
    {"id": "vent", "kit": "cellar_vent", "at": [9.3, r3(CY + 2.05), r3(CROOM[3])], "facing": 180, "use": "the cellar's vent through the back wall's top course, its shutter propped open"},
    {"id": "water", "kit": "water_pipe", "at": [r3(CROOM[0]), r3(CY + 1.3), 14.35], "facing": 90, "use": "the water: a lead pipe in through the corner from the cistern barrel in the yard, a brass cock over the pail"},
    {"id": "water_pail", "kit": "tin_pail", "at": [r3(CROOM[0] + 0.3), CY, 14.35], "facing": 0},
    {"id": "hoist", "kit": "trap_hoist", "at": [r3(BODY_X + 0.05), 2.55, HOIST_Z], "facing": 90, "use": "the hoist over the trap: a wall jib, its block over the trap's middle, the fall coiled on its cleat"},
    {"id": "trap_irons", "kit": "trap_irons", "at": [r3((TRAP[0] + TRAP[2]) * 0.5), 0.0, HOIST_Z], "facing": 90, "use": "the trap's strap hinges and drop ring, on its shut leaves"},
    {"id": "cistern", "kit": "water_barrel", "at": [-0.45, YARD(-0.45, 14.85), 14.85], "facing": 0, "use": "the cistern barrel in the yard the cellar's water comes from"},
    {"id": "slide", "kit": "plank_slide", "at": [-1.65, YARD(-1.65, 11.75), 11.75], "facing": 0, "use": "the plank slide stowed by the areaway, laid down its steps when a body comes (#1897, B2)"},
]
U3 = [
    # The viewing room: drapes drawn, candles at the coffin's head, the wreath and the draped glass, flowers.
    {"id": "drapes_view", "kit": "drapes_drawn_wide", "at": [2.15, 2.79, 0.11], "facing": 0, "use": "the viewing room's drapes drawn"},
    {"id": "drapes_view_yard", "kit": "drapes_drawn_short", "at": [0.11, 2.69, 3.0], "facing": 90},
    {"id": "candle_n", "kit": "candle_stand", "at": [1.6, 0.0, 1.95], "facing": 0, "light": 1.35, "flame": 0.5, "lit": [0, 24], "energy": 0.28, "reach": 2.2, "shadows": False, "use": "a candle each side of the coffin's head, inside the way round it"},
    {"id": "candle_s", "kit": "candle_stand", "at": [1.6, 0.0, 3.25], "facing": 0, "light": 1.35, "flame": 0.5, "lit": [0, 24], "energy": 0.28, "reach": 2.2, "shadows": False},
    {"id": "wreath", "kit": "hair_wreath", "at": [0.1, 1.5, 1.5], "facing": 90, "use": "a hair wreath under glass on the yard wall"},
    {"id": "crape_mirror", "kit": "crape_mirror", "at": [4.32, 1.6, 4.9], "facing": 270, "use": "the looking glass draped in crape"},
    {"id": "flowers", "kit": "flower_stand", "at": [4.0, 0.0, 0.45], "facing": 0, "use": "a stand of dried flowers by the window"},
    {"id": "wreath_front", "kit": "funeral_wreath", "at": [0.45, 1.95, 0.11], "facing": 0, "use": "a wreath of cedar and lilies on the front wall"},
    {"id": "crepe_door", "kit": "crepe_swag", "at": [4.42, 2.3, 2.6], "facing": 90, "use": "black crepe over the viewing room's doors, on the showroom's side"},
    # The showroom: his prices, the trimmings, the catalogue, the desk's chair, drapes tied back at its east window.
    {"id": "prices", "kit": "price_board", "at": [8.2, 0.0, 0.55], "facing": 0, "use": "his prices chalked on a board by the door, to the street"},
    {"id": "catalogue", "kit": "catalogue_stand", "at": [5.1, 0.0, 0.85], "facing": 0, "use": "the coffin catalogue on its stand"},
    {"id": "trimmings", "kit": "handle_board", "at": [4.42, 1.75, 1.0], "facing": 90, "use": "the sample board of coffin handles and plates"},
    {"id": "drapes_show", "kit": "drapes_tied_narrow", "at": [5.25, 2.79, 0.11], "facing": 0, "use": "tied back at the east window (the wide pair ran into the partition)"},
]
U4 = [
    # The workroom: his tools and clamps on the front partition, the child's coffin glued up on the bench, shavings.
    {"id": "tool_rack", "kit": "tool_rack", "at": [2.3, 1.85, r3(FRONT_Z + 0.05)], "facing": 0, "use": "his saws, planes and square on the wall"},
    {"id": "clamps", "kit": "clamp_rack", "at": [4.4, 1.8, r3(FRONT_Z + 0.05)], "facing": 0},
    {"id": "coat", "kit": "coat_pegs", "at": [5.55, 1.6, r3(FRONT_Z + 0.05)], "facing": 0, "use": "his coat and hat on pegs"},
    {"id": "coffin_bench", "kit": "coffin_bench", "at": [0.55, 0.86, 8.4], "facing": 90, "use": "a child's coffin glued up on the bench"},
    {"id": "nail_keg", "kit": "nail_keg", "at": [1.5, 0.0, 11.55], "facing": 0},
    {"id": "broom", "kit": "broom", "at": [7.5, 0.0, 9.9], "facing": 90},
    {"id": "boards_back", "kit": "boards_leaning", "at": [5.3, 0.0, 11.6], "facing": 180, "use": "coffin boards leant on the back partition"},
    {"id": "shavings_bench", "kit": "shavings", "at": [1.05, 0.0, 7.6], "facing": 100, "use": "shavings under the bench"},
    {"id": "drift_carcass", "kit": "shavings_drift", "at": [2.8, 0.0, 7.75], "facing": 0, "use": "shavings swept against the carcass's trestles"},
    {"id": "litter", "kit": "floor_litter", "at": [1.2, 0.0, 9.5], "facing": 90, "use": "offcuts trailed from the bench"},
    # The body room: lids leant on the back partition, the coffin slings coiled in the corner.
    {"id": "lids", "kit": "lids_leaning", "at": [8.55, 0.0, 11.6], "facing": 180, "use": "coffin lids leant on the wall"},
    {"id": "slings", "kit": "rope_coil", "at": [10.45, 0.0, 6.6], "facing": 0, "use": "the coffin slings coiled in the corner"},
    # The stock room: coffins made up on the rack, boards against its partition.
    # (#1897: one coffin a column: a coffin over another a tier down sat on its lid, through the bearers)
    {"id": "stock_low", "kit": "coffin_pine", "at": [STOCK[0], TIER[0], r3(STOCK[1] - 0.35)], "facing": 0, "use": "his stock: pine coffins made up, not yet stained"},
    {"id": "stock_high", "kit": "coffin_hex", "at": [STOCK[0], TIER[1], r3(STOCK[1] + 0.35)], "facing": 0},
    {"id": "stock_top", "kit": "coffin_child", "at": [r3(STOCK[0] - 0.55), RACK_TOP, r3(STOCK[1] - 0.35)], "facing": 0, "use": "children's coffins on the top tier"},
    {"id": "stock_top_2", "kit": "coffin_child", "at": [r3(STOCK[0] + 0.55), RACK_TOP, r3(STOCK[1] - 0.35)], "facing": 180},
    {"id": "stock_planks", "kit": "plank_stack", "at": [STOCK[0], TIER[1], r3(STOCK[1] - 0.35)], "facing": 0, "use": "coffin boards seasoning on the rack's upper bay (#1897 blind review: its bare bearers read as a broken rack)"},
    {"id": "stock_boards", "kit": "boards_leaning", "at": [r3(BODY_X + 0.3), 0.0, 13.3], "facing": 90},
]
# (`on` reaches only its own batch: the stoves are U0's and U1's)
U1.append({"id": "glue_pot", "kit": "glue_pot", "on": "glue_stove", "at": [6.9, 0.0, 11.3], "facing": 0, "use": "the glue pot on the stove"})
U0.append({"id": "kettle", "kit": "tea_kettle", "on": "cookstove", "at": [5.0, 0.0, 14.6], "facing": 0, "use": "his kettle on the stove"})
U5 = [
    # The cellar's small things: what the work leaves.
    {"id": "sawdust_drain", "kit": "sawdust_wet", "at": [r3(EMBALM_AT[0] + 0.45), CY, EMBALM_AT[1]], "facing": 20, "use": "soaked sawdust under the table's drain end"},
    {"id": "rags", "kit": "rags", "at": [r3(EMBALM_AT[0] - 0.4), CY, EMBALM_AT[1]], "facing": 20, "use": "rags kicked under the table"},
    {"id": "mop_pail", "kit": "mop_pail", "at": [8.4, CY, 14.4], "facing": 0, "use": "a mop in a bucket of pinkish water"},
    {"id": "linen", "kit": "linen_shelf", "at": [3.0, r3(CY + 1.75), r3(CROOM[3])], "facing": 180, "use": "folded linen on a shelf over the cooling board"},
    {"id": "ice_tools", "kit": "ice_tools", "at": [r3(CROOM[0]), r3(CY + 1.55), 9.6], "facing": 90, "use": "tongs, an ice saw, a shovel and a pick on pegs over the ice bin"},
    {"id": "melt", "kit": "melt_sawdust", "at": [1.55, CY, 10.35], "facing": 10, "use": "wet sawdust and meltwater by the ice bin"},
    {"id": "rack_low", "kit": "coffin_pine", "at": [RACK[0], r3(CY + TIER[0]), r3(RACK[1] - 0.35)], "facing": 0, "use": "coffins on the cellar's rack (one a column)"},
    {"id": "rack_high", "kit": "coffin_hex", "at": [RACK[0], r3(CY + TIER[1]), r3(RACK[1] + 0.35)], "facing": 0},
    {"id": "rack_planks", "kit": "plank_stack", "at": [RACK[0], r3(CY + TIER[1]), r3(RACK[1] - 0.35)], "facing": 0, "use": "boards on the rack's upper bay"},
    {"id": "lids_cellar", "kit": "lids_leaning", "at": [7.0, CY, r3(CROOM[1] + 0.26)], "facing": 0, "use": "coffin lids leant on the front wall"},
    {"id": "instruments", "kit": "instrument_tray", "at": [6.12, r3(CY + PUMP_TOP), 10.55], "facing": 0, "use": "the instruments laid out on a cloth on the pump's stand"},
    {"id": "posing_stand", "kit": "posing_stand", "at": [9.6, CY, 14.45], "facing": 180, "use": "the photographer's posing stand, for the dead nobody claims"},
    # The yard: the hearse run into its shed, the harness on the stall's wall (#1897, C1: one stall; the team unhitched in the yard).
    {"id": "hearse", "kit": "hearse", "at": [-6.96, YARD(-6.96, 15.85), 15.85], "facing": 270, "tilt": round(math.degrees(math.atan(PLANE[2])), 2), "use": "the box hearse run into its shed by hand (pitched to the yard's fall along it, #1905: level, one axle stood 4 cm off the valley's ground and the other under it, and it went loose)"},
    {"id": "harness", "kit": "harness_rack", "at": [-4.6, r3(YARD(-4.6, 17.55) + 1.5), 17.55], "facing": 180, "use": "the stall's harness"},
]
spec["dressing"] = {"_doc": "#1857 (Sean's plan B, #1864) and #1897: U0 the furniture and the viewing room's chairs, U1 the trade's working pieces (the blockout the walk-through rehearsed), U2 the cellar's services and the hoist (#1897: the drain, vent, water pipe, the light over the table, the jib over the trap and the trap\'s irons; the plank slide and the cistern barrel in the yard), U3 the viewing room and the showroom, U4 the workroom, body room, stock room and his room, U5 the cellar's small things and the yard (the hearse in its shed). The prop lab's U0-U22 (replan/old_dressing_u22.py) re-placed into plan B; replan/walkthrough.py rehearses every batch.",
                    "batches": {"U0": U0, "U1": U1, "U2": U2, "U3": U3, "U4": U4, "U5": U5}}

# --- the building's past (#1187, Sean 2026-11-23: "more blood stained and gross down in the basement") ---
# Fourteen years of embalming laid as old blood through the game's own Blood (dried splats: decals) and
# FloorMarks (stains soaked into the flags and treads), placed by the props (`by`: a dressing id, `off` in the
# building's x and z from it) and the ways the dead come in. Laid at build (PastStains), seeded, dark and dry;
# the mop and the rag lift them as any (Blood.take, FloorMarks.take). Points are [x, z] on `level`, or
# [x, z, y] (y over the building's 0: the stair). (#1857: re-pointed to the one room.)
C_TOP = FLAGS_TOP
TABLE = lambda dx, dz: {"by": "embalming_table", "off": [dx, dz]}
PAIL = lambda dx, dz: {"by": "pail", "off": [dx, dz]}
BOARD = lambda dx, dz: {"by": "cooling_board", "off": [dx, dz]}
COOLER = lambda dx, dz: {"by": "cooler", "off": [dx, dz]}
STAIR_RUN = STAIR_RISERS * STAIR_GOING
STAIR_X = r3(STAIR_HEAD[0] + 0.4)  # its middle (the head is its edge)
spec["past"] = [{
    "id": "embalming_years",
    "_doc": "NEW (#1187, PastStains): the undertaker's cellar since 1868. `blood`: `soak` a stain soaked into the surface (FloorMarks), `r` round a point or `width` along `points`, ml a cell's worth over the patch; `drips` dried splats (Blood) every `every` m along `points`; `splash` dried pools round a point; `smear` run down a wall. #1857: the one room's.",
    "years": 14, "seed": 1882, "marks": [],
    "blood": [
        {"what": "soak", "level": "cellar", "at": TABLE(0.75, 0), "r": 0.26, "ml": 110, "_doc": "under the drain's end"},
        {"what": "soak", "level": "cellar", "points": [TABLE(0.82, 0), PAIL(-0.08, 0)], "width": 0.16, "ml": 30, "_doc": "the drain's drip to the pail"},
        {"what": "soak", "level": "cellar", "at": PAIL(0.02, 0.05), "r": 0.3, "ml": 55, "_doc": "round the pail: spilt carrying it"},
        {"what": "soak", "level": "cellar", "at": TABLE(0.1, 0), "r": 0.34, "ml": 45, "_doc": "through the table's seams"},
        {"what": "soak", "level": "cellar", "at": TABLE(-0.2, -0.55), "r": 0.28, "ml": 14, "_doc": "where he stands, trodden"},
        {"what": "soak", "level": "cellar", "at": TABLE(0.3, 0.55), "r": 0.26, "ml": 12},
        {"what": "splash", "level": "cellar", "at": PAIL(0, 0), "r": [0.16, 0.5], "n": 6, "ml": [6.0, 25.0], "_doc": "slopped from the pail"},
        {"what": "splash", "level": "cellar", "at": TABLE(0.7, 0), "r": [0.0, 0.22], "n": 3, "ml": [40.0, 90.0], "_doc": "dried pools under the drain's end"},
        {"what": "splash", "level": "cellar", "at": TABLE(0.1, 0), "r": [0.0, 0.7], "n": 3, "ml": [4.0, 12.0], "props": True, "over": 1.1, "_doc": "on the table's zinc: scrubbed after every one and still stained"},
        {"what": "splash", "level": "cellar", "at": TABLE(0.05, 0), "r": [0.05, 0.4], "n": 4, "ml": [15.0, 45.0], "_doc": "through the table's seams"},
        {"what": "drips", "level": "cellar", "points": [TABLE(-0.55, -0.42), TABLE(0.75, -0.42)], "every": [0.3, 0.6], "ml": [1.5, 8.0], "_doc": "off the table's edge"},
        {"what": "drips", "level": "cellar", "points": [TABLE(-0.4, 0.42), TABLE(0.75, 0.42)], "every": [0.35, 0.7], "ml": [1.5, 7.0]},
        {"what": "soak", "level": "cellar", "at": BOARD(0.2, 0), "r": 0.42, "ml": 50, "_doc": "under the cooling board"},
        {"what": "soak", "level": "cellar", "at": BOARD(-0.65, 0), "r": 0.24, "ml": 18},
        {"what": "drips", "level": "cellar", "points": [BOARD(-0.8, -0.32), BOARD(0.85, -0.32)], "every": [0.35, 0.8], "ml": [1.5, 7.0], "_doc": "off its front edge"},
        {"what": "splash", "level": "cellar", "at": BOARD(0.2, 0), "r": [0.1, 0.5], "n": 3, "ml": [15.0, 45.0], "_doc": "dried under it"},
        # The back wall by the fluids' shelf: wiped hands, run down the stone's lime (#1897: the stretch between the cooling
        # board and the shelves, the wall's one bare stretch near the table).
        {"what": "smear", "level": "cellar", "points": [[4.1, 14.5], [4.7, 14.5]], "toward": [0, 1], "y": [0.7, 1.5], "n": 10, "ml": [10.0, 35.0]},
        # The carrying paths: down the stair, from its foot and from under the trap to the table; in from the bulkhead.
        {"what": "drips", "level": "cellar", "points": [[STAIR_X, r3(STAIR_HEAD[1] + 0.25), FLOOR - 0.2], [STAIR_X, r3(STAIR_HEAD[1] + STAIR_RUN - 0.1), C_TOP]], "over": 0.35, "every": [0.4, 0.85], "ml": [1.0, 5.0], "carry": [0, 1.0], "_doc": "down the stair's treads"},
        {"what": "drips", "level": "cellar", "points": [[11.3, 10.9], [9.8, 11.0], [8.3, 11.0], TABLE(0.95, -0.45)], "every": [0.5, 1.1], "ml": [1.0, 5.0], "carry": "path"},
        {"what": "drips", "level": "cellar", "points": [[9.35, 10.6], [8.4, 10.8], TABLE(0.95, -0.5)], "every": [0.6, 1.2], "ml": [1.0, 4.0], "carry": "path", "_doc": "lowered through the trap"},
        {"what": "drips", "level": "cellar", "points": [[0.7, 13.3], [2.2, 12.9], [3.6, 12.3], [5.0, 11.95]], "every": [0.8, 1.5], "ml": [0.8, 3.5], "carry": "path", "_doc": "in from the bulkhead"},
        # The cooler's melt, pinkish, run along the flags toward the bulkhead's passage.
        {"what": "soak", "level": "cellar", "points": [COOLER(0.4, 0.9), [1.5, 12.7], [1.2, 13.2]], "width": 0.2, "ml": 7, "_doc": "the cooler's melt"},
        {"what": "soak", "level": "cellar", "at": COOLER(0.35, 0.8), "r": 0.22, "ml": 14},
        {"what": "splash", "level": "cellar", "at": COOLER(0.4, 0), "r": [0.3, 0.9], "n": 3, "ml": [1.0, 4.0]},
    ],
}]

spec["furniture"] = []
spec["fixtures"] = []
spec["sources"] = DOC["sources"][:5] + [
    "A. Renouard, The Undertakers' Manual (1878): the undertaker's rooms, the cooling board, ice and the corpse cooler, arterial embalming by hand pump.",
    "R. W. Habenstein and W. M. Lamers, The History of American Funeral Directing (1955): the cabinetmaker-undertaker of the 1870s-80s, the rooms of a small-town shop, the box hearse with glass sides.",
    "Bulkhead (hatchway) cellar doors: the stone areaway and slanted plank doors of 19th-century New England and the Midwest (the Old House Journal's surveys); steps 7-8 in, the doors on cheeks.",
    "F. Vester, Burial Case, US patent 81,437 (1868): a safety coffin with a bell at the grave's head on a cord to the hand (the cellar's sample).",
    "History Colorado, 'False Front Commercial': the type.",
]
spec["sources"][0] = DOC["sources"][0]

out = ROOT / "config/buildings/undertaker.json"
out.write_text(json.dumps(spec, indent="\t") + "\n")
print("wrote", out, len(out.read_text()), "bytes")
