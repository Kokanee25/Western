class_name BattenDoor
extends RefCounted
## A period board-and-batten door (#1882; the door part, docs/parts/structures.md "Doors"): vertical
## 1x10 planks side by side with a hairline between them, two or three 1x6 battens nailed across the
## inside face, a Z brace between them rising from the hinge side (it takes the leaf's weight in
## compression to the bottom hinge), two iron strap hinges across the outside face onto the jamb, and
## an iron pull at the latch side. Every piece is a member of its building, so each plank, batten and
## the brace can bend, split and come away on its own (DoorKick).
##
## Built in the leaf's own frame (u along it from the hinge's line, v up from its foot, n through
## it), then turned about the hinge to `deg` from shut, as BuildingOpenings hangs its leaves. The
## first plank (the hinge side) is the leaf's member as Doors knows it (the swing's metas, and
## `leaf_parts`: every member under its id is the leaf's); the rest hang on it (`hung_on`, linked by
## SpecBuilding.infer_supports: a door hangs on its hinges, not on what it touches).
##
## Sources for its make (no code): period carpentry manuals' ledged-and-braced door (Radford's
## "Practical Carpentry", 1907: 7/8" matched boards, ledges 6-7", the brace rising from the hinge
## side), and the strap hinge's T-strap reaching half the leaf's width.

const PLANK_W := 0.235  # a 1x10's face (m)
const PLANK_T := 0.022  # 7/8"
const BATTEN_W := 0.14  # a 1x6
const BRACE_W := 0.095  # a 1x4
const STRAP_W := 0.04
const STRAP_T := 0.005
const GAP := 0.003


## Build the leaf under `pre` (an id path: the first plank is `pre` itself, the rest `pre/...`) on `b`.
## `hinge` the hinge's line (structure space, any height), `shut` the way the leaf lies from it shut,
## `open` the way it swings, `inside` the building's inside (the battens' face). `u0` from the line to
## the leaf's hinge edge, `w` its width, `h` its height, `y0` its foot. `o`: planks, battens (2 or 3),
## wood, seed. Returns the first plank (null if the building refused it).
static func build(b: Structure, pre: String, hinge: Vector3, shut: Vector3, open: Vector3, inside: Vector3,
		u0: float, w: float, h: float, y0: float, deg: float, o := {}) -> StructureMember:
	shut = Vector3(shut.x, 0.0, shut.z).normalized()
	open = Vector3(open.x, 0.0, open.z).normalized()
	var thick := float(o.get("thick", 0.04))
	var wood := StringName(String(o.get("wood", "weathered_pine")))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(b.structure_id) + "/" + pre) ^ int(o.get("seed", 0))
	# n: through the leaf, toward the inside (where the battens are).
	var s_in := 1.0 if inside.dot(open) >= 0.0 else -1.0
	var nrm := open * s_in
	var turn := Basis(_axis(shut, open), deg_to_rad(deg))
	var hin := Vector3(hinge.x, 0.0, hinge.z)
	var plank_n := -(thick * 0.5 - PLANK_T * 0.5)  # the outer face's
	var batten_t := thick - PLANK_T
	var batten_n := thick * 0.5 - batten_t * 0.5
	# Its frame's basis (right-handed: x along the leaf, y up, z through it).
	var z := shut.cross(Vector3.UP)
	var zs := 1.0 if z.dot(nrm) >= 0.0 else -1.0
	var frame := Basis(shut, Vector3.UP, z)
	var place := func(u: float, v: float, n: float) -> Vector3:
		return hin + turn * (shut * u + nrm * n) + Vector3.UP * (y0 + v)
	var add := func(id: String, kind: StringName, wd: StringName, size: Vector3, at: Vector3, basis: Basis) -> StructureMember:
		return b.add_member(id, kind, wd, size, at, turn * basis)
	# The planks: their own widths (a board's as it came from the mill, a little this way or that).
	var n := int(o.get("planks", maxi(2, roundi(w / PLANK_W))))
	var widths: Array[float] = []
	var sum := 0.0
	for i in n:
		widths.append(rng.randf_range(0.85, 1.15))
		sum += widths[i]
	var first: StructureMember = null
	var u := u0
	for i in n:
		var pw := w * widths[i] / sum
		var id := pre if i == 0 else "%s/plank%d" % [pre, i]
		var m: StructureMember = add.call(id, &"door", wood, Vector3(pw - GAP, h, PLANK_T),
				place.call(u + pw * 0.5, h * 0.5, plank_n), frame)
		if m == null:
			return null
		m.set_meta(&"leaf_rung", 0 if i == 0 else 1)
		m.set_meta(&"door_part", &"plank")
		m.set_meta(&"leaf_span", Vector2(u, u + pw))
		if i == 0:
			first = m
		else:
			m.set_meta(&"hung_on", first.member_id)
		u += pw
	# The battens across the inside face, clear of the leaf's edges.
	var nb := int(o.get("battens", 2))
	var heights: Array[float] = [0.22, h - 0.22]
	if nb >= 3:
		heights = [0.22, h * 0.5, h - 0.22]
	for i in heights.size():
		var m: StructureMember = add.call("%s/batten%d" % [pre, i], &"door", wood, Vector3(w - 0.06, BATTEN_W, batten_t),
				place.call(u0 + w * 0.5, heights[i], batten_n), frame)
		if m:
			_part(m, first, &"batten", 1)
	# The Z brace: from the lower batten at the hinge side up to the upper one at the latch side.
	for i in heights.size() - 1:
		var a := Vector2(u0 + 0.06, heights[i] + BATTEN_W * 0.5)
		var e := Vector2(u0 + w - 0.06, heights[i + 1] - BATTEN_W * 0.5)
		var d := e - a
		var x := (shut * d.x + Vector3.UP * d.y).normalized()
		var y := z.cross(x).normalized()
		var mid := (a + e) * 0.5
		var m: StructureMember = add.call("%s/brace%d" % [pre, i], &"door", wood, Vector3(d.length(), BRACE_W, batten_t),
				place.call(mid.x, mid.y, batten_n), Basis(x, y, z))
		if m:
			_part(m, first, &"brace", 1)
	# The strap hinges over the outside face, from the jamb half across the leaf, at the battens.
	for i in 2:
		var hv: float = heights[0] if i == 0 else heights[heights.size() - 1]
		var reach := w * 0.55
		var m: StructureMember = add.call("%s/strap%d" % [pre, i], &"door", &"iron", Vector3(reach + 0.05, STRAP_W, STRAP_T),
				place.call(u0 + reach * 0.5 - 0.025, hv, plank_n - PLANK_T * 0.5 - STRAP_T * 0.5), frame)
		if m:
			_part(m, first, &"strap", 1)
	# The pull, a hand's width in from the latch edge.
	var pull: StructureMember = add.call("%s/pull" % pre, &"door", &"iron", Vector3(0.025, 0.16, 0.03),
			place.call(u0 + w - 0.09, 1.0, plank_n - PLANK_T * 0.5 - 0.015), frame)
	if pull:
		_part(pull, first, &"pull", 1)
	# Its swing (#1266, Doors): the hinge's line, the way it lies shut, the way it opens, its size.
	first.set_meta(&"hinge", hin + Vector3.UP * hinge.y)
	first.set_meta(&"shut", shut)
	first.set_meta(&"latch", open)
	first.set_meta(&"leaf_h", h)
	first.set_meta(&"leaf_y0", y0)
	first.set_meta(&"leaf_w", u0 + w)
	first.set_meta(&"posed_deg", deg)
	first.set_meta(&"leaf_parts", String(first.member_id) + "/")
	first.set_meta(&"batten_door", true)
	first.set_meta(&"use_role", 3.0)
	return first


static func _part(m: StructureMember, first: StructureMember, what: StringName, rung: int) -> void:
	m.set_meta(&"leaf_rung", rung)
	m.set_meta(&"door_part", what)
	m.set_meta(&"hung_on", first.member_id)


static func _axis(shut: Vector3, open: Vector3) -> Vector3:
	var a := shut.cross(open)
	return a.normalized() if a.length() > 0.01 else Vector3.UP


## The leaf's members under `first` (its `leaf_parts`), first first.
static func parts(b: Structure, first: StructureMember) -> Array[StructureMember]:
	var out: Array[StructureMember] = [first]
	var pre := String(first.get_meta(&"leaf_parts", ""))
	if pre == "":
		return out
	for m: StructureMember in b.get_members():
		if m != first and String(m.member_id).begins_with(pre):
			out.append(m)
	return out


## Link each hung part to what it hangs on (after the support graph is worked out from the boxes):
## the hinge plank on the jamb it touches (the nearest lower member to its hinge edge, if the boxes
## found none), the rest on the hinge plank.
static func hang(b: Structure) -> void:
	for m: StructureMember in b.get_members():
		if m.broken:
			continue
		if m.has_meta(&"leaf_parts") and m.supported_by.is_empty():
			_hang_first(b, m)
		if not m.has_meta(&"hung_on"):
			continue
		var on := b.get_member(StringName(m.get_meta(&"hung_on")))
		if on == null or on.broken or m.supported_by.has(on.member_id):
			continue
		m.supported_by.append(on.member_id)
		on.dependents.append(m.member_id)
		m.support_points[on.member_id] = m.position
		m.forget_analysis()


static func _hang_first(b: Structure, first: StructureMember) -> void:
	var box := first.structure_aabb().grow(0.06)
	var best: StructureMember = null
	var best_d := INF
	for o: StructureMember in b.get_members():
		if o == first or o.broken or o.has_meta(&"hung_on") or o.kind in [&"door", &"glass", &"trim"]:
			continue
		var ob := o.structure_aabb()
		if not box.intersects(ob):
			continue
		var d := ob.get_center().distance_to(first.position)
		if d < best_d:
			best = o
			best_d = d
	if best:
		first.supported_by.append(best.member_id)
		best.dependents.append(first.member_id)
		first.support_points[best.member_id] = first.position
