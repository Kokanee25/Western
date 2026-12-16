#!/usr/bin/env python3
"""Saloon B re-planned as A2 (#1917; Sean's pick on #1912, 2026-12-14; walk/README.md "Sean's pick: A2").

    python3 experiments/building_lab/saloon_b/replan_a2.py      # once: refuses a spec already re-planned
    python3 tools/props/saloon_b_dress.py                       # then: the props at their A2 places

Spec space: x from the yard (east) wall to the side street, z back from Main Street; a wall opening's `at` is
metres along its wall's line from the line's first point; a stair's `head` is its top's corner (it runs `width` along +x or +z from it) and `dir` the way you climb.

What it does (the plan: walk/plans.py plan_a2, walk/plan_A2.png):
- The stage comes down from the dance hall to the bar room's back wall (16 x 8 ft less the west girder's post,
  30 in high, its proscenium, curtain and the Baron's drop with it), its steps down into the room at the bar's
  end. The gaming room behind it is the change room: the arch walled, a stage entrance through the back wall at
  the stage's height with four steps up to it inside, a door from the stair hall (the acts in by the side
  street, never across the bar room).
- The open stair: 21 risers in the well under the gallery's rail, from mid-room up to the link (the man
  thrown down it lands among the tables); the link's rail opened at its head. No Law's table and its neighbour
  come in off the side windows for it.
- Upstairs: the wing goes (its wall, its room, its lamp); the office over the corner is the card room (the
  faro bank, the wheel and a table: the dress script), room 3 the owner's office, room 6 let again.
- The walk's fixes (walk/README.md's numbers): 1 the tables off the corner door, 2 the bar 0.2 m west (its
  aisle 0.93 m), 13 the rooms' doors into the rooms, 14 the card room's
  balcony door onto the balcony.
"""
from __future__ import annotations

import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
SPEC = os.path.join(ROOT, "config/buildings/saloon_b.json")

G = 0.95            # the ground floor's top
STAGE_H = 0.76
STAGE = [2.42, 10.86, 7.2, 13.3]   # x clear of the west girder's post at 7.31 (its east post 4.544 stands through it)


def wall(spec, wid):
    return next(w for w in spec["walls"] if w["id"] == wid)


def main():
    spec = json.load(open(SPEC))
    if spec["stage"].get("level") == "ground":
        raise SystemExit("saloon B is already A2 (its stage on the ground floor)")

    # --- the stage ---------------------------------------------------------------------------------------
    st = spec["stage"]
    st["_doc"] = ("#902, #1917 (Sean's pick A2 on #1912): the variety stage on the bar room's back wall, seen from the "
                  "whole room (the Bird Cage's and Schieffelin Hall's place for it: walk/period.md), 16 x 8 ft less the "
                  "west girder's post, 30 in high, built as a floor (legs, bearers, 2x8 joists at 16 in, boards), a boarded "
                  "skirt on its front and ends; four steps down into the room at the bar's end; the acts come on from the "
                  "change room behind it through the back wall (`bar_back`'s stage entrance, four steps up inside). A "
                  "proscenium of two posts and a header, a red draw curtain (DrawCurtain: open_curtain / close_curtain), "
                  "the Baron's painted drop on the back wall. Clear of the sawn girder's panel (z 6.71-10.06).")
    st["level"] = "ground"
    st["rect"] = STAGE
    st["skirt"] = ["front", "-x", "+x"]
    st["steps"] = [{"_doc": "down into the bar room past the bar's end, between it and the girder's post (4.544, 10.06); three steep risers so its foot stops short of Payday Night's panel (z 10.06)",
                    "id": "stage", "head": [3.0, STAGE[1]], "dir": "+z", "width": 1.0, "risers": 3, "going": 0.25},
                   {"_doc": "up from the change room's floor to the stage entrance in the back wall",
                    "id": "change", "head": [6.275, 13.47], "dir": "-z", "width": 0.85, "risers": 4, "going": 0.25}]
    st["backdrop"]["_doc"] = ("15 x 7.5 ft on the bar room's back wall behind the stage (x 3.45-6.15, clear of the stage "
                              "entrance at 6.25-7.15). `art`: Salt Creek as the Baron promises it (tools/textures/materials.json "
                              "drop_baron; Sean's yes on #960, painted for $0.10, People run 133)")

    # --- walls ---------------------------------------------------------------------------------------------
    bb = wall(spec, "bar_back")
    bb["_doc"] = ("The bar room's back wall (42 ft): the door behind the bar's end to the store room, the stage against it "
                  "(#1917) with its entrance from the change room at the stage's height, the door to the stair hall.")
    bb["openings"] = [o for o in bb["openings"] if o["type"] != "arch"]
    bb["openings"].insert(1, {"type": "arch", "at": 6.6, "width": 0.85, "height": 2.0, "sill": STAGE_H,
                              "_doc": "#1917: the stage entrance, from the change room's steps onto the stage's back"})
    hw = wall(spec, "hall_wall")
    hw["openings"].append({"type": "door", "at": 1.54, "width": 0.86, "height": 2.13, "hinge": "end",
                           "_doc": "#1917: the change room's own door from the stair hall: the acts in by the side street's door"})
    spec["walls"] = [w for w in spec["walls"] if w["id"] != "wing"]
    db = wall(spec, "dance_back")
    db["_doc"] = ("the dance hall's back wall: its two doors to the upper hall (x 1.68, the old wing's, and 6.7); the "
                  "bandstand's corner against it (#1917: the stage went down to the bar room)")
    for o in db["openings"]:
        o.pop("_doc", None)
        o.pop("_hinge", None)
    rf = wall(spec, "rooms_front")
    rf["_doc"] = "the rooms' doors off the upper hall, their leaves into the rooms (#1917: out into the 5 ft 8 in hall they caught a man coming out)"
    for o in rf["openings"]:
        o["leaf"] = "outward"  # (a partition's "outward" is away from the building's middle: here into the rooms)
    yd = wall(spec, "yard")
    for o in yd["openings"]:
        if o.get("level") == "upper" and o["type"] == "door":
            o["leaf"] = "inward"
            o["_doc"] = "#1917: the landing's door opens into the hall (outward, onto a landing barely wider than it, it boxed in a man coming up the outside stair: ai_walk_a2.md 2)"
    fr = wall(spec, "front")
    for o in fr["openings"]:
        if o.get("level") == "upper" and abs(o["at"] - 11.58) < 0.01:
            o["leaf"] = "outward"
            o["_doc"] = "the card room's door onto the balcony, over the corner; #1917: its leaf out onto the balcony, clear of the side door's (walk/README 14)"

    # --- stairs --------------------------------------------------------------------------------------------
    hall = next(s for s in spec["stairs"] if s["id"] == "hall")
    hall["_doc"] = ("The stair hall's stair, up the side street's wall to the upper hall: 21 risers of 7.4 in, 10 in treads "
                    "(Hodgson 1884), 3 ft 3 in wide, its open side railed: the lodgers' and the acts' way up (#1917).")
    spec["stairs"].insert(1, {
        "_doc": "#1917: the open stair in the well, under the gallery's rail, from mid-room up to the link: the bar room's "
                "public way up (the gallery, the card room, the dance hall), in the room's sight (a man thrown down it lands "
                "among the tables). 21 risers of 7.4 in, 10 in treads, its open side railed; a pair of posts under its middle, as the hall stair has.",
        "id": "open", "head": [10.35, 12.19], "dir": "+z", "width": 1.0, "from": "ground", "to": "upper",
        "risers": 21, "going": 0.254, "rail": "-x", "posts": [[10.43, 9.5], [11.27, 9.5]], "look": "wood:int_oak", "stringer_look": "wood:int_timber"})
    # Its head lands on a beam at the well's back edge, as the hall stair's on its `stair_head`: from a post at the
    # stair's west side to the gallery's post (11.58, 12.19).
    spec["posts"]["free"].append([10.25, 12.19])
    spec["beams"].append({"_doc": "#1917: under the link's edge at the open stair's head: its stringers land on it",
                          "id": "open_head", "from": [10.25, 12.19], "to": [11.58, 12.19]})
    g = spec["galleries"]
    g["rails"] = [[[7.25, 5.6], [7.25, 12.25]], [[11.54, 5.6], [11.54, 12.25]], [[7.25, 12.25], [10.33, 12.25]]]
    g["_doc"] += " #1917: the link's rail open at the open stair's head (x 10.35-11.35)."

    # --- the cellar's trap: left as it was (#1917: lengthened past the girder at z 15.775, the game's player
    # stood up under the girder and stuck there, test_stairs_walk; at 15.75 he stoops under the floor's edge
    # and the girder together, #1733: the walker's bridge man doesn't stoop, the player does) -------------

    # --- rooms ---------------------------------------------------------------------------------------------
    rooms = []
    for r in spec["rooms"]:
        if r["id"] == "wing":
            continue
        if r["id"] == "bar_room":
            r["use"] = ("the bar down the yard wall (20 ft), the stage on the back wall (#1917), six card tables, the open "
                        "stair up the well under the gallery, the piano by the stair hall's door")
        elif r["id"] == "gaming_room":
            r["id"], r["use"] = "change_room", "the acts' and the band's: dressing, waiting to go on; the stage's entrance up four steps, its own door from the stair hall (#1917)"
        elif r["id"] == "stair_hall":
            r["use"] = "the side street's own door, the change room's door, the stair up to the rooms, the back door to the yard"
        elif r["id"] == "office":
            r["id"], r["use"] = "card_room", "the card room over the corner (#1917): the faro bank, the wheel, a table; off the gallery, doors onto both streets' balcony"
        elif r["id"] == "room_3":
            r["id"], r["use"] = "office", "the owner's office by the stair's head (#1917)"
        elif r["id"] == "room_6":
            r["use"] = "let by the night"
            r["_doc"] = "#1917: let again; the change room downstairs is the acts'"
        elif r["id"] == "dance_hall":
            r["use"] = "dancing on payday night, the band in its back corner (#1917: the stage is the bar room's now); open to the well along its west side"
        rooms.append(r)
    spec["rooms"] = rooms

    # --- lamps ---------------------------------------------------------------------------------------------
    rename = {"gaming_room": "change_room", "office": "card_room", "room_3": "office"}
    kit = []
    for lamp in spec["lamps"]["kit"]:
        if lamp["room"] == "wing":
            continue
        lamp["room"] = rename.get(lamp["room"], lamp["room"])
        if lamp["room"] == "bar_room" and lamp["wall"] == "bar_back" and abs(lamp["at"] - 3.8) < 0.01:
            lamp["at"] = 1.95
            lamp["_doc"] = "#1917: over the bar's end by the store room's door (the stage's drop is where it hung)"
        kit.append(lamp)
    spec["lamps"]["kit"] = kit

    # --- furniture (walk/README 1: the corner door's way in) -------------------------------------------------
    places = {(9.44, 7.3): ([8.2, 6.5], None), (9.54, 10.2): ([9.1, 10.55], None), (5.92, 3.0): ([6.0, 2.9], None),
              (5.92, 7.6): ([5.95, 5.9], None), (5.98, 10.0): ([5.55, 8.8], 0.0), (9.05, 3.6): ([10.4, 3.0], None)}
    for f in spec["furniture"]:
        old = tuple(f["at"])
        to, facing = places[old]
        f["at"] = to
        if facing is not None:
            f["facing"] = facing
        f.pop("_doc", None)
        if old == (9.05, 3.6):
            # (it crowded No Law's south chair and the corner door's way in: the bar room keeps five tables)
            f["level"] = "upper"
            f["_doc"] = "#1917: the card room's table (the old office over the corner), up from inside the corner door"
    spec["furniture"][0]["_doc"] = ("#1917: No Law's table off the side windows, its east chair's back 1.15 m clear of the open stair's "
                                    "newel (at 0.7 m you, carrying Earl out from where he fell between them, stuck on the newel and his "
                                    "broken chair: test_no_law_carry, PR #1930's CI)")

    # --- use points (the dress script sets the ones on its props) --------------------------------------------
    sy = G + STAGE_H
    moved = {
        "fiddler": [5.06, sy, 12.56], "band_2": [5.66, sy, 12.66], "band_3": [6.01, sy, 12.21], "stage_act": [4.81, sy, 11.56],
        "wing_wait": [7.5, G, 15.2], "gaming_watch": [11.0, 4.91, 2.2], "dressing": [9.02, G, 17.9],
    }
    for u in spec["use_points"]:
        if u["id"] in moved:
            u["at"] = moved[u["id"]]
        if u["id"] == "fiddler":
            u["_doc"] = "#1917: the band on the stage in the bar room, behind the curtain's line"
        if u["id"] == "wing_wait":
            u["facing"] = 0
            u["_doc"] = "#1917: the act waiting at the change room's steps (the wing went)"
        if u["id"] == "gaming_watch":
            u["_doc"] = "#1917: watching the card room's game"
        if u["id"] == "dressing":
            u["facing"] = 90
            u["prop"] = "dress_chair"
            u["_doc"] = "#1917: in the chair at the change room's dressing table"
    spec["use_points"].append({"id": "room_6_bed", "use": "sleep", "who": "lodger", "at": [1.48, 4.91, 20.82], "prop": "bed_6"})
    spec["use_points"] = [u for u in spec["use_points"] if u["id"] != "room_3_bed"]

    # --- the stage's own batch: its footlights down with it, the dressing table to the change room (#1917: z 17.9, 3 m
    # from the room's door, where E at the door offered its chair; clear of the kitchen door's swing to z 18.6) ---
    feet = [round(STAGE[0] + 0.45 + k * 0.6, 3) for k in range(8)]
    batch = [{"id": "foot_%d" % k, "kit": "footlight", "at": [x, STAGE_H, STAGE[1] + 0.12], "facing": 180, "light": 0.1,
              "energy": 0.55, "reach": 4.0, "shadows": False} for k, x in enumerate(feet)]
    batch += [
        {"id": "dress_table", "kit": "table", "fit": [1.0, 0.76, 0.55], "at": [9.67, 0.0, 17.9], "facing": -90,
         "use": "the change room's dressing table against the stair hall's wall (the mirror over it is the prop lab's)"},
        {"id": "dress_chair", "kit": "chair", "at": [9.02, 0.0, 17.9], "facing": 90},
        {"id": "dress_lamp", "kit": "oil_lamp", "on": "dress_table", "at": [9.75, 0.0, 17.55], "facing": 0, "light": 0.25}]
    spec["dressing"]["batches"]["stage"] = batch

    open(SPEC, "w").write(json.dumps(spec, indent="\t", ensure_ascii=False))
    print("saloon B re-planned as A2")


if __name__ == "__main__":
    main()
