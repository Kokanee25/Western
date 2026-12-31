class_name BuildingOpenings
extends RefCounted
## The builder's openings (#1379, split from spec_building.gd, moves only): a wall's openings, doors'
## leaves (one or a pair, inward or out), the corner entrance (saloon B, #848), and the line shack's
## doors: the barred door's brackets and the latched doors shut and opened (#1250).

const SpecBuilding := preload("res://src/structures/spec_building.gd")

## The building it works for: the builder, which holds the state.
var bu: SpecBuilding
## The corner's glazed leaves stand this far open (degrees from shut, #1528): laid back by the inside
## wall, not across the room. Hung this far in from the studs' face (a jamb's casing), clear of the boards.
const CORNER_OPEN := 160.0
const CORNER_JAMB := 0.045


func _init(building: SpecBuilding) -> void:
	bu = building


## A wall's openings as Rect2s (x along it, y up), and their specs alongside.
func _openings(w: Dictionary, level := "") -> Array:
	var out := []
	for o: Dictionary in w.get("openings", []):
		var lvl: String = o.get("level", w.get("level", "ground"))
		if level != "" and lvl != level:
			continue
		# (a cellar's openings from its flags' top, #1174)
		var y0 := (bu._lv[lvl] as float) + (0.08 if lvl == "cellar" else 0.0) + float(o.get("sill", 0.0))
		# A pointed window's opening runs on up to its apex (SashWindow.pointed_head; `height` is to the springing).
		var h := float(o.height) + (float(o.get("rise", 0.0)) if o.get("pointed", false) and o.type in ["window", "door"] else 0.0)
		out.append([Rect2(float(o.at) - float(o.width) * 0.5, y0, float(o.width), h), o, lvl])
	return out


## A door's leaf standing open at right angles to its wall, into the room (or out of it).
## A door's leaf, or its pair (`leaves: 2`, #1174: the undertaker's street doors and side door, each
## hung on its own jamb); `thick` a heavier leaf (the ice room's, two layers of planks).
func _leaves(wall: Dictionary, o: Rect2, so: Dictionary, d: float) -> void:
	var outward := String(so.get("leaf", "inward")) == "outward"
	var thick := float(so.get("thick", 0.04))
	if int(so.get("leaves", 1)) == 2:
		var half := o.size.x * 0.5
		_leaf(wall, Rect2(o.position, Vector2(half, o.size.y)), outward, d, false, thick, so)
		_leaf(wall, Rect2(o.position + Vector2(half, 0.0), Vector2(half, o.size.y)), outward, d, true, thick, so)
	else:
		_leaf(wall, o, outward, d, String(so.get("hinge", "start")) == "end", thick, so)


func _leaf(wall: Dictionary, o: Rect2, outward: bool, d: float, at_end := false, thick := 0.04, so := {}) -> void:
	var lw := o.size.x - 0.05
	var lh := o.size.y - 0.05
	var into := (wall.out as Vector3) * (1.0 if outward else -1.0)
	var along: Vector3 = wall.along
	# Hung on the opening's start jamb, or its end's (`hinge: "end"`, #902: the wing's leaf clear of its steps).
	var k := -1.0 if at_end else 1.0
	var hinge: Vector3 = wall.origin + along * ((o.end.x - 0.03) if at_end else (o.position.x + 0.03)) + (wall.out as Vector3) * (0.0 if outward else d)
	var c := hinge + into * (lw * 0.5 + 0.03) + along * (0.025 * k)
	c.y = o.position.y + 0.01 + lh * 0.5
	c += along * (thick - 0.04) * 0.5 * k
	var size := into.abs() * lw + Vector3.UP * lh + along.abs() * thick
	var lid := "%s/door_%d" % [wall.name, int(o.position.x * 100)]
	if bu.get_member(StringName(String(bu.structure_id) + "/" + lid)) != null:
		lid += "_up"  # (a pair over a pair whose leaves meet on the same line: the hotel's French doors, #1220)
	var leaf: StructureMember
	if batten(so) or plank_door(String(bu.spec.get("id", "")), String(wall.name)):
		# A plank door (#1882, BattenDoor): planks, battens, a Z brace and strap hinges, each its own
		# member, hung open at right angles as the slab was.
		leaf = BattenDoor.build(bu, lid, hinge + along * (0.025 * k), along * k, into, -(wall.out as Vector3), 0.03, lw,
				lh, o.position.y + 0.01, 90.0, {"planks": int(so.get("planks", 0)) if so.has("planks") else maxi(2, roundi(lw / BattenDoor.PLANK_W)),
				"battens": int(so.get("battens", 2)), "thick": maxf(thick, 0.04), "wood": String(so.get("wood", "weathered_pine"))})
	else:
		leaf = bu.add_member(lid, &"door", &"painted_rust", size, c)
	# Its use (#901): hands at the latch, the edge away from the hinge.
	if leaf:
		leaf.set_meta(&"use_role", 3.0)
		leaf.set_meta(&"latch", into)
		# Its swing (#1266, tests/test_building_doors.gd): the hinge's line and the way the leaf lies shut.
		leaf.set_meta(&"hinge", hinge + along * (0.025 * k))
		leaf.set_meta(&"shut", along * k)
		leaf.set_meta(&"leaf_h", lh)
		leaf.set_meta(&"leaf_y0", o.position.y + 0.01)
		leaf.set_meta(&"leaf_w", lw + 0.03)
		# Its wall (#1883, Doors: a partition's leaf is a room's door, a wall's a way in or out).
		leaf.set_meta(&"door_wall", String(wall.name))
		leaf.set_meta(&"into", -(wall.out as Vector3))  # (the building's inside, whichever way it swings)



static var _plank_doors := {}


## A door in `wall_id` of the building `spec_id` that config/doors.json's `plank_doors` says is planks.
static func plank_door(spec_id: String, wall_id: String) -> bool:
	if _plank_doors.is_empty():
		_plank_doors = (Doors.config().get("plank_doors", {"_": []}) as Dictionary).duplicate()
	return (_plank_doors.get(spec_id, []) as Array).has(wall_id)


## A plank door (`style: "batten"`, or one that `breaks: "planks"`): BattenDoor's, not a slab.
static func batten(so: Dictionary) -> bool:
	return String(so.get("style", "")) == "batten" or String(so.get("breaks", "")) == "planks"


# --- the corner entrance (saloon B, #848) -------------------------------------------------------------

## The diagonal wall's frame: its line from `corner.from` to `corner.to` (the studs' outer face),
## `along` it, `out` to the street corner, and the basis its members take (x along, z into the room).
func _corner_frame() -> Dictionary:
	var c: Dictionary = bu.spec.corner
	var a := Vector3(c.from[0], 0, c.from[1])
	var e := Vector3(c.to[0], 0, c.to[1])
	var along := (e - a).normalized()
	var out := Vector3(along.z, 0, -along.x)
	if out.dot(Vector3(bu.width, 0, 0) - a) < 0.0:
		out = -out
	return {"origin": a, "along": along, "out": out, "length": a.distance_to(e), "basis": Basis(along, Vector3.UP, along.cross(Vector3.UP))}


## A member of the diagonal wall: `s0..s1` along it, `y0..y1`, `d0..d1` out from its line.
func _diag(c: Dictionary, id: String, kind: StringName, wood: StringName, s0: float, s1: float, y0: float, y1: float, d0: float, d1: float) -> StructureMember:
	var along: Vector3 = c.along
	var out: Vector3 = c.out
	var b: Basis = c.basis
	# (the basis' z is `along x up`: into the room when that is -out)
	var center: Vector3 = (c.origin as Vector3) + along * ((s0 + s1) * 0.5) + Vector3.UP * ((y0 + y1) * 0.5) + out * ((d0 + d1) * 0.5)
	return bu.add_member(id, kind, wood, Vector3(s1 - s0, y1 - y0, d1 - d0), center, b)


## A corner cut off on the diagonal for the entrance (`corner`; the walls' `void` openings leave it
## open): one cast-iron column at the corner from the sill to the balcony's beam, a deep beam each
## way from it to the walls' studs under their headers (the upper floor runs on over the porch), and
## the diagonal wall: studs under a plate against the upper joists, glazed double doors standing
## open inward, a transom light over them, boarded both sides.
func _corner_entrance() -> void:
	var cs: Dictionary = bu.spec.corner
	var c := _corner_frame()
	var sill_top := float(bu._fr.foundation.top) + float(bu._fr.sill.section[1])
	var col: Dictionary = cs.column
	var cw := float(col.size)
	var bj := float(bu._fr.joist.section[1])
	var balcony_beam := 0.25
	for b: Dictionary in bu.spec.get("balconies", []):
		balcony_beam = float((b.beam as Array)[1])
		break
	var col_top := (bu._lv.upper as float) - float(bu._fr.floor_board.thick) - bj - balcony_beam
	bu.band = 0
	var column := bu.add_member("corner/column", &"post", StringName(col.get("wood", "iron")), Vector3(cw, col_top - sill_top, cw),
			Vector3(col.at[0], (col_top + sill_top) * 0.5, col.at[1]))
	column.set_meta(&"corner_column", true)
	# The beams under the two walls' headers over the cut (their voids), column to king studs.
	bu.band = 1
	var bm: Array = cs.beam
	for w: Dictionary in bu.spec.walls:
		if w.get("partition", false):
			continue
		for o: Dictionary in w.get("openings", []):
			if o.type != "void":
				continue
			var wall: Dictionary = bu.walls[w.id].dict
			var top := bu.floor_top + float(o.height)
			var s0 := float(o.at) - float(o.width) * 0.5
			var s1 := float(o.at) + float(o.width) * 0.5
			# Clear of the column's own square at the wall's corner end.
			if s0 < 0.01:
				s0 = cw
			if s1 > float(wall.length) - 0.01:
				s1 = float(wall.length) - cw
			bu._wall_member("corner/beam_%s" % w.id, &"header", &"framing", wall, s0, s1, top - float(bm[1]), top, -float(bm[0]), 0.0)
	# The diagonal wall, standing on the ground floor.
	bu.band = 2
	var L: float = c.length
	var foot := bu.floor_top
	var top := (bu._lv.upper_joist_bottom as float)
	var dw := float(cs.door.width)
	var dh := float(cs.door.height)
	var tr := float(cs.door.get("transom", 0.0))
	var d0 := (L - dw) * 0.5
	var d1 := (L + dw) * 0.5
	var head := foot + dh + tr
	_diag(c, "corner/plate", &"plate", &"framing", 0.0, L, top - FalseFrontBuilding.PLATE_H, top, -FalseFrontBuilding.STUD_D, 0.0)
	var k := 0
	for sx: Array in [[0.0, FalseFrontBuilding.STUD_W], [L - FalseFrontBuilding.STUD_W, L], [d0 - FalseFrontBuilding.STUD_W * 2.0, d0], [d1, d1 + FalseFrontBuilding.STUD_W * 2.0],
			[d0 * 0.5 - FalseFrontBuilding.STUD_W, d0 * 0.5], [(d1 + L) * 0.5, (d1 + L) * 0.5 + FalseFrontBuilding.STUD_W]]:
		_diag(c, "corner/stud/%d" % k, &"stud", &"framing", sx[0], sx[1], foot, top - FalseFrontBuilding.PLATE_H, -FalseFrontBuilding.STUD_D, 0.0)
		k += 1
	_diag(c, "corner/header", &"header", &"framing", d0, d1, head, head + FalseFrontBuilding.HEADER_H, -FalseFrontBuilding.STUD_D, 0.0)
	for i in 3:
		var sx := d0 + dw * (i + 1) / 4.0
		_diag(c, "corner/cripple/%d" % i, &"cripple", &"framing", sx - FalseFrontBuilding.STUD_W * 0.5, sx + FalseFrontBuilding.STUD_W * 0.5, head + FalseFrontBuilding.HEADER_H, top - FalseFrontBuilding.PLATE_H, -FalseFrontBuilding.STUD_D, 0.0)
	# Boarded outside and in: each side of the doors, and over them.
	var trim := StringName(bu.spec.materials.get("trim_outside", "dark_trim"))
	var n := 0
	for part: Array in [[0.0, d0, foot, top], [d1, L, foot, top], [d0, d1, head, top]]:
		var x := float(part[0])
		while x < float(part[1]) - 0.02:
			var x1 := minf(x + 0.25, float(part[1]))
			_diag(c, "corner/out/b%02d" % n, &"board", &"saloon_red", x, x1 - 0.004, float(part[2]) - 0.25, float(part[3]), 0.0, FalseFrontBuilding.BOARD_T)
			_diag(c, "corner/in/board/%02d" % n, &"board", &"framing", x, x1 - 0.004, float(part[2]), float(part[3]) - 0.02, -FalseFrontBuilding.STUD_D - 0.02, -FalseFrontBuilding.STUD_D)
			x = x1
			n += 1
	# The doorway cased (#2313, art's, Sean on #2311: the door): a lining on the frame's reveal each side and
	# under the header, a casing board each side on the siding's face, a head board over them and its drip cap,
	# in the trim's finish, as a joiner hangs a pair of doors. Each inside the opening's own 20 mm, so the way
	# through is as wide as the leaves.
	var case_t := 0.028
	var face := FalseFrontBuilding.BOARD_T
	for side in 2:
		var j0 := d0 if side == 0 else d1 - 0.02
		_diag(c, "corner/casing/lining%d" % side, &"trim", trim, j0, j0 + 0.02, foot, head - 0.02, -FalseFrontBuilding.STUD_D, face + case_t)
		var c0 := d0 - 0.115 if side == 0 else d1
		_diag(c, "corner/casing/jamb%d" % side, &"trim", trim, c0, c0 + 0.115, foot, head, face, face + case_t)
	_diag(c, "corner/casing/lining_head", &"trim", trim, d0, d1, head - 0.02, head, -FalseFrontBuilding.STUD_D, face + case_t)
	_diag(c, "corner/casing/head", &"trim", trim, d0 - 0.14, d1 + 0.14, head, head + 0.15, face, face + case_t + 0.006)
	_diag(c, "corner/casing/cap", &"trim", trim, d0 - 0.17, d1 + 0.17, head + 0.15, head + 0.185, face, face + 0.07)
	# The transom: its bar and its light.
	if tr > 0.0:
		_diag(c, "corner/transom_bar", &"trim", trim, d0, d1, foot + dh, foot + dh + 0.05, -FalseFrontBuilding.STUD_D, FalseFrontBuilding.BOARD_T)
		_diag(c, "corner/transom_glass", &"glass", &"glass", d0 + 0.01, d1 - 0.01, foot + dh + 0.05, head - 0.005, -0.055, -0.045)
	# The two leaves, each glazed over a panel, swung open into the room and laid back against the
	# inside wall beside their jambs (#1528: stood at right angles they were fins in the room, and a
	# man walking out from the bar's side, a prisoner led or the drunk, was caught in the pocket
	# behind one). `door.open` (degrees from shut, default CORNER_OPEN) where they stand; hung on the
	# jamb's face, clear of the inside boarding.
	var along: Vector3 = c.along
	var inward: Vector3 = -(c.out as Vector3)
	var lw := dw * 0.5 - 0.02
	var lh := dh - 0.02
	var open := deg_to_rad(float((bu.spec.corner.door as Dictionary).get("open", CORNER_OPEN)))
	for side in 2:
		var shut := along * (1.0 if side == 0 else -1.0)
		var u := (shut * cos(open) + inward * sin(open)).normalized()
		var lb := Basis(u, Vector3.UP, u.cross(Vector3.UP))
		var hinge: Vector3 = (c.origin as Vector3) + along * (d0 + 0.025 if side == 0 else d1 - 0.025) + inward * (FalseFrontBuilding.STUD_D + CORNER_JAMB)
		var mid := hinge + u * (lw * 0.5 + 0.02)
		var pre := "corner/leaf%d" % side
		var st := 0.11
		var panel := 0.95
		var pm := bu.add_member(pre + "/panel", &"trim", trim, Vector3(lw, panel, 0.045), mid + Vector3.UP * (foot + 0.01 + panel * 0.5), lb)
		if pm:
			# Its swing (#1266): the hinge's line, the way it lies shut, the way it opens, its height.
			pm.set_meta(&"hinge", hinge)
			pm.set_meta(&"shut", shut)
			pm.set_meta(&"latch", inward)
			pm.set_meta(&"open_deg", rad_to_deg(open))
			pm.set_meta(&"leaf_h", lh)
			pm.set_meta(&"leaf_y0", foot + 0.01)
			pm.set_meta(&"leaf_w", lw + 0.02)
		for e in 2:
			var off := u * ((lw - st) * 0.5) * (-1.0 if e == 0 else 1.0)
			bu.add_member("%s/stile%d" % [pre, e], &"trim", trim, Vector3(st, lh - panel - st, 0.045), mid + off + Vector3.UP * (foot + 0.01 + panel + (lh - panel - st) * 0.5), lb)
		bu.add_member(pre + "/rail", &"trim", trim, Vector3(lw, st, 0.045), mid + Vector3.UP * (foot + 0.01 + lh - st * 0.5), lb)
		bu.add_member(pre + "/glass", &"glass", &"glass", Vector3(lw - st * 2.0, lh - panel - st, 0.008), mid + Vector3.UP * (foot + 0.01 + panel + (lh - panel - st) * 0.5), lb)
	bu.band = 1


func _bar_brackets(wall: Dictionary, wall_id: String, o: Rect2, so: Dictionary) -> void:
	var bar: Dictionary = so.bar
	var y := o.position.y + float(bar.get("height", 1.05)) - 0.045  # the bar's underside
	if wall_id == "front":
		bu.door_rect = o
	bu._barred = {"wall": wall_id, "rect": o, "y": y, "planks": so.get("breaks", "") == "planks", "dict": wall,
			"hinge_end": String(so.get("hinge", "start")) == "end", "door": so}
	if not bar.get("brackets", false):
		return
	for k in 2:
		var x := o.position.x - 0.13 if k == 0 else o.end.x + 0.05
		bu._wall_member("%s/bar_bracket_%d" % [wall_id, k], &"trim", &"iron", wall, x, x + 0.08, y - 0.06, y, -FalseFrontBuilding.STUD_D - 0.09, -FalseFrontBuilding.STUD_D)


func latched_door(wall_id: String) -> Rect2:
	return (bu._latched[wall_id][1] as Rect2) if bu._latched.has(wall_id) else Rect2()


func leaf_shut(wall_id: String) -> bool:
	var m := bu.get_member(StringName("%s/%s/door_shut" % [bu.structure_id, wall_id]))
	return m != null and not m.broken


func shut_leaf(wall_id: String) -> void:
	if not bu._latched.has(wall_id) or leaf_shut(wall_id):
		return
	var e: Array = bu._latched[wall_id]
	var o: Rect2 = e[1]
	var open := bu.get_member(StringName("%s/%s/door_%d" % [bu.structure_id, wall_id, int(o.position.x * 100)]))
	if open != null and not open.broken and open.get_parent() == bu:
		for part in BattenDoor.parts(bu, open):
			bu.unbatch(part)
			bu.remove_built(part)
	bu.wait_analysis()
	var so: Dictionary = e[2]
	var outward := String(so.get("leaf", "inward")) == "outward"
	var d0 := 0.0 - 0.04 if outward else -FalseFrontBuilding.STUD_D
	var was := bu.band
	bu.band = 1
	var wall: Dictionary = e[0]
	if batten(so):
		# Its batten leaf shut in the opening (#1882), hung on the jamb its spec says.
		var along: Vector3 = wall.along
		var out: Vector3 = wall.out
		var at_end := String(so.get("hinge", "start")) == "end"
		var hinge: Vector3 = wall.origin + along * ((o.end.x - 0.01) if at_end else (o.position.x + 0.01)) + out * (d0 + 0.02)
		BattenDoor.build(bu, "%s/door_shut" % wall_id, hinge, -along if at_end else along, out if outward else -out, -out,
				0.0, o.size.x - 0.02, o.size.y - 0.02, o.position.y + 0.01, 0.0, {"battens": int(so.get("battens", 2))})
	else:
		var leaf := bu._wall_member("%s/door_shut" % wall_id, &"door", &"weathered_pine", wall, o.position.x + 0.01, o.end.x - 0.01,
				o.position.y + 0.01, o.end.y - 0.01, d0, d0 + 0.04)
		if leaf and String(so.get("breaks", "")) == "planks":
			leaf.set_meta(&"planks", maxi(2, roundi(o.size.x / 0.24)))
	bu.band = was
	bu.infer_supports()


func open_leaf(wall_id: String) -> void:
	if not leaf_shut(wall_id):
		return
	var e: Array = bu._latched[wall_id]
	var shut := bu.get_member(StringName("%s/%s/door_shut" % [bu.structure_id, wall_id]))
	bu.wait_analysis()
	for part in BattenDoor.parts(bu, shut):
		bu.unbatch(part)
		bu.remove_built(part)
	var was := bu.band
	bu.band = 1
	_leaves(e[0], e[1], e[2], -FalseFrontBuilding.STUD_D)
	bu.band = was
	bu.infer_supports()
