#!/usr/bin/env python3
"""The barber's and bathhouse (lot 13, #2049): writes config/buildings/barber.json from its plan.

Re-run it whenever a number moves (never edit the JSON by hand):

    python3 experiments/building_lab/barber/make_spec.py

The plan is docs/briefs/buildings/barber-plan.md (tools/props/building_plans/barber.json, #2019): 20 x 40 ft,
the shop with two chairs, two 8 ft bath rooms, the heater room, his room upstairs. The plan's coordinates run
from the building's WEST front corner east (plan x) and back (z); this spec's, as FORMAT.md's on a north-side lot
facing south (facing 180), run from its EAST front corner WEST: local x = W - plan x, a plan facing f is
(360 - f) here. Side walls are named by what they face: `yard` (east, the side yard) and `alley` (west, the
doctor's alley).

What the spec settles that the plan left open (each in the README, "The spec against the plan"):
- **A storey and a half, not the doctor's loft.** On 20 ft a 9/12 roof gives 2.0 m at the ridge over a floor on
  the plates: no room for a man to live in nor a stair to land in. His room's floor is carried on a ribbon
  4 ft 6 in under the plates (the Railroad Saloon's knee walls, RECIPE "A storey with knee walls"): 4.2 m of
  its width stands over 1.9 m.
- **The stair**: a boxed stair along the shop's back wall, climbing west from beside the passage door, steep as
  a shop's back stair (8 in risers, 8 1/2 in treads), landing where the roof is high enough.
- **Bath 1's door** off the heater room (the plan's passage runs only past bath 2), its tub along the alley wall
  under the high window so the door has room; bath 2's off the passage, its tub along its back wall as planned.
- **The heater** against the heater room's back wall, not the bath rooms', so the way to bath 1 stays open.
- **The walk** stops at the building (the doctor's way, valley.json span), its steps at the shop's door, the side
  yard fenced to Main Street with a gate; the plan's boiler stays in the back (valley.json's `why` corrected).
- **The plan's new props** (ChatGPT's barber set, #2047, not merged): their spots kept in `dressing.waiting`,
  named, placed by nothing until the review brings them in.
"""
import copy
import json
import os

FT = 0.3048
IN = 0.0254
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
OUT = os.path.join(ROOT, "config", "buildings", "barber.json")
DOCTOR = os.path.join(ROOT, "config", "buildings", "doctor.json")


def r(v):
	return round(v, 3)


# ---------------------------------------------------------------- the box
W = 6.1                # 20 ft across the front (the plan's 6.1)
D = 12.19              # 40 ft front to back
LOT_X0 = 88.4          # the lot's west edge (valley.json barber x0), against the doctor's alley
AT_X = r(LOT_X0 + W + 0.025)   # the east front corner, the building's origin (the siding 25 mm past the frame: the alley keeps its 1.2 m, as the undertaker's 0.03)
FRONT_Z = -10.05       # the town's front line on the north side
GROUND_Y = -0.304      # the ground at the walk's street edge under its middle (x 91.45, z -7.6): ValleyTown's walk y
BACK_GROUND = 0.44     # the ground at the back wall over GROUND_Y (the probe: -0.245 at the front, +0.14 at the back)


def px(x):
	"""A plan x (from the west corner, east) in this spec's x (from the east corner, west)."""
	return r(W - x)


def pf(f):
	"""A plan facing in this spec's."""
	return (360 - f) % 360


# ---------------------------------------------------------------- the levels (local y, the walk's street edge at 0)
G_TOP = 1.0            # the walk's top (valley.json walk.h 1.0): the floor level with it
CLEAR = 11 * FT        # 3.353: the shop's 11 ft (the box stove's pipe, the hung lamp's chain clear of a man)
UJ = (2.5 * IN, 11.25 * IN)   # his room's joists: 3x12 dressed (2 1/2 x 11 1/4) at 16 in over the 19 ft 4 in clear span
BOARD = 0.022
U_TOP = r(G_TOP + CLEAR + UJ[1] + BOARD)
KNEE = 4.5 * FT        # 1.372: the knee walls from his floor to the plates
PLATE = r(U_TOP + KNEE)
PITCH = 0.75           # 9/12, the doctor's
RIDGE = r(PLATE + (W / 2) * PITCH)

# ---------------------------------------------------------------- the stair (the shop's back wall)
RISERS = 18
RISE = (U_TOP - G_TOP) / RISERS            # ~8 in
GOING = 0.216                              # 8 1/2 in (2R + G 0.62: Blondel's rule)
STAIR_W = 1.0
STAIR_Z = r(7.32 - STAIR_W)                # against the shop's back partition's face (7.32)
STAIR_HEAD_X = 5.0                        # its top: 1.0 m in from the alley wall's boards, under 2 m of roof
STAIR_FOOT_X = r(STAIR_HEAD_X - (RISERS - 1) * GOING)   # (Stair.build: risers - 1 treads)
# The well over it: from where a man's head would meet the ceiling's boards (2 m over a nosing) to the head.
WELL_X0 = r(STAIR_FOOT_X + (CLEAR - 0.02 - 2.1 - RISE) / RISE * GOING)

assert STAIR_FOOT_X > 1.25, STAIR_FOOT_X   # its stringers clear of the passage door (x 0.28-1.04)


def main():
	doc = json.load(open(DOCTOR))
	s = {}
	s["_doc"] = (
		"The barber's and bathhouse (lot 13; #2049 from the plan docs/briefs/buildings/barber-plan.md, #2019). Written by "
		"experiments/building_lab/barber/make_spec.py: edit that and re-run, never this file. Format 1 (FORMAT.md). "
		"A storey and a half on 20 x 40 ft: the shop (two chairs, the waiting chairs, the stove), two bath rooms and "
		"the passage behind it, the heater room across the back; his room over the shop under the roof, up a boxed "
		"stair along the shop's back wall. SPACE: on its lot the building faces south (facing 180), so x runs from "
		"its EAST corner (the side yard's) westward, z back (north) from the front wall's outer face; the plan's x "
		"runs the other way (make_spec.py px()). Side walls by what they face: 'yard' (east), 'alley' (west, the "
		"doctor's alley).")
	s["format"] = 1
	# The plan's use table room by room (shop 0.7/0.5/0.3/0.8, the baths 0.3/0.1/0.9/0.6, the heater room
	# 0.3/0.0/0.6/0.3 traffic/smoking/damp/clean): the game keeps one use a building (WearContext), so each by the
	# rooms' floor areas (the shop 43 m2, the baths 11, the heater room 13), the traffic the shop's (the floor's wear
	# follows the ways). Per-room use is a follow-up (README).
	s["use"] = {"years": 3, "clean": 0.7, "smoking": 0.35, "damp": 0.5, "_doc": "How dusty, smoky and damp it is "
		"(#1576, the material layers): the plan's use table weighted by the rooms' areas: swept after every customer, "
		"the men waiting smoke, the baths steam twice a week and the heater room has its coal; three years in use (built 1879)"}
	s["id"] = "barber"
	s["identity"] = {
		"owner": "the barber (Cassius Bell, 'Cash': the name and his sheet proposed, #1438): shaves and cuts the "
			"town, keeps the baths, lives in the room over his shop",
		"trade": "a barber's shop and bathhouse: a shave ten cents, a bath twenty-five, thirty-five both; hot water "
			"Saturdays from five; open 7 to 19 (config/day_one.json)",
		"means": "common: sawn lumber, painted, kept clean; the cheapest catalogue fittings (Kochs's No. 4 dressing "
			"cases, copper tubs in pine cases)",
		"age_and_repair": "three years: the buff paint chalking on the south front, the walk's boards worn at his "
			"door, the bath rooms' floors water-dark, soot round the heater's door",
		"clues": [
			"the pole at the walk's edge, its stripes faded on the sun side",
			"the regulars' mugs in their pigeon-holes, each with a name in gold",
			"a strop hanging from each chair",
			"wet towels drying in the heater room, coal dust at the back door",
			"the price card by the door: shave 10, bath 25",
		],
		"class": "common",
		"built": 1879,
		"now": 1882,
		"plan": "docs/briefs/buildings/barber-plan.md",
	}
	s["lot"] = {
		"_doc": ("valley.json town.north 'barber' (x 88.4-104.8, 16.4 m = 54 ft, depth 16): the building on the "
			"lot's west edge against the doctor's alley (alley_n7), its side yard (10.3 m) east to the undertaker's "
			"alley, as the doctor's side yard. The front wall's face on the town's front line (z -10.05). Its floor "
			"is its walk's top (walk.h 1.0, ValleyTown); `at`'s y the ground at the walk's street edge. No pad: the "
			"ground under it rises front to back (README's probe), the foundation deep enough under it."),
		"valley_lot": "barber",
		"side": "north",
		"at": [AT_X, GROUND_Y, FRONT_Z],
		"facing": 180,
		"width": W,
		"depth": D,
		"yard": [r(-(104.8 - AT_X)), 0.0, 0.0, 16.0],
		"footprint_with_stair": [r(-(104.8 - AT_X)), -0.3, W, 16.0],
		"walk_h": G_TOP,
		"yard_front": {
			"_doc": ("the walk ends at the building (valley.json barber walk.span); a picket fence on the front "
				"line with a gate 8 ft wide (the coal and the wood brought round to the back door), a board fence "
				"down the yard's east edge against the undertaker's alley"),
			"fence_z": 0.0,
			"gate": [-3.6, -1.16],
			"side_fence": {"_doc": "6 ft boards along the undertaker's alley, the front line to the lot's back",
				"x": r(-(104.8 - AT_X) + 0.1), "z": [0.0, 16.0], "h": 1.8},
		},
	}
	s["levels"] = {
		"_doc": ("A storey and a half: the floor at the walk's top; 11 ft to the shop's ceiling; his room's floor on "
			"3x12s on a ribbon let into the side walls' studs, 4 ft 6 in knee walls to the plates, a 9/12 roof of "
			"common rafters over it, gabled front and back (the ridge at %.2f). The doctor's pattern (a loft on the "
			"plates) leaves 2.0 m at the ridge on 20 ft: no room." % RIDGE),
		"ground": {"top": G_TOP},
		"upper": {"top": U_TOP, "_doc": "his room: 3x12 joists on the side walls' ribbons and 1 in boards"},
		"plate": PLATE,
		"false_front": 0.0,
		"roof_pitch": 36.87,
		"roof_tight": True,  # the boards butted: his room under them saw the sky between them (#867; the critic, r1)
		"roof_from": -0.35,
		"roof_to": r(D + 0.35),
	}
	fr = copy.deepcopy(doc["frame"])
	fr["_doc"] = ("A balloon frame (Bell 1858; Woodward 1865): studs from the sill to the plate, his room's joists "
		"on a 1x6 ribbon let into the side walls' studs (the Railroad Saloon's), the ground floor's joists on the "
		"sills and one girder down the middle on stone piers, a common-rafter roof on the plates. Dressed sizes; "
		"spans to checks.gd's sizing (the Wood Handbook's figures).")
	fr["foundation"] = {"_doc": "rubble stone in lime mortar, 18 in thick, 2 ft into the ground under the front "
		"(the ground rises behind)", "wood": "stone", "thick": 0.45, "bottom": -0.6,
		"top": r(G_TOP - BOARD - 0.235 - 0.15), "piece": 1.5}
	fr["upper_joist"] = {"_doc": ("his room's floor: 3x12 (dressed 2 1/2 x 11 1/4) at 16 in across the building, "
		"side wall to side wall (19 ft 4 in clear): a man's room, 40 lb/ft2, inside the Wood Handbook's L/360 for "
		"ponderosa pine; the shop below has no post"), "section": [r(UJ[0]), r(UJ[1])], "spacing": 0.406,
		"wood": "framing"}
	fr["stud"] = {"section": [0.05, 0.1], "spacing": 0.406, "wood": "framing",
		"tall": {"_doc": "the side walls' studs 2x6: they carry his floor's ribbon and the roof's thrust over the "
			"knee walls (the Railroad Saloon's)", "section": [0.05, 0.15], "walls": ["yard", "alley"]}}
	fr["ceiling_joist"] = {"_doc": "unused (his floor's joists are `upper_joist`; the rafters tie at the plates "
		"through collars)", "section": [0.05, 0.14], "spacing": 0.406, "wood": "framing", "lap": 0.6}
	fr["rafters"] = {"_doc": ("2x6 at 24 in, 9/12, birdsmouthed on the plates against a 1x8 ridge; a 2x6 collar on "
		"every pair 30% of the rise under the ridge (2.9 m over his floor) (the roof's tie over knee walls, as the Railroad Saloon's); 1x6 roof boards "
		"and shingles; 12 in eaves."), "rafter": [0.05, 0.14], "spacing": 0.61, "ridge": [0.025, 0.185],
		"collar": [0.05, 0.14], "collar_every": 1, "collar_down": 0.3, "eave": 0.3}
	fr["truss"]["at"] = [0.0, D]
	s["frame"] = fr
	s["girders"] = {"_doc": "one girder down the middle under the ground floor's joists (2.9 m spans each side), on "
		"stone piers at 6 ft", "x": [r(W / 2)]}
	s["floors"] = [
		{"_doc": "42 boards of 14 cm across, a centimetre short of each side wall's studs under the skirting (at "
			"the walls' faces the last was a 16 mm sliver that broke under a crowd)", "id": "ground", "level": "ground",
			"rect": [0.11, 0.1, r(W - 0.11), r(D - 0.1)], "joists": "x", "look": "wood:int_floor"},
		{"_doc": ("his room and the loft behind it, one floor over the whole building on frame.upper_joist across "
			"it, the side walls' ribbons under their ends; the stair's well cut out over the shop's back wall "
			"(its joists headed off either side)."), "id": "room", "level": "upper", "joist": "upper_joist",
			"rect": [0.02, 0.1, r(W - 0.02), r(D - 0.1)], "joists": "x",
			"openings": [{"id": "well", "rect": [WELL_X0, STAIR_Z, r(STAIR_HEAD_X + 0.03), 7.32]}],
			"look": "wood:int_floor"},
	]
	s["ceilings"] = {"_doc": "beaded 1x4 boards under his floor's joists in every ground-floor room",
		"finish": "beaded", "rooms": "all"}
	s["inside_finish"] = copy.deepcopy(doc["inside_finish"])
	s["inside_finish"]["regions"] = []

	lap = {"siding": "lap", "wood": "painted_white", "exposure": 0.1}

	def outer(id_, line, out, top, openings, ground=None, upper=None, doc_=""):
		w = {"_doc": doc_, "id": id_, "line": line, "out": out, "top": top, "outside": dict(lap),
			"inside": [], "openings": openings, "ribbon": id_ in ("yard", "alley")}
		length = r(max(abs(line[1][0] - line[0][0]), abs(line[1][1] - line[0][1])))
		# `ground`: [[from, to, finish], ...] a stretch a room (its ids `<wall>/in_ground`, `/s1`, `/s2`: the
		# surfaces give each room its finish); the whole wall in one by default.
		for a, b, fin in ground or [[0.1, r(length - 0.1), "boards"]]:
			w["inside"].append({"level": "ground", "from": a, "to": b, "finish": fin})
		w["inside"].extend(upper or [{"level": "upper", "from": 0.1, "to": r(length - 0.1), "finish": "boards"}])
		if not doc_:
			w.pop("_doc")
		return w

	walls = []
	walls.append(outer("front", [[0, 0], [W, 0]], "-z", "gable", [
		{"type": "door", "level": "ground", "at": 1.55, "width": 0.91, "height": 2.51, "glazed": True, "transom": 0.38,
			"_doc": "the street door, 3 ft by 7 ft, glazed above, a transom over it: east of the show window (the plan)"},
		{"type": "window", "level": "ground", "at": px(2.0), "width": 1.52, "height": 2.13, "sill": 0.6, "lights": 4,
			"_doc": "the show window over the chairs (the plan's front 2)"},
		{"type": "window", "level": "upper", "at": r(W / 2), "width": 0.91, "height": 1.22, "sill": 0.8, "lights": 4,
			"_doc": "his room's window over Main Street, in the gable (a man at it sees the street both ways)"},
	], ground=[[0.1, r(W - 0.1), "wainscot"]], doc_="The front, to Main Street: the gable, the street door (east) and the show window (west, over the chairs), his window upstairs; the sign across the gable over the walk's awning."))
	walls.append(outer("back", [[0, D], [W, D]], "+z", "gable", [
		{"type": "door", "level": "ground", "at": 0.7, "width": 0.86, "height": 2.03, "leaf": "inward",
			"_doc": "the back door, in line with the passage: coal and wood in, ash and wet towels out"},
		{"type": "window", "level": "ground", "at": px(2.0), "width": 0.91, "height": 1.22, "sill": 1.0, "lights": 4,
			"_doc": "the heater room's window (the plan's back 2)"},
		{"type": "window", "level": "upper", "at": r(W / 2), "width": 0.76, "height": 0.91, "sill": 0.8, "lights": 2,
			"_doc": "the loft's window over the back lot"},
	], ground=[[0.1, r(W - 0.1), "boards"]], upper=[{"level": "upper", "from": 0.1, "to": r(W - 0.1), "finish": "rough"}]))
	walls.append(outer("yard", [[0, 0], [0, D]], "-x", "plate", [
		{"type": "window", "level": "ground", "at": 3.5, "width": 0.91, "height": 1.42, "sill": 1.0, "lights": 4,
			"_doc": "the shop's side window over the waiting chairs (the plan's yard 3.5); its sill over the wainscot's "
				"cap (0.9 m: the hotel's bar window's way), the head where it was"},
	], ground=[[0.1, 7.37, "wainscot"], [7.37, 9.91, "boards"], [9.91, r(D - 0.1), "boards"]], upper=[{"level": "upper", "from": 0.1, "to": 7.37, "finish": "boards"},
		{"level": "upper", "from": 7.37, "to": r(D - 0.1), "finish": "rough"}]))
	walls.append(outer("alley", [[W, 0], [W, D]], "+x", "plate", [
		{"type": "window", "level": "ground", "at": 8.6, "width": 0.6, "height": 0.6, "sill": 1.6, "lights": 2,
			"_doc": "bath 1's high window over its tub (the plan's alley 8.6)"},
	], ground=[[0.1, 7.37, "wainscot"], [7.37, 9.91, "boards"], [9.91, r(D - 0.1), "boards"]], upper=[{"level": "upper", "from": 0.1, "to": 7.37, "finish": "boards"},
		{"level": "upper", "from": 7.37, "to": r(D - 0.1), "finish": "rough"}]))

	def part(id_, line, openings, doc_="", minus="boards", plus="boards"):
		w = {"id": id_, "line": line, "partition": True, "level": "ground", "bearing": False,
			"inside": [{"side": "-", "finish": minus}, {"side": "+", "finish": plus}], "openings": openings}
		if doc_:
			w["_doc"] = doc_
		return w

	walls.append(part("shop_back", [[0.1, 7.37], [r(W - 0.1), 7.37]], [
		{"type": "door", "at": 0.56, "width": 0.76, "height": 2.03,
			"_doc": "the passage door, beside the stair's foot"},
	], "the shop's back wall: the stair along it, the passage door at its east end", minus="wainscot"))
	walls.append({"id": "stair_box", "line": [[r(STAIR_FOOT_X + 0.1), r(STAIR_Z - 0.05)], [r(STAIR_HEAD_X + 0.05), r(STAIR_Z - 0.05)]],
		"partition": True, "level": "ground", "bearing": False,
		"inside": [{"side": "-", "finish": "wainscot"}, {"side": "+", "finish": "rough"}], "openings": [],
		"_doc": ("the stair's box: boards on studs along its open side, floor to his floor's joists, wainscoted as the "
			"shop's walls (its dado, cap and skirting the trim the critic's round 1 found missing), the outer "
			"stringer nailed to them (as the inner one to the shop's back wall); open at the foot, by the passage "
			"door (Hodgson's 'box stairs', a shop's and a cottage's)")})
	walls.append(part("passage_w", [[1.17, 7.42], [1.17, 9.86]], [
		{"type": "door", "at": 0.6, "width": 0.76, "height": 2.03, "transom": 0.3, "leaf": "outward",
			"_doc": ("bath 2's door off the passage, a transom over it (its only daylight: the plan); it opens into "
				"the bath room (into the 1 m passage its leaf shut the way)")},
	], "the passage's west wall, bath 2's door in it"))
	walls.append(part("baths", [[3.56, 7.42], [3.56, 9.86]], [], "between the two bath rooms: the town talks through it (Day 1)"))
	walls.append(part("heater_front", [[0.1, 9.91], [r(W - 0.1), 9.91]], [
		{"type": "door", "at": 0.56, "width": 0.76, "height": 2.03, "_doc": "from the passage into the heater room"},
		{"type": "door", "at": 4.1, "width": 0.76, "height": 2.03,
			"_doc": "bath 1's door, off the heater room (the plan's passage doesn't reach it)"},
	], "the bath rooms' back wall, the heater room behind it"))
	s["walls"] = walls

	s["stairs"] = [
		{"_doc": ("THE STAIR to his room: boxed along the shop's back wall, %d risers of %.0f mm (8 in), %.0f mm "
			"treads, 3 ft 3 in wide, climbing west from beside the passage door to the well, boxed in on the "
			"shop side (stair_box) (a shop's back stair, steep: Hodgson 1884's 'cottage stairs')." % (RISERS, RISE * 1000, GOING * 1000)),
			"id": "main", "head": [STAIR_HEAD_X, STAIR_Z], "dir": "+x", "width": STAIR_W, "from": "ground",
			"to": "upper", "risers": RISERS, "going": GOING, "rail": "none", "look": "wood:int_oak",
			"stringer_look": "wood:int_timber"},
	]
	s["front"] = {"_doc": "a gable front: the sign board across the gable under his window, clear over the walk's awning "
		"(2.8 m over the walk's top; lower, the awning hid it from the street): BARBER in white lead on a dark board (the sign-writer's letters, "
		"assets/textures/letters_barber.png)", "sign_text": "BARBER",
		"gable_sign": {"y": [r(G_TOP + 3.45), r(G_TOP + 4.05)], "width": 4.6}}
	s["rooms"] = [
		{"id": "shop", "level": "ground", "rect": [0.1, 0.1, r(W - 0.1), 7.32],
			"use": "the shop: two chairs facing their dressing cases on the west (alley) wall, the mug case and "
				"washstand beyond, the waiting chairs and bench on the east wall, the stove between; his stair along "
				"the back wall"},
		{"id": "bath_1", "level": "ground", "rect": [3.61, 7.42, r(W - 0.1), 9.86],
			"use": "the first bath room, on the alley: the tub along the alley wall under the high window, a chair and "
				"pegs; its door off the heater room"},
		{"id": "bath_2", "level": "ground", "rect": [1.22, 7.42, 3.51, 9.86],
			"use": "the second bath room, inside: no window, a transom over its door; the other tub the town talks "
				"from (Day 1)"},
		{"id": "passage", "level": "ground", "rect": [0.1, 7.42, 1.12, 9.86],
			"use": "from the shop to the heater room and the back door; bath 2's door off it"},
		{"id": "heater_room", "level": "ground", "rect": [0.1, 9.96, r(W - 0.1), r(D - 0.1)],
			"use": "the heater and its hot tank against the back wall (piped to each tub), the cold tank, coal, "
				"towels drying; the back door; bath 1's door"},
		{"id": "his_room", "level": "upper", "rect": [0.1, 0.1, r(W - 0.1), 7.32],
			"use": "(proposed, #1438) his room over the shop: his cot, washstand, trunk and the locked desk"},
		{"id": "loft", "level": "upper", "rect": [0.1, 7.32, r(W - 0.1), r(D - 0.1)],
			"use": "the loft over the baths: his spare towels and the shop's stores"},
	]
	U = G_TOP
	s["use_points"] = [
		{"id": "shave_1", "use": "work", "who": "barber", "at": [px(2.05), U, 1.8], "look": [px(1.35), 1.8],
			"_doc": "behind the first chair, his razor hand to the customer: the chair's spot from the plan (the "
				"chair itself waits on #2047); valley_folk.json `barber_chair`"},
		{"id": "shave_2", "use": "work", "who": "barber", "at": [px(2.05), U, 3.95], "look": [px(1.35), 3.95]},
		{"id": "wait_1", "prop": "wait_1", "use": "wait", "who": "anyone", "at": [0.5, U, 1.6], "look": [3.0, 1.6]},
		{"id": "wait_2", "prop": "wait_2", "use": "wait", "who": "anyone", "at": [0.5, U, 2.3], "look": [3.0, 2.3]},
		{"id": "wait_3", "prop": "wait_3", "use": "wait", "who": "anyone", "at": [0.5, U, 3.0], "look": [3.0, 3.0]},
		{"id": "wash", "use": "work", "who": "barber", "at": [px(1.0), U, WASH_Z], "look": [px(0.2), WASH_Z],
			"_doc": "before the washstand (#2060: the stand 0.65 m nearer the front than the plan's z 6.6, where the "
				"stair box's end left a man 0.4 m to stand in)"},
		{"id": "bath_1", "use": "bathe", "who": "anyone", "at": [4.3, U, 8.4], "look": [5.6, 8.4],
			"_doc": "beside bath 1's tub"},
		{"id": "bath_2", "use": "bathe", "who": "anyone", "at": [2.3, U, 8.5], "look": [2.3, 9.6],
			"_doc": "beside bath 2's tub (Peck's, Day 1)"},
		{"id": "passage", "use": "stand", "who": "barber", "at": [0.6, U, 8.9], "look": [0.6, 7.4],
			"_doc": "answering through bath 2's door"},
		{"id": "stoke", "use": "work", "who": "barber", "at": [2.9, U, 10.95], "look": [2.9, 11.8],
			"_doc": "before the heater's fire door (the heater #2047's)"},
		{"id": "his_desk", "prop": "desk_chair", "use": "work", "who": "barber", "at": [px(4.55), U_TOP, 1.1],
			"look": [px(5.4), 1.1]},
		{"id": "his_cot", "prop": "cot", "use": "sleep", "who": "barber", "at": [px(1.2), U_TOP, 4.9],
			"look": [px(0.6), 5.0]},
		{"id": "loft", "use": "stand", "who": "barber", "at": [r(W / 2), U_TOP, 10.0], "look": [r(W / 2), 11.5]},
	]

	# ------------------------------------------------------------ the lamps (the plan's "light, room by room")
	s["lamps"] = {
		"_doc": ("From the plan's light table (R5: a new building's lamps from its plan, the lighting audit's rules): "
			"kit lamps on the walls, a room each, lit by the clock; the shop's hung lamp over the chairs is a "
			"dressing entry (`light`, under his floor's joists). Shadows: two, never both in view (the rule's): the "
			"hung lamp over the chairs and the heater room's; the rest unshadowed. The plan's alley-wall lamps moved "
			"off the dressing cases' places (z 1.7 and 3.5 stood behind their mirrors) to between and beyond them; "
			"his room's off the 4 ft 6 in knee wall to the front gable beside his window."),
		"kit": [
			{"room": "shop", "kit": "reflector_lamp", "wall": "alley", "level": "ground", "at": 2.87, "height": 1.75,
				"energy": 1.0, "reach": 5.0, "lit": [17, 19], "_doc": "between the two dressing cases"},
			{"room": "shop", "kit": "reflector_lamp", "wall": "alley", "level": "ground", "at": 4.75, "height": 1.75,
				"energy": 1.0, "reach": 5.0, "lit": [17, 19], "_doc": "past the second case, by the mug case"},
			{"room": "bath_1", "kit": "reflector_lamp", "wall": "baths", "side": "+", "level": "ground", "at": 0.98,
				"height": 1.8, "energy": 0.8, "reach": 4.0, "lit": [17, 19]},
			{"room": "bath_2", "kit": "reflector_lamp", "wall": "baths", "side": "-", "level": "ground", "at": 0.98,
				"height": 1.8, "energy": 0.8, "reach": 4.0, "lit": [7, 19], "_doc": "no window: lit all the day"},
			{"room": "heater_room", "kit": "reflector_lamp", "wall": "back", "level": "ground", "at": 1.9,
				"height": 1.7, "energy": 0.9, "reach": 5.0, "lit": [17, 19],
				"_doc": "the plan's back 4.2: between the back door and the heater. Unshadowed (the plan's shadows): its "
				"six shadow passes put the street front over the render budget (4.41 ms at Sean's). Lit at dusk (the "
				"critic's round 1: burning in full sun by its window); the plan's 5 o'clock Saturdays want a second "
				"`lit` range (the lighting rig's R2)"},
			{"room": "his_room", "kit": "reflector_lamp", "wall": "front", "level": "upper", "at": 1.9, "height": 1.0,
				"energy": 0.8, "reach": 5.0, "lit": [19, 22], "_doc": "beside his window, over the desk"},
		],
	}
	s["light"] = {
		"bounce": {"rooms": False, "fill": True, "_doc": "B2 (#1611): each probe's fill from its own lamps' light"},
		"_doc": ("The doctor's light (#824, #829) for a shop 6 x 7 m: low fill, the windows and lamps giving the "
			"rooms their shape; the store's day numbers scaled to a small shop (the doctor's 7 left a deep room dark)."),
		"fill": [0.62, 0.6, 0.57],
		"window_day": 12.0,
		"day_fill": 0.25,
		"lamps": {"falloff": 2.0, "reach": 0.75, "energy": 2.6, "_doc": ("saloon B's standard (#1768, #2132's look audit: the critic's 'lit flat end to end'): every lamp falls off as the inverse square, reaching 0.75 of its range, at 2.6 times its energy so the pools under them stay as bright: pools with real dark between, not the walls lit end to end")},
	}

	m = copy.deepcopy(doc["materials"])
	m["wear"] = {"use": 0.7, "dings": 0.0, "_why": "#901 (dents off): every chin on Main Street through the shop, "
		"the baths twice a week"}
	m["_doc"] = ("The common grade, painted (the store's): pale buff clapboard, green trim, pale beaded boards "
		"inside, oiled fir floors; each surface's finish from the library by name (spec_building.gd finish()).")
	f = m["finishes"]
	f["exterior"] = {"want": {"entry": "painted_buff_drop", "age": "few"},
		"use": {"entry": "common_pine_lap", "age": "old", "role": "wall"},
		"_why": "buff paint on clapboard, three years on (the store's across the street; white the doctor's beside)"}
	f["trim"]["_why"] = "bottle-green trim, corner boards, sash and doors"
	f["inside"]["_why"] = "pale painted beaded boards, kept clean"
	f["floor"]["_why"] = "oiled fir, worn from the door to the chairs and to the passage; water-dark in the baths"
	f["oak"] = {"use": {"entry": "fine_walnut_tg", "age": "few", "role": "wall"}, "_why": "the stair's treads"}
	# Finishes by room (the critic's round 1, (2): every room the same cream boards). The library's passed entries.
	f["shop"] = {"want": {"entry": "painted_pale_tg_green", "age": "few"}, "use": copy.deepcopy(f["inside"]["use"]),
		"_why": "the shop over its dado: a pale grey-green, darker than his room's cream, the Kochs shops' 'tint'"}
	f["dado"] = {"use": {"entry": "fine_walnut_tg", "age": "few", "role": "wall"},
		"_why": "the shop's wainscot to chair height (0.9 m): pine grained and varnished dark as walnut, the common "
			"shop's way to the walnut of its fittings; boots and chair backs scuff it"}
	f["wash"] = {"want": {"entry": "painted_white_wide", "age": "few"}, "use": copy.deepcopy(f["inside"]["use"]),
		"_why": "the baths and the passage limewashed on wide plain boards (whitewash is what a wet room got, "
			"renewed each spring): the steam's"}
	f["bare"] = {"use": {"entry": "rough_pine_batten", "age": "few", "role": "wall"},
		"_why": "the heater room's boards left bare and sawn, coal-dusted: a back room nobody sees"}
	m["surfaces"] = [x for x in m["surfaces"] if x[0] not in ("floor/attic/board", "back_porch/board",
		"back_porch/roof_board", "ladder/")]
	m["surfaces"] += [["floor/room/board", "floor"], ["stair/main", "oak"], ["yard/door_", "trim"],
		["alley/door_", "trim"]]
	# Room by room (each wall's ground stretches and partitions' sides, `outer()`'s ids), before the general
	# '/in_ground/' and '/m/board/': the first that matches wins; the casings and skirting stay trim (above them).
	rooms = [["/wainscot", "dado"],
		["yard/in_ground/s1/", "wash"], ["yard/in_ground/s2/", "bare"],
		["alley/in_ground/s1/", "wash"], ["alley/in_ground/s2/", "bare"],
		["back/in_ground", "bare"], ["heater_front/p/", "bare"], ["heater_front/m/", "wash"],
		["shop_back/p/", "wash"], ["passage_w/", "wash"], ["baths/", "wash"],
		["shop_back/m/", "shop"], ["stair_box/m/", "shop"], ["front/in_ground", "shop"],
		["yard/in_ground/", "shop"], ["alley/in_ground/", "shop"]]
	at = next(i for i, x in enumerate(m["surfaces"]) if x[0] == "/in_ground/")
	m["surfaces"][at:at] = rooms
	m["surfaces"] = [x for x in m["surfaces"] if x != ["stair/", "rough"]] + [["stair/back", "rough"]]
	m.pop("chimney", None)
	m.pop("stone", None)
	m["stone"] = {"want": {"entry": "rubble_stone", "age": "few"}, "inside_age": "few",
		"_why": "the foundation's rubble (S1)"}
	s["materials"] = m

	s["stairs"].append({"_doc": "the back door's steps down to the back lot", "id": "back", "head": [0.12, D],
		"dir": "-z", "width": 1.16, "rail": "none", "from": BACK_GROUND, "to": "ground", "risers": 3, "going": 0.28,
		"wood": "weathered_pine", "ground_block": True})

	s["dressing"] = dressing()
	s["furniture"] = []
	s["fixtures"] = []
	s["sources"] = [
		"USDA Forest Products Laboratory, Wood Handbook (FPL-GTR-282, 2021), ch. 5 and 7: the game's timber figures "
		"and checks.gd's sizing of every span.",
		"G. E. Woodward, Woodward's National Architect (1869) and Country Homes (1865): the balloon frame, ribbons "
		"let into the studs carrying a half storey's joists.",
		"F. T. Hodgson, The Steel Square and its Uses / Stair-Building (1884): cottage and shop stairs, 8 in risers.",
		"The plan's: Theo. A. Kochs's catalogues (1884, 1888, 1893), Montgomery Ward 1878, Harper's Weekly 1879 "
		"(docs/briefs/buildings/barber-plan.md 'Sources').",
	]
	json.dump(s, open(OUT, "w"), indent=1, ensure_ascii=False)
	open(OUT, "a").write("\n")
	print("wrote %s: upper %.3f plate %.3f ridge %.3f; stair foot %.2f head %.2f, rise %.4f, well from %.2f" % (
		os.path.relpath(OUT, ROOT), U_TOP, PLATE, RIDGE, STAIR_FOOT_X, STAIR_HEAD_X, RISE, WELL_X0))


# ---------------------------------------------------------------- the dressing (the plan's set list)
def kit(id_, k, plan_xz, y, facing, use, **kw):
	e = {"id": id_, "kit": k, "at": [px(plan_xz[0]), y, plan_xz[1]], "facing": pf(facing), "use": use}
	e.update(kw)
	return e


def dressing():
	B = []   # the plan's kit props that stand on their own
	# The shop.
	for i, z in enumerate([1.6, 2.3, 3.0]):
		B.append(kit("wait_%d" % (i + 1), "chair", (5.6, z), 0.0, 270, "the waiting chairs on the east wall, facing "
			"into the shop (the plan's 90 put their backs to the room; people.json: Peck sits in one all morning)"))
	B.append(kit("bench", "wall_bench", (5.75, 5.3), 0.0, 270, "more waiting on a Saturday, along the east wall"))
	B.append(kit("stove", "box_stove", (4.2, 4.6), 0.0, 0, "heats the shop, a kettle on it for the first shave of a "
		"cold morning"))
	B.append({"id": "kettle", "kit": "tea_kettle", "on": "stove", "at": [px(4.2), 0.0, 4.5], "facing": 30,
		"use": "hot water on the stove"})
	for i, (x, z) in enumerate([(2.1, 1.3), (2.1, 3.45), (5.1, 3.4)]):
		B.append(kit("spittoon_%d" % (i + 1), "spittoon", (x, z), 0.0, 0, "by each chair and the waiting chairs"))
	B.append(kit("prices", "barber_prices", (5.94, 0.75), 1.45, 270, "his card on the east wall by the door: SHAVE 10c "
		"BATH 25c (#2047's; the kit's price_board is the undertaker's standing board)"))
	B.append(kit("clock", "barber_clock", (5.94, 4.1), 1.75, 270, "the time for the waiting men, on the east wall over "
		"the bench's end (the plan's back wall is the stair's): The Lark (#2047's, in the plan's wall_clock's place)"))
	for nid, k, z in [("print_1", "mountain_print", 1.6), ("print_2", "mule_print", 2.4), ("print_3", "railway_photo", 3.2)]:
		B.append(kit(nid, k, (5.94, z), 1.55, 270, "the waiting wall's pictures over the chairs (#2047's; the river "
			"bather is Sean's call: not hung)"))
	B.append(kit("pegs", "coat_pegs", (5.94, 5.9), 1.7, 270, "hats and coats while they're shaved"))
	B.append(kit("broom", "broom", (0.2, 10.2), 0.0, 15, "in the heater room against the alley wall (by the "
		"passage door it stood in the door's swing): fetched to sweep after every customer"))
	B.append(kit("towel_wash", "hand_towel", (0.15, 6.55), 1.25, 90, "hung by the washstand's spot (the stand is "
		"#2047's): on a nail in the alley wall's boards"))
	# Bath 1 (the tub along the alley wall: this spec's layout, README).
	B.append(kit("mat_1", "slat_mat", (1.0, 8.3), 0.0, 90, "the bath mat beside the tub", fit=[0.51, 0.05, 0.91]))
	B.append(kit("chair_b1", "chair", (2.2, 7.75), 0.0, 225, "clothes on it, in the corner by the shop's wall"))
	B.append(kit("pegs_b1", "coat_pegs", (2.48, 8.8), 1.7, 270, "on the bath rooms' partition: his clothes"))
	B.append(kit("pail_b1", "zinc_pail", (1.1, 9.55), 0.0, 0, "cold water to temper the bath, by the tub's foot"))
	B.append({"id": "towel_b1", "kit": "hand_towel", "cloth_over": "pegs_b1", "over": "peg4", "use": "the bath "
		"towel on the end peg, clear of his coat (the plan's 'towel on the pegs'; the critic's round 1, (3))"})
	# Bath 2.
	B.append(kit("mat_2", "slat_mat", (3.78, 8.9), 0.0, 0, "the bath mat before the tub", fit=[0.91, 0.05, 0.51]))
	B.append(kit("chair_b2", "chair", (2.95, 7.8), 0.0, 135, "clothes, in the corner by the shop's wall"))
	B.append(kit("pegs_b2", "coat_pegs", (2.6, 8.4), 1.7, 90, "on the bath rooms' partition"))
	B.append(kit("pail_b2", "zinc_pail", (4.7, 8.9), 0.0, 0, "cold water, by the tub's foot"))
	B.append({"id": "towel_b2", "kit": "hand_towel", "cloth_over": "pegs_b2", "over": "peg0", "use": "the bath "
		"towel on the pegs"})
	# The heater room.
	B.append({"id": "shelf", "kit": "linen_shelf", "at": [2.4, 1.25, 10.12], "facing": 0, "use": "towels drying "
		"and folded, on the bath rooms' wall between the two doors (the plan's east wall: in both doors' way), at "
		"hand height (the critic's round 1: at 1.6 m it was over a man's eyes and read as floating)"})
	B.append({"id": "linen_1", "kit": "linen_pile", "on": "shelf", "at": [2.1, 0.0, 10.12], "facing": 0,
		"use": "the folded towels"})
	B.append({"id": "linen_2", "kit": "linen_pile", "on": "shelf", "at": [2.7, 0.0, 10.12], "facing": 4,
		"use": "and more"})
	B.append(kit("fuel", "crate", (2.0, 11.7), 0.0, 0, "coal and kindling, under the window"))
	B.append(kit("pail_h1", "zinc_pail", (0.85, 10.35), 0.0, 0, "carrying water, by the cold tank's spot"))
	B.append(kit("pail_h2", "zinc_pail", (1.2, 10.3), 0.0, 20, "and its pair"))
	# His room (proposed: drop if Sean changes him, #1438).
	B.append(kit("cot", "iron_cot", (0.7, 4.9), U_OVER, 0, "his bed along the alley knee wall, clear of the stair's well"))
	B.append({"id": "pot", "kit": "chamber_pot", "at": [px(0.75), U_OVER, 5.3], "facing": 0, "use": "under the cot"})
	B.append(kit("his_wash", "washstand", (5.45, 6.7), U_OVER, 270, "his own wash against the yard knee wall"))
	B.append({"id": "basin", "kit": "wash_basin", "on": "his_wash", "at": [px(5.45), 0.0, 6.7], "facing": 0})
	B.append({"id": "pitcher", "kit": "wash_pitcher", "on": "basin", "at": [px(5.45), 0.0, 6.72], "facing": 200,
		"lift": 0.014})
	B.append(kit("desk", "owner_desk", (5.2, 1.1), U_OVER, 270, "the locked desk (proposed, people.json: the eleven "
		"men's notes), in the front corner by his window"))
	B.append(kit("desk_chair", "chair", (4.55, 1.1), U_OVER, 90, "at the desk"))
	B.append(kit("trunk", "travelling_trunk", (1.1, 1.0), U_OVER, 0, "what he brought from Denver"))
	B.append(kit("his_pegs", "hat_pegs", (5.98, 3.5), U_OVER + 1.15, 270, "his white jackets and coat, on the "
		"yard knee wall's top rail"))
	# The shop's hung lamp (the plan's ceiling lamp over the chairs): its foot 1.01 under its hook (RECIPE).
	B.append({"id": "hung_lamp", "kit": "hanging_lamp", "at": [px(2.0), r(CLEAR - 0.02 - 1.01), 2.9], "facing": 0,
		"light": 0.33, "shadows": True, "energy": 1.4, "reach": 7.0, "lit": [17, 19],
		"use": "over the chairs, hung from his floor's joists through the ceiling: the shop's one shadowed lamp"})
	# #2047's pieces that passed its review (merged 2026-12-18): the tubs, the heater and the cold tank. The pole
	# stands on the walk: config/valley_street.json's barber entry.
	B.append(kit("tub_1", "bath_tub", (0.42, 8.3), 0.0, 90, "bath 1's tub along the alley wall under the window (this spec's)"))
	B.append(kit("tub_2", "bath_tub", (3.78, 9.55), 0.0, 0, "bath 2's along its back wall (the plan's)"))
	B.append(kit("heater", "bath_heater", (3.2, 11.78), 0.0, 0, "against the back wall (this spec's: the plan's against the "
		"bath rooms' wall shut bath 1's door)"))
	B.append(kit("cold_tank", "cold_water_tank", (0.75, 11.4), 0.0, 0, "the water wagon fills it"))
	# #2047's pieces sent back to be fixed (the chairs, the cases, the mug case, the washstand): fixed in PR #2061 and
	# their look in PR #2067 (#2055's batch), in the kit now: placed (#2060). The footstool's brass top is #2077's.
	for nid, k, xz, f_, note in [
		("chair_1", "barber_chair", (1.35, 1.8), 270, "the first chair (A8: Harlan wakes in it)"),
		("chair_2", "barber_chair", (1.35, 3.95), 270, "the second chair"),
		("case_1", "dressing_case", (0.29, 1.8), 90, "the first chair's back-bar and mirror: razors, hone, bottles, "
			"towels and the till's drawer"),
		("case_2", "dressing_case", (0.29, 3.95), 90, "the second's"),
		("washstand", "barber_washstand", (0.36, WASH_Z), 90, "hot and cold for the shave (the plan's z 6.6: the "
			"stair box's end shut its man in; the towel by it is placed)"),
	]:
		B.append(kit(nid, k, xz, 0.0, f_, note))
	B.append(kit("mug_case", "mug_case", (0.19, MUG_Z), MUG_Y, 90, "the regulars' mugs, 16 of 20 holes, hung on its "
		"two nails on the alley wall by the washstand (its middle %.2f m up: the lab's, #2055)" % MUG_Y))
	B.extend(small_things())
	return {
		"_doc": ("#2049: the plan's set list (docs/briefs/buildings/barber-plan.md), the kit's props placed by the "
			"building's own build (SpecBuilding._dressing, PropDressing; [x, y over the ground floor, z] in this "
			"spec's space, `facing` (a prop faces +Z)). #2060: #2047's fixed pieces (the chairs, the cases, the mug "
			"case, the washstand) in B1 with what goes on them (razors, hone, strops, mugs, bottles); `waiting` is "
			"empty."),
		"batches": {"B1": B},
		"waiting": [],
	}


# ---------------------------------------------------------------- what goes on #2047's pieces
MARBLE = 0.8615        # the dressing cases' counter (slab_c's top over the floor)
SIDE_SLAB = 1.0785     # their raised side slabs (slab_l, slab_r)
MUG_Y = 1.4            # the mug case's origin over the floor (its middle; the lab's IN_BUILDING_MUG_Y)
MUG_Z = 5.2            # (the plan's 5.4, moved with the washstand)
WASH_Z = 5.95          # the washstand's middle (the plan's 6.6: before the stair box's end, #2060)


def small_things():
	"""The cases' marble (the plan: four razors, a hone, the bottles, mugs) and the mug case's holes: loose props
	at the marble's height (they settle on it), in this spec's x (the cases stand on the alley wall, x ~5.81)."""
	S = []
	cases = {"case_1": 1.8, "case_2": 3.95}
	# On each counter's front strip (x 5.62-5.84; the compartments behind at z +-0.435 of the case's middle).
	S.append({"id": "hone_1", "kit": "hone", "at": [5.68, r(MARBLE + 0.004), 1.55], "facing": 270,
		"use": "the first case's water hone"})
	S.append({"id": "razor_1", "kit": "razor", "at": [5.66, r(MARBLE + 0.01), 1.95], "facing": 280})
	S.append({"id": "razor_2", "kit": "razor", "at": [5.74, r(MARBLE + 0.01), 2.08], "facing": 255})
	S.append({"id": "mug_1", "kit": "shaving_mug", "at": [5.69, r(MARBLE + 0.004), 2.22], "facing": 300,
		"use": "the morning's two regulars' mugs out on the marble"})
	S.append({"id": "razor_3", "kit": "razor", "at": [5.76, r(MARBLE + 0.01), 4.1], "facing": 260})
	S.append({"id": "razor_4", "kit": "razor", "at": [5.67, r(MARBLE + 0.01), 3.72], "facing": 95})
	S.append({"id": "mug_2", "kit": "shaving_mug", "at": [5.70, r(MARBLE + 0.004), 3.55], "facing": 240})
	# The strop laid flat along the second counter's front (it can't hang from the chair yet: a loose prop; the
	# cloth strop is a follow-up): its foot at z 4.52, `roll` 90 lays its length along -z (facing 180).
	S.append({"id": "strop_1", "kit": "strop", "at": [5.66, r(MARBLE + 0.011), 4.52], "facing": 180, "roll": 90,
		"use": "the swing strop, put down on the marble between shaves"})
	# Bay rum and hair oil on the raised side slabs (two a case of the plan's four: the draws).
	for cid, z in cases.items():
		for j, dz in enumerate([-0.435, 0.435]):
			S.append({"id": "%s_bottle_%d" % (cid, j + 1), "kit": "medicine_bottle", "variant": (j + (2 if cid == "case_2" else 0)) % 4,
				"at": [5.9, r(SIDE_SLAB + 0.003), r(z + dz)], "facing": 270})
	# The mug case's 20 holes (4 across, 5 high; its floors from mug_case.json, the case facing the shop): 16 mugs.
	floors = [-0.508, -0.349, -0.19, -0.031, 0.128]
	across = [-0.207, -0.069, 0.069, 0.207]
	empty = {(1, 2), (2, 0), (3, 3), (4, 1)}
	n = 0
	for row, fy in enumerate(floors):
		for col, ax in enumerate(across):
			if (row, col) in empty:
				continue
			n += 1
			S.append({"id": "case_mug_%02d" % n, "kit": "shaving_mug", "at": [r(px(0.19) - 0.11), r(MUG_Y + fy + 0.003),
				r(MUG_Z + ax)], "facing": 270})
	return S


	return {
		"_doc": ("#2049: the plan's set list (docs/briefs/buildings/barber-plan.md), the kit's props placed by the "
			"building's own build (SpecBuilding._dressing, PropDressing; [x, y over the ground floor, z] in this "
			"spec's space, `facing` (a prop faces +Z)). `waiting`: the plan's new props #2047's review sent back to be "
			"fixed (the chairs, the cases, the mug case, the washstand) at their spots, read by nothing until they "
			"come into the kit; the next step moves each into a batch. Small things on them (razors, mugs, bottles, strops, hone, towels on the "
			"marble, the till) go with them."),
		"batches": {"B1": B},
		"waiting": waiting,
	}


U_OVER = r(U_TOP - G_TOP)
CLEAR_ = CLEAR

if __name__ == "__main__":
	main()
