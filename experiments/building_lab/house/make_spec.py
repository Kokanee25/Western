#!/usr/bin/env python3
"""The first house in town (#2190): writes the three layouts' specs, experiments/building_lab/house/specs/house_{a,b,c}.json.

    python3 experiments/building_lab/house/make_spec.py

Re-run it whenever a number moves (never edit the JSON by hand). What each layout is, where its sizes come from
and what it costs: README.md here. The lot is the second 50 ft of valley.json's `houses_s` (x 87.24-102.48,
the south side of Main Street). Only the one Sean picks goes on to config/buildings/.

- **A, the upright**: gable to the street, two storeys, 20 x 30 ft, side hall, a kitchen lean-to behind.
- **B, the long front**: two rooms wide and one deep, two storeys, 28 x 19 ft, centre hall, the kitchen at the end.
  The builder's ridge runs front to back (local z), so it is built turned: local -x faces the street.
- **C, the cottage**: one storey and a loft, 24 x 28 ft, four rooms, no hall, a lean-to wash room behind.

Local axes (FORMAT.md, a south-side lot, facing 0): x east from the west front corner, z back from the front wall.
B: `facing` -90, so local x runs back from the street and local z runs WEST from the east end.
"""
import copy
import json
import os

FT = 0.3048
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "specs")
DOCTOR = json.load(open(os.path.join(ROOT, "config", "buildings", "doctor.json")))

LOT_X0, LOT_X1 = 87.24, 102.48   # the strip's second 50 ft lot
FRONT = 10.05                    # the town's front line, south side
SETBACK = 15 * FT                # the front yard behind the pickets
PLANE = (-0.8447, -0.00604, -0.032)   # the bake's ground over the lot: y at (LOT_X0, FRONT), dy/dx, dy/dz (within 2 mm)
G_TOP = 0.6                      # the floor 2 ft over the ground at the front wall
JOIST = 0.235                    # 2x10 dressed
BOARD = 0.022


def r(v):
	return round(v, 3)


def ground(x, z):
	return PLANE[0] + PLANE[1] * (x - LOT_X0) + PLANE[2] * (z - FRONT)


def frame(d, tall, attic=None):
	fr = copy.deepcopy(DOCTOR["frame"])
	fr["_doc"] = ("A balloon frame (Bell 1858; Woodward 1865), the doctor's timbers: 2x4 studs at 16 in, 2x10 joists on "
		"sills, ribbons and girders under the bearing partitions, common rafters 9/12.")
	fr["foundation"].update({"_doc": "rubble stone, 18 in, deep enough under the back, where the lot falls", "bottom": -1.0,
		"top": r(G_TOP - BOARD - JOIST - 0.15)})
	if tall:
		fr["stud"]["tall"] = {"section": [0.075, 0.1], "walls": tall, "_doc": "3x4 where a wall carries two floors and the roof"}
	fr["rafters"].update({"collar": [0.05, 0.14], "collar_every": 1, "collar_down": 0.35})
	fr["rafters"].pop("_doc", None)
	if attic:
		fr["attic_joist"] = attic
		fr["stacked"] = True   # windows over windows: what stands on a lower one's header goes a band up
	fr["truss"]["at"] = [0.0, d]
	return fr


# The attic's joists: the builder lays every upper floor before the upstairs partitions, so none can rest on one.
CLEAR_SPAN = {"section": [0.064, 0.286], "spacing": 0.406, "wood": "framing", "_doc": "3x12 wall to wall: nothing under them upstairs"}


LAP = {"siding": "lap", "wood": "painted_white", "exposure": 0.1}


def outer(id_, line, out, top, openings, levels, doc_="", lean=None):
	length = r(max(abs(line[1][0] - line[0][0]), abs(line[1][1] - line[0][1])))
	w = {"_doc": doc_, "id": id_, "line": line, "out": out, "top": top, "outside": dict(LAP), "ribbon": lean is None,
		"inside": [{"level": lv, "from": 0.1, "to": r(length - 0.1), "finish": f} for lv, f in levels], "openings": openings}
	if lean:
		w.update(lean)
	return w


def part(id_, line, openings, doc_="", level="ground", bearing=False, **kw):
	w = {"_doc": doc_, "id": id_, "line": line, "partition": True, "level": level, "bearing": bearing,
		"inside": [{"side": "-", "finish": "boards"}, {"side": "+", "finish": "boards"}], "openings": openings}
	w.update(kw)
	return w


def door(at, width=0.81, height=2.03, level=None, **kw):
	d = {"type": "door", "at": at, "width": width, "height": height}
	if level:
		d["level"] = level
	d.update(kw)
	return d


def win(at, level="ground", width=0.81, height=1.52, sill=0.75, lights=4, **kw):
	return dict({"type": "window", "level": level, "at": at, "width": width, "height": height, "sill": sill, "lights": lights}, **kw)


def lean_walls(w0, w1, z0, z1, high, low, back, ends):
	"""A lean-to's three walls: `back` its back wall's openings, `ends` (west's, east's)."""
	top = [r(high + 0.016), r(low - 0.014)]
	fl = [("ground", "boards")]
	made = [
		outer("lean_west", [[w0, z0], [w0, z1]], "-x", top, ends[0], fl, lean={"ribbon": False}),
		outer("lean_back", [[w0, z1], [w1, z1]], "+z", [r(low + 0.01), r(low + 0.01)], back, fl,
			lean={"ribbon": False, "plate": True, "boards": "under"}),
		outer("lean_east", [[w1, z0], [w1, z1]], "+x", top, ends[1], fl, lean={"ribbon": False}),
	]
	for w in made:   # boarded to the low side's plate: over it the studs and the roof's rafters show
		w["inside"][0]["to_y"] = r(low - 0.03)
	return made


def up(id_, use, x, y, z, look, who="wife", **kw):
	return dict({"id": id_, "use": use, "who": who, "at": [x, y, z], "look": look}, **kw)


def lamp(room, wall, at, level="ground", height=1.7, side=None, lit=(17, 22), **kw):
	e = {"room": room, "kit": "reflector_lamp", "wall": wall, "level": level, "at": at, "height": height, "energy": 0.9,
		"reach": 5.0, "lit": list(lit)}
	if side:
		e["side"] = side
	e.update(kw)
	return e


def materials(doors):
	m = copy.deepcopy(DOCTOR["materials"])
	m["wear"] = {"use": 0.4, "dings": 0.0, "_why": "two years in it, two people, kept by a careful wife"}
	m["_doc"] = "The doctor's painted grade: white clapboard, green trim, pale boards inside, oiled fir floors."
	f = m["finishes"]
	f["kitchen"] = {"want": {"entry": "painted_white_wide", "age": "few"}, "use": copy.deepcopy(f["inside"]["use"]),
		"_why": "the kitchen limewashed on wide plain boards, renewed each spring"}
	f["oak"] = {"use": {"entry": "fine_walnut_tg", "age": "few", "role": "wall"}, "_why": "the stair, varnished dark"}
	m["surfaces"] = [x for x in m["surfaces"] if x[0] not in ("stair/", "floor/attic/board", "back_porch/board", "back_porch/roof_board", "ladder/")]
	m["surfaces"] += [["stair/main", "oak"], ["gallery/", "oak"], ["stair/", "rough"], ["floor/rooms/board", "floor"],
		["floor/lean_to/board", "floor"], ["floor/attic/board", "rough"], ["lean_to/roof", "rough"], ["side_porch/", "rough"],
		["porch/", "rough"]] + [["%s/door_" % d, "trim"] for d in doors]
	at = next(i for i, x in enumerate(m["surfaces"]) if x[0] == "/in_ground/")
	m["surfaces"][at:at] = [["lean_west/in_ground", "kitchen"], ["lean_back/in_ground", "kitchen"], ["lean_east/in_ground", "kitchen"],
		["pantry/", "kitchen"]]
	m["stone"] = {"want": {"entry": "rubble_stone", "age": "few"}, "inside_age": "few", "dressed": True,
		"_why": "the footing's rubble; the chimneys plastered in the rooms, as the doctor's"}
	return m


def spec(id_, name, w, d, levels, at, facing, plane, back, **parts):
	s = {
		"_doc": ("%s (#2190). Written by experiments/building_lab/house/make_spec.py: edit that and re-run, never this file. "
			"A LAB LAYOUT: not placed in the valley." % name),
		"format": 1,
		"use": {"years": 2, "clean": 0.8, "smoking": 0.2, "damp": 0.2},
		"id": id_,
		"identity": {"owner": "a family's home (whose is Sean's pick on the sheet: the plan's identity)", "trade": "a home",
			"means": "comfortable: sawn lumber, painted, store fittings", "class": "common", "built": 1880, "now": 1882,
			"plan": "docs/briefs/buildings/first_house-plan.md"},
		"lot": {"_doc": "valley.json town.south 'houses_s', its second 50 ft (x %.2f-%.2f), set back 15 ft behind a picket "
			"fence; `ground.plane` the bake's ground in this spec's space" % (LOT_X0, LOT_X1), "valley_lot": "houses_s", "side": "south",
			"at": at, "facing": facing, "width": w, "depth": d, "yard": [0.0, 0.0, w, r(back)], "footprint_with_stair": [0.0, 0.0, w, r(back)],
			"ground": {"plane": plane}},
		"levels": levels, "ceilings": {"finish": "beaded", "rooms": "all"},
	}
	s.update(parts)
	s["inside_finish"] = copy.deepcopy(DOCTOR["inside_finish"])
	s["inside_finish"]["regions"] = [{"rect": [0.1, 0.1, r(w - 0.1), r(d - 0.1)], "y": [G_TOP - 0.05, levels["plate"]], "finish": "plaster_whitewash",
		"_why": "the chimneys' breasts in the rooms"}]
	s["light"] = {"bounce": {"rooms": False, "fill": True}, "fill": [0.62, 0.6, 0.57], "window_day": 9.0, "day_fill": 0.25}
	s["furniture"] = []
	s["fixtures"] = []
	s["sources"] = ["README.md in this folder: each size's source.", "USDA Wood Handbook (FPL-GTR-282), the spans by checks.gd's sizing."]
	path = os.path.join(OUT, id_ + ".json")
	with open(path, "w") as fh:
		json.dump(s, fh, indent=1, ensure_ascii=False)
		fh.write("\n")
	print("wrote %s: %.2f x %.2f m, plate %.2f, ridge %.2f" % (os.path.relpath(path, ROOT), w, back, levels["plate"], levels["plate"] + w / 2 * 0.75))


def two_storeys(clear, clear_up):
	upper = r(G_TOP + clear + JOIST + BOARD)
	return {"ground": {"top": G_TOP}, "upper": {"top": upper}, "plate": r(upper + clear_up), "false_front": 0.0, "roof_pitch": 36.87,
		"roof_tight": True}


def kit(id_, k, x, z, facing=0, y=0.0, **kw):
	return dict({"id": id_, "kit": k, "at": [x, y, z], "facing": facing}, **kw)


def dressing(props):
	return {"_doc": "a few of the kit's pieces so a room can be read; the real set list is the plan's", "batches": {"B1": props}, "waiting": []}


# ---------------------------------------------------------------- A: the upright
def house_a():
	w, d, lean = 6.1, 9.14, 3.05
	hx = 2.3                                # the hall's wall, bearing, over the girder
	lv = two_storeys(2.743, 2.4)
	lv.update({"roof_from": -0.35, "roof_to": r(d + 0.35)})
	u, plate = lv["upper"]["top"], lv["plate"]
	risers, going = 16, 0.235
	rise = (u - G_TOP) / risers
	head = 4.962                            # its well ends on a joist (0.145 + 0.406 k), which the stringers hang on
	foot = r(head - (risers - 1) * going)
	well0 = 1.85
	par, off, land, box = 4.611, 6.235, 6.235, 7.453    # partitions along the joists stand on a joist's line (0.145 + 0.406 k)
	high, low = 3.5, 2.75
	x0 = LOT_X0 + 2.4
	z0 = FRONT + SETBACK
	walls = [
		outer("front", [[0, 0], [w, 0]], "-z", "gable", [
			door(0.7, 0.86, 2.46, "ground", glazed=True, transom=0.36, leaf="inward"),
			win(4.2, width=0.91, height=1.68, sill=0.6), win(0.75, "upper", width=0.71, height=1.35, sill=0.7), win(4.2, "upper", height=1.35, sill=0.7)],
			[("ground", "boards"), ("upper", "boards")], "to Main Street: the door on the hall, the parlour's window, a window over each"),
		outer("back", [[0, d], [w, d]], "+z", "gable", [
			door(5.2, 0.81, 2.03, "ground", leaf="outward"), win(4.9, "upper", height=1.22, sill=0.85, width=0.76)],
			[("ground", "boards"), ("upper", "boards")], "the kitchen's door; the back chamber's window over the lean-to's roof"),
		outer("west", [[0, 0], [0, d]], "-x", "plate", [win(7.7, height=1.42, sill=0.85, width=0.76), win(3.2, "upper", width=0.71, height=1.22, sill=0.8), win(8.1, "upper", width=0.71, height=1.22, sill=0.8)],
			[("ground", "boards"), ("upper", "boards")]),
		outer("east", [[w, 0], [w, d]], "+x", "plate", [win(2.3), win(6.9), win(2.3, "upper", height=1.35, sill=0.7), win(7.5, "upper", height=1.35, sill=0.7)],
			[("ground", "boards"), ("upper", "boards")]),
		part("hall", [[hx, 0.1], [hx, r(d - 0.1)]], [door(0.62, 0.81, leaf="outward"), door(5.42, 0.81, leaf="outward")],
			"the hall's wall, bearing: the parlour's door by the street door, the dining room's past the stair", bearing=True),
		part("parlour_back", [[r(hx + 0.05), par], [r(w - 0.1), par]], [door(2.75, 0.91)], "between parlour and dining room"),
		part("stair_side", [[1.3, 3.3], [1.3, 4.99]], [], "the upper half of the stair boxed in, its stringer on these studs; a cupboard under it", gap=0.02),
		part("office_front", [[0.1, off], [r(hx - 0.05), off]], [door(0.6, 0.76, leaf="outward")], "the little back room's wall"),
		part("upper_hall", [[hx, 0.1], [hx, r(d - 0.1)]], [door(5.45, 0.76, leaf="outward"), door(6.75, 0.76, leaf="outward")], "over the hall's wall", level="upper", gap=0.02),
		part("chambers", [[0.1, box], [r(hx - 0.05), box]], [door(0.6, 0.76, leaf="outward")], "the landing's back wall, the sewing room behind it", level="upper", gap=0.02),
		part("chambers_e", [[r(hx + 0.05), land], [r(w - 0.1), land]], [], "between the bedroom and the spare room", level="upper", gap=0.02),
		part("pantry", [[1.769, r(d + 0.1)], [1.769, r(d + lean - 0.1)]], [door(1.9, 0.76, 1.98)], "the pantry's boards, short of the roof", gap=0.63),
	]
	walls += lean_walls(0.0, w, d, d + lean, high, low,
		[door(5.2, 0.86, 2.0, "ground", leaf="inward"), win(3.4, height=1.12, sill=0.85, width=0.81)],
		([win(1.7, height=0.71, sill=1.25, width=0.5, lights=2)], [win(1.6, height=1.12, sill=0.85, width=0.76)]))
	back_g = r((d + lean) * PLANE[2])
	k = d + 0.1
	spec("house_a", "The first house, layout A: the upright", w, d, lv, [r(x0), r(ground(x0, z0)), r(z0)], 0, [0.0, PLANE[1], PLANE[2]], d + lean,
		frame=frame(d, ["west", "east"], dict(CLEAR_SPAN, spacing=0.4)),   # (so the last line trims the kitchen chimney's hole)
		girders={"x": [hx]},
		floors=[
			{"id": "ground", "level": "ground", "rect": [0.1, 0.1, r(w - 0.1), r(d - 0.1)], "joists": "x", "look": "wood:int_floor"},
			{"id": "attic", "level": "upper", "joist": "attic_joist", "top": r(plate + 0.286 + BOARD), "rect": [0.02, 0.1, r(w - 0.02), r(d - 0.1)], "joists": "x",
				"_doc": "the attic's boards on the ceiling joists: the roof's tie"},
			{"id": "rooms", "level": "upper", "joist": "joist", "rect": [0.02, 0.1, r(w - 0.02), r(d - 0.1)], "joists": "x", "breaks": [hx],
				"openings": [{"id": "well", "rect": [1.33, well0, 2.25, r(head + 0.03)]}], "look": "wood:int_floor"}],
		walls=walls,
		stairs=[
			{"_doc": "%d risers of %.0f mm, 9 1/4 in treads, up along the hall's wall from by the street door" % (risers, rise * 1000), "id": "main",
				"head": [1.35, head], "dir": "+z", "width": 0.9, "from": "ground", "to": "upper", "risers": risers, "going": going, "rail": "-x",
				"look": "wood:int_oak", "stringer_look": "wood:int_timber"},
			{"id": "back", "head": [4.7, r(d + lean)], "dir": "-z", "width": 1.0, "rail": "none", "from": r(back_g - 0.02), "to": "ground", "risers": 5,
				"going": 0.28, "wood": "weathered_pine", "ground_block": True}],
		galleries={"look": "wood:int_oak", "height": 0.9, "rails": [[[1.27, well0 - 0.06], [1.27, head]], [[1.27, well0 - 0.06], [2.25, well0 - 0.06]]]},
		porch={"depth": 1.8, "height": 3.0},
		chimneys={"wood": "stone", "list": [
			{"id": "parlour", "at": [3.75, 4.34], "size": 0.34, "over_ridge": 0.6, "_doc": "the parlour stove's; a drum warms the front chamber"},
			{"id": "kitchen", "at": [3.75, 8.7], "size": 0.34, "over_ridge": 0.6, "_doc": "the dining room's back wall: the range through the wall"}]},
		outbuildings=[{"id": "lean_to", "kind": "lean_to", "wall": "back", "rect": [0.0, d, w, r(d + lean)], "high": high, "low": low, "floor_look": "wood:int_floor"}],
		ceilings={"finish": "beaded", "levels": ["ground", "upper"], "rooms": ["hall", "parlour", "dining", "office", "upper_hall", "front_chamber", "back_chamber", "sewing"]},
		rooms=[
			{"id": "hall", "level": "ground", "rect": [0.1, 0.1, 2.25, 6.185], "use": "the front hall and the stair"},
			{"id": "parlour", "level": "ground", "rect": [2.35, 0.1, 6.0, 4.56], "use": "the parlour: callers, the stove, the lamp in the window"},
			{"id": "dining", "level": "ground", "rect": [2.35, 4.66, 6.0, 9.04], "use": "the dining and sitting room: where they live"},
			{"id": "office", "level": "ground", "rect": [0.1, 6.285, 2.25, 9.04], "use": "the little back room: his desk"},
			{"id": "kitchen", "level": "ground", "rect": [1.82, 9.24, 6.0, 12.09], "use": "the kitchen: the range, the table, the back door"},
			{"id": "pantry", "level": "ground", "rect": [0.1, 9.24, 1.72, 12.09], "use": "the pantry"},
			{"id": "upper_hall", "level": "upper", "rect": [0.1, 0.1, 2.25, 7.4], "use": "the landing, a chair at the window over the door"},
			{"id": "front_chamber", "level": "upper", "rect": [2.35, 0.1, 6.0, 6.185], "use": "their bedroom"},
			{"id": "back_chamber", "level": "upper", "rect": [2.35, 6.285, 6.0, 9.04], "use": "the spare chamber, kept for their son"},
			{"id": "sewing", "level": "upper", "rect": [0.1, 7.5, 2.25, 9.04], "use": "the little room over his desk: her sewing"}],
		use_points=[
			up("answer", "stand", 0.65, G_TOP, 1.4, [0.7, 0.0]), up("call", "talk", 3.1, G_TOP, 2.0, [5.0, 2.4], "anyone"),
			up("supper", "eat", 3.2, G_TOP, 6.9, [4.1, 6.8], "husband"), up("papers", "work", 1.3, G_TOP, 7.7, [0.4, 7.7], "husband"),
			up("cook", "work", 3.6, G_TOP, k + 1.35, [3.6, k]), up("shelves", "work", 0.9, G_TOP, 10.1, [0.2, 10.1]),
			up("window", "stand", 0.7, u, 1.0, [0.7, 0.0]), up("sew", "work", 1.2, u, 8.2, [0.1, 8.1]), up("dress", "stand", 3.2, u, 3.4, [4.5, 3.4]), up("spare", "stand", 3.4, u, 7.6, [4.6, 7.6])],
		lamps={"kit": [lamp("hall", "hall", 1.3, side="-"), lamp("dining", "hall", 7.4, side="+", shadows=True), lamp("kitchen", "pantry", 0.7, side="+", lit=(5, 7)),
			lamp("front_chamber", "upper_hall", 1.4, "upper", side="+", lit=(21, 22))]},
		dressing=dressing([
			kit("lace_f", "drapes_tied_narrow", 4.2, 0.13, 0), kit("settee", "settee", 5.6, 3.4, 270), kit("table_p", "table", 4.2, 0.95, 0),
			{"id": "lamp_p", "kit": "oil_lamp", "on": "table_p", "at": [4.2, 0.0, 0.95], "facing": 0, "light": 0.3, "energy": 1.2, "reach": 5.0, "lit": [17, 22]},
			kit("stove", "box_stove", 3.75, 3.6, 180), kit("table_d", "table", 4.1, 6.7, 90), kit("ch1", "chair", 4.1, 7.6, 180), kit("ch2", "chair", 4.1, 5.8, 0),
			kit("range", "cookstove", 3.7, 9.75, 0), kit("table_k", "table", 3.3, 11.6, 0), kit("bed", "iron_cot", 5.2, 3.2, 270, r(u - G_TOP)), kit("bed2", "iron_cot", 4.9, 7.6, 270, r(u - G_TOP)),
			kit("desk", "owner_desk", 0.5, 7.7, 90)]),
		materials=materials(["west", "east", "lean_back", "lean_east", "lean_west"]))
	assert foot > 1.25, foot


# ---------------------------------------------------------------- B: the long front (built turned: local -x is the street)
def house_b():
	w, d, lean = 5.79, 8.53, 3.05
	ha, hb = 3.2, 5.35                      # the hall's two walls, bearing, over the girders
	lv = two_storeys(2.743, 2.4)
	lv.update({"roof_from": -0.35, "roof_to": r(d + 0.35)})
	u, plate = lv["upper"]["top"], lv["plate"]
	risers, going = 16, 0.22
	head = 4.556                            # its well ends on a joist
	foot = r(head - (risers - 1) * going)
	well0 = r(foot + 0.56)
	high, low = 3.5, 2.75
	z_street = FRONT + SETBACK
	x_east = LOT_X1 - 1.83
	walls = [
		outer("front", [[0, 0], [w, 0]], "-z", "gable", [win(4.1), win(4.1, "upper", height=1.35, sill=0.7)],
			[("ground", "boards"), ("upper", "boards")], "the EAST end, up the street"),
		outer("back", [[0, d], [w, d]], "+z", "gable", [door(4.6, 0.81, 2.03, "ground", leaf="outward"), win(4.0, "upper", height=1.22, sill=0.85, width=0.76)],
			[("ground", "boards"), ("upper", "boards")], "the WEST end, the kitchen against it"),
		outer("west", [[0, 0], [0, d]], "-x", "plate", [
			win(1.65, width=0.91), door(4.76, 0.91, 2.46, "ground", glazed=True, transom=0.36, leaf="inward"), win(6.95, width=0.91),
			win(1.65, "upper", height=1.35, sill=0.7), win(4.76, "upper", height=1.35, sill=0.7), win(6.95, "upper", height=1.35, sill=0.7)],
			[("ground", "boards"), ("upper", "boards")], "THE STREET FRONT: the door in the middle, a window each side, three over"),
		outer("east", [[w, 0], [w, d]], "+x", "plate", [win(1.65), win(6.95), win(1.65, "upper", height=1.35, sill=0.7), win(6.95, "upper", height=1.35, sill=0.7)],
			[("ground", "boards"), ("upper", "boards")], "the back, to the garden"),
		part("hall_e", [[0.1, ha], [r(w - 0.1), ha]], [door(0.5, 0.76)], "the parlour's wall, bearing", bearing=True),
		part("hall_w", [[0.1, hb], [r(w - 0.1), hb]], [door(1.4, 0.81, leaf="outward")], "the dining room's wall, bearing", bearing=True),
		part("stair_side", [[2.4, 4.2], [4.7, 4.2]], [], "the upper half of the stair boxed in, its stringer on these studs; a cupboard under it", gap=0.02),
		part("upper_e", [[0.1, ha], [r(w - 0.1), ha]], [door(5.02, 0.76)], "over the parlour's wall", level="upper", gap=0.02),
		part("upper_w", [[0.1, hb], [r(w - 0.1), hb]], [door(2.6, 0.76, leaf="outward")], "over the dining room's wall", level="upper", gap=0.02),
	]
	walls += lean_walls(0.0, w, d, d + lean, high, low,
		[win(2.9, height=1.12, sill=0.85)],
		([win(1.5, height=1.12, sill=0.85)], [door(1.7, 0.86, 2.0, "ground", leaf="inward")]))
	z0 = z_street
	spec("house_b", "The first house, layout B: the long front", w, d, lv, [r(x_east), r(ground(x_east, z0)), r(z0)], -90, [0.0, PLANE[2], r(-PLANE[1])], d + lean,
		frame=frame(d, ["west", "east", "front", "back"], CLEAR_SPAN),
		girders={"z": [ha, hb]},
		floors=[
			{"id": "ground", "level": "ground", "rect": [0.1, 0.1, r(w - 0.1), r(d - 0.1)], "joists": "z", "look": "wood:int_floor",
				"blocking": [{"z": [r(hb - 0.07), r(hb + 0.07)], "sole": True}, {"z": [r(ha - 0.07), r(ha + 0.07)], "sole": True}]},
			{"id": "attic", "level": "upper", "joist": "attic_joist", "top": r(plate + 0.286 + BOARD), "rect": [0.02, 0.1, r(w - 0.02), r(d - 0.1)], "joists": "x"},
			{"id": "rooms", "level": "upper", "joist": "joist", "rect": [0.1, 0.02, r(w - 0.1), r(d - 0.02)], "joists": "z", "breaks": [ha, hb],
				"openings": [{"id": "well", "rect": [well0, r(ha + 0.05), r(head + 0.03), 4.17]}], "look": "wood:int_floor"}],
		walls=walls,
		stairs=[
			{"_doc": "%d risers up along the parlour's wall from by the street door" % risers, "id": "main", "head": [head, r(ha + 0.05)], "dir": "+x", "width": 0.9,
				"from": "ground", "to": "upper", "risers": risers, "going": going, "rail": "+z", "look": "wood:int_oak", "stringer_look": "wood:int_timber"},
			{"id": "porch", "head": [-1.8, 4.16], "dir": "+x", "width": 1.2, "rail": "none", "from": 0.04, "to": 0.56, "risers": 3, "going": 0.28, "wood": "weathered_pine",
				"ground_block": True},
			{"id": "kitchen", "head": [w, r(d + 1.2)], "dir": "-x", "width": 1.0, "rail": "none", "from": r(w * PLANE[2] - 0.02), "to": "ground", "risers": 4, "going": 0.28,
				"wood": "weathered_pine", "ground_block": True}],
		galleries={"look": "wood:int_oak", "height": 0.9, "rails": [[[well0 - 0.06, 4.23], [head, 4.23]], [[well0 - 0.06, ha + 0.05], [well0 - 0.06, 4.23]]]},
		side_porch={"rect": [-1.8, 3.0, 0.0, 6.5], "deck_top": 0.56, "roof_height": 2.45, "rise": 0.3, "posts": [[-1.75, 3.1], [-1.75, 6.4]]},
		chimneys={"wood": "stone", "list": [
			{"id": "parlour", "at": [2.4, 0.32], "size": 0.34, "over_ridge": 0.6}, {"id": "kitchen", "at": [2.4, 8.21], "size": 0.34, "over_ridge": 0.6}]},
		outbuildings=[{"id": "lean_to", "kind": "lean_to", "wall": "back", "rect": [0.0, d, w, r(d + lean)], "high": high, "low": low, "floor_look": "wood:int_floor"}],
		ceilings={"finish": "beaded", "levels": ["ground", "upper"], "rooms": ["hall", "parlour", "dining", "upper_hall", "east_chamber", "west_chamber"]},
		rooms=[
			{"id": "hall", "level": "ground", "rect": [0.1, 3.25, 5.69, 5.3], "use": "the centre hall and the stair"},
			{"id": "parlour", "level": "ground", "rect": [0.1, 0.1, 5.69, 3.15], "use": "the parlour, front to back"},
			{"id": "dining", "level": "ground", "rect": [0.1, 5.4, 5.69, 8.43], "use": "the dining and sitting room, his desk at the back window"},
			{"id": "kitchen", "level": "ground", "rect": [0.1, 8.63, 5.69, 11.48], "use": "the kitchen, on the end"},
			{"id": "upper_hall", "level": "upper", "rect": [0.1, 3.25, 5.69, 5.3], "use": "the upper hall, a window over the door"},
			{"id": "east_chamber", "level": "upper", "rect": [0.1, 0.1, 5.69, 3.15], "use": "their bedroom"},
			{"id": "west_chamber", "level": "upper", "rect": [0.1, 5.4, 5.69, 8.43], "use": "the spare chamber"}],
		use_points=[
			up("answer", "stand", 1.4, G_TOP, 4.75, [0.0, 4.75]), up("call", "talk", 1.7, G_TOP, 1.6, [3.4, 1.6], "anyone"),
			up("supper", "eat", 2.2, G_TOP, 6.0, [2.2, 6.9], "husband"), up("cook", "work", 2.4, G_TOP, 10.1, [2.4, 9.0]),
			up("landing", "stand", 1.0, u, 4.75, [0.0, 4.75]), up("dress", "stand", 2.6, u, 1.8, [4.4, 1.8]), up("spare", "stand", 2.6, u, 7.1, [4.4, 7.1])],
		lamps={"kit": [lamp("hall", "hall_w", 2.4, side="-"), lamp("dining", "hall_w", 3.6, side="+", shadows=True), lamp("kitchen", "lean_back", 1.7, lit=(5, 7)),
			lamp("east_chamber", "upper_e", 2.6, "upper", side="-", lit=(21, 22))]},
		dressing=dressing([
			kit("table_p", "table", 0.95, 1.65, 90), kit("settee", "settee", 4.9, 1.6, 270), kit("stove", "box_stove", 2.4, 1.05, 0),
			{"id": "lamp_p", "kit": "oil_lamp", "on": "table_p", "at": [0.95, 0.0, 1.65], "facing": 0, "light": 0.3, "energy": 1.2, "reach": 5.0, "lit": [17, 22]},
			kit("table_d", "table", 2.3, 6.95, 90), kit("range", "cookstove", 2.4, 9.15, 0), kit("table_k", "table", 4.4, 11.0, 0),
			kit("bed", "iron_cot", 4.6, 1.2, 270, r(u - G_TOP)), kit("bed2", "iron_cot", 4.6, 7.6, 270, r(u - G_TOP))]),
		materials=materials(["west", "east", "lean_back", "lean_east", "lean_west"]))
	assert foot > 1.15, foot


# ---------------------------------------------------------------- C: the cottage
def house_c():
	w, d, lean = 7.32, 8.53, 2.44
	hx = 3.95
	clear = 2.743
	lv = {"ground": {"top": G_TOP}, "upper": {"top": r(G_TOP + clear + JOIST + BOARD)}, "plate": r(G_TOP + clear), "false_front": 0.0, "roof_pitch": 36.87,
		"roof_tight": True, "roof_from": -0.35, "roof_to": r(d + 0.35)}
	u = lv["upper"]["top"]
	par, bed = 4.205, 4.205
	lw = 4.27
	high, low = 3.2, 2.7
	x0 = LOT_X0 + 2.4
	z0 = FRONT + SETBACK
	walls = [
		outer("front", [[0, 0], [w, 0]], "-z", "gable", [
			win(1.35, width=0.91), door(2.95, 0.86, 2.03, "ground", glazed=True, leaf="inward"), win(5.6), win(r(w / 2), "upper", width=0.71, height=1.12, sill=0.55)],
			[("ground", "boards"), ("upper", "rough")], "to Main Street: the door straight into the parlour"),
		outer("back", [[0, d], [w, d]], "+z", "gable", [door(1.2, 0.81, 2.03, "ground", leaf="outward"), win(5.6), win(r(w / 2), "upper", width=0.61, height=0.91, sill=0.7)],
			[("ground", "boards"), ("upper", "rough")]),
		outer("west", [[0, 0], [0, d]], "-x", "plate", [win(2.2), win(5.5)], [("ground", "boards")]),
		outer("east", [[w, 0], [w, d]], "+x", "plate", [win(2.2), win(6.4)], [("ground", "boards")]),
		part("middle", [[hx, 0.1], [hx, r(d - 0.1)]], [door(2.3, 0.76, leaf="outward"), door(6.3, 0.76, leaf="outward")], "the bearing wall down the middle", bearing=True),
		part("parlour_back", [[0.1, par], [r(hx - 0.05), par]], [door(1.2, 0.81)], "the parlour's back wall"),
		part("bed_wall", [[r(hx + 0.05), bed], [r(w - 0.1), bed]], [], "between the bedrooms"),
	]
	walls += lean_walls(0.0, lw, d, d + lean, high, low, [door(3.2, 0.86, 2.0, "ground", leaf="inward"), win(1.3, height=0.81, sill=1.1, lights=2)], ([], []))
	back_g = r((d + lean) * PLANE[2])
	spec("house_c", "The first house, layout C: the cottage", w, d, lv, [r(x0), r(ground(x0, z0)), r(z0)], 0, [0.0, PLANE[1], PLANE[2]], d + lean,
		frame=frame(d, None),
		girders={"x": [hx]},
		floors=[
			{"id": "ground", "level": "ground", "rect": [0.1, 0.1, r(w - 0.1), r(d - 0.1)], "joists": "x", "look": "wood:int_floor",
				"blocking": [{"z": [r(hx - 0.07), r(hx + 0.07)], "sole": True}]},
			{"id": "attic", "level": "upper", "rect": [0.02, 0.1, r(w - 0.02), r(d - 0.1)], "joists": "x", "breaks": [hx],
				"openings": [{"id": "scuttle", "rect": [0.9, 7.4, 1.6, 8.05]}]}],
		walls=walls,
		stairs=[{"id": "back", "head": [2.7, r(d + lean)], "dir": "-z", "width": 1.0, "rail": "none", "from": r(back_g - 0.02), "to": "ground", "risers": 5, "going": 0.28,
			"wood": "weathered_pine", "ground_block": True}],
		porch={"depth": 1.8, "height": 3.0},
		chimneys={"wood": "stone", "list": [{"id": "middle", "at": [3.3, 4.47], "size": 0.34, "over_ridge": 0.6, "_doc": "one stack: the range before it, the parlour stove through the wall"}]},
		outbuildings=[{"id": "lean_to", "kind": "lean_to", "wall": "back", "rect": [0.0, d, lw, r(d + lean)], "high": high, "low": low, "floor_look": "wood:int_floor"}],
		ceilings={"finish": "beaded", "rooms": ["parlour", "kitchen", "front_bed", "back_bed"]},
		rooms=[
			{"id": "parlour", "level": "ground", "rect": [0.1, 0.1, 3.9, 4.155], "use": "the front room"},
			{"id": "kitchen", "level": "ground", "rect": [0.1, 4.255, 3.9, 8.43], "use": "the kitchen, where they eat and live"},
			{"id": "front_bed", "level": "ground", "rect": [4.0, 0.1, 7.22, 4.155], "use": "their bedroom, off the parlour"},
			{"id": "back_bed", "level": "ground", "rect": [4.0, 4.255, 7.22, 8.43], "use": "the second bedroom, off the kitchen"},
			{"id": "wash", "level": "ground", "rect": [0.1, 8.63, 4.17, 10.87], "use": "the lean-to: pantry, wash tub, wood"}],
		use_points=[
			up("call", "talk", 1.6, G_TOP, 2.0, [3.0, 2.0], "anyone"), up("cook", "work", 2.4, G_TOP, 5.9, [2.4, 4.8]), up("dress", "stand", 5.0, G_TOP, 1.6, [6.0, 1.6]),
			up("spare", "stand", 5.0, G_TOP, 6.0, [6.0, 6.0]), up("wash", "work", 2.4, G_TOP, 9.7, [1.0, 9.7])],
		lamps={"kit": [lamp("kitchen", "middle", 5.3, side="-", shadows=True), lamp("front_bed", "middle", 1.6, side="+", lit=(21, 22))]},
		dressing=dressing([
			kit("table_p", "table", 1.3, 0.95, 0), kit("settee", "settee", 0.55, 2.6, 90), kit("stove", "box_stove", 3.0, 3.4, 180),
			{"id": "lamp_p", "kit": "oil_lamp", "on": "table_p", "at": [1.3, 0.0, 0.95], "facing": 0, "light": 0.3, "energy": 1.2, "reach": 5.0, "lit": [17, 22]},
			kit("range", "cookstove", 2.5, 4.7, 0), kit("table_k", "table", 1.3, 6.7, 90), kit("bed", "iron_cot", 6.5, 2.2, 270), kit("bed2", "iron_cot", 6.5, 7.4, 270)]),
		materials=materials(["west", "east", "lean_back", "lean_east", "lean_west"]))


if __name__ == "__main__":
	os.makedirs(OUT, exist_ok=True)
	house_a()
	house_b()
	house_c()
