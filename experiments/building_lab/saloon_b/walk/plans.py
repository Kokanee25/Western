#!/usr/bin/env python3
"""#1880 step 3: three re-plans of saloon B for Sean, drawn and checked in code (nothing built).

Each plan is a ground floor and an upper floor with sizes in metres; the player's capsule (0.6 m) flooded from the
doors (green), every room reached or not; the stage's sight from the bar room (the share of standing places in the bar
room whose eye sees a man's head on the stage); and the moments drawn as routes. Coordinates as the spec's: x from the
yard (east) wall west to the side street, z back from Main Street. Drawn north up, the side street on the left.

    python3 experiments/building_lab/saloon_b/walk/plans.py    # -> walk/plan_A.png, plan_B.png, plan_C.png, plans.txt
"""
from __future__ import annotations

import math
from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
PX = 40
CELL = 0.05
FT = 0.3048
W = 12.8
UPPER_TOP = 3.96      # the upper floor over the ground floor's boards
UPPER_UNDER = 3.60    # its underside
try:
    FONT = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 12)
    BOLD = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 13)
    BIG = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 19)
except OSError:
    FONT = BOLD = BIG = ImageFont.load_default()

KIND = {"bar": (120, 80, 50), "table": (70, 120, 80), "stage": (175, 60, 55), "stair": (215, 200, 170), "piano": (60, 40, 30),
        "thing": (150, 120, 85), "bed": (190, 180, 160), "band": (205, 120, 90), "void": (250, 250, 255), "trap": (255, 235, 120)}
ROUTE_COL = [(30, 90, 210), (210, 120, 0), (140, 40, 160), (0, 150, 150), (200, 30, 30), (90, 90, 90), (40, 150, 40), (160, 90, 40)]


def R(x0, z0, x1, z1):
    return (min(x0, x1), min(z0, z1), max(x0, x1), max(z0, z1))


def table(cx, cz, chairs=True, label=""):
    """A card table and its four chairs, as solid boxes."""
    out = [("table", R(cx - 0.55, cz - 0.55, cx + 0.55, cz + 0.55), label, True)]
    if chairs:
        for dx, dz in ((0.78, 0), (-0.78, 0), (0, 0.78), (0, -0.78)):
            out.append(("thing", R(cx + dx - 0.22, cz + dz - 0.22, cx + dx + 0.22, cz + dz + 0.22), "", True))
    return out


# The bar room's posts (spec `posts.free`): the east and west girders' lines and the gallery's; they carry the dance floor
# and the sawn girder's panel (beam/east/2, z 6.71-10.06), so every plan keeps them.
POSTS = [(4.544, 3.35), (4.544, 6.71), (4.544, 10.06), (4.544, 13.25), (7.31, 2.74), (7.31, 5.49), (7.31, 9.37), (7.31, 13.25),
         (11.58, 5.49), (11.58, 8.84), (11.58, 12.19)]


def posts():
    return [("piano", R(x - 0.1, z - 0.1, x + 0.1, z + 0.1), "", True) for x, z in POSTS]


def outline(D, corner=True):
    """The outer walls (x0, z0, x1, z1) with the corner cut on the ground floor."""
    if corner:
        return [(0.0, 0.0, 10.36, 0.0), (0.0, 0.0, 0.0, D), (0.0, D, W, D), (W, 2.44, W, D), (10.36, 0.0, W, 2.44)]
    return [(0.0, 0.0, W, 0.0), (0.0, 0.0, 0.0, D), (0.0, D, W, D), (W, 0.0, W, D)]


# ---------------------------------------------------------------------------------------------------------------
# The plans. Each level: rooms [(name, rect)], walls [(x0, z0, x1, z1)] (axis-aligned or the corner's diagonal),
# doors [(x0, z0, x1, z1)] (the gap's span on its wall, drawn and walked through), things [(kind, rect, label, solid)],
# stairs [(rect, label, the way up "-z"/"+z"/"-x"/"+x", connects)], voids (open to below, railed), stage rect.

def common_ground(D):
    """What A and B keep on the ground floor as built: the bar room's shell, the corner doors, the back rooms."""
    return {
        "walls": outline(D) + [(0.1, 13.41, 12.7, 13.41), (10.0, 13.46, 10.0, 21.85), (6.1, 13.46, 6.1, 21.85), (6.15, 19.51, 9.97, 19.51)],
        "doors": [(10.88, 0.62, 12.18, 1.92),                           # the corner doors (the diagonal's middle)
                  (W, 13.87, W, 14.94),                                  # the side street's door to the stair hall
                  (2.47, D, 3.54, D), (10.26, D, 11.18, D),              # back doors
                  (0.82, 13.41, 1.73, 13.41),                            # behind the bar to the store room
                  (6.1, 20.15, 6.1, 21.06), (10.0, 20.15, 10.0, 21.06), (9.0, 19.51, 9.91, 19.51)],
    }


def plan_now_simple():
    pass


def plan_a():
    """A: the same shell. The stage comes down to the bar room's back wall; an open stair up the well to the link."""
    D = 21.95
    g = common_ground(D)
    g["doors"] += [(7.39, 13.41, 8.91, 13.41),        # the arch: now the stage door, from the green room
                   (11.6, 13.41, 12.5, 13.41)]         # the stair hall's door, moved 0.9 m to the side wall
    stage = R(2.4, 10.92, 7.3, 13.36)                  # 16 x 8 ft, 30 in high, facing the corner doors
    g["things"] = [
        ("bar", R(1.9, 2.33, 2.78, 8.61), "bar 20 ft", True), ("bar", R(0.11, 1.79, 0.65, 9.95), "back bar", True),
        ("stage", stage, "STAGE 16 x 8 ft", True),
        ("stair", R(2.6, 10.17, 3.6, 10.92), "steps", False),          # its front steps at the bar end, down into the room
        ("stair", R(7.3, 12.3, 8.05, 13.3), "", False),                # its back steps from the stage door
        ("piano", R(9.0, 12.6, 10.6, 13.36), "piano", True), ("thing", R(9.6, 11.8, 9.95, 12.15), "", True),
        ("band", R(10.65, 12.3, 11.5, 13.3), "fiddle", False),
        ("thing", R(4.4, 0.5, 5.8, 1.4), "faro", True), ("thing", R(7.0, 0.11, 8.3, 0.27), "wheel", True),
        ("thing", R(6.7, 3.65, 7.9, 4.55), "stove", True),
    ] + table(10.25, 7.4, label="No Law") + table(10.25, 10.2) + table(9.6, 4.2) + table(6.0, 2.9) + table(5.95, 5.9) + table(6.0, 9.0) + posts()
    g["stairs"] = [(R(7.45, 6.2, 8.65, 11.3), "open stair up", "+z", "upper"), (R(11.66, 15.24, 12.66, 20.32), "hall stair", "-z", "upper"),
                   (R(3.15, 13.51, 4.05, 16.31), "trap", "-z", "cellar")]
    g["rooms"] = [("bar room 12.6 x 13.3", R(0.1, 0.1, 12.7, 13.36)), ("green room (acts)", R(6.15, 13.46, 9.95, 19.46)),
                  ("stair hall", R(10.05, 13.46, 12.7, 21.85)), ("kitchen", R(6.15, 19.56, 9.95, 21.85)), ("store room", R(0.1, 13.46, 6.05, 21.85))]
    u = {
        "walls": outline(D, corner=False) + [(0.1, 13.41, 7.31, 13.41), (7.31, 0.1, 7.31, 5.44), (7.31, 5.49, 12.7, 5.49),
                                             (0.1, 15.24, 11.58, 15.24), (2.9, 15.29, 2.9, 21.85), (5.79, 15.29, 5.79, 21.85),
                                             (8.69, 15.29, 8.69, 21.85), (11.58, 15.29, 11.58, 21.85)],
        "doors": [(6.15, 13.41, 7.06, 13.41), (1.15, 13.41, 2.0, 13.41), (11.66, 5.49, 12.52, 5.49), (11.12, 0.0, 12.03, 0.0),
                  (1.18, 15.24, 1.98, 15.24), (3.85, 15.24, 4.65, 15.24), (6.74, 15.24, 7.54, 15.24), (9.63, 15.24, 10.43, 15.24),
                  (0.0, 13.87, 0.0, 14.78), (11.66, 15.24, 12.66, 15.24)],
        "things": [("band", R(0.4, 11.5, 3.4, 13.3), "bandstand 10x6 ft, 1 ft high", False),
                   ("thing", R(10.24 - 0.61, 0.12, 10.24 + 0.61, 0.8), "desk", True)]
        + [("bed", R(x - 0.5, 19.8, x + 0.5, 21.83), "bed", True) for x in (1.5, 4.35, 7.2, 10.1)],
        "stairs": [(R(7.45, 11.3, 8.65, 12.19), "landing", "+z", "ground")],
        "voids": [R(7.31, 5.54, 11.48, 11.3), R(8.65, 11.3, 11.48, 12.19)],
        "rails": [(7.25, 5.6, 7.25, 11.3), (11.54, 5.6, 11.54, 12.25), (8.7, 12.25, 11.54, 12.25), (8.7, 11.3, 8.7, 12.25)],
        "rooms": [("dance hall 7.2 x 13.3", R(0.1, 0.1, 7.31, 13.36)), ("office", R(7.36, 0.1, 12.7, 5.44)),
                  ("gallery", R(11.48, 5.54, 12.7, 13.36)), ("upper hall", R(0.1, 13.46, 12.7, 15.19)),
                  ("room 6", R(0.1, 15.29, 2.85, 21.85)), ("room 5", R(2.95, 15.29, 5.74, 21.85)),
                  ("room 4", R(5.84, 15.29, 8.64, 21.85)), ("room 3", R(8.74, 15.29, 11.53, 21.85))],
    }
    return {"id": "A", "title": "A: the same shell; the stage comes down to the bar room's back wall, an open stair goes up the well",
            "D": D, "ground": g, "upper": u, "stage": stage, "stage_level": "ground",
            "starts": {"ground": [(11.9, -0.8), (13.5, 14.4)], "upper": [(12.16, 14.6)]},
            "routes": {
                "ground": [("Cody: corner doors -> No Law's table", [(11.9, -0.8), (11.3, 1.3), (11.0, 5.5), (11.3, 6.6)]),
                           ("the barkeep's round", [(1.2, 4.0), (1.2, 1.3), (3.4, 1.6), (8.2, 1.4), (8.3, 6.0), (6.0, 7.45), (3.4, 9.4), (3.4, 6.0)]),
                           ("the Loudmouth: green room -> stage -> down among the tables", [(8.2, 15.5), (8.15, 13.9), (8.3, 12.8), (6.5, 12.0), (3.1, 11.6), (3.1, 9.7), (3.6, 9.3), (8.3, 7.5)]),
                           ("thrown down the open stair", [(8.05, 11.0), (8.05, 6.2), (8.2, 5.0)]),
                           ("carrying Earl out", [(11.3, 6.6), (11.0, 5.0), (11.0, 2.4), (11.9, -0.8)])],
                "upper": [("up from the bar room to a room", [(8.05, 11.8), (8.05, 12.8), (9.0, 14.3), (10.0, 14.3), (10.03, 16.5)])]},
            "kept": "the shell, the frame and the sawn girder (Payday Night), the bar and back bar (one bar section fewer), the six card tables "
                    "and No Law's by the side windows, the well, the gallery, the office, the back rooms, the hall stair, the cellar; the stage's "
                    "parts (floor, proscenium, curtain, footlights, the Baron's drop) moved down; the wing's trunk and the dressing room's things "
                    "to the green room",
            "moved": "the stage and its curtain to the bar room's back wall (x 2.4-7.3); the gaming room behind it becomes the green room (its arch "
                     "the stage door); the faro to the front windows, the wheel on the front wall; the stair hall's door 0.9 m toward the side "
                     "street; a new open stair (1.2 m, 21 risers) up the well's yard edge from the floor to the link; a bandstand in the dance hall "
                     "where the stage was; room 6 let again"}


def plan_a2():
    """A2 (Sean, 2026-12-13: "no backstage entrance... move that card room upstairs, that could be a change room"): A, with the
    room behind the stage a change room that opens straight onto the stage's back, and its own way in from the side street by
    the stair hall, so the acts never cross the bar room; the card room (faro, wheel, a table) goes upstairs over the corner,
    the old office, on the gallery by the open stair's head; the owner's office takes room 3."""
    a = plan_a()
    g, u = a["ground"], a["upper"]
    g["doors"] = [d for d in g["doors"] if d != (7.39, 13.41, 8.91, 13.41)] + [
        (6.25, 13.41, 7.2, 13.41),            # the stage door: from the change room straight onto the stage's back (stage level)
        (10.0, 14.55, 10.0, 15.45)]           # the change room from the stair hall: the side street's door, the hall stair
    g["things"] = [t for t in g["things"] if t[1] not in (R(7.3, 12.3, 8.05, 13.3), R(4.4, 0.5, 5.8, 1.4), R(7.0, 0.11, 8.3, 0.27))] + [
        ("stair", R(6.25, 13.5, 7.2, 14.5), "steps up", False),          # four risers up to the stage door, inside the change room
        ("thing", R(8.9, 13.55, 9.9, 14.05), "mirror", True), ("thing", R(9.4, 16.5, 9.9, 18.6), "rail", True),
        ("thing", R(6.2, 18.4, 7.4, 19.4), "trunk", True)]
    g["rooms"] = [r if r[0] != "green room (acts)" else ("change room", r[1]) for r in g["rooms"]]
    u["things"] = [t for t in u["things"] if t[2] != "desk"] + [
        ("thing", R(8.2, 0.6, 9.6, 1.5), "faro", True), ("thing", R(7.4, 2.4, 7.56, 3.6), "wheel", True),
        ("thing", R(9.4, 19.0, 10.9, 19.7), "desk", True)] + table(10.3, 3.1)
    u["rooms"] = [("card room 5.3 x 5.3", r[1]) if r[0] == "office" else ("office (owner)", r[1]) if r[0] == "room 3" else r
                  for r in u["rooms"]]
    # The open stair off the stage (Sean, 2026-12-14: it crowded the stage): along the side street's side, under the gallery's
    # rail in the well (headroom open above), climbing toward the back to the link; its foot mid-room toward the corner doors.
    # No Law's table and its neighbour come in off the side windows to make room.
    g["stairs"] = [(R(10.3, 7.1, 11.4, 12.19), "open stair up", "+z", "upper")] + [st for st in g["stairs"] if st[1] != "open stair up"]
    chair = lambda t: t[0] == "thing" and t[2] == "" and abs(t[1][2] - t[1][0] - 0.44) < 1e-6 and abs(t[1][3] - t[1][1] - 0.44) < 1e-6
    g["things"] = [t for t in g["things"] if t[0] != "table" and not chair(t)]
    g["things"] += table(8.75, 7.6, label="No Law") + table(8.75, 10.5) + table(9.6, 4.2) + table(6.0, 2.9) + table(5.95, 5.9) + table(6.0, 9.0)
    u["stairs"] = []
    u["voids"] = [R(7.31, 5.54, 11.48, 12.19)]
    u["rails"] = [(7.25, 5.6, 7.25, 12.25), (11.54, 5.6, 11.54, 12.25), (7.25, 12.25, 10.3, 12.25)]   # the gallery keeps its rail; the stair rises beside it in the well
    a.update({
        "id": "A2",
        "title": "A2 (Sean's change): a change room behind the stage with its own way in, the card room upstairs, the open stair off the stage",
        "starts": {"ground": [(11.9, -0.8), (13.5, 14.4)], "upper": [(12.16, 14.6), (10.85, 12.7)]},
        "routes": {
            "ground": [("Cody: corner doors -> No Law's table", [(11.9, -0.8), (11.3, 1.3), (10.9, 5.5), (9.95, 6.7)]),
                       ("an act in by the side street -> change room", [(13.5, 14.4), (11.0, 14.4), (10.9, 15.0), (8.0, 15.5)]),
                       ("the Loudmouth: change room -> stage -> down among the tables", [(8.0, 15.5), (6.7, 15.0), (6.7, 13.9), (5.0, 12.0), (3.1, 11.6), (3.1, 9.7), (3.6, 9.3), (7.9, 9.05)]),
                       ("the barkeep's round", [(1.2, 4.0), (1.2, 1.3), (3.4, 1.6), (8.2, 1.4), (8.3, 6.0), (6.0, 7.45), (3.4, 9.4), (3.4, 6.0)]),
                       ("thrown down the open stair", [(10.85, 11.5), (10.85, 6.6), (10.9, 5.2)]),
                       ("carrying Earl out", [(9.95, 6.7), (10.9, 5.2), (11.0, 2.4), (11.9, -0.8)])],
            "upper": [("up the open stair, along the gallery to the card room", [(10.85, 12.7), (12.1, 12.6), (12.1, 6.2), (12.09, 5.0), (8.9, 3.1)]),
                      ("up to a let room", [(10.85, 12.7), (10.0, 14.3), (7.14, 14.3), (7.14, 16.5)])]},
        "kept": a["kept"].replace("the office, ", "").replace("to the green room", "to the change room").replace("and No Law's by the side windows", "re-placed") + "; the faro bank and the wheel (upstairs now)",
        "moved": a["moved"].replace("the gaming room behind it becomes the green room (its arch the stage door); the faro to the front "
                                    "windows, the wheel on the front wall",
                                    "the gaming room behind it becomes the change room, with a stage door straight onto the stage's back "
                                    "(four steps inside) and a door from the stair hall (the side street's door), the arch walled; the card "
                                    "room (faro, wheel, a table) upstairs in the old office over the corner, on the gallery; the office to room 3")
                 .replace("a new open stair (1.2 m, 21 risers) up the well's yard edge from the floor to the link",
                          "a new open stair (1.1 m, 21 risers) along the side street's side under the gallery's rail, from mid-room "
                          "up to the link; No Law's table and its neighbour in from the side windows"),
    })
    return a


def plan_b():
    """B: the same shell, the stage stays upstairs but moves onto the well's back end, facing down the room."""
    D = 21.95
    g = common_ground(D)
    g["doors"] += [(7.39, 13.41, 8.91, 13.41), (10.51, 13.41, 11.42, 13.41)]
    g["things"] = [
        ("bar", R(1.9, 2.33, 2.78, 11.47), "bar 31 ft", True), ("bar", R(0.11, 1.79, 0.65, 11.77), "back bar", True),
        ("piano", R(9.0, 12.6, 10.6, 13.36), "piano", True), ("thing", R(4.6, 11.9, 6.0, 12.8), "faro", True),
        ("thing", R(6.7, 3.65, 7.9, 4.55), "stove", True),
    ] + table(9.44, 7.3, label="No Law") + table(9.54, 10.2) + table(5.92, 3.0) + table(5.92, 7.6) + table(5.98, 10.0) + table(9.05, 3.6) + posts()
    g["stairs"] = [(R(11.66, 15.24, 12.66, 20.32), "hall stair", "-z", "upper"), (R(3.15, 13.51, 4.05, 16.31), "trap", "-z", "cellar")]
    g["rooms"] = [("bar room 12.6 x 13.3", R(0.1, 0.1, 12.7, 13.36)), ("gaming room", R(6.15, 13.46, 9.95, 19.46)),
                  ("stair hall", R(10.05, 13.46, 12.7, 21.85)), ("kitchen", R(6.15, 19.56, 9.95, 21.85)), ("store room", R(0.1, 13.46, 6.05, 21.85))]
    stage = R(7.45, 9.75, 11.4, 12.19)     # 13 x 8 ft over the well's back end, its front on the rail, facing Main Street
    u = {
        "walls": outline(D, corner=False) + [(0.1, 13.41, 7.31, 13.41), (7.31, 0.1, 7.31, 5.44), (7.31, 5.49, 12.7, 5.49),
                                             (0.1, 15.24, 11.58, 15.24), (2.9, 15.29, 2.9, 21.85), (5.79, 15.29, 5.79, 21.85),
                                             (8.69, 15.29, 8.69, 21.85), (11.58, 15.29, 11.58, 21.85)],
        "doors": [(6.15, 13.41, 7.06, 13.41), (1.15, 13.41, 2.0, 13.41), (11.66, 5.49, 12.52, 5.49), (11.12, 0.0, 12.03, 0.0),
                  (1.18, 15.24, 1.98, 15.24), (3.85, 15.24, 4.65, 15.24), (6.74, 15.24, 7.54, 15.24), (9.63, 15.24, 10.43, 15.24),
                  (0.0, 13.87, 0.0, 14.78), (11.66, 15.24, 12.66, 15.24)],
        "things": [("stage", stage, "STAGE 13 x 8 ft", True), ("stair", R(8.9, 12.19, 9.9, 12.94), "steps", False),
                   ("band", R(0.4, 11.5, 3.4, 13.3), "bandstand", False),
                   ("thing", R(10.24 - 0.61, 0.12, 10.24 + 0.61, 0.8), "desk", True)]
        + [("bed", R(x - 0.5, 19.8, x + 0.5, 21.83), "bed", True) for x in (4.35, 7.2, 10.1)],
        "stairs": [],
        "voids": [R(7.31, 5.54, 11.48, 9.75)],
        "rails": [(7.25, 5.6, 7.25, 9.75), (11.54, 5.6, 11.54, 12.25)],
        "rooms": [("dance hall 7.2 x 13.3", R(0.1, 0.1, 7.31, 13.36)), ("office", R(7.36, 0.1, 12.7, 5.44)),
                  ("gallery", R(11.48, 5.54, 12.7, 13.36)), ("upper hall", R(0.1, 13.46, 12.7, 15.19)),
                  ("dressing (6)", R(0.1, 15.29, 2.85, 21.85)), ("room 5", R(2.95, 15.29, 5.74, 21.85)),
                  ("room 4", R(5.84, 15.29, 8.64, 21.85)), ("room 3", R(8.74, 15.29, 11.53, 21.85))],
    }
    return {"id": "B", "title": "B: the same shell; the stage stays upstairs but moves onto the well's back end, facing down the room",
            "D": D, "ground": g, "upper": u, "stage": stage, "stage_level": "upper",
            "starts": {"ground": [(11.9, -0.8), (13.5, 14.4)], "upper": [(12.16, 14.6)]},
            "routes": {
                "ground": [("Cody: corner doors -> No Law's table", [(11.9, -0.8), (11.3, 1.3), (10.6, 4.9), (10.3, 6.5)]),
                           ("carrying Earl out", [(10.3, 6.5), (10.6, 4.9), (11.0, 2.4), (11.9, -0.8)])],
                "upper": [("the Loudmouth: dressing room -> hall -> stage", [(1.58, 17.0), (1.58, 14.3), (9.4, 14.3), (9.4, 13.2), (9.4, 11.0)]),
                          ("thrown down the stairs (still the hall stair)", [(12.16, 15.0), (12.16, 20.3)])]},
            "kept": "everything on the ground floor as it stands (bar, tables, piano, faro, gaming room); the dance hall, gallery, office, "
                    "rooms and the hall stair; the stage's parts moved over the well",
            "moved": "the stage off the dance hall's back wall onto the well's back end (x 7.45-11.4, z 9.75-12.19), its floor framed "
                     "over the well (the well 14 x 14 ft, was 14 x 22); the wing and dressing room: the link behind it and room 6; "
                     "a bandstand where the stage was"}


def plan_c():
    """C: 20 ft deeper (42 x 92 ft): a variety hall behind the bar room with the stage at its back (Dodge City, 1884)."""
    D = round(92 * FT, 2)   # 28.04
    HB = 13.41              # the bar room's back wall: now wide openings to the hall
    ST = 22.0               # the stage's front
    g = {
        "walls": outline(D) + [(0.1, HB, 3.6, HB), (6.0, HB, 8.4, HB), (10.8, HB, 12.7, HB), (2.95, HB, 2.95, 25.0), (0.1, 25.0, 12.7, 25.0),
                               (6.3, 25.0, 6.3, D)],
        "doors": [(10.88, 0.62, 12.18, 1.92), (W, 14.9, W, 15.97), (0.82, HB, 1.73, HB), (2.95, 14.4, 2.95, 15.3), (1.0, 25.0, 1.9, 25.0),
                  (4.0, 25.0, 4.9, 25.0), (9.0, 25.0, 9.9, 25.0), (2.47, D, 3.54, D), (10.26, D, 11.18, D), (0.0, 20.0, 0.0, 21.07),
                  (6.3, 26.6, 6.3, 27.5)],
        "things": [("bar", R(1.9, 2.33, 2.78, 11.47), "bar 31 ft", True), ("bar", R(0.11, 1.79, 0.65, 11.77), "back bar", True),
                   ("stage", R(3.0, ST, 12.7, 24.95), "STAGE 32 x 10 ft", True), ("stair", R(7.0, 21.25, 8.0, 22.0), "steps", False),
                   ("piano", R(9.6, 21.1, 11.2, 21.86), "piano", True), ("thing", R(4.6, 11.9, 6.0, 12.8), "faro", True),
                   ("thing", R(6.7, 3.65, 7.9, 4.55), "stove", True), ("trap", R(0.9, 17.0, 1.8, 19.2), "trap", False)]
        + table(9.44, 7.3, label="No Law") + table(9.54, 10.2) + table(5.92, 3.0) + table(5.92, 7.6) + table(5.98, 10.0) + table(9.05, 3.6)
        + table(5.2, 16.0) + table(9.4, 16.5) + table(7.2, 19.0) + posts(),
        "stairs": [(R(11.7, 13.5, 12.7, 18.58), "open stair up", "+z", "upper")],
        "rooms": [("bar room 12.6 x 13.3", R(0.1, 0.1, 12.7, 13.36)), ("hall 9.7 x 8.6 (tables)", R(3.0, 13.46, 12.7, 22.0)),
                  ("store (trap)", R(0.1, 13.46, 2.9, 25.0)), ("dressing / backstage", R(0.1, 25.05, 6.25, D - 0.1)),
                  ("kitchen", R(6.35, 25.05, 12.7, D - 0.1))],
    }
    u = {
        "walls": outline(D, corner=False) + [(0.1, 13.41, 7.31, 13.41), (7.31, 0.1, 7.31, 5.44), (7.31, 5.49, 12.7, 5.49),
                                             (0.1, 25.0, 12.7, 25.0), (3.2, 25.05, 3.2, D), (6.3, 25.05, 6.3, D), (9.5, 25.05, 9.5, D)],
        "doors": [(1.15, 13.41, 2.0, 13.41), (11.66, 5.49, 12.52, 5.49), (11.12, 0.0, 12.03, 0.0),
                  (1.3, 25.0, 2.1, 25.0), (4.3, 25.0, 5.1, 25.0), (7.5, 25.0, 8.3, 25.0), (10.6, 25.0, 11.4, 25.0), (0.0, 23.0, 0.0, 23.9)],
        "things": [("band", R(0.4, 11.5, 3.4, 13.3), "bandstand", False), ("thing", R(9.63, 0.12, 10.85, 0.8), "desk", True)]
        + [("bed", R(x - 0.5, 25.95, x + 0.5, 27.93), "bed", True) for x in (1.6, 4.75, 7.9, 11.1)],
        "stairs": [],
        "voids": [R(7.31, 5.54, 11.48, 12.19), R(3.0, 13.46, 11.4, 23.6), R(11.4, 13.46, 12.75, 18.58)],
        "rails": [(7.25, 5.6, 7.25, 12.25), (11.54, 5.6, 11.54, 12.25), (7.25, 12.25, 11.54, 12.25), (2.95, 13.46, 2.95, 23.6),
                  (2.95, 23.6, 11.4, 23.6), (11.4, 18.6, 11.4, 23.6)],
        "rooms": [("dance hall", R(0.1, 0.1, 7.31, 13.36)), ("office", R(7.36, 0.1, 12.7, 5.44)), ("gallery", R(11.48, 5.54, 12.7, 13.36)),
                  ("boxes (yard side)", R(0.1, 13.46, 2.9, 23.6)), ("side gallery", R(11.45, 18.6, 12.7, 24.95)),
                  ("back gallery", R(3.0, 23.6, 11.4, 24.95)),
                  ("room 1", R(0.1, 25.05, 3.15, D - 0.1)), ("room 2", R(3.25, 25.05, 6.25, D - 0.1)), ("room 3", R(6.35, 25.05, 9.45, D - 0.1)),
                  ("room 4", R(9.55, 25.05, 12.7, D - 0.1)), ("link", R(7.31, 12.19, 12.7, 13.41))],
    }
    # the upper hall: the side gallery joins the link to the back rooms' hall over the stage's back (z 24.95-25.0 is the rooms' wall)
    stage = R(3.0, ST, 12.7, 24.95)
    return {"id": "C", "title": "C: 20 ft deeper (42 x 92 ft): a variety hall behind the bar room, the stage at its back, boxes on its sides",
            "D": D, "ground": g, "upper": u, "stage": stage, "stage_level": "ground",
            "starts": {"ground": [(11.9, -0.8)], "upper": [(12.1, 19.4), (4.0, 8.0)]},
            "routes": {
                "ground": [("Cody: corner doors -> No Law's table", [(11.9, -0.8), (11.3, 1.3), (10.6, 4.9), (10.3, 6.5)]),
                           ("the Loudmouth: backstage -> stage -> the hall", [(4.4, 26.0), (4.4, 24.6), (7.5, 23.0), (7.5, 21.0)]),
                           ("thrown down the open stair", [(12.2, 18.4), (12.2, 13.7), (11.5, 12.8)]),
                           ("carrying Earl out", [(10.3, 6.5), (10.6, 4.9), (11.0, 2.4), (11.9, -0.8)])],
                "upper": [("up the stair to the boxes and rooms", [(12.1, 19.4), (12.1, 24.0), (8.0, 24.3), (7.0, 25.6)]),
                          ("the dance hall to the boxes", [(4.0, 8.0), (1.58, 12.8), (1.5, 18.0)])]},
            "kept": "the bar room whole (bar, tables, piano, faro moved), the dance hall over it with the sawn girder, the well, gallery and "
                    "office; the stage's parts (a bigger floor), curtain and drop; the frame's members by type",
            "moved": "the back 72 ft wall 20 ft back (the back yard 16.1 to 10 m deep, valley.json's pad and cellar); the stair hall, gaming "
                     "room, kitchen and store re-laid as a variety hall 32 x 28 ft with three more card tables, the stage 32 x 10 ft at its "
                     "back, the dressing room and kitchen behind it, a narrow store strip with the trap; boxes on the yard side over the "
                     "store, a side gallery; the four let rooms over the stage's back; the hall stair becomes an open stair in the hall"}


PLANS = [plan_a, plan_a2, plan_b, plan_c]


# ---------------------------------------------------------------------------------------------------------------
def grid(level, D, cap):
    m = 3.0
    nx, nz = int((W + 2 * m) / CELL), int((D + 2 * m) / CELL)
    xs = (np.arange(nx) + 0.5) * CELL - m
    zs = (np.arange(nz) + 0.5) * CELL - m
    X, Z = np.meshgrid(xs, zs, indexing="ij")
    B = np.zeros((nx, nz), bool)
    for x0, z0, x1, z1 in level["walls"]:
        L = math.hypot(x1 - x0, z1 - z0)
        ux, uz = (x1 - x0) / L, (z1 - z0) / L
        t = (X - x0) * ux + (Z - z0) * uz
        dist = np.abs((X - x0) * uz - (Z - z0) * ux)
        on = (t >= -0.05) & (t <= L + 0.05) & (dist < 0.06 + cap)
        for dx0, dz0, dx1, dz1 in level["doors"]:
            a = (dx0 - x0) * ux + (dz0 - z0) * uz
            b = (dx1 - x0) * ux + (dz1 - z0) * uz
            off = abs((dx0 - x0) * uz - (dz0 - z0) * ux)
            if off < 0.15 and abs(abs(b - a) - math.hypot(dx1 - dx0, dz1 - dz0)) < 0.05:
                lo, hi = min(a, b), max(a, b)
                on &= ~((t > lo + cap) & (t < hi - cap))
        B |= on
    for kind, r, label, solid in level.get("things", []):
        if solid:
            B |= (X > r[0] - cap) & (X < r[2] + cap) & (Z > r[1] - cap) & (Z < r[3] + cap)
    for r, label, way, to in level.get("stairs", []):
        if label not in ("landing",):
            B |= (X > r[0]) & (X < r[2]) & (Z > r[1]) & (Z < r[3])
    for r in level.get("voids", []):
        B |= (X > r[0] - 0.06 - cap) & (X < r[2] + 0.06 + cap) & (Z > r[1] - 0.06 - cap) & (Z < r[3] + 0.06 + cap)
    return B, X, Z, m


def flood(B, m, seeds):
    R = np.zeros_like(B)
    q = deque()
    for sx, sz in seeds:
        i, j = int((sx + m) / CELL), int((sz + m) / CELL)
        if not B[i, j]:
            R[i, j] = True
            q.append((i, j))
    while q:
        i, j = q.popleft()
        for a, b in ((i + 1, j), (i - 1, j), (i, j + 1), (i, j - 1)):
            if 0 <= a < B.shape[0] and 0 <= b < B.shape[1] and not B[a, b] and not R[a, b]:
                R[a, b] = True
                q.append((a, b))
    return R


def crosses_wall(level, ax, az, bx, bz):
    """True if the floor-plan segment a-b passes through a wall anywhere but its doors' gaps."""
    def inter(p, q, r, s_):
        d = (q[0] - p[0]) * (s_[1] - r[1]) - (q[1] - p[1]) * (s_[0] - r[0])
        if abs(d) < 1e-9:
            return None
        t = ((r[0] - p[0]) * (s_[1] - r[1]) - (r[1] - p[1]) * (s_[0] - r[0])) / d
        u = ((r[0] - p[0]) * (q[1] - p[1]) - (r[1] - p[1]) * (q[0] - p[0])) / d
        return (p[0] + t * (q[0] - p[0]), p[1] + t * (q[1] - p[1])) if 0 <= t <= 1 and 0 <= u <= 1 else None
    for x0, z0, x1, z1 in level["walls"]:
        hit = inter((ax, az), (bx, bz), (x0, z0), (x1, z1))
        if hit is None:
            continue
        if any(min(dx0, dx1) - 0.01 <= hit[0] <= max(dx0, dx1) + 0.01 and min(dz0, dz1) - 0.01 <= hit[1] <= max(dz0, dz1) + 0.01
               for dx0, dz0, dx1, dz1 in level["doors"]):
            continue
        return True
    return False


def seen(plan, ex, ez, ey, tx, tz, ty):
    """A sightline from the ground floor up: it must pass the upper floor through one of its voids."""
    if plan["stage_level"] == "ground":
        return not crosses_wall(plan["ground"], ex, ez, tx, tz)   # (furniture: a standing or seated man sees over it)
    for y in (UPPER_UNDER, UPPER_TOP):
        f = (y - ey) / (ty - ey)
        x, z = ex + (tx - ex) * f, ez + (tz - ez) * f
        if not any(r[0] < x < r[2] and r[1] < z < r[3] for r in plan["upper"]["voids"]):
            return False
    return True


def check(plan):
    out = []
    D = plan["D"]
    reached = {}
    for lv in ("ground", "upper"):
        level = plan[lv]
        B, X, Z, m = grid(level, D, 0.3)
        Rg = flood(B, m, plan["starts"][lv])
        reached[lv] = (Rg, X, Z, m, B)
        for name, r in level["rooms"]:
            M = (X > r[0]) & (X < r[2]) & (Z > r[1]) & (Z < r[3])
            got = (M & Rg).sum() * CELL * CELL
            out.append("  %-7s %-26s %4.1f x %4.1f m  %s" % (lv, name, r[2] - r[0], r[3] - r[1], "reached (%.0f m2 to stand on)" % got if got > 0.2 else "NOT REACHED"))
    # the stage seen from the bar room
    Rg, X, Z, m, B = reached["ground"]
    st = plan["stage"]
    sx, sz = (st[0] + st[2]) / 2, st[1] + 0.6
    sy = (0.76 if plan["stage_level"] == "ground" else UPPER_TOP + 0.76) + 1.6
    pts = [(X[i, j], Z[i, j]) for i in range(0, B.shape[0], 10) for j in range(0, B.shape[1], 10)
           if Rg[i, j] and 0.1 < X[i, j] < 12.7 and 0.1 < Z[i, j] < 13.36]
    n = sum(1 for (x, z) in pts if seen(plan, x, z, 1.6, sx, sz, sy))
    ns = sum(1 for (x, z) in pts if seen(plan, x, z, 1.2, sx, sz, sy))
    ang = [math.degrees(math.atan2(sy - 1.6, math.hypot(sx - x, sz - z))) for (x, z) in pts if seen(plan, x, z, 1.6, sx, sz, sy)]
    out.append("  the stage seen from the bar room: %d of %d standing places (%.0f%%), seated %d (%.0f%%); looking up %.0f-%.0f deg" % (
        n, len(pts), 100.0 * n / max(1, len(pts)), ns, 100.0 * ns / max(1, len(pts)), min(ang) if ang else 0, max(ang) if ang else 0))
    for lv in ("ground", "upper"):
        Rg, X, Z, m, B = reached[lv]
        for name, pts in plan["routes"].get(lv, []):
            level = plan[lv]
            raised = [r for kind, r, label, solid in level.get("things", []) if kind in ("stage", "stair")] + [r for r, *_ in level.get("stairs", [])]
            bad = [(x, z) for (x, z) in pts if 0.1 < x < 12.7 and 0.1 < z < D and not any(r[0] - 0.05 <= x <= r[2] + 0.05 and r[1] - 0.05 <= z <= r[3] + 0.05 for r in raised)
                   and not Rg[int((x + m) / CELL), int((z + m) / CELL)]]
            out.append("  %-7s route: %-55s %s" % (lv, name, "every stop reachable" if not bad else "NOT reachable: %s" % bad))
    return out, reached


class Sheet:
    def __init__(self, D, title):
        self.D = D
        self.pw = int((W + 4.5) * PX)
        self.ph = int((D + 6) * PX)
        self.img = Image.new("RGB", (self.pw * 2 + 40, self.ph + 360), (255, 255, 255))
        self.dr = ImageDraw.Draw(self.img)
        self.dr.text((16, 12), title, fill=(0, 0, 0), font=BIG)

    def P(self, k, x, z):
        return 20 + k * self.pw + int(2.2 * PX) + (W - x) * PX, 60 + int((self.D + 3.2) * PX) - z * PX

    def rect(self, k, r, fill=None, outline=None, width=1):
        a, b = self.P(k, r[2], r[3]), self.P(k, r[0], r[1])
        self.dr.rectangle([a[0], a[1], b[0], b[1]], fill=fill, outline=outline, width=width)

    def line(self, k, pts, fill, width):
        self.dr.line([self.P(k, x, z) for x, z in pts], fill=fill, width=width)

    def text(self, k, x, z, s, fill=(0, 0, 0), font=FONT):
        px, pz = self.P(k, x, z)
        bb = self.dr.textbbox((0, 0), s, font=font)
        self.dr.text((px - (bb[2] - bb[0]) / 2, pz - (bb[3] - bb[1]) / 2), s, fill=fill, font=font)


def draw(plan, reached, lines):
    D = plan["D"]
    sh = Sheet(D, plan["title"])
    for k, lv in enumerate(("ground", "upper")):
        level = plan[lv]
        sh.text(k, W / 2, D + 2.4, "GROUND FLOOR" if lv == "ground" else "UPPER FLOOR (+3.96 m)", font=BIG)
        sh.rect(k, (0.0, 0.0, W, D), fill=(238, 230, 214))
        Rg, X, Z, m, B = reached[lv]
        img = sh.img.load()
        ii, jj = np.nonzero(Rg & (X > 0) & (X < W) & (Z > 0) & (Z < D))
        for i, j in zip(ii, jj):
            px, pz = sh.P(k, X[i, j], Z[i, j])
            for a in range(int(px - 1), int(px + 2)):
                for b in range(int(pz - 1), int(pz + 2)):
                    img[a, b] = (186, 224, 176)
        for r in level.get("voids", []):
            sh.rect(k, r, fill=KIND["void"], outline=(160, 160, 160))
            sh.text(k, (r[0] + r[2]) / 2, (r[1] + r[3]) / 2, "open to below", fill=(140, 140, 140))
        for name, r in level["rooms"]:
            sh.text(k, (r[0] + r[2]) / 2, r[3] - 0.45, name, fill=(80, 80, 80), font=BOLD)
        for kind, r, label, solid in level.get("things", []):
            if kind == "table":
                a, b = sh.P(k, r[2], r[3]), sh.P(k, r[0], r[1])
                sh.dr.ellipse([a[0], a[1], b[0], b[1]], fill=KIND["table"], outline=(20, 50, 30))
            else:
                sh.rect(k, r, fill=KIND.get(kind, KIND["thing"]), outline=(60, 45, 30))
            if label:
                sh.text(k, (r[0] + r[2]) / 2, (r[1] + r[3]) / 2, label, fill=(255, 255, 255) if kind in ("stage", "bar", "piano", "table") else (0, 0, 0))
        for r, label, way, to in level.get("stairs", []):
            sh.rect(k, r, fill=KIND["stair"], outline=(110, 90, 60), width=2)
            along_z = way in ("+z", "-z")
            for i in range(1, 10):
                if along_z:
                    zz = r[1] + (r[3] - r[1]) * i / 10
                    sh.line(k, [(r[0], zz), (r[2], zz)], (160, 140, 110), 1)
                else:
                    xx = r[0] + (r[2] - r[0]) * i / 10
                    sh.line(k, [(xx, r[1]), (xx, r[3])], (160, 140, 110), 1)
            cx, cz = (r[0] + r[2]) / 2, (r[1] + r[3]) / 2
            sh.text(k, cx, cz, label + (" UP" if way == "+z" or way == "-z" else ""), fill=(80, 50, 20), font=BOLD)
        for x0, z0, x1, z1 in level.get("rails", []):
            sh.line(k, [(x0, z0), (x1, z1)], (120, 70, 40), 4)
        for x0, z0, x1, z1 in level["walls"]:
            sh.line(k, [(x0, z0), (x1, z1)], (60, 40, 30), 5)
        for x0, z0, x1, z1 in level["doors"]:
            sh.line(k, [(x0, z0), (x1, z1)], (236, 150, 60), 6)
        for n, (name, pts) in enumerate(plan["routes"].get(lv, [])):
            col = ROUTE_COL[(n + (0 if lv == "ground" else 5)) % len(ROUTE_COL)]
            sh.line(k, pts, col, 3)
            px, pz = sh.P(k, *pts[-1])
            sh.dr.ellipse([px - 5, pz - 5, px + 5, pz + 5], fill=col)
        # sizes: the building's
        sh.text(k, W / 2, -1.3, "MAIN STREET", fill=(120, 120, 120), font=BOLD)
        sh.text(k, W + 1.2, D / 2, "SIDE ST", fill=(120, 120, 120), font=BOLD)
        sh.text(k, -1.1, D / 2, "YARD", fill=(120, 120, 120), font=BOLD)
        sh.line(k, [(0, -2.3), (5, -2.3)], (0, 0, 0), 2)
        sh.text(k, 2.5, -2.7, "5 m")
        sh.text(k, W / 2, D + 1.0, "%.1f x %.2f m (%d x %d ft)" % (W, D, round(W / FT), round(D / FT)), fill=(60, 60, 60), font=BOLD)
    # legend: routes and the checks
    y = 60 + int((D + 6.2) * PX)
    x = 20
    for k, lv in enumerate(("ground", "upper")):
        for n, (name, pts) in enumerate(plan["routes"].get(lv, [])):
            col = ROUTE_COL[(n + (0 if lv == "ground" else 5)) % len(ROUTE_COL)]
            sh.dr.line([(x, y + 7), (x + 30, y + 7)], fill=col, width=4)
            sh.dr.text((x + 36, y), name, fill=(0, 0, 0), font=FONT)
            y += 17
    for l in lines:
        sh.dr.text((20, y), l.strip(), fill=(40, 40, 40), font=FONT)
        y += 15
    sh.img = sh.img.crop((0, 0, sh.img.width, min(sh.img.height, y + 20)))
    sh.img.save(HERE / ("plan_%s.png" % plan["id"]))


def main():
    allout = []
    for f in PLANS:
        p = f()
        lines, reached = check(p)
        allout += ["== " + p["title"]] + lines + ["  kept: " + p["kept"], "  moved: " + p["moved"], ""]
        draw(p, reached, lines)
    (HERE / "plans.txt").write_text("\n".join(allout) + "\n")
    print("\n".join(allout))


if __name__ == "__main__":
    main()
