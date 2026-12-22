extends "res://src/structures/spec_building.gd"
## The bank's layouts (#2187), for the lab only: SpecBuilding's stone building with what the stone builder can't build
## yet. The layout Sean picks needs these in src/structures/stone.gd (README, "What the builder needs"); nothing here
## is the game's.
##
## Added: girders of each floor's own (`girders`), beams under a roof with posts, a brick vault's roof, a vault cellar's
## flags, an iron vault door with its day gate, stairs and partitions on an upper floor, the counter (stand-ins for the
## props), and a trial brick face (brick_trial.gdshader) on the walls whose `face` is "brick".

const BRICK := preload("res://experiments/building_lab/bank/brick_trial.gdshader")


func _floor(f: Dictionary, breaks: Array) -> void:
	var g: Array = f.get("girders", breaks)
	if f.level == "ground" and not g.is_empty():
		_floor_girders(f, g)
	var fl := f
	var slots := []
	for bm: Dictionary in (spec.bank as Dictionary).get("beams", []):
		for pz: float in bm.get("posts", []):
			if f.level == "ground":
				slots.append({"id": "post_%d" % int(pz * 100), "slot": true, "rect": [float(bm.a[0]) - 0.11, pz - 0.11, float(bm.a[0]) + 0.11, pz + 0.11]})
	if not slots.is_empty():
		fl = f.duplicate()
		fl.openings = (f.get("openings", []) as Array) + slots
	super(fl, g)


## Each floor's own girders on brick piers (stone.gd's `_girders` runs one list under every floor).
func _floor_girders(f: Dictionary, xs: Array) -> void:
	var was := band
	var g: Array = _fr.girder.section
	var pier := float(_fr.pier.size)
	var top := float(_lv.ground_joist_bottom)
	var r: Array = f.rect
	var z0 := float(r[1])
	var z1 := float(r[3])
	for gx: float in xs:
		band = 1
		add_member("girder/%s_%d" % [f.id, int(gx * 100)], &"sill", &"framing", Vector3(g[0], g[1], z1 - z0), Vector3(gx, top - float(g[1]) * 0.5, (z0 + z1) * 0.5))
		var n := maxi(1, floori((z1 - z0) / float(_fr.girder.pier_every)))
		band = 0
		for k in n:
			var z := z0 + (z1 - z0) * (k + 0.5) / n
			var foot := _ground_at(gx, z) - 0.6
			var pt := top - float(g[1])
			add_member("pier/%s_%d_%02d" % [f.id, int(gx * 100), k], &"sill", &"stone", Vector3(pier, pt - foot, pier), Vector3(gx, (pt + foot) * 0.5, z))
	band = was


func _ground_at(x: float, z: float) -> float:
	var p: Array = spec.lot.ground.plane
	return float(p[0]) + float(p[1]) * x + float(p[2]) * z


## A vault's opening gets iron, not a plank leaf.
func _leaf(wall: Dictionary, o: Rect2, outward: bool, d: float, at_end := false, thick := 0.04, so := {}) -> void:
	var w: Dictionary = (walls.get(String(wall.name), {}) as Dictionary).get("spec", {})
	for op: Dictionary in w.get("openings", []):
		if op.get("kind", "") == "vault":
			_vault_door(wall, o)
			return
	var was := band
	if o.position.y > float(_lv.upper) - 0.1:
		band = 4  # (upstairs its floor is band 3: a leaf in the stone's band would hang on nothing)
	super(wall, o, outward, d, at_end, thick, so)
	band = was


## The vault's outer door (Chubb 1875: half-inch plate, it opens out and stands flush when shut), standing open as by day,
## and the barred gate inside it, shut.
func _vault_door(wall: Dictionary, o: Rect2) -> void:
	var was := band
	band = 2
	var id := "%s/vault_door" % wall.name
	var frame := 0.07
	_wall_member(id + "/jamb_0", &"door", &"iron", wall, o.position.x, o.position.x + frame, o.position.y, o.end.y, -0.3, 0.02)
	_wall_member(id + "/jamb_1", &"door", &"iron", wall, o.end.x - frame, o.end.x, o.position.y, o.end.y, -0.3, 0.02)
	_wall_member(id + "/head", &"door", &"iron", wall, o.position.x + frame, o.end.x - frame, o.end.y - frame, o.end.y, -0.3, 0.02)
	# The leaf, turned out square on its hinges at the opening's start.
	var y0 := o.position.y + 0.01
	var y1 := o.end.y - frame
	_wall_member(id + "/leaf", &"door", &"iron", wall, o.position.x - 0.07, o.position.x - 0.01, y0, y1, 0.03, 0.03 + o.size.x - frame * 2.0)
	band = 3
	_wall_member(id + "/wheel", &"trim", &"painted_ochre", wall, o.position.x - 0.14, o.position.x - 0.075, y0 + 0.95, y0 + 1.13, 0.6, 0.78)
	band = 2
	# The day gate, shut: bars 0.11 m apart (its ids read as a leaf's bars to the checks: it opens).
	var n := 7
	for i in n:
		var x := o.position.x + frame + (o.size.x - frame * 2.0) * (i + 0.5) / n
		_wall_member("%s/day_leaf/bars_v%d" % [id, i], &"stud", &"iron", wall, x - 0.01, x + 0.01, y0, y1, -0.27, -0.25)
	for i in 3:
		_wall_member("%s/day_leaf/bars_h%d" % [id, i], &"plate", &"iron", wall, o.position.x + frame, o.end.x - frame, y0 + 0.1 + 0.85 * i, y0 + 0.15 + 0.85 * i, -0.25, -0.24)
	band = was


# --- what comes after the stone builder -----------------------------------------------------------

func _library_finishes() -> void:
	_extras()
	super()


func _extras() -> void:
	var bk: Dictionary = spec.bank
	band = 0
	if bk.has("cellar_flags"):
		var r: Array = bk.cellar_flags.rect
		_slabs("cellar/flag", r, float(bk.cellar_flags.top), float(bk.cellar_flags.top) + 0.08, 0.9, 0.9)
	band = 1
	if bk.has("vault_roof"):
		# The arch in strips across it, a member each (a charge takes the strips it reaches).
		var vr: Dictionary = bk.vault_roof
		var r: Array = vr.rect
		_slabs("vault_roof", r, float(vr.from), float(vr.from) + float(vr.thick), 99.0, 0.6)
	band = 2
	for bm: Dictionary in bk.get("beams", []):
		var a: Array = bm.a
		var e: Array = bm.b
		var bs: Array = _fr.beam.section
		var x := float(a[0])
		var top := float(bm.top)
		var cuts: Array[float] = [float(a[1])]
		for pz: float in bm.get("posts", []):
			cuts.append(pz)
			var foot := float(_lv.ground_joist_bottom)
			add_member("post/%s_%d" % [bm.id, int(pz * 100)], &"post", &"iron", Vector3(0.14, top - float(bs[1]) - foot, 0.14), Vector3(x, (top - float(bs[1]) + foot) * 0.5, pz))
		cuts.append(float(e[1]))
		for i in cuts.size() - 1:
			add_member("beam/%s_%d" % [bm.id, i], &"beam", &"framing", Vector3(bs[0], bs[1], cuts[i + 1] - cuts[i] - 0.004), Vector3(x, top - float(bs[1]) * 0.5, (cuts[i] + cuts[i + 1]) * 0.5))
	band = 2
	stairwork._stairs_inside()
	_partitions("upper", 4)
	if spec.has("ceilings"):
		band = 4
		_ceilings()
	band = 2
	_counters(bk)
	for si: Dictionary in bk.get("stand_ins", []):
		var r: Array = si.rect
		var y := float(_lv[String(si.level)])
		add_member("fit/" + String(si.id), &"stud", StringName(si.wood), Vector3(float(r[2]) - float(r[0]), float(si.h), float(r[3]) - float(r[1])),
				Vector3((float(r[0]) + float(r[2])) * 0.5, y + float(si.h) * 0.5 + 0.003, (float(r[1]) + float(r[3])) * 0.5))
	band = 0


func _slabs(id: String, r: Array, y0: float, y1: float, sx: float, sz: float) -> void:
	var nx := maxi(1, roundi((float(r[2]) - float(r[0])) / sx))
	var nz := maxi(1, roundi((float(r[3]) - float(r[1])) / sz))
	for i in nx:
		for k in nz:
			var a := lerpf(float(r[0]), float(r[2]), float(i) / nx)
			var e := lerpf(float(r[0]), float(r[2]), float(i + 1) / nx)
			var c := lerpf(float(r[1]), float(r[3]), float(k) / nz)
			var d := lerpf(float(r[1]), float(r[3]), float(k + 1) / nz)
			add_member("%s/%02d_%02d" % [id, i, k], &"sill", &"stone", Vector3(e - a - 0.004, y1 - y0, d - c - 0.004), Vector3((a + e) * 0.5, (y0 + y1) * 0.5, (c + d) * 0.5))


## The counter: panels, a top, and over it the teller's screen (posts, a rail, bars, open at each wicket). Stand-ins for
## the prop ChatGPT makes: plain boxes at its size.
func _counters(bk: Dictionary) -> void:
	for c: Dictionary in bk.get("counters", []):
		var a := Vector3(c.line[0][0], 0, c.line[0][1])
		var e := Vector3(c.line[1][0], 0, c.line[1][1])
		var al := (e - a).normalized()
		var wall := _wall("fit/" + String(c.id), a, al, Vector3(al.z, 0, -al.x), a.distance_to(e), 0.0, a.distance_to(e))
		var y := floor_top
		var L := a.distance_to(e)
		if c.get("gate", false):
			_wall_member("fit/%s/leaf" % c.id, &"stud", &"dark_trim", wall, 0.05, L - 0.05, y + 0.005, y + 1.0, -0.03, 0.03)
			continue
		var n := maxi(1, roundi(L / 1.2))
		for i in n:
			_wall_member("fit/%s/panel_%d" % [c.id, i], &"stud", &"dark_trim", wall, L * i / n + 0.002, L * (i + 1) / n - 0.002, y, y + 1.03, -0.28, 0.28)
			_wall_member("fit/%s/top_%d" % [c.id, i], &"plate", &"dark_trim", wall, L * i / n + 0.002, L * (i + 1) / n - 0.002, y + 1.03, y + 1.07, -0.33, 0.33)
		if (c.wickets as Array).is_empty():
			continue
		var top := y + 2.1
		var m := maxi(2, roundi(L / 0.13))
		for i in m + 1:
			var x := clampf(L * i / m, 0.02, L - 0.02)
			var in_wicket := false
			for wk: float in c.wickets:
				in_wicket = in_wicket or absf(x - wk) < 0.2
			if not in_wicket:
				_wall_member("fit/%s/bar_%02d" % [c.id, i], &"cripple", &"painted_ochre", wall, x - 0.007, x + 0.007, y + 1.07, top, 0.118, 0.132)
		for wk: float in c.wickets:
			_wall_member("fit/%s/wicket_%d" % [c.id, int(wk * 100)], &"board", &"dark_trim", wall, wk - 0.27, wk + 0.27, y + 1.52, y + 1.82, 0.132, 0.15)
		band = 3
		_wall_member("fit/%s/rail" % c.id, &"board", &"painted_ochre", wall, 0.0, L, top, top + 0.05, 0.1, 0.15)
		band = 2


# --- the brick ------------------------------------------------------------------------------------

func _stone_finish() -> void:
	super()
	var faces := {}
	for w: Dictionary in spec.walls:
		faces[String(w.id)] = String(w.get("face", ""))
	var sid := String(structure_id) + "/"
	var mat := ShaderMaterial.new()
	mat.shader = BRICK
	mat.set_shader_parameter(&"to_building", Projection(global_transform.affine_inverse()))
	mat.set_shader_parameter(&"inside_lo", Vector3(0.2, floor_top, 0.2))
	mat.set_shader_parameter(&"inside_hi", Vector3(width - 0.2, 99.0, depth - 0.3))
	for m: StructureMember in get_members():
		if m.wood != &"stone" or m.drawn_node() == null:
			continue
		var id := String(m.member_id).trim_prefix(sid)
		var brick: bool = faces.get(id.get_slice("/", 0), "") == "brick" or id.begins_with("vault_roof/") or id.begins_with("pier/")
		if not brick or id.contains("/lintel") or id.contains("/sill") or bool(m.get_meta(&"dressed", false)):
			continue
		var box := BoxMesh.new()
		box.size = m.size
		m.drawn_node().mesh = box
		m.drawn_node().transform = Transform3D()
		m.drawn_node().material_override = mat
	mat.set_shader_parameter(&"vault", _vault_box())


## The vault's outside, which keeps its brick inside the room (x0, z0, x1, z1).
func _vault_box() -> Vector4:
	var vr: Dictionary = (spec.bank as Dictionary).get("vault_roof", {})
	if vr.is_empty() or float(vr.from) < floor_top:
		return Vector4()
	var r: Array = vr.rect
	return Vector4(float(r[0]) - 0.1, float(r[1]) - 0.1, float(r[2]) + 0.1, float(r[3]) + 0.1)
