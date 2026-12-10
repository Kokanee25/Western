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

# --- the shell (Sean, #1171: 32 x 50 ft, one storey, low loft, a false front) -----------------------
W = round(32 * FT, 3)          # 9.754 across the front (building x from its EAST corner westward)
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
GIRDERS = [3.25, 6.47]  # each on a floor board's middle (the posts' slots)
WORK_Z0, WORK_Z1 = 5.45, 11.95                        # the workroom's partitions (front, back)
SPLIT_X = 3.25                                        # parlour (east, by the yard) | showroom (west)
# #1646 (Sean's 2B on #1641, docs/reviews/2026-12-building-sizes.md §3.2): a board partition across the workroom
# makes a lumber room on its yard side. "About 3 m from the east wall" would stand on the cellar stair's head
# (the hatch's east edge, x 3.33, the stair going down +x): 2.6 leaves a strip at the head for the workroom's
# man (0.65 m) and the walk from the side door to the stair (z 9.8) through its doorway.
LUMBER_X = 2.6
# (#1675, U14's critic: the bench "against a side wall instead of standing in the room"; the target's is free-standing,
# angled): out of the front partition's face (5.52) by 0.28 m at its east end and 0.53 at its west, turned 6 degrees, the
# tool rack left on the wall behind it. Clear of the nail keg (6.3, 5.8; the bench's west end from x 6.57), the carcass's
# trestles (from z 7.31) and the boards on the alley wall (from z 6.67 at x 8.95; its east end at z 6.49).
# (#1692, Sean's A on #1690: "out in the room, like the painting": its back ~1 m off the partition (0.85 at its east end,
# 1.1 at its west), a walk behind it; its east end at x 8.74, clear of the alley boards (from 8.95); the carcass and its
# trestles 0.7 m back toward the hatch to make room in front of it.)
BENCH_AT, BENCH_FACING = (7.55, 6.85), 6.0
CARCASS_AT = (7.3, 8.35)   # (#1692: was z 7.65) the carcass on its trestles, the `carcass` place on their far side


def by_bench(dx, dz):
    """A point `dx` along the bench and `dz` out of its back-to-front middle, in the building's x and z (a prop facing
    `BENCH_FACING` turns +x to -z)."""
    a = math.radians(BENCH_FACING)
    return [round(BENCH_AT[0] + dx * math.cos(a) + dz * math.sin(a), 3), round(BENCH_AT[1] - dx * math.sin(a) + dz * math.cos(a), 3)]
OFFICE_Z = 3.0
CROSS_Z = 11.1                                        # the cellar's cross wall
HATCH = [3.33, 9.35, 6.39, 10.25]  # the girders' faces
SIDE_DOOR_Z = 10.9
BULK_Z = [8.1, 9.1]                                   # the bulkhead's passage through the east wall
# The yard's ground over the lot (README's probe: falls east ~0.12 m in 22 m, rises 0.6 m front to
# back), as a plane in the building's space: y = a + b x + c z (x west, z back), y 0 the walk's street edge.
PLANE = [0.0, 0.0055, 0.034]


def gy(x, z):
    return PLANE[0] + PLANE[1] * x + PLANE[2] * z


def r3(v):
    return round(v, 3)


def boards(level="ground"):
    return {"level": level, "finish": "boards"}


spec = {
    "_doc": "The undertaker and cabinetmaker's (#1141, Sean's brief; #1174 steps 2-6; the building lab's fifth). Format 1 (../../experiments/building_lab/FORMAT.md) with what a cellar of rooms needs (each marked NEW, built in step 3). Target sheet: experiments/building_lab/undertaker/sheet/ (Sean OK 2026-11-23, #1173); Sean's answers on #1171: white clapboard, near-black trim; a 32 x 50 ft one-storey false-front shop with a low loft on the lot's WEST half, the yard east with a wagon gate and the hearse shed at its back; the cellar under the back half by a steep stair through a hatch in the workroom and by bulkhead doors in the yard against the east wall. Sizes from this spec only, never off the pictures (README's list of where the sheet strays). Written by make_spec.py. SPACE: on its north-side lot the building faces south (facing 180), so its x runs from its EAST corner (the yard's) westward, its z back (north) from the front wall's outer stud face; the side walls are named by what they face, 'yard' (east) and 'alley' (west).",
    "format": 1,
    # How dusty its rooms are, its age and how it's kept (#1576 SunShafts.dust_of; WearContext, #1631): kept here so a
    # regenerated spec keeps it (U14's dropped the hand-added line).
    "use": {"years": 20, "clean": 0.25, "_doc": "How dusty its rooms are (#1576 SunShafts.dust_of; the wear context's age and clean, docs/briefs/material-layers.md): twenty years of sawdust and lime in the workroom; the front rooms dusted for the mourners."},
    "id": "undertaker",
    "identity": {
        "owner": "the town's undertaker and cabinetmaker, a quiet careful man who came up from Denver with a wagon of tools in 1880; he makes the town's furniture and its coffins, and buries its dead",
        "trade": "an undertaker and cabinetmaker (undertakers made the coffins): he sells coffins and furniture from the showroom, lays out the dead in the front parlour for viewing, builds coffins in the workroom, keeps and embalms the bodies in the cellar (an ice room, the embalming room, the coffin store), drives the hearse, and lives in the back room",
        "means": "modest and steady: a frame shop of sawn lumber put up by himself in 1880, painted white with black trim as his trade wants, the cellar dug and walled before the frame went up",
        "age_and_repair": "two years: the paint fresh in front and dusty at the foot, the yard side splashed; the workroom floor worn pale to the side door and the hatch; the cellar's lime wash stained with damp",
        "clues": ["a small polished pine coffin on a stand in the window, black blinds half drawn", "planks seasoning in the loft and against the workroom wall", "a short plank ramp from the side door to the yard: coffins go out that way", "sawdust trodden up from the cellar's stair onto the workroom floor", "the hearse's shed door hanging open on the yard, the horse in its stall"],
        "class": "common",
        "built": 1880,
        "now": 1882,
    },
    "lot": {
        "_doc": "valley.json town.north 'undertaker' (x 106.0-128.0, 22 m = 72 ft, depth 18): the building on the lot's WEST 32 ft against the junk alley (alley_n8, its siding's face 3 cm inside the lot's line, world x 106.03), the yard east of it to the lot's edge (world 128.0) where Main Street ends. The front wall's face on the town's front line (z -10.05). Its floor is its walk's top (walk.h 1.15 over the ground at the walk's street edge, ValleyTown), `at`'s y the ground there. No pad (Sean's walk 'on posts 1.15 m over the dirt'): the ground under it rises ~0.6 m front to back and falls ~0.1 m west to east (`ground.plane`, README's probe, checked by the test against ValleyTerrain); the foundation shows 0.75 m at the front, ~0.25 at the back.",
        "valley_lot": "undertaker",
        "side": "north",
        "at": [115.784, -0.4, -10.05],
        "facing": 180,
        "width": W,
        "depth": D,
        "yard": [-12.2, 0.0, 0.0, 18.0],
        "ground": {"plane": PLANE, "_doc": "the yard's ground (building space): y = a + b x + c z; the side fence, the ramp, the bulkhead and the hearse shed stand on it"},
        "footprint_with_stair": [-12.2, -0.3, W, 18.0],
        "walk_h": FLOOR,
        "yard_name": "YARD",
        "yard_front": {
            "_doc": "the walk ends at the building (valley.json undertaker walk.span); a picket fence on the front line with a wagon gate 10 ft wide on 4x4 posts (the hearse out to Main Street), a board fence down the yard's east edge where the street ends",
            "fence_z": 0.0,
            "gate": [-7.6, -4.55],
            "side_fence": {"_doc": "a 6 ft board fence down the yard's east edge, from the front line to the lot's back, its posts on the rising ground (lot.ground.plane)", "x": -12.1, "z": [0.0, 18.0], "h": 1.8},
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
    "girders": {"_doc": "Two lines front to back under the floor's joists (spans 3.25 m), on stone piers at 6 ft; in the cellar on its posts and its two bearing walls (the cross wall, the ice room's).", "x": GIRDERS},
}
fr = spec["frame"]
fr["_doc"] = "A balloon-framed one-storey shop (Bell 1858; Woodward 1865, 'Balloon Frames'): 2x4 studs at 16 in from the sill to a doubled plate, the floor's 2x10 joists on the sills and two girders, the false front's studs run up to its cornice, a roof of common rafters (Hodgson 1883) tied by the loft's joists, which break over two summer beams on posts (a 32 ft span). Dressed sizes, metres [width, depth]; spans to checks.gd's sizing (the Wood Handbook's figures, 40 lb/ft2, L/360). The cellar's walls rubble stone in lime, 18 in."
fr["foundation"].update({"_doc": "rubble stone laid in lime mortar, 18 in thick, 2 ft under the street edge's ground; where it walls the cellar, down to the cellar's floor", "top": FOUND_TOP, "bottom": -0.6})
fr["girder"]["pier_every"] = 1.83
fr["ceiling_joist"]["_doc"] = "the loft's floor joists, 2x10 at 16 in across the building on the plates, broken over the two summer beams (spans 3.25 m), each spiked to a rafter's foot: the roof's tie"
fr["rafters"].update({"_doc": "2x6 at 24 in, 6/12, birdsmouthed on the plates, against a 1x8 ridge board, a collar on every second pair; 1x6 boards across them; 12 in eaves at the sides; the front's gable behind the false front.", "collar_down": 0.1})

# --- the cellar (NEW: rooms of its own: partitions on its flags) ------------------------------------
spec["cellar"] = {
    "_doc": "Under the back half (25 ft back to the back wall), 32 x 25 ft inside the house's foundation, rubble walls lime-washed, stone flags. Posts under the girders where no wall carries them. Its rooms are partitions on its level (walls of level 'cellar'): the coffin store across its front, the embalming room and the ice room behind. The stair down through the workroom's hatch (steep: 13 risers of 8 in on 8 1/4 in goings) lands in the coffin store; the bulkhead's passage comes in through its east wall (`bulkhead`).",
    "rect": [0.0, CEL_Z0, W, D],
    "posts": [[3.25, 9.2], [6.47, 9.2], [6.47, 13.0]],
    "flag": 1.0,
    "courses": True,
    "_courses": "#1502: the flags laid in courses of their own depths, each flag its own length, the joints broken (a 1 m grid read as tiles)",
    "dig": True,
    "_dig": "NEW (CellarDig): in the valley the ground under it and the bulkhead's areaway is dug to its floor (Ground's dug tiles), the cut's edge inside the walls' stone",
    "stair": {"head": [HATCH[0], 9.4], "dir": "-x", "width": 0.8, "risers": 13, "going": 0.21},
}
# The bulkhead (NEW, src/structures/bulkhead.gd): the stone areaway against the yard wall, its steps
# down from the yard to the cellar's floor and the pair of slanted doors over it, standing open.
grade = r3(gy(-1.2, sum(BULK_Z) / 2))
spec["bulkhead"] = {
    "_doc": "NEW (Bulkhead, the part): the cellar's outside door in the yard against the east wall, as the New England hatchway: a stone areaway (cheek walls and an end wall of the cellar's rubble, from its floor to a course over the yard), wooden steps down it (10 risers), a timber lintel over the passage through the foundation, and on the cheeks a pair of slanted plank doors on a frame, high at the house wall, low at the yard, hinged at the cheeks and standing open. Coffins in and out without the house's stair.",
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
    "_doc": "NEW: the workroom's side door 'at grade (a short ramp)' (Sean, #1171): a plank ramp from the door's sill down to the yard, 1 in 5 (a coffin on a hand truck), on two stringers notched over the sill and footed on a stone in the yard; cleats across it for the feet.",
    "wall": "yard",
    "at": SIDE_DOOR_Z,
    "width": 1.6,
    "run": r3((FLOOR - gy(-2.0, SIDE_DOOR_Z)) * 5.0),
    "dir": "-x",
    "wood": "rough",
}

spec["floors"] = [
    {"id": "ground", "level": "ground", "rect": [0.1, 0.1, r3(W - 0.1), r3(D - 0.1)], "joists": "x", "look": "wood:int_floor",
     "openings": [{"id": "hatch", "rect": HATCH, "hatch": 2, "_doc": "the cellar's hatch in the workroom floor, girder to girder (no tail joists), its two leaves standing open"}]},
    {"_doc": "the loft over the whole building on frame.ceiling_joist (2x10), boarded: coffin boards seasoning; its scuttle in the workroom's ceiling", "id": "attic", "level": "upper", "rect": [0.02, 0.1, r3(W - 0.02), r3(D - 0.1)], "joists": "x", "joist": "ceiling_joist",
     "openings": [{"id": "scuttle", "rect": [7.0, 10.2, 7.8, 10.8], "leaves": 1}], "breaks": GIRDERS},
]
# Posts on the girders through slots in the floor, between its joists (joists at 0.145 + 0.406 k).
GP = lambda z: {"z": z, "girder": True, "size": 0.1}
spec["summer_beams"] = [
    {"_doc": "the loft's joists break over two summer beams (6x10 cased in the ceiling) on the girders' lines: over the parlour's wall in front (it carries them there) and behind it on 4x4 posts standing through slots in the floor on the girders (between two joists, clear of the boards: their load on the girder, not the floor); one in the workroom, one by each partition, one let into the back wall", "id": "loft_e", "x": 3.25, "z": [WORK_Z0 - 0.05, r3(D - 0.1)], "section": [0.15, 0.235], "posts": [GP(5.626), GP(8.874), GP(12.122), [r3(D - 0.15), 0.1]]},
    {"id": "loft_w", "x": 6.47, "z": [0.1, r3(D - 0.1)], "section": [0.15, 0.235], "posts": [[0.05, 0.1], GP(3.19), GP(5.626), GP(8.874), GP(12.122), [r3(D - 0.15), 0.1]]},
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
ins3 = lambda a, b: [{"level": "ground", "from": a, "to": WORK_Z0, "finish": "boards"}, {"level": "ground", "from": WORK_Z0, "to": WORK_Z1, "finish": "boards"},
                     {"level": "ground", "from": WORK_Z1, "to": b, "finish": "boards"}, {"level": "upper", "from": a, "to": b, "finish": "rough"}]
win = lambda at, w, h, sill, lights=4, **k: dict({"type": "window", "level": "ground", "at": at, "width": w, "height": h, "sill": sill, "lights": lights}, **k)
spec["walls"] = [
    {"_doc": "The front, to the street: the false front's studs to its cornice; a pair of glazed doors (4 ft 6 in) under a transom into the showroom, a big window either side (black blinds half drawn; the sample coffin in the showroom's).",
     "id": "front", "line": [[0, 0], [W, 0]], "out": "-z", "top": FALSE_FRONT, "outside": LAP, "inside": ins(0.1, r3(W - 0.1)),
     "openings": [
         {"type": "door", "level": "ground", "at": 5.2, "width": 1.37, "height": 2.67, "glazed": True, "transom": 0.4, "leaves": 2, "_doc": "the street doors: a glazed pair, a transom light over them"},
         win(1.65, 1.52, 2.13, 0.46, drawn=0.85, _doc="the parlour's window (its blinds drawn; #1794: its drapes drawn, `drawn` the share of its sky they keep out, RoomLight)"),
         win(7.95, 1.52, 2.13, 0.46, drawn=0.3, _doc="the showroom's window: the sample coffin on its stand (#1794: drapes tied back, the blind a third down)"),
     ], "ribbon": False},
    {"_doc": "The back, to the back lot: his room's door and window; the loft's small window in the gable.",
     "id": "back", "line": [[0, D], [W, D]], "out": "+z", "top": "gable", "outside": LAP, "inside": ins(0.1, r3(W - 0.1)),
     "openings": [
         {"type": "door", "level": "ground", "at": 1.6, "width": 0.86, "height": 2.03, "leaf": "inward"},
         win(7.9, 0.76, 1.37, 0.84),
         win(4.877, 0.61, 0.76, 0.5, 2, level="upper", _doc="the loft's window over the back lot"),
     ], "ribbon": False},
    {"_doc": "The east side, to his yard: the parlour's window, the workroom's window and its wide side door (a pair of plank leaves, 5 ft) at the ramp's head, his room's window. The bulkhead against its foundation (`bulkhead`).",
     "id": "yard", "line": [[0, 0], [0, D]], "out": "-x", "top": "plate", "outside": LAP, "inside": ins3(0.1, r3(D - 0.1)),
     "openings": [
         win(2.75, 0.91, 1.83, 0.66, drawn=0.85, _doc="the parlour's yard window (#1794: its drapes drawn)"),
         win(7.0, 0.91, 1.83, 0.66),
         {"type": "door", "level": "ground", "at": SIDE_DOOR_Z, "width": 1.52, "height": 2.29, "leaves": 2, "_doc": "the workroom's side door: two plank leaves, opening in"},
         win(13.6, 0.76, 1.37, 0.84),
     ], "ribbon": False},
    {"_doc": "The west side, to the junk alley: a window a room.",
     "id": "alley", "line": [[W, 0], [W, D]], "out": "+x", "top": "plate", "outside": LAP, "inside": ins3(0.1, r3(D - 0.1)),
     "openings": [win(1.8, 0.76, 1.52, 0.76, drawn=0.3, _doc="the showroom's alley window (#1794: drapes tied back, the blind a third down)"), win(8.2, 0.91, 1.83, 0.66), win(13.6, 0.76, 1.37, 0.84)], "ribbon": False},
    # The ground floor's partitions.
    {"_doc": "the parlour's wall, on the east girder's line: it carries the loft's joists over the front rooms; its door near the back into the showroom", "id": "parlour_w", "line": [[SPLIT_X, 0.1], [SPLIT_X, WORK_Z0 - 0.05]], "partition": True, "level": "ground", "bearing": True,
     "inside": [{"side": "-", "finish": "boards"}, {"side": "+", "finish": "boards"}], "openings": [{"type": "door", "at": 4.4, "width": 0.91, "height": 2.13}]},
    {"_doc": "the office's corner in the showroom's back (his desk, the counter in front of it)", "id": "office_e", "line": [[6.65, OFFICE_Z], [6.65, WORK_Z0 - 0.05]], "partition": True, "level": "ground", "bearing": False,
     "inside": [{"side": "-", "finish": "boards"}, {"side": "+", "finish": "boards"}], "openings": [{"type": "door", "at": 1.3, "width": 0.81, "height": 2.03, "leaf": "outward"}]},
    {"id": "office_f", "line": [[6.7, OFFICE_Z], [r3(W - 0.1), OFFICE_Z]], "partition": True, "level": "ground", "bearing": False,
     "inside": [{"side": "-", "finish": "boards"}, {"side": "+", "finish": "boards"}], "openings": [{"type": "hatch", "at": 1.6, "width": 1.2, "height": 0.9, "sill": 1.0, "_doc": "the office's window on the showroom: the order book's counter under it"}]},
    {"_doc": "the workroom's front wall across the width: the parlour's door (a coffin's width) and the showroom's", "id": "work_f", "line": [[0.1, WORK_Z0], [r3(W - 0.1), WORK_Z0]], "partition": True, "level": "ground", "bearing": False,
     "inside": [{"side": "-", "finish": "boards"}, {"side": "+", "finish": "boards"}], "openings": [{"type": "door", "at": 1.6, "width": 1.07, "height": 2.13, "leaf": "outward"}, {"type": "door", "at": 4.9, "width": 0.91, "height": 2.13}]},
    {"_doc": "#1646: the lumber room's partition across the workroom, on the yard side: plain boards on studs, rough both sides, an open doorway (no leaf: a coffin carried through) on the walk from the side door to the cellar's stair", "id": "work_lumber", "line": [[LUMBER_X, r3(WORK_Z0 + 0.05)], [LUMBER_X, r3(WORK_Z1 - 0.05)]], "partition": True, "level": "ground", "bearing": False,
     "inside": [{"side": "-", "finish": "boards"}, {"side": "+", "finish": "boards"}], "openings": [{"type": "arch", "at": r3(9.8 - WORK_Z0 - 0.05), "width": 1.07, "height": 2.13, "_doc": "the doorway on the side door's walk to the stair (z 9.8)"}]},
    {"_doc": "his room's wall", "id": "work_b", "line": [[0.1, WORK_Z1], [r3(W - 0.1), WORK_Z1]], "partition": True, "level": "ground", "bearing": False,
     "inside": [{"side": "-", "finish": "boards"}, {"side": "+", "finish": "boards"}], "openings": [{"type": "door", "at": 4.9, "width": 0.86, "height": 2.03}]},
    # The cellar's (NEW: level 'cellar').
    {"_doc": "NEW: the cellar's cross wall between the coffin store and the back rooms, of planks on studs from the flags to the girders (it carries both where it crosses them); the embalming room's door", "id": "cel_cross", "line": [[r3(T + 0.02), CROSS_Z], [r3(W - T - 0.02), CROSS_Z]], "partition": True, "level": "cellar", "bearing": True,
     "inside": [{"side": "-", "finish": "boards"}, {"side": "+", "finish": "boards"}], "openings": [{"type": "door", "at": 4.6, "width": 0.91, "height": 1.98}]},
    {"_doc": "NEW: the ice room's wall under the east girder (it carries it): planked both sides, sawdust packed between, the thick door (`thick`) of two layers of planks", "id": "cel_ice", "line": [[3.25, r3(CROSS_Z + 0.05)], [3.25, r3(D - T - 0.02)]], "partition": True, "level": "cellar", "bearing": True,
     "inside": [{"side": "-", "finish": "boards"}, {"side": "+", "finish": "boards"}], "openings": [{"type": "door", "at": 1.4, "width": 0.86, "height": 1.98, "thick": 0.1, "leaf": "outward", "hinge": "end"}]},
]

spec["stairs"] = [
    {"_doc": "his room's back step: three risers to the back lot", "id": "back", "head": [1.0, r3(D + 0.9)], "dir": "-z", "width": 1.2, "from": r3(gy(1.6, D + 1.0)), "to": FLOOR, "risers": 3, "going": 0.28, "wood": "painted_white", "stoop": [1.0, D, 2.2, r3(D + 0.9)], "ground_block": True},
]
spec["front"] = {
    "_doc": "the false front: a plain cornice in black, the sign board across it over the walk's awning (2.9 m over the walk): UNDERTAKER, and smaller the cabinetmaking",
    "sign": "UNDERTAKER",
    "sign_from": 4.9,
    "sign_to": 6.75,
    "sign_width": 6.4,
}
spec["rooms"] = [
    {"id": "showroom", "level": "ground", "rect": [3.35, 0.1, r3(W - 0.1), r3(WORK_Z0 - 0.05)], "use": "coffins and caskets on trestles for the bereaved to choose, chairs; his office in its back corner (the desk, the order book on the counter under the office's window); furniture for sale"},
    {"id": "parlour", "level": "ground", "rect": [0.1, 0.1, 3.15, r3(WORK_Z0 - 0.05)], "use": "the dead laid out for viewing in an open coffin on a draped bier, chairs round the walls for the mourners, the blinds drawn, one lamp"},
    {"id": "workroom", "level": "ground", "rect": [r3(LUMBER_X + 0.1), r3(WORK_Z0 + 0.05), r3(W - 0.1), r3(WORK_Z1 - 0.05)], "use": "coffins built: the long bench and its vise, planks, a coffin half made on trestles, the glue pot on the stove; the cellar's hatch"},
    {"id": "lumber_room", "level": "ground", "rect": [0.1, r3(WORK_Z0 + 0.05), r3(LUMBER_X - 0.1), r3(WORK_Z1 - 0.05)], "use": "#1646: his stock behind a board partition: coffin boards on bearers, the coffin rack with finished coffins on it, boards leant on the walls; the side door to the yard and its ramp (coffins out that way), the walk through to the cellar's stair"},
    {"id": "back_room", "level": "ground", "rect": [0.1, r3(WORK_Z1 + 0.05), r3(W - 0.1), r3(D - 0.1)], "use": "his room: his bed, a stove, a table and chair, his clothes on pegs; the back door"},
    {"id": "loft", "level": "upper", "rect": [0.1, 0.1, r3(W - 0.1), r3(D - 0.1)], "use": "coffin boards seasoning on bearers; a place to look over the yard from the back window"},
    {"id": "coffin_store", "level": "cellar", "rect": [r3(T + 0.02), r3(CEL_Z0 + T / 2), r3(W - T - 0.02), r3(CROSS_Z - 0.05)], "use": "coffins stacked on racks, a child's among them; a body under a sheet on a board; the safety coffin; the stair's foot and the bulkhead's passage; the photographer's posing stand by the stair"},
    {"id": "embalming", "level": "cellar", "rect": [3.3, r3(CROSS_Z + 0.05), r3(W - T - 0.02), r3(D - T - 0.02)], "use": "the embalming table (zinc-lined, sloped to its drain, a pail under it), the cooling board on trestles, the hand pump, tubes and jars, the carboys of fluid, shrouds on a shelf"},
    {"id": "ice_room", "level": "cellar", "rect": [r3(T + 0.02), r3(CROSS_Z + 0.05), 3.2, r3(D - T - 0.02)], "use": "ice blocks packed in sawdust in a plank bin, the corpse cooler on trestles; the thick door shut on it"},
]
C = FLAGS_TOP
spec["use_points"] = [
    {"id": "counter", "use": "serve", "who": "undertaker", "at": [7.4, FLOOR, 3.45], "look": [7.4, 2.0], "_doc": "in the office at the counter under its window: the order book"},
    {"id": "desk", "use": "work", "who": "undertaker", "at": [8.45, FLOOR, 4.4], "look": [9.6, 4.4]},
    {"id": "choose", "use": "buy", "who": "anyone", "at": [5.4, FLOOR, 2.0], "look": [4.4, 2.0], "_doc": "the bereaved among the coffins"},
    {"id": "watch_street", "use": "watch", "who": "anyone", "at": [7.95, FLOOR, 0.75], "look": [7.95, -8.0]},
    {"id": "mourn_2", "use": "sit", "who": "anyone", "prop": "chair_3", "at": [2.75, FLOOR, 1.0], "look": [1.6, 2.8]},
    {"id": "view", "use": "stand", "who": "anyone", "at": [2.5, FLOOR, 3.3], "look": [1.6, 3.0], "_doc": "beside the bier"},
    {"id": "mourn_1", "use": "sit", "who": "anyone", "prop": "chair_4", "at": [0.55, FLOOR, 1.2], "look": [1.6, 2.8], "_doc": "the parlour's chairs round the walls (#1794: its chair, by the yard wall)"},
    {"id": "families", "use": "sit", "who": "anyone", "prop": "settee", "at": [9.05, FLOOR, 1.72], "look": [7.3, 1.35], "_doc": "#1794: on the settee by the alley window, the open casket a metre before it (lengthways, so there's room for their knees)"},
    {"id": "bench", "use": "work", "who": "undertaker", "at": [by_bench(-0.25, 0.73)[0], FLOOR, by_bench(-0.25, 0.73)[1]], "look": by_bench(-0.3, -0.3), "tool": "bench", "_doc": "planing at the long bench, out in the workroom (#1675: off the front wall; west of the middle, clear of the carcass's east trestle)"},
    {"id": "lid", "use": "work", "who": "undertaker", "at": [3.2, FLOOR, 7.6], "look": [3.9, 7.6]},  # (#1511: the trestles moved to x 1.9; #1646: to 3.9, out of the lumber room)
    {"id": "carcass", "use": "work", "who": "undertaker", "at": [CARCASS_AT[0], FLOOR, CARCASS_AT[1] + 0.75], "look": [CARCASS_AT[0], CARCASS_AT[1]], "_doc": "fitting the carcass on the trestles in front of the bench (#1520; #1552: moved with them, from its far side; #1692: with them 0.7 m back)"},
    {"id": "side_door", "use": "watch", "who": "anyone", "at": [1.0, FLOOR, 9.6], "look": [-6.0, 10.9]},
    {"id": "eat", "use": "eat", "who": "undertaker", "prop": "chair", "at": [6.9, FLOOR, 12.95], "look": [6.9, 13.8]},
    {"id": "stove", "use": "work", "who": "undertaker", "at": [5.6, FLOOR, 13.85], "look": [5.6, 15.1]},
    {"id": "bed", "use": "sleep", "who": "undertaker", "prop": "bed", "at": [8.6, FLOOR, 14.55], "look": [8.6, 13.0]},
    {"id": "loft_store", "use": "stand", "who": "anyone", "at": [4.877, UPPER, 7.5], "look": [4.877, 3.0]},
    {"id": "loft_window", "use": "shoot", "who": "anyone", "at": [4.877, UPPER, 14.6], "look": [4.877, 30.0]},
    {"id": "coffins", "use": "work", "who": "undertaker", "at": [2.0, C, 8.95], "look": [2.0, 10.1], "_doc": "at the coffin racks (#1487: the rack 1.4 deep, its front at 9.39)"},
    {"id": "stair_foot", "use": "stand", "who": "anyone", "at": [6.8, C, 9.8], "look": [5.0, 9.8]},
    {"id": "embalm", "use": "work", "who": "undertaker", "at": [5.8, C, 11.85], "look": [5.8, 12.45], "_doc": "at the embalming table's side (#1721: the table turned across the room)"},
    {"id": "cool", "use": "work", "who": "undertaker", "at": [4.4, C, 13.55], "look": [4.4, 14.5]},
    {"id": "ice", "use": "work", "who": "undertaker", "at": [1.8, C, 12.2], "look": [1.8, 13.5], "_doc": "at the ice bin"},
]
spec["lamps"] = {
    "_doc": "kit lamps hung on the walls, a room each (#824), lit by the clock; in the cellar a lamp each room on its plank walls (the sheet's hanging iron lantern waits for the props, #1174's next step): those a player stands in cast shadows",
    "kit": [
        {"room": "showroom", "kit": "reflector_lamp", "wall": "alley", "level": "ground", "at": 3.6, "height": 1.55, "energy": 1.3, "reach": 7.0, "shadows": True, "lit": [17, 22]},
        {"room": "parlour", "kit": "reflector_lamp", "wall": "yard", "level": "ground", "at": 4.2, "height": 1.75, "energy": 0.6, "reach": 5.0, "shadows": True, "lit": [16, 6], "_doc": "the one lamp kept lit by the dead all night (#1794: turned low, 0.9 to 0.6: the candles at the head do the rest); #1502: on the yard wall past the coffin's foot, the mourners' side, over it (on the parlour's inner wall at 2.6 it stood behind the open coffin from the room, and the coffin's side and inside were black)"},
        {"room": "workroom", "kit": "reflector_lamp", "wall": "alley", "level": "ground", "at": 6.3, "height": 1.6, "energy": 1.4, "reach": 8.0, "shadows": True, "lit": [17, 21]},
        {"room": "workroom", "kit": "reflector_lamp", "wall": "work_lumber", "side": "+", "level": "ground", "at": r3(8.5 - WORK_Z0 - 0.05), "height": 1.6, "energy": 1.0, "reach": 6.0, "lit": [17, 21], "_doc": "#1646: on the lumber room's partition (it hung on the yard wall, behind it now)"},
        {"room": "lumber_room", "kit": "reflector_lamp", "wall": "yard", "level": "ground", "at": 8.5, "height": 1.6, "energy": 0.6, "reach": 4.0, "lit": [17, 21]},
        {"room": "back_room", "kit": "reflector_lamp", "wall": "work_b", "side": "+", "level": "ground", "at": 7.6, "height": 1.5, "energy": 0.9, "lit": [19, 23]},
        {"room": "coffin_store", "kit": "reflector_lamp", "wall": "cel_cross", "side": "-", "level": "cellar", "at": 3.6, "height": 1.5, "energy": 1.0, "reach": 6.0, "shadows": True, "lit": [0, 24], "_doc": "#1190: past the coffin rack's end (at 1.8 the rack, 1.55 m high, stood in front of it and the store was black)"},
        {"room": "embalming", "kit": "reflector_lamp", "wall": "cel_cross", "side": "+", "level": "cellar", "at": 6.3, "height": 1.2, "energy": 0.95, "reach": 5.5, "shadows": True, "lit": [0, 24], "smoky": 0.7, "_doc": "#1187: hung low over the work, the wick high and smoking: a deeper flame, a halo in the cellar's air and soot up the boards over it (#1721: to be turned down once the lantern over the table is back, #1741)"},
        {"room": "ice_room", "kit": "reflector_lamp", "wall": "cel_ice", "side": "-", "level": "cellar", "at": 2.6, "height": 1.5, "energy": 0.7, "reach": 4.0, "shadows": True, "lit": [0, 24], "_doc": "#1502: shadowed: unshadowed its bin and cooler stood on the floor with no shadow under them"},
    ],
}
spec["light"] = copy.deepcopy(DOC["light"])
spec["light"].update({"window_day": 9.0, "day_fill": 0.14})
spec["light"]["cellar_fill"] = {"energy": 0.035, "colour": [1.0, 0.82, 0.62], "_doc": "#1502: the cellar's own fill (SpecBuilding's CellarAmbient probe), one level day and night: no window lights it, and the house's day fill (0.14) lit its rooms flat by noon, its lamps lighting nothing. Low, so each lamp lights its room; whitewash (#928) will bounce more"}
spec["light"]["bounce"] = {"rays": 10, "rooms": True, "levels": ["cellar"], "cap": 10, "tint": 0.5, "fill": True, "_fill_doc": "B2 (#1611): each probe's fill (the house's, the cellar's CellarAmbient) from its own lamps' light, its albedo and enclosure; cellar_fill its floor's base", "_doc": "#1574 (docs/briefs/bounce-light.md B1): RoomLight's bounce by room: each of the `levels`' rooms (the cellar's: upstairs, ten rays a lamp put the showroom_coffins view's render CPU from 6.52 to 7.44 ms, over budget already) keeps its own bounces, at most `cap`, its partitions stopping their reach; a lamp casts `rays` (eight round, up and down) and each hit gives back at the albedo its surface is drawn in, `tint` of its colour (warm off wood, grey off stone). The cellar's dark corners lit by what its lamps light, cellar_fill held"}
spec["light"]["cellar_haze"] = {"density": 0.05, "albedo": [0.62, 0.6, 0.55], "_doc": "#1187: the cellar's close air, damp and the lamps' smoke (a FogVolume over its rooms, flags to joists: CellarHaze); RoomLight's gunsmoke still thickens the house's RoomHaze"}

# --- the yard: the hearse shed (NEW: outbuildings kind `shed`) -------------------------------------
SHED = [-11.7, 12.0, -5.1, 17.6]
spec["outbuildings"] = [
    {"_doc": "NEW: the hearse shed at the yard's back, board and batten on a light frame (posts, girts, rafters), a gable roof, open-floored on the yard's dirt; wide double doors to the yard (standing open) for the box hearse, a stall on its west side for the hearse horse behind a plank side (Sean, #1171: 'a glass-sided box hearse, a stall'). The hearse itself is a prop (the next step).",
     "kind": "shed", "id": "hearse_shed", "rect": SHED, "eave": 2.9, "pitch": 30.0, "door": {"at": -9.4, "width": 2.6, "height": 2.5}, "stall": {"x": -6.75, "z": [13.0, 17.4]}, "wood": "rough",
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
                                 "_why": "#1707: the workroom's walls whitewash-white on wide plain boards of mixed widths, as Sean's reference (the lumber room's partition too: it was rough dark boards, #1646, and killed the bounce)"}
extra = [["yard/in_ground/s1/", "inside_work"], ["alley/in_ground/s1/", "inside_work"], ["work_f/p/", "inside_work"], ["work_b/m/", "inside_work"], ["work_lumber/", "inside_work"], ["cel_cross/", "rough"], ["cel_ice/", "rough"], ["floor/attic/board", "floor"], ["bulkhead/", "rough"], ["side_ramp/", "rough"], ["hearse_shed/", "rough"], ["cellar/", "rough"]]
# (the yard's and cellar's own first: their doors' leaves would else take "/door_"'s pale inside paint)
mt["surfaces"] = [e for e in extra if e[0] not in ("floor/attic/board",)] + mt["surfaces"] + [["floor/attic/board", "floor"]]
mt["stone"] = {"want": {"entry": "rubble_stone", "age": "few"}, "inside_age": "few", "_why": "the foundation's rubble outside (S1); the cellar's walls lime-washed rubble inside (the sheet's; inside_finish.regions 'cellar', PL2: #928)"}
CY = r3(CELLAR_FLOOR + 0.08 - FLOOR)  # the cellar's flags, over the ground floor
# U0: what the kit already had, kept (his desk, bed, stove, table and chair, the mourners' bench); everything of the trade's own is U1, the prop lab's batch (tools/props/undertaker.py, #1181).
U0 = [
    {"id": "desk", "kit": "roll_top_desk", "at": [9.25, 0.0, 4.4], "facing": 270, "use": "his desk in the office"},
    {"id": "mourners", "kit": "wall_bench", "at": [0.35, 0.0, 3.2], "facing": 90, "use": "the mourners' bench along the yard wall"},
    {"id": "bed", "kit": "plank_bed", "at": [8.6, 0.0, 14.55], "facing": 90, "use": "his bed along the back wall"},
    {"id": "cookstove", "kit": "cookstove", "at": [5.6, 0.0, 14.6], "facing": 180, "use": "his cookstove against the back wall"},
    {"id": "table", "kit": "table", "fit": [0.9, 0.75, 0.6], "at": [6.9, 0.0, 13.6], "facing": 0},
    {"id": "chair", "kit": "chair", "at": [6.9, 0.0, 12.95], "facing": 0},
]
TR = 0.56   # a trestle's top: what a coffin stands on
RACK_Z = r3(10.4 + 0.39 - 1.4 * 0.5)   # the coffin rack's middle: its back at 10.79 as the 0.78-deep one's (#1487)
EMBALM_AT = [6.0, CY, 12.45]   # (#1721) its middle: x 5.12-6.88 (1.75 long, its foot and drain west), z 12.19-12.71
LANTERN_Y = r3(CY + 2.26 - 0.01 - 0.52)   # hung by its ring on a hook 1 cm under the east girder's underside (2.26 over the flags; a GlassProp's hook, #1474)
YARD = lambda x, z: r3(gy(x, z) - FLOOR)  # the yard's dirt, in the dressing's y (over the floor)
U1 = [
    # The parlour: the bier with its black drape, the open coffin on it, the hair wreath on the wall.
    {"id": "bier", "kit": "bier", "at": [1.6, 0.0, 2.9], "facing": 90, "use": "the parlour's bier, its black drape"},
    {"id": "bier_coffin", "kit": "coffin_hex_open", "at": [1.6, r3(TR + 0.03), 2.9], "facing": 90, "use": "the coffin open for viewing (nobody in it)"},
    {"id": "wreath", "kit": "hair_wreath", "at": [3.19, 1.5, 2.0], "facing": 270, "use": "a hair wreath under glass on the parlour's wall"},
    # The showroom: coffins on trestles for the bereaved to choose, a child's white one.
    {"id": "display_1", "kit": "trestles", "at": [4.3, 0.0, 2.2], "facing": 90},
    {"id": "display_1_coffin", "kit": "coffin_rect", "at": [4.3, TR, 2.2], "facing": 90, "use": "a casket on its trestles"},
    {"id": "display_2", "kit": "trestles", "at": [6.0, 0.0, 1.5], "facing": 90},
    # (#1794: the range's plain end, a pine box not yet stained; the stained toe-pincher it was is the rack's. The same eight
    # members in the same place, so the valley's bodies and their order stand, #1741)
    {"id": "display_2_coffin", "kit": "coffin_pine", "at": [6.0, TR, 1.5], "facing": 90, "use": "the plainest: a pine box on its trestles"},
    # (#1506: to the window's alley end, the sheet's clue "a small coffin on a stand in the window" (the window's middle is
    # the `watch_street` place); the order counter took its old place)
    # (#1794: 10 cm into the window, x 8.43-9.47: the street sees it beside the open casket)
    {"id": "display_3", "kit": "trestles_short", "at": [8.95, 0.0, 0.7], "facing": 0},
    {"id": "display_3_coffin", "kit": "coffin_child", "at": [8.95, TR, 0.7], "facing": 0, "use": "a child's coffin, white, by the window"},
    # The workroom: the bench, its tools on the wall, a lid on trestles, planks, the glue pot on the stove.
    {"id": "bench", "kit": "workbench", "at": [BENCH_AT[0], 0.0, BENCH_AT[1]], "facing": BENCH_FACING, "use": "his long bench with its vise, standing out in the workroom (#1675; it stood against the front wall at z 5.92)"},
    # (#1520: baked, a 2 m peg rail, its saws and templates hanging 0.85 under it: up to 1.95, clear of the bench's top;
    # its back on the partition's boards at 5.535 (at 5.5, U1's, the rail and saws were inside the wall: only its
    # drawn boxes, 4-7 cm proud, had showed))
    # (#1652: 1.95 -> 1.85, the saws' handles and brass nuts down into the bench's view; the templates' tips still 14 cm over its top)
    {"id": "tool_rack", "kit": "tool_rack", "at": [7.8, 1.85, 5.535], "facing": 0, "use": "his saws, planes and square on the wall over the bench"},
    # (#1511: x 1.0, under the yard window, backlit: the coffin half made on them read "a dark grey trough": 1.9, into the
    # window's light, clear of the hatch's walk at z 9.8.)
    # (#1646: out of the lumber room, into the workroom's floor by the partition: x 3.9, clear of the strip to the stair's
    # head (x 2.7-3.6) and the showroom door's walk to the hatch (x 4.4-5.4))
    {"id": "lid_trestles", "kit": "trestles", "at": [3.9, 0.0, 7.6], "facing": 90},
    # (#1506: alone on the trestles the lid read "a bench": a coffin half made stands there now (batch U7), the lid on the
    # bench beside the vise; explicit height, the bench's top at 0.86 (its vise's jaw stands over it, so not `on`).)
    # (#1511: the lid covered the bench's top and read "too small" from the room: gone, the bench's own baked tools and a
    # coffin's side board being planed are what's on it now.)
    {"id": "planks", "kit": "plank_stack", "at": [9.3, 0.0, 8.2], "facing": 90, "use": "his seasoning boards"},
    {"id": "glue_stove", "kit": "box_stove", "at": [8.9, 0.0, 11.3], "facing": 0, "use": "the workroom's stove (the glue pot stands on it)"},
    {"id": "glue_pot", "kit": "glue_pot", "at": [8.9, 0.0, 11.3], "facing": 0, "on": "glue_stove", "use": "the glue pot on the stove"},
    # The cellar, embalming room: the table and its pail, the pump, the carboys, the fluids' and shrouds' shelves, a body under a sheet.
    # (#1721, U18's critic: "a billiard table filling the cellar", the shelves and linen on the back wall seen edge-on
    # behind the shroud shelf: the table turned across the room's middle, under the girder's hanging lantern, its drain
    # and pail at the west end; room to walk round it; the shroud shelf to the cross wall, a bench of folded sheets.)
    {"id": "embalming_table", "kit": "embalming_table", "at": EMBALM_AT, "facing": 0, "use": "the embalming table across the room, its drain to the pail at the west end"},
    # Used and grim (Sean's add-on): wet sawdust at the table's feet and under its drain, pale in the corners, rags by the
    # pail, a mop in pinkish water. Small and few: the building's history (#1187) lays the stains and splats round them.
    {"id": "sawdust_a", "kit": "sawdust_wet", "at": [7.35, CY, 12.05], "facing": 0, "use": "soaked sawdust at the table's foot"},  # 12.05: at 12.5 they stood under the table's legs (red main after #1469)
    {"id": "sawdust_b", "kit": "sawdust_wet", "at": [7.85, CY, 12.05], "facing": 30},
    {"id": "sawdust_c", "kit": "sawdust_wet", "at": [7.75, CY, 12.75], "facing": 70, "use": "soaked sawdust past the drain's end"},
    {"id": "sawdust_d", "kit": "sawdust_pale", "at": [9.0, CY, 14.5], "facing": 10, "use": "sawdust swept into the corner"},
    {"id": "sawdust_e", "kit": "sawdust_pale", "at": [0.8, CY, 11.5], "facing": 80, "use": "sawdust swept into the ice room's corner"},
    {"id": "rags", "kit": "rags", "at": [7.2, CY, 12.8], "facing": 20, "use": "rags beside the pail"},
    {"id": "mop_pail", "kit": "mop_pail", "at": [6.9, CY, 13.3], "facing": 0, "use": "a mop in a bucket of pinkish water by the table"},
    {"id": "pail", "kit": "zinc_pail", "at": [6.92, CY, 12.45], "facing": 0},   # (#1721: under the drain's pipe at the turned table's west end)
    {"id": "pump", "kit": "embalming_pump", "at": [8.6, CY, 11.95], "facing": 0, "use": "the hand pump, its tubes and jars on a stand"},
    {"id": "carboy_1", "kit": "carboy", "at": [9.0, CY, 12.5], "facing": 0, "use": "a carboy of fluid"},  # #1477: by the pump, in the lamp's reach (they were in the dark corner)
    {"id": "carboy_2", "kit": "carboy", "at": [9.0, CY, 12.98], "facing": 0},
    {"id": "fluids", "kit": "fluids_shelf", "at": [9.1, CY, 13.75], "facing": 270, "use": "the embalmer's shelf: jars and bottles of fluids"},  # #1477: on the west wall facing the table (on the cross wall, beside the lamp, the room saw only its end)
    {"id": "shrouds", "kit": "shroud_shelf", "at": [3.85, CY, 11.33], "facing": 0, "use": "shrouds folded on a shelf against the cross wall"},  # (#1721: on the back wall by the view it hid the linen and the board)
    {"id": "cooling_board", "kit": "sheeted_board", "at": [4.6, CY, 14.35], "facing": 0, "use": "the cooling board on its legs against the back wall, a body under a sheet"},
    # The cellar, ice room: the bin of blocks in sawdust and the corpse cooler.
    {"id": "ice_bin", "kit": "ice_bin", "at": [2.25, CY, 14.3], "facing": 0, "use": "the ice bin, blocks packed in sawdust"},
    {"id": "cooler", "kit": "corpse_cooler", "at": [0.85, CY, 13.2], "facing": 90, "use": "the corpse cooler along the east wall"},
    # The cellar, coffin store: the rack with coffins on it, the safety coffin, the posing stand and its chair, the lantern.
    # #1487: the rack 1.4 deep (its back where the old one's was, 0.3 off the cross wall), two coffins a tier: the target's
    # shelving packed with pine boxes (one, then two, read as "a ladder-like frame"); one stained among the pine stock.
    {"id": "rack", "kit": "coffin_rack", "at": [1.9, CY, RACK_Z], "facing": 0, "use": "a coffin rack along the cross wall"},
    {"id": "rack_low", "kit": "coffin_pine", "at": [1.9, r3(CY + 0.34), r3(RACK_Z - 0.35)], "facing": 0},
    {"id": "rack_low_back", "kit": "coffin_hex", "at": [1.9, r3(CY + 0.34), r3(RACK_Z + 0.35)], "facing": 0},
    {"id": "rack_high", "kit": "coffin_pine", "at": [1.9, r3(CY + 0.94), r3(RACK_Z - 0.35)], "facing": 0, "use": "his stock: pine coffins made up, not yet stained (#1477: the target's pale coffins; the black casket read as a void)"},
    {"id": "rack_high_back", "kit": "coffin_pine", "at": [1.9, r3(CY + 0.94), r3(RACK_Z + 0.35)], "facing": 0},
    {"id": "safety", "kit": "safety_coffin", "at": [8.85, CY, 8.7], "facing": 90, "use": "the safety coffin with its bell on a frame (a sample)"},
    {"id": "posing_stand", "kit": "posing_stand", "at": [7.75, CY, 10.7], "facing": 0, "use": "the photographer's posing stand by the stair"},
    {"id": "posing_chair", "kit": "posing_chair", "at": [8.35, CY, 10.7], "facing": 0},
    {"id": "lantern", "kit": "iron_lantern", "at": [6.47, LANTERN_Y, 7.95], "facing": 0, "light": 0.12, "lit": [0, 24], "energy": 0.9, "reach": 5.5, "shadows": True, "_shadows": "#1502: shadowed, the coffins and the rack throw theirs across the flags (unshadowed it lit through them: the store flat)",
     "use": "the iron lantern hung on a hook in the east girder, lit day and night (#1474: the coffin store was black)"},
    # (#1721: the iron lantern over the embalming table, hung on the girder at (6.47, LANTERN_Y, 12.45), is out until #1741:
    # one more physics body in the valley flips whether No Law's card table survives Earl's fall. Its line, for U20:
    # {"id": "embalm_lantern", "kit": "iron_lantern", "at": [6.47, LANTERN_Y, 12.45], "facing": 0, "light": 0.12, "lit": [0, 24], "energy": 0.85, "reach": 5.0, "shadows": True})
    # The hearse shed: the box hearse, the horse's harness in the stall.
    # The box hearse (`hearse`, made and standing on a flat floor) is NOT placed: the yard falls 3.4 cm a metre and a kit prop's
    # feet are looked for at one height (KitProp._find_footing), so its four wheels, 2.4 m by 1.45 m apart, can't all meet the
    # ground and it tips loose (CI's test_save_game found it). It wants a level pad under the shed (the valley's ground, like
    # CellarDig) before this line can come back: {"id": "hearse", "kit": "hearse", "at": [-9.4, YARD(-9.4, 15.85), 15.85], "facing": 270}
    {"id": "harness", "kit": "harness_rack", "at": [-5.9, r3(YARD(-5.9, 17.55) + 1.5), 17.58], "facing": 180, "use": "the stall's harness"},
]
# U6 (#1503, Sean 2026-12-03: "let's get this out of indie"; the blind placement critic: "rooms hold one or two hero props
# and little else"): every room dressed dense with things that have a use. The kit's own first (the doctor's instrument
# tray and bottles, the store's tin pail, chairs, a table, planks, pails, a carboy), then U6's (tools/props/undertaker.py).
RACK_TOP = r3(CY + 1.54)   # the rack's third tier (#1503): its bearers' top
PUMP_TOP = r3(CY + 0.65)   # the pump's table top (`on` reaches only its own batch: the pump is U1's)
STACK_Y = 0.448            # a closed toe-pincher's lid top: the next one stands on it
U6 = [
    # The parlour: chairs for the mourners along its inner wall, facing the bier; a side table with a mourning card at the
    # coffin's head; a stand of dried flowers by the window.
    {"id": "chair_1", "kit": "chair", "at": [2.85, 0.0, 1.85], "facing": 270, "use": "a mourner's chair facing the bier"},
    {"id": "chair_2", "kit": "chair", "at": [2.85, 0.0, 2.55], "facing": 270},
    # (#1702, U17's critic: "the row of family chairs missing": a third in the row, at its head (the foot's the `view` place))
    {"id": "chair_3", "kit": "chair", "at": [2.75, 0.0, 1.0], "facing": 270},   # (under `mourn_2`, a sit place with no chair till now)
    {"id": "side_table", "kit": "table", "fit": [0.55, 0.72, 0.42], "at": [1.6, 0.0, 1.15], "facing": 0, "use": "a side table at the coffin's head"},
    {"id": "card", "kit": "mourning_card", "on": "side_table", "at": [1.6, 0.0, 1.17], "facing": 0, "use": "the dead's mourning card on its easel"},
    # (#1709, U17's critic: "a plain dark-red square, no drape": the house's glass covered in crape while the dead lie in it,
    # on the parlour's wall between the wreath and its door, over the `view` place)
    {"id": "crape_mirror", "kit": "crape_mirror", "at": [3.19, 1.6, 3.35], "facing": 270, "use": "the parlour's looking glass draped in crape"},
    {"id": "flowers", "kit": "flower_stand", "at": [2.8, 0.0, 0.45], "facing": 0, "use": "a stand of dried flowers by the window"},
    # The embalming room: the instruments and more bottles on the pump's table, the linen shelf over the cooling board,
    # pails, a third carboy by the ice room's door.
    {"id": "instruments", "kit": "instrument_tray", "at": [8.85, PUMP_TOP, 11.85], "facing": 0, "use": "the instruments laid out on a cloth by the pump"},
    {"id": "pump_jar", "kit": "drug_jar", "at": [8.85, PUMP_TOP, 12.13], "facing": 0},
    {"id": "pump_bottle", "kit": "medicine_bottle_round", "at": [8.42, PUMP_TOP, 12.13], "facing": 20},
    {"id": "linen", "kit": "linen_shelf", "at": [4.6, r3(CY + 1.75), 14.77], "facing": 180, "use": "folded linen on a shelf over the cooling board"},
    # (#1721, U18's critic: "missing: the bench with folded white sheets"): a low pine bench along the back wall by the
    # view's left, the laying-out sheets folded on it.
    {"id": "sheet_bench", "kit": "table", "fit": [1.2, 0.5, 0.44], "at": [6.75, CY, 14.48], "facing": 0, "use": "a bench of folded sheets"},
    {"id": "sheets", "kit": "linen_pile", "on": "sheet_bench", "at": [6.75, CY, 14.48], "facing": 0},
    {"id": "pail_2", "kit": "tin_pail", "at": [5.75, CY, 14.1], "facing": 0},
    {"id": "pail_3", "kit": "zinc_pail", "at": [3.6, CY, 13.85], "facing": 40},
    {"id": "carboy_3", "kit": "carboy", "at": [3.7, CY, 13.35], "facing": 0},
    # The ice room: the ice-house's tools on the back wall, wet sawdust and meltwater round the bin and the cooler.
    {"id": "ice_tools", "kit": "ice_tools", "at": [1.03, r3(CY + 1.55), 14.77], "facing": 180, "use": "tongs, an ice saw, a shovel and a pick on pegs"},
    {"id": "melt_a", "kit": "melt_sawdust", "at": [1.95, CY, 13.6], "facing": 10, "use": "wet sawdust and meltwater by the ice bin"},
    # (#1520, U9's critic: three heaps read "flat turtle-shaped pads" from the ice_bin view: one, by the bin, its water wider.)
    # The coffin store: the rack's third tier (two children's coffins and a pine one), a stack on the floor, lids leant
    # on the front wall, boards along the cross wall, shavings.
    {"id": "rack_top_a", "kit": "coffin_child", "at": [r3(1.9 - 0.55), RACK_TOP, r3(RACK_Z - 0.35)], "facing": 0, "use": "children's coffins on the rack's top tier"},
    {"id": "rack_top_b", "kit": "coffin_child", "at": [r3(1.9 + 0.55), RACK_TOP, r3(RACK_Z - 0.35)], "facing": 180},
    {"id": "rack_top_back", "kit": "coffin_pine", "at": [1.9, RACK_TOP, r3(RACK_Z + 0.35)], "facing": 0},
    {"id": "stack_low", "kit": "coffin_pine", "at": [7.75, CY, 9.375], "facing": 90, "use": "coffins stacked on the floor, made ahead (off the store's walk at z 8.4 and x 6.9: the building test's route)"},
    {"id": "stack_high", "kit": "coffin_pine", "at": [7.75, r3(CY + STACK_Y), 9.375], "facing": 270},
    {"id": "lids", "kit": "lids_leaning", "at": [7.82, CY, r3(7.845 + 0.255)], "facing": 0, "use": "coffin lids leant on the wall"},
    {"id": "planks_2", "kit": "plank_stack", "at": [6.4, CY, 10.85], "facing": 0, "use": "coffin boards along the cross wall"},
    {"id": "shavings_a", "kit": "shavings", "at": [3.4, CY, 8.5], "facing": 15, "use": "shavings swept up by the coffins"},
    {"id": "shavings_b", "kit": "shavings", "at": [2.3, CY, 8.12], "facing": 180}  # (clear of the bulkhead's foot at x 1.2: the valley test's man steps down onto the flags there),
]
# U7 (#1506, the placement critic of U6: "the front of the house is nearly empty: spreading the back rooms' density to the
# front is the cheapest big win"): the showroom and the workroom dressed with things that have a use. The kit's own first
# (counter, table, chair, ledger, ink, a nail keg, a plank stack, U6's shavings, the store's tin pail and spittoon), then
# U7's (tools/props/undertaker.py: the price board, the sample board of trimmings, linens, a coffin half made, clamps).
# Kept clear: the showroom's walk from the street doors (x 4.5-5.9) to the workroom's door (x 4.9) and the office door's
# swing; the workroom's walk to the hatch along z 9.8 (x 1.5-3.2: the building test's man), the hatch and the side door.
U7 = [
    # The showroom: the order counter under the office's window, the order book and ink on it, a chair for the bereaved; the
    # price board by the street doors, the sample board of trimmings on the parlour's wall, linens on a table by the alley
    # window; a spittoon; sawdust trodden in from the workroom.
    {"id": "order_counter", "kit": "store_counter", "fit": [1.4, 0.99, 0.5], "at": [8.3, 0.0, 2.7], "facing": 180, "use": "the order counter under the office's window"},
    {"id": "order_book", "kit": "ledger_book", "on": "order_counter", "at": [8.05, 0.0, 2.68], "facing": 170, "use": "his order book"},
    {"id": "order_ink", "kit": "ink_set", "on": "order_counter", "at": [8.55, 0.0, 2.62], "facing": 180},
    {"id": "order_chair", "kit": "chair", "at": [8.0, 0.0, 2.08], "facing": 0, "use": "a chair for the bereaved at the counter"},  # (#1794: 8 cm back, clear of the casket)
    {"id": "prices", "kit": "price_board", "at": [3.9, 0.0, 0.55], "facing": 60, "use": "his prices chalked on a board by the door"},
    {"id": "trimmings", "kit": "handle_board", "at": [3.31, 1.75, 2.3], "facing": 90, "use": "the sample board of coffin handles and plates"},
    # (#1794: from the alley window, where the settee is, to the back wall between the workroom's door (x to 5.46) and the
    # office's (z from 3.9 on x 6.65); by the parlour's door it stood in its way in)
    {"id": "linen_table", "kit": "table", "fit": [0.9, 0.75, 0.5], "at": [6.07, 0.0, 5.1], "facing": 180, "use": "linens laid out for the bereaved"},
    {"id": "linens", "kit": "linen_pile", "on": "linen_table", "at": [6.07, 0.0, 5.1], "facing": 180},
    # (#1738, Sean's showroom review: "where families choose: tidy and respectful, no shavings": the heap swept back through
    # the door into the workroom's floor, clear of the stair's strip (x 2.7-3.6) and the walk to the hatch (x 4.4-5.4); the
    # same body, so the valley's count and order (#1741) stand.)
    {"id": "show_sawdust", "kit": "sawdust_pale", "at": [4.05, 0.0, 6.2], "facing": 5, "use": "sawdust swept up by the workroom's door"},
    # The workroom: a coffin half made on the trestles under the yard window, shavings round it; clamps on the front wall over
    # a second stack of boards; shavings under the bench, a nail keg at its end; sawdust trodden up from the hatch; a finished
    # pine coffin on the floor by the back wall; a pail of water by the stove for the glue.
    # (#1517: facing 90 its one long side stood between the yard window and its inside, lit by the fill alone, "a dark grey
    # trough": its open side to the window now, the light falling in on its bottom and far side.)
    {"id": "coffin_half", "kit": "coffin_half", "at": [3.9, TR, 7.6], "facing": 270, "use": "a coffin half made, glued up in its clamps"},
    # (#1652, U13's critic: the props "spread round the room": the clamps from the door's far side (3.45) to the wall over the
    # bench's west end, by the tool rack (its templates from 6.8), over the broom; the showroom's door's trim to 5.44)
    {"id": "clamps", "kit": "clamp_rack", "at": [6.1, 1.8, 5.52], "facing": 0, "use": "his clamps on the wall by the bench"},
    # (#1646: the lumber room's stock: the boards on their bearers along the yard wall under its window)
    {"id": "planks_3", "kit": "plank_stack", "at": [0.35, 0.0, 7.35], "facing": 90, "use": "coffin boards on bearers in the lumber room"},
    {"id": "shavings_c", "kit": "shavings", "at": [by_bench(-0.4, 0.48)[0], 0.0, by_bench(-0.4, 0.48)[1]], "facing": 10 + BENCH_FACING, "use": "shavings under the bench (#1675: moved with it)"},
    {"id": "shavings_d", "kit": "shavings", "at": [4.55, 0.0, 7.5], "facing": 95, "use": "shavings by the coffin on the trestles"},
    {"id": "nail_keg", "kit": "nail_keg", "at": [6.3, 0.0, 5.8], "facing": 0},
    {"id": "hatch_sawdust", "kit": "sawdust_pale", "at": [3.05, 0.0, 9.0], "facing": 90, "use": "sawdust trodden up from the cellar"},
    # (#1646: the lumber room's coffin rack along the partition, the finished coffins on it: made up, waiting for their stain)
    {"id": "lumber_rack", "kit": "coffin_rack", "at": [1.7, 0.0, 7.9], "facing": 90, "use": "the coffin rack in the lumber room, his finished stock"},
    {"id": "made_up", "kit": "coffin_pine", "at": [1.35, 0.34, 7.9], "facing": 90, "use": "a pine coffin made up, waiting for its stain"},
    {"id": "made_up_2", "kit": "coffin_pine", "at": [2.05, 0.34, 7.9], "facing": 90},
    {"id": "made_up_3", "kit": "coffin_hex", "at": [1.35, 0.94, 7.9], "facing": 90, "use": "a toe-pincher made up"},
    {"id": "glue_water", "kit": "tin_pail", "at": [7.9, 0.0, 11.45], "facing": 0},
    # (#1511, the placement critic: "a coat on a peg") his black frock coat and hat on pegs by the bench, off the door's swing.
    {"id": "coat", "kit": "coat_pegs", "at": [6.05, 1.6, 5.52], "facing": 0, "use": "his coat and hat on pegs"},
    # (#1517, U8's critic: "one bench, one trough and a coat"; the painting's boards against every wall, shavings drifted
    # about the floor): coffin boards leant on the back wall (west of its door, clear of the hatch at z 10.25) and on the
    # yard wall between its window and the hatch's walk; two more drifts of shavings by the trestles and the bench's end.
    {"id": "boards_back", "kit": "boards_leaning", "at": [6.4, 0.0, 11.67], "facing": 180, "use": "coffin boards leant on the back wall"},
    {"id": "boards_yard", "kit": "boards_leaning", "at": [0.36, 0.0, 9.0], "facing": 90, "use": "coffin boards leant on the yard wall"},
    {"id": "boards_lumber", "kit": "boards_leaning", "at": [2.27, 0.0, 11.1], "facing": 270, "use": "coffin boards leant on the lumber room's partition (#1646)"},
    {"id": "shavings_e", "kit": "shavings", "at": [3.3, 0.0, 6.45], "facing": 35, "use": "shavings planed off by the trestles"},
]
# U10 (#1520, U9's critic: the workroom "a large, mostly empty hall with props pushed to the walls"; the target's bench
# stands in the floor with a coffin carcass on it, shavings carpeting the floor): a second working place in the room's
# middle, a carcass being fitted on trestles, shavings spread round it. Clear of the hatch (z 9.35 on) and its walk (z 9.8),
# the `lid` place (2.6, 7.6) and the bench's (7.8, 6.65); from the showroom's door (x 4.9) round either end.
U10 = [
    # (#1552, U12's critic: "stations metres apart across bare floor"; Sean's A: pulled together round the bench, the target's
    # one crowded corner: the trestles and the carcass a metre in front of the bench, the bench's place between them.)
    {"id": "mid_trestles", "kit": "trestles", "at": [CARCASS_AT[0], 0.0, CARCASS_AT[1]], "facing": 0, "use": "trestles in front of the bench"},
    {"id": "carcass", "kit": "coffin_carcass", "at": [CARCASS_AT[0], TR, CARCASS_AT[1]], "facing": 0, "use": "a coffin's carcass being fitted, its sides bent round, its head on"},
    # (#1540: at z 7.6 its body lay under the carcass, where U11's drift is: by the `carcass` place now; #1552: between the
    # bench's west end and the carcass's head)
    {"id": "shavings_g", "kit": "shavings", "at": [6.0, 0.0, 7.75], "facing": 8, "use": "shavings round the trestles"},
]
# U11 (#1540, U10's critic: the workroom ~40%, "the right cast spread thin, walls bare between props, the floor between them
# clean"; the shavings "confetti", the target's "piled in drifts under the bench and against the legs"): shavings in drifts
# (`shavings_drift`, banked to their back) under the bench's front, between both pairs of trestles, against the alley wall at
# the bench's end (U7's `shavings_f` carpet there gone) and swept into the back wall's corner by the door; a board being
# ripped on a saw horse in the open floor by the alley wall; a second stack of boards on the alley wall (clear of the
# planks' z 9.2 and the stove); a broom in the corner by the parlour's door. Clear of the hatch (x 3.33-6.39, z 9.35-10.25)
# and its walk, the `bench` (7.8, 6.65) and `carcass` (5.0, 7.05) places, the doors (front x 1.07-2.14 and 4.44-5.36, back
# x 4.47-5.33). Bodies +8.
U11 = [
    {"id": "drift_bench", "kit": "shavings_drift", "at": [by_bench(0.6, 0.46)[0], 0.0, by_bench(0.6, 0.46)[1]], "facing": BENCH_FACING, "use": "shavings kicked under the bench (#1675: moved with it)"},
    # (#1692: under the carcass it lay in its shadow and read "bark chips": banked against the trestles' east legs, in the light)
    {"id": "drift_mid", "kit": "shavings_drift", "at": [r3(CARCASS_AT[0] + 1.3), 0.0, CARCASS_AT[1]], "facing": 90, "use": "shavings swept against the carcass's trestles"},
    {"id": "drift_half", "kit": "shavings_drift", "at": [3.9, 0.0, 7.6], "facing": 90, "use": "shavings under the coffin half made, between its trestles"},
    # (#1652: to the corner at the bench's east end (it ends at x 9.0), the boards beside it now)
    {"id": "drift_wall", "kit": "shavings_drift", "at": [9.42, 0.0, 6.1], "facing": 270, "use": "shavings swept against the wall at the bench's end"},
    {"id": "drift_corner", "kit": "shavings_drift", "at": [3.95, 0.0, 11.62], "facing": 180, "use": "shavings swept into the corner by the back door"},
    # (#1552: behind the carcass, its board off the plank stack by the alley wall; clear of the hatch's x 6.39 and the `carcass` place)
    # (#1692: back to z 10.35 with the carcass moved toward the hatch: the `carcass` place (7.3, 9.1) is where it stood;
    # its board x 7.0-8.8, clear of the hatch (x 6.39), the stove (z 11.0) and the pail)
    {"id": "saw_horse", "kit": "saw_horse", "at": [7.9, 0.0, 10.35], "facing": 8, "use": "a coffin board being ripped on the saw horse"},
    # (#1652, U13's critic: "the boards far from the bench"; the target's lean beside it: from z 9.8 to the alley wall at the
    # bench's east end, between the lamp (z 6.3) and the window (from 7.75), clear of the carcass (to x 8.27))
    {"id": "boards_alley", "kit": "boards_leaning", "at": [9.41, 0.0, 7.17], "facing": 270, "use": "coffin boards leant on the alley wall by the bench's end"},
    # (#1547: in the parlour door's corner it "barely reads": on the front partition by the bench's west end, in the work)
    {"id": "broom", "kit": "broom", "at": [5.72, 0.0, 5.75], "facing": 0, "use": "his broom by the bench"},
]
# U12 (#1547, U11's critic: the room ~40%, "spread thin" between stations, the floor between them clean): the floor's litter
# (`floor_litter`: a trail of shavings, wedge offcuts, short ends, nails and a dropped board) from the bench to the carcass
# and from the carcass to the coffin half made, joining their drifts and U7's carpets. Clear of the hatch and its walk and
# the `bench` (7.8, 6.65) and `carcass` (5.0, 7.05) places. Bodies +2.
U12 = [
    # (#1552: the carcass by the bench now: from its head across the room's middle, and on to the coffin half made)
    {"id": "litter_bench", "kit": "floor_litter", "at": [5.35, 0.0, 7.45], "facing": 5, "use": "shavings and offcuts trailed from the carcass across the room"},
    {"id": "litter_half", "kit": "floor_litter", "at": [4.75, 0.0, 8.95], "facing": 175, "use": "shavings and offcuts trailed on to the coffin half made"},
]
# U13 (#1552, U12's critic: the room ~50%, "stations metres apart across bare floor"; Sean's A: a coffin ON the bench as in
# the target): a child's coffin glued up on the bench's top at its east end (the bench's own tools moved round it, its
# bake's BENCH_SHELL); explicit height, the bench's top at 0.86 (its vise's jaw stands over it, so not `on`). Bodies +1
# (and the carcass's head +1).
U13 = [   # (#1675: on the bench where it stands now, `by_bench`)
    {"id": "coffin_bench", "kit": "coffin_bench", "at": [by_bench(0.64, -0.04)[0], 0.86, by_bench(0.64, -0.04)[1]], "facing": BENCH_FACING, "use": "a child's coffin glued up on the bench"},
]

# U22 (#1794, Sean 2026-12-09: "dress each room for what it is"): the showroom selling, the viewing room (the parlour) in
# grief. The prop lab's new kit (tools/props/undertaker.py BATCH_U22, baked) and the kit's own chairs, trestles, table and
# lamp. Every rigid prop is a body in the valley (#1741: No Law's card table goes over by the body count), so each step's
# props were added one step at a time with No Law's tests run after each (`U22_STEPS`). Wall faces (the building test's
# members): the front's inside at z 0.12, the yard's at x 0.12, the alley's at 9.634, the parlour's wall 3.18 (its side)
# and 3.32 (the showroom's); a hung prop's back 1 cm into the boards (its nails in them). A window's drapes' pole 0.2 over
# its head (N.DRAPE_OVER): the street windows' heads 2.59 over the floor, the parlour's yard window's 2.49, the alley's 2.28.
U22_STEPS = [
    # 1. Soft goods, a body each (the cloth is drawn): drapes at the four windows, crepe over the viewing room's door, the
    #    wreath on its front wall beside the drawn drapes.
    [{"id": "drapes_parlour", "kit": "drapes_drawn_wide", "at": [1.65, 2.79, 0.11], "facing": 0, "use": "the viewing room's drapes drawn"},
     {"id": "drapes_parlour_yard", "kit": "drapes_drawn_short", "at": [0.11, 2.69, 2.75], "facing": 90, "use": "drawn over the yard window, to the bench's seat"},
     {"id": "drapes_show", "kit": "drapes_tied_wide", "at": [7.95, 2.79, 0.11], "facing": 0, "use": "the showroom's drapes tied back, its blind a third down"},
     {"id": "drapes_show_alley", "kit": "drapes_tied_narrow", "at": [9.644, 2.48, 1.8], "facing": 270},
     {"id": "crepe_door", "kit": "crepe_swag", "at": [3.19, 2.3, 4.4], "facing": 270, "use": "black crepe over the viewing room's door, on its side"},
     {"id": "wreath_front", "kit": "funeral_wreath", "at": [0.4, 1.95, 0.11], "facing": 0, "use": "a wreath of cedar and lilies on the front wall"}],
    # 2. The candles at the coffin's head (its pillow's end, z 3.6), either side, clear of the bench (x to 0.52) and the door's
    #    leaf (z 4.05); lit day and night, unshadowed and short-reached (a candle each: the wall lamp turned low does the rest).
    #    The flame is the dressing's lamp's own, a half size, on the wick (1.52): its lamp 0.17 under it.
    [{"id": "candle_e", "kit": "candle_stand", "at": [0.85, 0.0, 3.75], "facing": 0, "light": 1.35, "flame": 0.5, "lit": [0, 24], "energy": 0.28, "reach": 2.2, "shadows": False, "use": "a candle at the coffin's head"},
     {"id": "candle_w", "kit": "candle_stand", "at": [2.4, 0.0, 3.8], "facing": 0, "light": 1.35, "flame": 0.5, "lit": [0, 24], "energy": 0.28, "reach": 2.2, "shadows": False}],
    # 3. Two more chairs: one by the yard wall under its sit place (`mourn_1`), one behind the bench turned to the bier; the row of
    #    three along the parlour's wall stays. Clear of the workroom's door (x 1.17-2.24).
    [{"id": "chair_4", "kit": "chair", "at": [0.55, 0.0, 1.2], "facing": 90, "use": "a mourner's chair by the yard wall"},
     {"id": "chair_5", "kit": "chair", "at": [0.55, 0.0, 4.6], "facing": 150, "use": "a chair behind the bench, turned to the bier"}],
    # 4. The range's fine end, open: a rosewood casket on trestles along the street window (x 6.75-8.75), its lining seen from
    #    the street over the child's coffin; the order chair 8 cm back for it.
    [{"id": "display_4", "kit": "trestles", "at": [7.3, 0.0, 1.35], "facing": 90},
     {"id": "display_4_casket", "kit": "casket_open", "at": [7.3, TR, 1.35], "facing": 90, "use": "the best: a rosewood casket shown open, lined in satin"}],
    # 5. The families' settee along the alley wall under its window (x 8.84-9.46, z 1.04-2.4), facing the casket's foot.
    [{"id": "settee", "kit": "settee", "at": [9.15, 0.0, 1.72], "facing": 270, "use": "a settee for the families"}],
    # 6. Its side table and lamp, at its end by the counter's.
    [{"id": "families_table", "kit": "table", "fit": [0.45, 0.7, 0.45], "at": [9.32, 0.0, 2.7], "facing": 270, "use": "a side table by the settee"},
     {"id": "families_lamp", "kit": "oil_lamp", "on": "families_table", "at": [9.32, 0.0, 2.7], "facing": 0, "light": 0.2, "energy": 0.5, "reach": 3.5, "shadows": False, "lit": [16, 23], "use": "its lamp"}],
    # 7. The catalogue on its stand between the street doors and the window (x 6.34-6.76), its desk to the room; his cards on
    #    the order counter (its top 0.99: `on` reaches its own batch only).
    [{"id": "catalogue", "kit": "catalogue_stand", "at": [6.55, 0.0, 0.4], "facing": 0, "use": "the coffin catalogue on its stand"},
     {"id": "cards", "kit": "card_case", "at": [7.8, 0.99, 2.62], "facing": 180, "use": "his calling cards on the counter"}],
]
import os  # noqa: E402
U22 = [e for step in U22_STEPS[:int(os.environ.get("U22_UPTO", len(U22_STEPS)))] for e in step]
spec["dressing"] = {"_doc": "His furniture and props, placed by the building's own build (SpecBuilding._dressing, PropDressing). U0: what the kit already had (his desk, bed, stoves, table and chair, the mourners' bench). U1: the trade's own, the prop lab's batch (#1181, tools/props/undertaker.py, refs experiments/prop_lab/undertaker/README.md): coffins on trestles and racks, the bier and its drape, the bench and tool rack, the embalming table, pump, carboys, shelves, cooling board, ice bin and corpse cooler, the safety coffin, the posing stand, the hair wreath, the lantern, the box hearse and the stall's harness. U6 (#1503): the rooms dressed dense: chairs, a side table, a mourning card and flowers in the parlour; the instruments, bottles, linen, pails and a carboy in the embalming room; the ice tools, wet sawdust and meltwater; the rack's third tier, a floor stack, leant lids, boards and shavings in the coffin store. U7 (#1506): the front rooms dressed dense: the order counter, book and chair, the price board, the sample board of trimmings, linens, sawdust in the showroom; a coffin half made in its clamps, clamps on the wall, boards, shavings, a nail keg, a pine coffin made up in the workroom (#1646: the boards, the pine coffins on a coffin rack and more boards in the lumber room behind its partition). U10 (#1520): a coffin's carcass on trestles in the workroom's middle, shavings round it; the tool rack baked. U11 (#1540): shavings in drifts under the work and against the walls, a board ripped on a saw horse, a second stack of boards, a broom. U12 (#1547): the floor's litter between the works, shavings, offcuts and a dropped board. U13 (#1552): the work pulled together round the bench, the carcass and the saw horse in front of and behind it, a child's coffin on the bench. U22 (#1794): each front room dressed for what it is: the showroom selling (a range of coffins from a pine box to a rosewood casket shown open, the catalogue on its stand, his cards, a settee, side table and lamp for the families, drapes tied back), the viewing room in grief (drapes drawn, crepe over its door, a wreath, candles at the coffin's head, more chairs).", "batches": {"U0": U0, "U1": U1, "U6": U6, "U7": U7, "U10": U10, "U11": U11, "U12": U12, "U13": U13, "U22": U22}}

# --- the building's past (#1187, Sean 2026-11-23: "more blood stained and gross down in the basement") ---
# Fourteen years of embalming laid as old blood through the game's own Blood (dried splats: decals) and
# FloorMarks (stains soaked into the flags and treads), placed by the props (`by`: a dressing id, `off` in the
# building's x and z from it) and the ways the dead come in. Laid at build (PastStains), seeded, dark and dry;
# the mop and the rag lift them as any (Blood.take, FloorMarks.take). Points are [x, z] on `level`, or
# [x, z, y] (y over the building's 0: the stair). Sean's sawdust heaps are props: the drips go beside them.
C_TOP = FLAGS_TOP
TABLE = lambda dx, dz: {"by": "embalming_table", "off": [dx, dz]}
PAIL = lambda dx, dz: {"by": "pail", "off": [dx, dz]}
BOARD = lambda dx, dz: {"by": "cooling_board", "off": [dx, dz]}
COOLER = lambda dx, dz: {"by": "cooler", "off": [dx, dz]}
STAIR_HEAD = spec["cellar"]["stair"]["head"]
STAIR_RUN = 13 * spec["cellar"]["stair"]["going"]
STAIR_Z = r3(STAIR_HEAD[1] + spec["cellar"]["stair"]["width"] * 0.5)  # its middle (the head is its edge)
spec["past"] = [{
    "id": "embalming_years",
    "_doc": "NEW (#1187, PastStains): the undertaker's cellar since 1868. `blood`: `soak` a stain soaked into the surface (FloorMarks), `r` round a point or `width` along `points`, ml a cell's worth over the patch; `drips` dried splats (Blood) every `every` m along `points` (velocity: the way the dead were carried); `splash` n splats round a point within `r`; `smear` splats run down a wall, found by a ray from `points` (inside the room) along `toward`, `y` over the level. ml ranges are drawn from the seeded rng. Not gore: the table and its pail, the board, the carrying path, the melt.",
    "years": 14, "seed": 1882, "marks": [],
    "blood": [
        # The table: what ran off its zinc into the drain's pail, and what dripped through and round it for years.
        {"what": "soak", "level": "cellar", "at": TABLE(0.75, 0), "r": 0.26, "ml": 110, "_doc": "under the drain's end"},
        {"what": "soak", "level": "cellar", "points": [TABLE(0.82, 0), PAIL(-0.08, 0)], "width": 0.16, "ml": 30, "_doc": "the drain's drip to the pail"},
        {"what": "soak", "level": "cellar", "at": PAIL(0.02, 0.05), "r": 0.3, "ml": 55, "_doc": "round the pail: spilt carrying it"},
        {"what": "soak", "level": "cellar", "at": TABLE(0.1, 0), "r": 0.34, "ml": 45, "_doc": "through the table's seams"},
        {"what": "soak", "level": "cellar", "at": TABLE(-0.2, -0.55), "r": 0.28, "ml": 14, "_doc": "where he stands, trodden"},
        {"what": "soak", "level": "cellar", "at": TABLE(0.3, 0.55), "r": 0.26, "ml": 12},
        {"what": "splash", "level": "cellar", "at": PAIL(0, 0), "r": [0.16, 0.5], "n": 6, "ml": [6.0, 25.0], "_doc": "slopped from the pail"},
        {"what": "splash", "level": "cellar", "at": TABLE(0.7, 0), "r": [0.0, 0.22], "n": 3, "ml": [40.0, 90.0], "_doc": "dried pools under the drain's end, beside the heap"},
        {"what": "splash", "level": "cellar", "at": TABLE(0.1, 0), "r": [0.0, 0.7], "n": 3, "ml": [4.0, 12.0], "props": True, "over": 1.1, "_doc": "on the table's zinc: scrubbed after every one and still stained (judge r1: 'the table is spotless'; #1709, U17's critic: five big ones read as 'decal stains': three, smaller)"},
        {"what": "splash", "level": "cellar", "at": TABLE(0.05, 0), "r": [0.05, 0.4], "n": 4, "ml": [15.0, 45.0], "_doc": "through the table's seams"},
        {"what": "drips", "level": "cellar", "points": [TABLE(-0.55, -0.42), TABLE(0.75, -0.42)], "every": [0.3, 0.6], "ml": [1.5, 8.0], "_doc": "off the table's edge, between the heaps"},
        {"what": "drips", "level": "cellar", "points": [TABLE(-0.4, 0.42), TABLE(0.75, 0.42)], "every": [0.35, 0.7], "ml": [1.5, 7.0]},
        # The cooling board: the dead laid out before and after.
        {"what": "soak", "level": "cellar", "at": BOARD(0.2, 0), "r": 0.42, "ml": 50, "_doc": "under the board"},
        {"what": "soak", "level": "cellar", "at": BOARD(-0.65, 0), "r": 0.24, "ml": 18},
        {"what": "drips", "level": "cellar", "points": [BOARD(-0.8, -0.32), BOARD(0.85, -0.32)], "every": [0.35, 0.8], "ml": [1.5, 7.0], "_doc": "off its front edge"},
        {"what": "splash", "level": "cellar", "at": BOARD(0.2, 0), "r": [0.1, 0.5], "n": 3, "ml": [15.0, 45.0], "_doc": "dried under it"},
        # The plank wall behind the table (the cross wall's embalming side, between the lamp and the fluids' shelf):
        # wiped hands and the pump's spatter, run down the boards.
        {"what": "smear", "level": "cellar", "points": [[7.15, 11.4], [8.15, 11.4]], "toward": [0, -1], "y": [0.7, 1.5], "n": 10, "ml": [10.0, 35.0]},
        # The carrying path: down the workroom's stair, across the coffin store, through the embalming room's door to the
        # table; and in from the bulkhead's passage.
        {"what": "drips", "level": "cellar", "points": [[r3(STAIR_HEAD[0] + 0.25), STAIR_Z, FLOOR - 0.2], [r3(STAIR_HEAD[0] + STAIR_RUN - 0.1), STAIR_Z, C_TOP]], "over": 0.35, "every": [0.4, 0.85], "ml": [1.0, 5.0], "carry": [1.0, 0], "_doc": "down the stair's treads"},
        {"what": "drips", "level": "cellar", "points": [[6.3, 9.8], [5.4, 10.4], [4.6, 10.95], [4.85, 11.6], [5.4, 11.85], TABLE(-0.9, -0.5)], "every": [0.5, 1.1], "ml": [1.0, 5.0], "carry": "path"},
        {"what": "drips", "level": "cellar", "points": [[0.7, 8.6], [2.2, 9.3], [3.5, 9.75], [4.5, 10.8]], "every": [0.8, 1.5], "ml": [0.8, 3.5], "carry": "path", "_doc": "in from the bulkhead"},
        # The ice room: the cooler's melt, pinkish, run to the door and under it.
        {"what": "soak", "level": "cellar", "points": [COOLER(0.25, -1.05), [1.9, 12.45], [3.25, 12.55], [3.75, 12.5]], "width": 0.2, "ml": 7, "_doc": "the melt run under the ice room's door"},
        {"what": "soak", "level": "cellar", "at": COOLER(0.2, -1.0), "r": 0.22, "ml": 14},
        {"what": "splash", "level": "cellar", "at": COOLER(0.25, 0), "r": [0.3, 0.9], "n": 3, "ml": [1.0, 4.0]},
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
