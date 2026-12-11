#!/usr/bin/env python3
"""The undertaker's re-planned (#1857, Sean 2026-12-10): three floor plans drawn and checked before any building.

Each plan: the ground floor and the cellar, sizes in metres, the furniture that makes the rooms' use, the player's
capsule (0.6 m across, config/player_tuning.tres radius 0.3) walked through every room, and a coffin's way from where
it's made or kept to the showroom and out to a wagon. The checks are code, not eyes: every capsule stop clears the
furniture and the walls, the viewing room's coffin has its walk all round, the hatch its clear room.

Coordinates are the spec's (config/buildings/undertaker.json): x along the front from the EAST (yard) corner
westward, z back from the front. Drawn as from above with the street at the bottom, the yard on the right.

    python3 experiments/building_lab/undertaker/replan/plans.py   # -> replan/plan_<id>.png, sheet.png, checks.txt
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
PX = 56           # pixels a metre
CAP = 0.3         # the player's radius
WALK = 0.9        # Sean's walk round the viewing room's coffin, and the hatch's clear room
FT = 0.3048

try:
    FONT = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 13)
    BOLD = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 15)
    BIG = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 22)
except OSError:
    FONT = BOLD = BIG = ImageFont.load_default()

# Furniture kinds: (fill, outline). Coffins dark, chairs pale, fixed things grey.
KIND = {
    "coffin": ((70, 52, 40), (20, 14, 10)), "upright": ((120, 70, 40), (20, 14, 10)),
    "chair": ((205, 190, 160), (90, 80, 60)), "desk": ((150, 120, 85), (60, 45, 30)),
    "bench": ((170, 140, 100), (60, 45, 30)), "store": ((160, 160, 150), (70, 70, 65)),
    "table": ((200, 200, 205), (60, 60, 70)), "ice": ((190, 215, 230), (60, 90, 110)),
    "stove": ((60, 60, 60), (20, 20, 20)), "bed": ((180, 170, 150), (80, 70, 60)),
    "post": ((40, 40, 40), (0, 0, 0)), "hatch": ((255, 235, 120), (150, 110, 0)),
    "stair": ((215, 200, 175), (110, 90, 60)), "trestle": ((120, 95, 70), (40, 30, 20)),
}


def R(x0, z0, x1, z1, kind, label="", solid=True):
    """A thing on the plan; `solid` things block the capsule (a hatch's hole does too, a stair's head doesn't)."""
    return {"r": (min(x0, x1), min(z0, z1), max(x0, x1), max(z0, z1)), "kind": kind, "label": label, "solid": solid}


def coffin(cx, cz, along="z", l=2.0, w=0.65, label=""):
    return R(cx - w / 2, cz - l / 2, cx + w / 2, cz + l / 2, "coffin", label) if along == "z" else \
        R(cx - l / 2, cz - w / 2, cx + l / 2, cz + w / 2, "coffin", label)


def chairs_row(x0, x1, z, depth=0.45, step=0.55, label=""):
    out, x = [], x0
    while x + 0.45 <= x1 + 1e-6:
        out.append(R(x, z, x + 0.45, z + depth, "chair"))
        x += step
    if out and label:
        out[0]["label"] = label
    return out


def chairs_col(x, z0, z1, depth=0.45, step=0.55):
    out, z = [], z0
    while z + 0.45 <= z1 + 1e-6:
        out.append(R(x, z, x + depth, z + 0.45, "chair"))
        z += step
    return out


# -- the plans -------------------------------------------------------------------------------------------------
# rooms: (id, rect, label); doors: (x0, z0, x1, z1) gaps drawn on walls; windows the same on outer walls;
# walk: capsule stops (x, z) in order; route: the coffin's way (polyline), with words.

def plan_now():
    W, D = 9.754, 15.24
    return {
        "id": "now", "title": "Now (built): 32 x 50 ft", "W": W, "D": D, "lot": "the lot as it is",
        "rooms": [("viewing", (0.1, 0.1, 3.15, 5.4), "parlour (viewing)"), ("showroom", (3.35, 0.1, 9.654, 5.4), "showroom"),
                  ("office", (6.7, 3.0, 9.654, 5.4), "office"), ("work", (2.7, 5.5, 9.654, 11.9), "workroom"),
                  ("lumber", (0.1, 5.5, 2.5, 11.9), "lumber"), ("back", (0.1, 12.0, 9.654, 15.14), "his room")],
        "cellar": [("store", (0.47, 7.845, 9.284, 11.05), "coffin store"), ("emb", (3.3, 11.15, 9.284, 14.77), "embalming"),
                   ("ice", (0.47, 11.15, 3.2, 14.77), "ice room")],
        "doors": [(4.52, 0, 5.89, 0.1), (3.2, 4.0, 3.3, 4.9), (0, 10.14, 0.1, 11.66), (1.07, 5.4, 2.14, 5.5), (4.45, 5.4, 5.36, 5.5),
                  (4.47, 11.9, 5.33, 12.0), (1.17, 15.14, 2.03, 15.24)],
        "cellar_doors": [(4.15, 11.05, 5.05, 11.15), (3.2, 12.1, 3.3, 12.97), (0, 8.1, 0.47, 9.1)],
        "windows": [(0.89, 0, 2.41, 0.1), (7.19, 0, 8.71, 0.1)],
        "things": [R(3.33, 9.35, 6.39, 10.25, "hatch", "hatch + stair"), coffin(1.6, 2.7, label="bier")]
        + chairs_col(0.12, 0.6, 2.0) + chairs_col(2.6, 0.6, 2.0),
        "cellar_things": [], "walk": [], "cellar_walk": [], "route": [], "checks": [],
    }


def plan_a():
    """A: the same lot, 6 ft deeper (32 x 56 ft): the period's deep, narrow shop (Salida 1888, 24 x 66 ft)."""
    W, D = 9.754, round(56 * FT, 3)   # 17.069
    SPLIT, FRONT = 4.2, 6.6           # viewing | showroom; the front rooms' depth
    BACK = 12.3                       # the workroom's back wall
    things = [
        # showroom: the window bay of three upright coffins behind the west window, the range on trestles, the desk, the settee
        R(6.55, 0.12, 9.6, 0.62, "upright", "3 upright in the window"),
        coffin(5.15, 2.55, label="pine"), coffin(6.55, 2.55, label="stained"), coffin(7.95, 2.55, label="cloth, open"),
        coffin(9.15, 2.55, l=1.2, w=0.45, label="child"),
        coffin(7.4, 4.9, along="x", label="walnut, brass"),
        R(8.35, 5.4, 9.6, 6.55, "desk", "desk"), R(4.45, 5.85, 5.95, 6.55, "chair", "settee"),
        # viewing: the coffin at the centre on its trestles, the chairs along both walls and two rows behind
        coffin(2.15, 2.45, label="the dead on trestles"),
        *chairs_col(0.12, 0.7, 4.3), *chairs_col(3.63, 0.7, 4.3),
        *chairs_row(0.6, 2.75, 5.0, label="rows"), *chairs_row(0.6, 2.75, 5.65),
        # workroom: the long bench free-standing, a coffin half made on trestles, the stove, planks on the wall
        R(5.0, 9.2, 8.6, 9.9, "bench", "bench"), coffin(2.2, 8.4, label="on trestles"), R(1.6, 11.6, 2.3, 12.25, "stove", "stove"),
        R(9.05, 6.75, 9.6, 9.6, "store", "planks"),
        # the back room: the stair down along the alley wall, the hoist's trap clear in the floor, stores
        R(8.55, 12.6, 9.6, 15.5, "stair", "stair down", solid=True), R(5.1, 13.5, 7.3, 14.4, "hatch", "trap + hoist"),
        R(4.2, 16.45, 6.0, 16.97, "store", "shrouds"),
        # his room
        R(0.12, 14.9, 1.1, 16.95, "bed", "bed"), R(2.6, 16.2, 3.4, 16.95, "stove", "stove"),
    ]
    cellar_things = [
        R(0.47, 7.62, 9.284, 7.62, "store"),  # (the front wall line)
        coffin(4.85, 12.0, along="x", l=1.75, w=0.55, label="embalming table"),
        R(3.15, 9.9, 3.35, 10.1, "post"), R(6.37, 9.9, 6.57, 10.1, "post"), R(3.15, 14.3, 3.35, 14.5, "post"), R(6.37, 14.3, 6.57, 14.5, "post"),
        R(8.5, 8.2, 9.28, 12.6, "store", "coffin racks"), R(0.48, 12.8, 1.3, 15.2, "ice", "ice bin"),
        R(0.48, 15.3, 2.4, 16.6, "ice", "cooler"), R(2.9, 16.05, 6.0, 16.6, "store", "fluids, shrouds"),
        R(1.4, 8.1, 3.1, 8.6, "table", "cooling board"),
        R(8.55, 12.9, 9.28, 15.9, "stair", "stair foot", solid=True), R(5.1, 13.5, 7.3, 14.4, "hatch", "under the trap", solid=False),
    ]
    return {
        "id": "A", "title": "A: same lot, 6 ft deeper (32 x 56 ft)", "W": W, "D": D,
        "lot": "the back wall 1.83 m nearer the back lot (its step ends 17.97 of the lot's 18); yard, shed, gate as they are",
        "rooms": [("viewing", (0.1, 0.1, SPLIT - 0.05, FRONT), "viewing room"), ("showroom", (SPLIT + 0.05, 0.1, W - 0.1, FRONT), "showroom"),
                  ("work", (0.1, FRONT + 0.1, W - 0.1, BACK), "workroom"), ("his", (0.1, BACK + 0.1, 4.0, D - 0.1), "his room"),
                  ("back", (4.1, BACK + 0.1, W - 0.1, D - 0.1), "back room (body)")],
        "cellar": [("cellar", (0.47, 8.07, 9.284, D - 0.47), "the cellar: one room")],
        "doors": [(4.52, 0, 5.89, 0.1), (4.1, 5.0, 4.25, 5.95), (0, 10.14, 0.1, 11.66), (5.6, FRONT, 6.67, FRONT + 0.1), (3.0, FRONT, 3.95, FRONT + 0.1),
                  (5.5, BACK, 6.57, BACK + 0.1), (2.6, BACK, 3.45, BACK + 0.1), (4.0, 15.6, 4.1, 16.4), (6.1, D - 0.1, 7.0, D)],
        "cellar_doors": [(0, 8.1, 0.47, 9.1)],
        "windows": [(0.9, 0, 2.6, 0.1), (6.55, 0, 9.4, 0.1), (0, 2.5, 0.1, 3.4), (W - 0.1, 2.7, W, 3.6), (0, 14.0, 0.1, 14.8), (W - 0.1, 9.5, W, 10.4)],
        "things": things, "cellar_things": cellar_things,
        "walk": [(5.2, -0.5), (5.2, 1.0), (5.85, 1.1), (5.85, 3.9), (7.25, 3.9), (7.25, 1.1), (8.65, 1.1), (8.65, 3.9), (5.0, 3.9),
                 (4.7, 5.45), (3.6, 5.45), (3.0, 4.6), (3.15, 2.45), (2.15, 0.85), (1.15, 2.45), (1.2, 4.0), (2.15, 4.25),
                 (3.45, 4.6), (3.45, 6.0), (3.45, 7.4), (4.4, 8.4), (4.4, 10.6), (2.0, 10.6), (0.6, 10.9), (0.6, 9.8), (6.0, 10.8),
                 (6.05, 12.0), (6.05, 12.8), (4.6, 13.0), (4.6, 14.9), (7.9, 14.9), (7.9, 13.0), (5.2, 13.0), (3.0, 12.7), (3.0, 15.0), (2.2, 15.6)],
        "cellar_walk": [(9.0, 16.5), (7.9, 16.4), (6.5, 15.2), (2.9, 15.2), (2.9, 12.0), (2.9, 10.6), (6.8, 10.6), (6.9, 13.3),
                        (4.85, 13.3), (2.9, 13.3), (2.9, 11.0), (1.0, 9.6), (0.6, 8.6)],
        "route": [((7.95, 9.5), "made at the bench"), ((6.1, 6.6), None), ((5.7, 4.6), "shown in the showroom"), ((5.2, 3.9), None), ((5.2, 0.0), None),
                  ((5.2, -1.5), "out the front to the hearse")],
        "route2": [((6.2, 14.0), "up the trap on the hoist"), ((6.05, 12.3), None), ((3.0, 10.9), None), ((0.0, 10.9), "out the side door"),
                   ((-3.9, 10.9), "down the ramp to the wagon")],
        "viewing_coffin": coffin(2.15, 2.45), "viewing_room": (0.1, 0.1, SPLIT - 0.05, FRONT),
        "hatch": (5.1, 13.5, 7.3, 14.4), "hatch_room": (4.1, BACK + 0.1, W - 0.1, D - 0.1),
        "cellar_table": (3.975, 11.725, 5.725, 12.275), "cellar_room": (0.47, 8.07, 9.284, D - 0.47),
    }


def plan_b():
    """B: wider by 8 ft into the yard (40 x 50 ft): the street front grows, the yard shrinks."""
    W, D = round(40 * FT, 3), 15.24   # 12.192
    E = W - 9.754                     # the new east strip: the old corner's x (2.438)
    SPLIT, FRONT, BACK = 4.6, 6.2, 11.9
    things = [
        R(8.9, 0.12, 12.0, 0.62, "upright", "3 upright in the window"),
        coffin(5.6, 2.6, label="pine"), coffin(7.0, 2.6, label="stained"), coffin(8.4, 2.6, label="cloth, open"),
        coffin(9.8, 2.6, label="walnut, brass"), coffin(11.3, 2.4, l=1.2, w=0.45, label="child"),
        R(10.6, 4.6, 12.05, 6.15, "desk", "desk"), R(4.75, 5.4, 5.95, 6.1, "chair", "settee"), coffin(8.2, 5.25, along="x", label="metal case"),
        coffin(2.35, 2.5, label="the dead on trestles"),
        *chairs_col(0.12, 0.7, 4.4), *chairs_col(4.03, 0.7, 4.4),
        *chairs_row(0.6, 2.75, 4.75, label="rows"), *chairs_row(0.6, 2.75, 5.45),
        R(2.5, 8.6, 6.1, 9.3, "bench", "bench"), coffin(1.3, 8.4, label="on trestles"), R(7.4, 6.35, 7.95, 9.0, "store", "planks"),
        R(11.1, 6.5, 12.08, 9.4, "stair", "stair down"), R(9.3, 7.8, 10.2, 10.0, "hatch", "trap + hoist"),
        R(0.12, 11.3, 0.9, 11.85, "stove", "stove"),
        R(0.12, 13.0, 1.1, 15.1, "bed", "bed"), R(6.3, 12.1, 12.0, 12.6, "store", "stock"),
    ]
    cellar_things = [
        coffin(6.0, 11.5, along="x", l=1.75, w=0.55, label="embalming table"),
        R(4.0, 9.4, 4.2, 9.6, "post"), R(8.0, 9.4, 8.2, 9.6, "post"), R(4.0, 13.4, 4.2, 13.6, "post"), R(8.0, 13.4, 8.2, 13.6, "post"),
        R(9.5, 8.1, 11.7, 8.7, "store", "coffin racks"), R(0.48, 11.6, 1.3, 14.7, "ice", "ice bin, cooler"),
        R(3.2, 14.2, 8.0, 14.75, "store", "fluids, shrouds"), R(9.2, 13.6, 11.7, 14.2, "table", "cooling board"),
        R(11.1, 9.0, 11.72, 11.9, "stair", "stair foot"), R(9.3, 7.8, 10.2, 10.0, "hatch", "under the trap", solid=False),
    ]
    return {
        "id": "B", "title": "B: 8 ft wider into the yard (40 x 50 ft)", "W": W, "D": D,
        "lot": "the east wall 2.44 m into the yard: the yard 9.8 m wide (was 12.2); the bulkhead, ramp and gate move east with it, "
               "the hearse shed narrowed to 5 m",
        "rooms": [("viewing", (0.1, 0.1, SPLIT - 0.05, FRONT), "viewing room"), ("showroom", (SPLIT + 0.05, 0.1, W - 0.1, FRONT), "showroom"),
                  ("work", (0.1, FRONT + 0.1, 8.0, BACK), "workroom"), ("body", (8.1, FRONT + 0.1, W - 0.1, BACK), "body room"),
                  ("his", (0.1, BACK + 0.1, W - 0.1, D - 0.1), "his room, stock")],
        "cellar": [("cellar", (0.47, 7.62 + 0.45, W - 0.47, D - 0.47), "the cellar: one room")],
        "doors": [(E + 4.52, 0, E + 5.89, 0.1), (4.5, 5.0, 4.65, 5.95), (0, 9.6, 0.1, 11.12), (6.0, FRONT, 7.07, FRONT + 0.1),
                  (8.0, 10.6, 8.1, 11.6), (2.5, BACK, 3.4, BACK + 0.1), (6.0, D - 0.1, 6.9, D)],
        "cellar_doors": [(0, 8.1, 0.47, 9.1)],
        "windows": [(1.4, 0, 3.0, 0.1), (8.9, 0, 11.8, 0.1), (0, 2.4, 0.1, 3.3), (W - 0.1, 2.4, W, 3.3), (W - 0.1, 9.6, W, 10.5)],
        "things": things, "cellar_things": cellar_things,
        "walk": [(E + 5.2, -0.5), (E + 5.2, 1.0), (6.3, 1.1), (6.3, 4.0), (9.1, 4.0), (9.1, 1.1), (10.5, 1.1), (10.6, 4.0),
                 (7.0, 4.4), (5.0, 4.5), (4.0, 5.45), (3.45, 5.3), (3.5, 2.5), (2.35, 0.9), (1.2, 2.5), (1.2, 4.2), (3.4, 4.25),
                 (3.3, 5.3), (6.5, 5.3), (6.55, 7.0), (6.6, 10.3), (1.3, 10.6), (0.6, 10.4), (6.9, 10.4), (7.4, 11.1),
                 (8.5, 11.1), (10.3, 11.0), (10.2, 7.0), (8.3, 7.0), (2.95, 11.0), (2.95, 12.6), (2.0, 13.9)],
        "cellar_walk": [(11.4, 12.3), (10.2, 12.6), (8.0, 12.6), (4.7, 12.6), (4.7, 10.3), (7.4, 10.3), (7.4, 12.6), (2.6, 12.6),
                        (2.6, 9.4), (1.0, 8.6), (6.0, 9.4), (9.75, 10.9)],
        "route": [((4.3, 9.6), "made at the bench"), ((6.5, 7.0), None), ((6.4, 4.4), "shown in the showroom"), ((7.64, 4.0), None), ((E + 5.2, 0.0), None),
                  ((E + 5.2, -1.5), "out the front to the hearse")],
        "route2": [((9.75, 10.6), "up the trap on the hoist"), ((7.4, 11.1), None), ((1.5, 10.4), None), ((0.0, 10.4), "out the side door"),
                   ((-3.9, 10.4), "down the ramp to the wagon")],
        "viewing_coffin": coffin(2.35, 2.5), "viewing_room": (0.1, 0.1, SPLIT - 0.05, FRONT),
        "hatch": (9.3, 7.8, 10.2, 10.0), "hatch_room": (8.1, FRONT + 0.1, W - 0.1, BACK),
        "cellar_table": (5.125, 11.225, 6.875, 11.775), "cellar_room": (0.47, 8.07, W - 0.47, D - 0.47),
    }


def plan_c():
    """C: the same 32 x 50 ft, re-cut: the front rooms deeper, the lumber to the loft and the shed."""
    W, D = 9.754, 15.24
    SPLIT, FRONT = 4.2, 7.0
    things = [
        R(6.55, 0.12, 9.6, 0.62, "upright", "3 upright in the window"),
        coffin(5.15, 2.6, label="pine"), coffin(6.55, 2.6, label="stained"), coffin(7.95, 2.6, label="cloth, open"),
        coffin(9.15, 2.6, l=1.2, w=0.45, label="child"), coffin(6.55, 5.25, along="x", label="walnut, brass"),
        R(8.35, 5.3, 9.6, 6.95, "desk", "desk"), R(5.9, 6.25, 7.4, 6.95, "chair", "settee"),
        coffin(2.15, 2.45, label="the dead on trestles"),
        *chairs_col(0.12, 0.7, 4.3), *chairs_col(3.63, 0.7, 4.3),
        *chairs_row(0.6, 3.6, 5.0, label="rows"), *chairs_row(0.6, 3.6, 5.65), *chairs_row(0.6, 3.6, 6.3),
        R(1.4, 11.5, 5.0, 12.2, "bench", "bench"), coffin(2.2, 9.0, along="x", label="on trestles"), R(0.12, 14.3, 0.9, 15.0, "stove", "stove"),
        R(5.4, 8.3, 5.95, 10.2, "store", "planks"),
        R(8.75, 7.3, 9.65, 10.2, "stair", "stair down"), R(7.0, 8.0, 7.85, 10.2, "hatch", "trap + hoist"),
        R(8.6, 13.0, 9.6, 15.05, "bed", "bed"),
    ]
    cellar_things = [
        coffin(4.85, 12.0, along="x", l=1.75, w=0.55, label="embalming table"),
        R(3.15, 9.8, 3.35, 10.0, "post"), R(6.37, 9.8, 6.57, 10.0, "post"),
        R(0.48, 8.1, 1.3, 11.0, "store", "coffin racks"), R(0.48, 11.6, 1.3, 14.75, "ice", "ice bin, cooler"),
        R(2.6, 14.2, 7.5, 14.75, "store", "fluids, shrouds"), R(3.0, 8.1, 5.0, 8.65, "table", "cooling board"),
        R(8.75, 10.2, 9.28, 13.1, "stair", "stair foot"), R(7.0, 8.0, 7.85, 10.2, "hatch", "under the trap", solid=False),
    ]
    return {
        "id": "C", "title": "C: the same 32 x 50 ft, re-cut", "W": W, "D": D,
        "lot": "nothing moves; the lumber room goes to the loft and the hearse shed, his room shrinks to 3.5 x 4 m",
        "rooms": [("viewing", (0.1, 0.1, SPLIT - 0.05, FRONT), "viewing room"), ("showroom", (SPLIT + 0.05, 0.1, W - 0.1, FRONT), "showroom"),
                  ("work", (0.1, FRONT + 0.1, 6.0, D - 0.1), "workroom"), ("body", (6.1, FRONT + 0.1, W - 0.1, 11.4), "body room"),
                  ("his", (6.1, 11.5, W - 0.1, D - 0.1), "his room")],
        "cellar": [("cellar", (0.47, 8.07, 9.284, D - 0.47), "the cellar: one room")],
        "doors": [(4.52, 0, 5.89, 0.1), (4.1, 5.4, 4.25, 6.35), (0, 10.14, 0.1, 11.66), (4.45, FRONT, 5.52, FRONT + 0.1),
                  (6.0, 10.4, 6.1, 11.3), (6.0, 12.6, 6.1, 13.4), (1.17, D - 0.1, 2.03, D)],
        "cellar_doors": [(0, 8.1, 0.47, 9.1)],
        "windows": [(0.9, 0, 2.6, 0.1), (6.55, 0, 9.4, 0.1), (0, 2.5, 0.1, 3.4), (W - 0.1, 2.7, W, 3.6), (W - 0.1, 13.6, W, 14.4)],
        "things": things, "cellar_things": cellar_things,
        "walk": [(5.2, -0.5), (5.2, 1.0), (5.85, 1.1), (5.85, 3.9), (7.25, 3.9), (7.25, 1.1), (8.65, 1.1), (8.65, 3.9), (7.7, 4.6),
                 (5.0, 4.6), (4.6, 5.9), (3.6, 5.9), (3.0, 4.6), (3.15, 2.45), (2.15, 0.85), (1.15, 2.45), (1.2, 4.0), (2.15, 4.4),
                 (3.6, 4.6), (4.6, 5.9), (4.98, 6.6), (4.98, 7.6), (4.6, 10.85), (6.35, 10.85), (6.35, 7.8), (8.15, 7.75), (8.2, 10.6),
                 (6.4, 10.85), (4.5, 10.85), (3.7, 8.0), (1.0, 8.0), (0.6, 10.9), (1.0, 13.0), (5.2, 13.0), (7.0, 13.0), (7.5, 14.6)],
        "cellar_walk": [(8.95, 13.5), (8.0, 13.2), (6.5, 13.2), (3.0, 13.2), (3.0, 10.9), (6.7, 10.9), (6.0, 13.3), (2.0, 13.3),
                        (2.0, 9.0), (6.3, 11.0), (8.3, 9.6), (1.8, 8.6)],
        "route": [((3.2, 11.85), "made at the bench"), ((4.7, 10.8), None), ((4.98, 7.0), None), ((4.98, 4.3), "shown in the showroom"),
                  ((5.2, 3.9), None), ((5.2, 0.0), None), ((5.2, -1.5), "out the front to the hearse")],
        "route2": [((7.4, 9.1), "up the trap on the hoist"), ((6.05, 10.85), None), ((0.0, 10.9), "out the side door"),
                   ((-3.9, 10.9), "down the ramp to the wagon")],
        "viewing_coffin": coffin(2.15, 2.45), "viewing_room": (0.1, 0.1, SPLIT - 0.05, FRONT),
        "hatch": (7.0, 8.0, 7.85, 10.2), "hatch_room": (6.1, FRONT + 0.1, W - 0.1, 11.4),
        "cellar_table": (3.975, 11.725, 5.725, 12.275), "cellar_room": (0.47, 8.07, 9.284, D - 0.47),
    }


# -- checks ----------------------------------------------------------------------------------------------------

def _dist_rect(p, r):
    dx = max(r[0] - p[0], 0.0, p[0] - r[2])
    dz = max(r[1] - p[1], 0.0, p[1] - r[3])
    return (dx * dx + dz * dz) ** 0.5


def _clear_band(inner, room, things, skip):
    """The least gap from `inner` (a rect) to the room's walls or any solid thing round it."""
    gaps = [inner[0] - room[0], inner[1] - room[1], room[2] - inner[2], room[3] - inner[3]]
    for t in things:
        if t is skip or not t["solid"] or t["kind"] in ("hatch",):
            continue
        r = t["r"]
        if r[2] <= room[0] or r[0] >= room[2] or r[3] <= room[1] or r[1] >= room[3]:
            continue
        dx = max(r[0] - inner[2], inner[0] - r[2], 0.0)
        dz = max(r[1] - inner[3], inner[1] - r[3], 0.0)
        if dx == 0.0 and dz == 0.0:
            gaps.append(0.0)
        else:
            gaps.append((dx * dx + dz * dz) ** 0.5 if dx > 0 and dz > 0 else max(dx, dz))
    return min(gaps)


def checks(p):
    out = []
    if p["id"] == "now":
        return ["(as built: parlour 3.05 x 5.3 m; showroom 6.3 x 5.3 less the office 2.95 x 2.4; hatch in the walk "
                "by the lumber arch, the side door and his room's door; cellar three rooms)"]
    for name, walk, things in (("ground", p["walk"], p["things"]), ("cellar", p["cellar_walk"], p["cellar_things"])):
        bad = []
        for i, pt in enumerate(walk):
            if pt[1] < 0:
                continue
            for t in things:
                if not t["solid"] or t["kind"] == "store" and t["r"][1] == t["r"][3]:
                    continue
                d = _dist_rect(pt, t["r"])
                if d < CAP - 1e-6:
                    bad.append(f"stop {i} {pt} hits {t['label'] or t['kind']} ({d:.2f} m)")
        out.append(f"{name}: {len(walk)} capsule stops, " + ("all clear" if not bad else "; ".join(bad[:4])))
    vc, vr = p["viewing_coffin"]["r"], p["viewing_room"]
    ring = _clear_band(vc, vr, [t for t in p["things"] if t["kind"] != "coffin"], None)
    out.append(f"viewing room {vr[2]-vr[0]:.2f} x {vr[3]-vr[1]:.2f} m; the coffin's walk all round: {ring:.2f} m (want >= {WALK})")
    sr = [r for (i, r, _) in p["rooms"] if i == "showroom"][0]
    n = sum(1 for t in p["things"] if t["kind"] == "coffin" and sr[0] <= t["r"][0] <= sr[2] and t["r"][3] <= sr[3])
    out.append(f"showroom {sr[2]-sr[0]:.2f} x {sr[3]-sr[1]:.2f} m = {(sr[2]-sr[0])*(sr[3]-sr[1]):.1f} m2: {n} coffins on trestles + 3 upright in the window")
    h, hr = p["hatch"], p["hatch_room"]
    hg = _clear_band(h, hr, [t for t in p["things"] if t["kind"] != "hatch"], None)
    door_d = min(_dist_rect(((d[0] + d[2]) / 2, (d[1] + d[3]) / 2), h) for d in p["doors"])
    out.append(f"trap {h[2]-h[0]:.2f} x {h[3]-h[1]:.2f} m: clear round it {hg:.2f} m, the nearest door {door_d:.2f} m away")
    ct, cr = p["cellar_table"], p["cellar_room"]
    cg = _clear_band(ct, cr, [t for t in p["cellar_things"] if t["label"] != "embalming table"], None)
    out.append(f"cellar {cr[2]-cr[0]:.2f} x {cr[3]-cr[1]:.2f} m = {(cr[2]-cr[0])*(cr[3]-cr[1]):.0f} m2, one room; "
               f"round the embalming table {cg:.2f} m")
    return out


# -- drawing ---------------------------------------------------------------------------------------------------

def draw_floor(p, which):
    W, D = p["W"], p["D"]
    margin_l, margin_r, margin_t, margin_b = 30, 260, 70, 120
    img = Image.new("RGB", (int(W * PX) + margin_l + margin_r, int(D * PX) + margin_t + margin_b), (250, 248, 242))
    g = ImageDraw.Draw(img)

    def P(x, z):  # spec -> pixels: the street at the bottom, the yard (x 0) on the right
        return (margin_l + (W - x) * PX, margin_t + (D - z) * PX)

    def rect(r, **kw):
        a, b = P(r[0], r[1]), P(r[2], r[3])
        g.rectangle([min(a[0], b[0]), min(a[1], b[1]), max(a[0], b[0]), max(a[1], b[1])], **kw)

    ground = which == "ground"
    g.text((10, 8), f"{p['title']} - {'ground floor' if ground else 'cellar'}", fill=(0, 0, 0), font=BIG)
    # the outer walls and the grid
    rect((0, 0, W, D), fill=(236, 230, 214) if ground else (205, 200, 192), outline=(0, 0, 0), width=4)
    for m in range(0, int(D) + 1):
        a = P(W, m)
        g.text((a[0] - 24, a[1] - 7), f"{m}", fill=(120, 120, 120), font=FONT)
    rooms = p["rooms"] if ground else p["cellar"]
    for _, r, label in rooms:
        rect(r, fill=(255, 253, 247) if ground else (226, 222, 214), outline=(40, 40, 40), width=3)
        c = P((r[0] + r[2]) / 2, r[3])
        g.text((c[0], c[1] + 4), f"{label}  {r[2]-r[0]:.1f} x {r[3]-r[1]:.1f} m", fill=(20, 20, 120), font=BOLD, anchor="mt")
    for d in (p["doors"] if ground else p["cellar_doors"]):
        rect(d, fill=(250, 248, 242), outline=(200, 60, 40), width=2)
    if ground:
        for w in p["windows"]:
            rect(w, fill=(150, 200, 235), outline=(40, 90, 140), width=2)
    for t in (p["things"] if ground else p["cellar_things"]):
        if t["r"][0] == t["r"][2] or t["r"][1] == t["r"][3]:
            continue
        f, o = KIND[t["kind"]]
        rect(t["r"], fill=f, outline=o, width=2)
        if t["label"]:
            c = P((t["r"][0] + t["r"][2]) / 2, (t["r"][1] + t["r"][3]) / 2)
            g.text(c, t["label"], fill=(255, 255, 255) if t["kind"] in ("coffin", "stove", "upright") else (0, 0, 0), font=FONT, anchor="mm",
                   stroke_width=2 if t["kind"] in ("coffin", "stove", "upright") else 0, stroke_fill=(0, 0, 0))
    if p["id"] != "now":
        if ground:
            vc = p["viewing_coffin"]["r"]
            rect((vc[0] - WALK, vc[1] - WALK, vc[2] + WALK, vc[3] + WALK), outline=(0, 150, 60), width=2)
            h = p["hatch"]
            rect((h[0] - WALK, h[1] - WALK, h[2] + WALK, h[3] + WALK), outline=(0, 150, 60), width=2)
        else:
            ct = p["cellar_table"]
            rect((ct[0] - WALK, ct[1] - WALK, ct[2] + WALK, ct[3] + WALK), outline=(0, 150, 60), width=2)
        # the capsule's walk
        walk = p["walk"] if ground else p["cellar_walk"]
        pts = [P(*q) for q in walk]
        if len(pts) > 1:
            g.line(pts, fill=(30, 110, 220), width=2)
        for q in pts:
            r = CAP * PX
            g.ellipse([q[0] - r, q[1] - r, q[0] + r, q[1] + r], outline=(30, 110, 220), width=2)
        # the coffin's way out
        if ground:
            for key, col in (("route", (200, 30, 30)), ("route2", (150, 0, 150))):
                pts = [P(*q) for q, _ in p[key]]
                g.line(pts, fill=col, width=5)
                for (q, words) in p[key]:
                    if words:
                        a = P(*q)
                        g.text((a[0] + 6, a[1] - 18), words, fill=col, font=BOLD, stroke_width=3, stroke_fill=(255, 255, 255))
    # the compass words
    a = P(W / 2, 0)
    g.text((a[0], a[1] + 8), "MAIN STREET (south): the boardwalk", fill=(0, 0, 0), font=BOLD, anchor="mt")
    a = P(0, D / 2)
    g.text((a[0] + 10, a[1]), "YARD (east)", fill=(0, 0, 0), font=BOLD, anchor="lm")
    a = P(W, D / 2)
    g.text((a[0] - 4, a[1] + 40), "", fill=(0, 0, 0), font=BOLD)
    # the scale bar
    a = P(W, 0)
    y = a[1] + 40
    g.line([(a[0], y), (a[0] + 5 * PX, y)], fill=(0, 0, 0), width=4)
    g.text((a[0], y + 6), "5 m   (blue rings: the player, 0.6 m; green: the 0.9 m clear)", fill=(0, 0, 0), font=FONT)
    return img


def main():
    plans = [plan_now(), plan_a(), plan_b(), plan_c()]
    lines, tiles = [], []
    for p in plans:
        a, b = draw_floor(p, "ground"), draw_floor(p, "cellar")
        h = max(a.height, b.height)
        both = Image.new("RGB", (a.width + b.width, h + 150), (250, 248, 242))
        both.paste(a, (0, 0))
        both.paste(b, (a.width, 0))
        g = ImageDraw.Draw(both)
        c = checks(p)
        g.text((20, h + 4), "Lot: " + p["lot"], fill=(0, 0, 0), font=FONT)
        for i, line in enumerate(c):
            g.text((20, h + 24 + i * 19), line, fill=(0, 90, 0) if "clear" in line or "want" not in line else (0, 0, 0), font=FONT)
        both.save(HERE / f"plan_{p['id']}.png")
        tiles.append(both)
        lines += [f"== {p['title']}", "lot: " + p["lot"]] + c + [""]
    (HERE / "checks.txt").write_text("\n".join(lines))
    print("\n".join(lines))


if __name__ == "__main__":
    main()
