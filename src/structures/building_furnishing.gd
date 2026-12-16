class_name BuildingFurnishing
extends RefCounted
## The builder's furnishing (#1379, split from spec_building.gd, moves only): things hung on a wall and
## the repair jobs (#1126), the chandelier, furniture as members, lamps, the kit and its lamps, the
## dressing, and the stage with its curtain (saloon B).

const SpecBuilding := preload("res://src/structures/spec_building.gd")
const Stair := preload("res://src/structures/stair.gd")
const StoneBuilder := preload("res://src/structures/stone.gd")

## The building it works for: the builder, which holds the state.
var bu: SpecBuilding


func _init(building: SpecBuilding) -> void:
	bu = building


# --- things hung on a wall, and the repair jobs left in a building (#1126, Harlan's) ---------------

## Small things hung on a wall's face (spec `hung`: {id, wall, side "in"/"out", at along it, y over
## `over` (a level, or "porch": the back porch's deck), size [w, h]}): a frame of four strips and a
## pane (a shaving mirror) standing off the face 2 cm, each a member resting on the wall it's nailed to.
func _hung() -> void:
	for h: Dictionary in bu.spec.get("hung", []):
		if not bu.walls.has(h.wall):
			continue
		var wall: Dictionary = bu.walls[h.wall].dict
		var lw := LogWall.numbers(bu._fr)
		var inside := String(h.get("side", "out")) == "in"
		var face := -float(lw.thick) if inside and bu.walls[h.wall].spec.get("log", false) else (-FalseFrontBuilding.STUD_D if inside else 0.0)
		var over := String(h.get("over", "ground"))
		var porch_d: Dictionary = bu.spec.get("side_porch", bu.spec.get("back_porch", {}))
		var y0 := float(porch_d.get("deck_top", 0.0)) if over == "porch" else float(bu._lv.get(over, bu.floor_top))
		y0 += float(h.y)
		var sz: Array = h.size
		var x0 := float(h.at) - float(sz[0]) * 0.5
		var x1 := float(h.at) + float(sz[0]) * 0.5
		var y1 := y0 + float(sz[1])
		var d0 := face - 0.02 if inside else face
		var d1 := face if inside else face + 0.02
		var f := 0.03
		var id := "hung/%s" % h.id
		bu._wall_member(id + "/frame_b", &"trim", &"dark_trim", wall, x0, x1, y0, y0 + f, d0, d1)
		bu._wall_member(id + "/frame_t", &"trim", &"dark_trim", wall, x0, x1, y1 - f, y1, d0, d1)
		bu._wall_member(id + "/frame_0", &"trim", &"dark_trim", wall, x0, x0 + f, y0 + f, y1 - f, d0, d1)
		bu._wall_member(id + "/frame_1", &"trim", &"dark_trim", wall, x1 - f, x1, y0 + f, y1 - f, d0, d1)
		var dm := (d0 + d1) * 0.5
		bu._wall_member(id + "/glass", &"glass", &"glass", wall, x0 + f, x1 - f, y0 + f, y1 - f, dm - 0.002, dm + 0.002)


func _repairs() -> void:
	bu.repair_jobs.clear()
	for r: Dictionary in bu.spec.get("repairs", []):
		var job := {"what": String(r.get("what", "")), "kind": String(r.kind), "members": []}
		bu.repair_jobs[String(r.id)] = job
		var found: Array[StructureMember] = []
		var pat := "%s/%s" % [bu.structure_id, r.get("member", r.get("members", "-"))]
		for m: StructureMember in bu.get_members():
			if String(m.member_id).begins_with(pat):
				found.append(m)
		match String(r.kind):
			"missing":
				pass
			"loose":
				for m in found.slice(0, 1):
					_tilt_member(m, float(r.get("lift", 0.04)))
			"off_hinge":
				for m in found.slice(0, 1):
					_drop_leaf(m, float(r.get("drop", 0.15)))
			"rotten":
				var made: Array[StructureMember] = []
				for m in found.slice(0, 1):
					if r.get("break", false):
						made = _snap_member(m)
					else:
						made = [m]
				found = made
		for m in found:
			m.set_meta(&"repair", StringName(r.id))
			if String(r.kind) == "rotten":
				m.set_meta(&"rotten", true)
			(job.members as Array).append(m.member_id)


## A member lifted `lift` at its -long end, pivoting on its +long end (a board sprung off its nails).
func _tilt_member(m: StructureMember, lift: float) -> void:
	var ax := m.axis_index()
	var length: float = m.size[ax]
	var a := asin(clampf(lift / length, -1.0, 1.0))
	var long_dir: Vector3 = m.transform.basis[ax].normalized()
	var side := long_dir.cross(Vector3.UP).normalized()
	var pivot := m.transform.origin + long_dir * (length * 0.5)
	var rot := Basis(side, -a)
	if (rot * -long_dir).y < 0.0:
		rot = Basis(side, a)
	m.transform = Transform3D(rot * m.transform.basis, pivot + rot * (m.transform.origin - pivot))


## A door's leaf off its top hinge: turned in its own plane about its bottom hinge so its free end
## drops `drop` (the corner on the ground).
func _drop_leaf(m: StructureMember, drop: float) -> void:
	var into: Vector3 = (m.get_meta(&"latch", Vector3.ZERO) as Vector3)
	if into == Vector3.ZERO:
		return
	var reach := absf(m.size.dot(into.abs()))
	var hinge := m.transform.origin - into * (reach * 0.5) - Vector3.UP * (m.size.y * 0.5)
	var axis := into.cross(Vector3.UP).normalized()
	var a := asin(clampf(drop / reach, -1.0, 1.0))
	var rot := Basis(axis, a)
	if (rot * into).y > 0.0:
		rot = Basis(axis, -a)
	m.transform = Transform3D(rot * m.transform.basis, hinge + rot * (m.transform.origin - hinge))


## A member snapped in its middle: two halves, each pivoting down on its outer end (a rotten tread
## broken through), the old member gone. Returns the halves.
func _snap_member(m: StructureMember) -> Array[StructureMember]:
	var ax := m.axis_index()
	var length: float = m.size[ax]
	var dir: Vector3 = m.transform.basis[ax].normalized()
	var half := m.size
	half[ax] = length * 0.46
	var out: Array[StructureMember] = []
	var id := String(m.member_id).trim_prefix(String(bu.structure_id) + "/")
	var b0 := m.band if m.band >= 0 else bu.band
	var kind := m.kind
	var wood := m.wood
	var basis := m.transform.basis
	var c := m.transform.origin
	bu.members.erase(m.member_id)
	bu._order.erase(m)
	m.free()
	bu.band = b0
	for e in 2:
		var k := -1.0 if e == 0 else 1.0
		var outer := c + dir * (k * length * 0.5)
		var drop := 0.06
		var a := asin(drop / (length * 0.46))
		var side := dir.cross(Vector3.UP).normalized()
		var rot := Basis(side, a)
		if (rot * (-dir * k)).y > 0.0:
			rot = Basis(side, -a)
		var hc := outer - dir * (k * length * 0.23)
		var piece := bu.add_member("%s/%s" % [id, "a" if e == 0 else "b"], kind, wood, half, outer + rot * (hc - outer), rot * basis)
		out.append(piece)
	return out


## Dust sifting through an upper floor's boards (FloorDust; saloon B's dance floor over the bar,
## #867): the spec's `dust` {floor, rest, motes} names the floor it falls from.
func _dust() -> void:
	var old := bu.get_node_or_null(^"FloorDust")
	if old:
		old.free()
	var d: Dictionary = bu.spec.get("dust", {})
	if d.is_empty():
		return
	for f: Dictionary in bu.spec.floors:
		if String(f.id) != String(d.get("floor", "")):
			continue
		var r: Array = f.rect
		var fd := FloorDust.new()
		fd.name = "FloorDust"
		fd.rect = Rect2(float(r[0]), float(r[1]), float(r[2]) - float(r[0]), float(r[3]) - float(r[1]))
		fd.top = float(bu._lv.upper) - float(bu._fr.floor_board.thick)
		fd.bottom = bu.floor_top
		fd.rest = float(d.get("rest", fd.rest))
		fd.motes = int(d.get("motes", fd.motes))
		bu.add_child(fd)


func _chandelier() -> void:
	var c: Dictionary = bu.spec.lamps.chandelier
	var at := Vector3(c.at[0], c.y, c.at[1])
	var r := float(c.radius)
	var tie_bottom := bu.wall_height
	bu.band = 6
	# Three iron rods from the truss's tie down to the wheel, its rim in eight felloes, four spokes and a hub.
	for k in 3:
		var p := at + Vector3((k - 1) * r * 0.8, 0, 0)
		bu.add_member("chandelier/rod_%d" % k, &"rafter", &"iron", Vector3(0.012, tie_bottom - at.y, 0.012), Vector3(p.x, (tie_bottom + at.y) * 0.5, float(c.truss)))
	var n := 8
	for k in n:
		var a0 := TAU * k / n
		var a1 := TAU * (k + 1) / n
		var p0 := at + Vector3(cos(a0), 0, sin(a0)) * r
		var p1 := at + Vector3(cos(a1), 0, sin(a1)) * r
		var dir := (p1 - p0).normalized()
		var m := bu.add_member("chandelier/felloe_%d" % k, &"trim", &"oak", Vector3(p0.distance_to(p1) + 0.02, 0.07, 0.06), (p0 + p1) * 0.5,
				Basis(dir, Vector3.UP, dir.cross(Vector3.UP)))
		PropKit.dress_member(m, {}, String(bu._fr.post.look))
	for k in 2:
		var a := PI * 0.5 * k
		var m := bu.add_member("chandelier/spoke_%d" % k, &"board", &"oak", Vector3(r * 2.0 - 0.08, 0.04, 0.04), at, Basis(Vector3.UP, a))
		PropKit.dress_member(m, {}, String(bu._fr.post.look))
	var hub := bu.add_member("chandelier/hub", &"board", &"oak", Vector3(0.16, 0.12, 0.16), at)
	PropKit.dress_member(hub, {}, String(bu._fr.post.look))


# --- furniture, lamps, kit, use points ------------------------------------------------------------

func _furniture_members() -> void:
	for f: Dictionary in bu.spec.furniture:
		if not f.has("members"):
			continue
		var r: Array = f.get("rect", [])
		var keep := bu.floor_top
		bu.band = 0 if f.level == "cellar" else 2
		bu.floor_top = (bu._lv.cellar + 0.08) if f.level == "cellar" else (bu._lv[f.level] as float)
		# A rect in the building's axes; or `at` (x, z) and `size` (in its own axes, turned `facing`).
		var cx := (float(r[0]) + float(r[2])) * 0.5 if f.has("rect") else float(f.at[0])
		var cz := (float(r[1]) + float(r[3])) * 0.5 if f.has("rect") else float(f.at[1])
		var sx := float(r[2]) - float(r[0]) if f.has("rect") else float(f.size[0])
		var sz := float(r[3]) - float(r[1]) if f.has("rect") else float(f.size[2])
		match String(f.members):
			"table":
				bu._table(String(f.id), r[0], r[2], r[1], r[3], float(f.height))
			"shelves":
				bu._shelves(String(f.id), r[0], r[2], r[1], r[3], int(f.boards))
			"bed":
				# The kit's table as a bed's frame (legs and a board bottom), a head board at its +x
				# or -x end (`head`), the tick on it a soft sack (grain sacks' canvas).
				var head := 1.0 if String(f.get("head", "+x")) == "+x" else -1.0
				var h := float(f.get("height", 0.45))
				bu._fixture(&"table", String(f.id), Vector2(cx, cz), Vector3(sx, h, sz), 0.0, {"top": {"wood": "framing", "look": "wood:" + String(FalseFrontBuilding.inside_look(&"framing"))}},
						[{"id": "headboard", "kind": "furniture_frame", "wood": "framing", "size": [0.05, 0.6, sz], "at": [head * (sx * 0.5 - 0.025), h + 0.3, 0.0]},
						{"id": "tick", "kind": "furniture_top", "wood": "framing", "look": "prop:burlap", "size": [sx - 0.1, 0.12, sz - 0.08], "at": [0.0, h + 0.06, 0.0]}])
			"dresser":
				# The kit's counter turned to the room as a dresser: a front, two ends and a top.
				bu._fixture(&"counter", String(f.id), Vector2(cx, cz), Vector3(sx, float(f.get("size", [0, 0.95])[1]), sz), float(f.get("facing", 0.0)), {})
			"stove":
				# A cast-iron cook stove (iron: a ball or a charge doesn't break it): the kit's counter in
				# iron, its pipe up through the roof.
				var h := float(f.get("size", [0, 0.8])[1])
				var pipe_h := float(f.get("pipe", 2.0))
				bu._fixture(&"counter", String(f.id), Vector2(cx, cz), Vector3(sx, h, sz), float(f.get("facing", 0.0)),
						{"front": {"wood": "iron", "look": "prop:iron"}, "end_l": {"wood": "iron", "look": "prop:iron"},
						"end_r": {"wood": "iron", "look": "prop:iron"}, "top": {"wood": "iron", "look": "prop:iron"}},
						[{"id": "pipe", "kind": "trim", "wood": "iron", "look": "prop:iron", "size": [0.15, pipe_h, 0.15], "at": [0.0, h + pipe_h * 0.5, sz * 0.25]}])
		bu.floor_top = keep
	bu.band = 2


func _lamp(at: Vector3, sconce := false, shadows := false) -> OilLamp:
	var lamp := OilLamp.new()
	lamp.name = "Lamp%02d" % bu.lamps.size()
	lamp.casts_shadows = shadows
	lamp.lit_from_hour = 17
	lamp.lit_until_hour = 4
	if sconce:
		lamp.energy = SaloonDressing.SCONCE_ENERGY
		lamp.attenuation = SaloonDressing.SCONCE_FALLOFF
		lamp.light_range = SaloonDressing.SCONCE_REACH
	else:
		lamp.energy = 1.1
		lamp.light_range = 6.0
	lamp.position = at
	bu._furnish.add_child(lamp)
	bu.lamps.append(lamp)
	return lamp


func _lamps() -> void:
	var L: Dictionary = bu.spec.lamps
	# Sconces: a bracket shelf nailed to the wall's boards, the lamp standing on it.
	for sc: Dictionary in L.get("sconces", []):
		var wl: Dictionary = bu.walls[sc.wall]
		var wall: Dictionary = wl.dict
		var partition: bool = wl.spec.get("partition", false)
		# On an outer wall's inside; on a partition's - side or its + side (`side`).
		var plus: bool = partition and sc.get("side", "-") == "+"
		var face_d := (FalseFrontBuilding.STUD_D * 0.5 + 0.02 if plus else -FalseFrontBuilding.STUD_D * 0.5 - 0.02) if partition else -FalseFrontBuilding.STUD_D - 0.02
		var into := (wall.out as Vector3) if plus else -(wall.out as Vector3)
		bu.band = 1 if not partition else (2 if sc.level == "ground" else 4)
		for s: float in sc.at:
			var y := (bu._lv[sc.level] as float) + float(sc.height)
			var p: Vector3 = wall.origin + (wall.along as Vector3) * s + (wall.out as Vector3) * face_d
			var c := p + into * 0.07 + Vector3.UP * (y - 0.015)
			var m := bu.add_member("sconce/%s_%s_%d" % [sc.wall, sc.level, int(s * 100)], &"trim", &"oak", into.abs() * 0.14 + Vector3.UP * 0.03 + (wall.along as Vector3).abs() * 0.12, c)
			PropKit.dress_member(m, {}, String(bu.spec.materials.woodwork))
			_lamp(p + into * 0.08 + Vector3.UP * y, true)
	bu.band = 0
	for lp: Array in L.get("on_furniture", []):
		# A lamp standing on furniture (a table's top, a dresser's), [x, y over its floor, z].
		_lamp(Vector3(lp[0], bu.floor_top + float(lp[1]), lp[2]))
	_kit_lamps(L)
	if not L.has("chandelier"):
		return
	# The chandelier's lamps on its rim.
	var c: Dictionary = L.chandelier
	for k in int(c.lamps):
		var a := TAU * (k + 0.5) / int(c.lamps)
		var p := Vector3(c.at[0], float(c.y) + 0.035, c.at[1]) + Vector3(cos(a), 0, sin(a)) * float(c.radius) * cos(PI / 8.0)
		# `energy` (#1768): each lamp's share, the wheel's six in a metre and a half being one strong source.
		_lamp(p).energy *= float(c.get("energy", 1.0))


## The kit's lamps hung on the walls (#824: a building names its lamps, a room each): `lamps.kit`,
## each {kit (a lamp the kit hangs on a nail: reflector_lamp), wall, level, at (along the wall),
## height (its foot over the floor), side (a partition's - or +; an outer wall's "out", on its siding
## outside), lit [from, until hours], energy,
## reach, shadows}. The prop hangs on its nail in the wall's boards (it falls when they go) and
## carries its OilLamp (the flame's light, lit by the clock; GlassProp takes it as its hitbox).
func _kit_lamps(L: Dictionary) -> void:
	for e: Dictionary in L.get("kit", []):
		if e.has("hang"):
			# Hung on its hook from a truss's tie (#1203, the church's nave: `hang` [x, truss index]):
			# its hook at the tie's underside (it falls when the tie goes: GlassProp's hook).
			var hd := PropKit.definition(StringName(e.kit))
			var hook := PropKit.vec(hd.get("hangs", {}).get("hook", [0, 1.0, 0]))
			var hz := float(bu._fr.trusses.at[int(e.hang[1])])
			var hp := PropKit.make(StringName(e.kit))
			hp.name = "KitLamp%02d" % bu.lamps.size()
			hp.transform = Transform3D(Basis(), Vector3(float(e.hang[0]), bu.wall_height - hook.y - 0.004, hz) - Vector3(hook.x, 0, hook.z))
			bu._furnish.add_child(hp)
			_kit_lamp_light(hp, e, [0.0, float(hd.get("light_height", 0.3)), 0.0])
			continue
		var wl: Dictionary = bu.walls[e.wall]
		var wall: Dictionary = wl.dict
		var partition: bool = wl.spec.get("partition", false)
		var plus: bool = partition and e.get("side", "-") == "+"
		# `side: "out"` on an outer wall (#886, saloon B's walks): on the siding's face, outside.
		var out: bool = not partition and e.get("side", "") == "out"
		var face_d := (FalseFrontBuilding.STUD_D * 0.5 + 0.02 if plus else -FalseFrontBuilding.STUD_D * 0.5 - 0.02) if partition else (FalseFrontBuilding.BOARD_T + 0.005 if out else -FalseFrontBuilding.STUD_D - 0.02)
		# `inset` (#1857, the undertaker's one-room cellar): its back that much further in, on a cellar's stone face.
		face_d -= float(e.get("inset", 0.0)) * (-1.0 if plus else 1.0)
		var into := (wall.out as Vector3) if plus or out else -(wall.out as Vector3)
		var level := String(e.get("level", "ground"))
		var foot := (bu._lv[level] as float) + (0.08 if level == "cellar" else 0.0) + float(e.height)
		if wl.spec.get("stone", false):
			# A stone wall (#811, the jail): on its face at the lamp's height (its profile; a stone
			# partition's + side is its line, the - side its thickness in).
			var band := StoneBuilder.band_at(wl.spec.profile, foot)
			face_d = band.y if plus else band.x
		var p: Vector3 = wall.origin + (wall.along as Vector3) * float(e.at) + (wall.out as Vector3) * face_d
		var kit := StringName(e.get("kit", "reflector_lamp"))
		var def := PropKit.definition(kit)
		# Its back on the boards: the nail's tab is the back of its box.
		var back := absf(float((def.get("hangs", {}).get("nails", [[0, 0, -0.12]]) as Array)[0][2])) + 0.01
		var prop := PropKit.make(kit)
		prop.name = "KitLamp%02d" % bu.lamps.size()
		prop.transform = Transform3D(Basis(Vector3.UP, atan2(into.x, into.z)), Vector3(p.x, foot, p.z) + into * back)
		bu._furnish.add_child(prop)
		# The flame: over the fount, in front of the reflector.
		_kit_lamp_light(prop, e, [0.0, 0.24, 0.04])


## A kit lamp's light (an OilLamp at its flame, `flame` or the kit's), lit by the clock (`lit`).
func _kit_lamp_light(prop: Node3D, e: Dictionary, flame_at: Array) -> void:
	var lamp := OilLamp.new()
	lamp.name = "Light"
	lamp.show_mesh = false
	var lit: Array = e.get("lit", [17, 23])
	lamp.lit_from_hour = int(lit[0])
	lamp.lit_until_hour = int(lit[1])
	lamp.energy = float(e.get("energy", 1.2))
	lamp.light_range = float(e.get("reach", 6.0))
	lamp.casts_shadows = bool(e.get("shadows", false))
	if e.has("smoky"):
		# A wick turned high and smoking (#1187, the embalming room's): a deeper flame, a halo in the air,
		# soot up the boards over it (PastStains).
		var sm := float(e.smoky)
		lamp.colour = Color(1.0, 0.74, 0.48).lerp(Color(1.0, 0.56, 0.27), sm)
		lamp.haze = 1.2 + 2.0 * sm
		lamp.set_meta(&"smoky", sm)
	var flame: Array = e.get("flame", flame_at)
	lamp.position = Vector3(flame[0], flame[1], flame[2])
	prop.add_child(lamp)
	bu.lamps.append(lamp)


## The kit's fixtures and furniture, and the lamps that stand on them.
func _kit() -> void:
	var f0 := bu.floor_top
	for fx: Dictionary in bu.spec.get("fixtures", []):
		var rep: Dictionary = fx.get("repeat", {"count": 1, "step": [0, 0]})
		for k in int(rep.count):
			var at := Vector3(fx.at[0] + float(rep.step[0]) * k, f0, fx.at[1] + float(rep.step[1]) * k)
			_spawn(StringName(fx.kit), at, float(fx.facing))
	for lp: Array in bu.spec.lamps.get("on_bar", []):
		var top := PropKit.bounds(PropKit.definition(&"bar")).end.y
		# `bar_shadows` (#1786): the bar's lamps shade, so the counter and the stools make the floor's pool.
		var shade := bool(bu.spec.lamps.get("bar_shadows", false))
		var bl := _lamp(Vector3(lp[0], f0 + top, lp[1]), false, shade)
		bl.set_meta(&"on_bar", true)
		bl.shadow_halves = shade  # (two passes for six: the counter and the floor are in its lower half)
	for f: Dictionary in bu.spec.furniture:
		if not f.has("kit"):
			continue
		# On its own floor (#1917: saloon B's card room table upstairs), the ground floor's by default.
		var at := Vector3(f.at[0], (bu._lv[String(f.level)] as float) if f.has("level") else f0, f.at[1])
		_spawn(StringName(f.kit), at, float(f.get("facing", 15.0)))
		if f.kit == "card_table" or f.has("chairs"):
			for k in int(f.get("chairs", 0)):
				var a := deg_to_rad(15.0 + 90.0 * k)
				var off := Vector3(sin(a), 0.0, cos(a)) * 0.85
				# A chair faces +Z: turned to look at the table.
				_spawn(&"chair", at + off, rad_to_deg(atan2(-off.x, -off.z)))
			if bu.spec.lamps.get("on_tables", false):
				var top := PropKit.bounds(PropKit.definition(&"card_table")).end.y
				_lamp(at + Vector3(0.1, top, -0.1))


## The spec's furniture and props laid into its rooms (#844, `dressing`: PropDressing), every batch;
## the labs that judge them read `dressed`, never a placement of their own.
func _dressing() -> void:
	if "--no-dressing" in OS.get_cmdline_user_args():
		return  # (the bench's before: the rooms bare)
	var d: Dictionary = bu.spec.get("dressing", {})
	for b: String in d.get("batches", {}):
		var placed := PropDressing.place(bu._furnish, d.batches[b], bu.floor_top, String(bu.structure_id))
		bu.dressed[b] = placed
		for n: Node3D in placed.values():
			if n is KitProp:
				bu.kit_props.append(n)
	if not bu.dressed.is_empty():
		# Its glass props' fixed parts (corks, labels, contents: ~750 meshes in the doctor's) drawn
		# as the town's are (StaticBatch: one draw a kind; a shot or a fall hands a prop back). The
		# valley has no StaticBatch of its own; its kit props join PropBatch by themselves.
		var batch := StaticBatch.new()
		batch.name = "DressingBatch"
		bu._furnish.add_child(batch)
	# The undertaker's coffins as the story has them (#1744): one carried out for a burial isn't back.
	CoffinStock.on_dressed(bu)


func _spawn(id: StringName, at: Vector3, yaw: float) -> KitProp:
	var p := PropKit.spawn(id, StringName("%s_%s_%d" % [bu.structure_id, id, bu.kit_props.size()]))
	p.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at)
	bu._furnish.add_child(p)
	bu.kit_props.append(p)
	return p


func _stage() -> void:
	bu.curtain = null
	bu.backdrop = null
	var st: Dictionary = bu.spec.get("stage", {})
	if st.is_empty():
		return
	var r: Array = st.rect
	var x0 := float(r[0])
	var z0 := float(r[1])
	var x1 := float(r[2])
	var z1 := float(r[3])
	var foot := bu._lv[String(st.get("level", "upper"))] as float
	var top := foot + float(st.height)
	var bt := float(bu._fr.floor_board.thick)
	var js: Array = st.get("joist", [0.05, 0.2])
	var bs: Array = st.get("bearer", [0.1, 0.2])
	var leg := float(st.get("leg", 0.1))
	var jt := top - bt
	var jb := jt - float(js[1])
	var bb := jb - float(bs[1])
	# The bearers along x, front, back and between, each on a row of legs.
	var nb := maxi(2, int(st.get("bearers", 3)))
	var bz: Array[float] = []
	for k in nb:
		bz.append(lerpf(z0 + float(bs[0]) * 0.5, z1 - float(bs[0]) * 0.5, float(k) / (nb - 1)))
	var nl := maxi(2, ceili((x1 - x0) / float(st.get("legs_every", 1.25))) + 1)
	bu.band = 4
	for k in nb:
		for i in nl:
			var lx := lerpf(x0 + leg * 0.5, x1 - leg * 0.5, float(i) / (nl - 1))
			bu.add_member("stage/leg/%d_%d" % [k, i], &"post", &"framing", Vector3(leg, bb - foot, leg), Vector3(lx, (foot + bb) * 0.5, bz[k]))
		bu._pieces("stage/bearer/%d" % k, Vector3(x0, (bb + jb) * 0.5, bz[k]), Vector3.RIGHT, x1 - x0, Vector2(bs[1], bs[0]), &"beam", &"framing")
	# The skirt: boards laid along each boarded side, from the floor to under the boards' nosing.
	var sk: Array = st.get("skirt", [])
	var t := 0.022
	var bx0 := x0 - (t if sk.has("-x") else 0.0)
	var bx1 := x1 + (t if sk.has("+x") else 0.0)
	var bz0 := z0 - (t if sk.has("front") else 0.0)
	var h := jt - foot
	var courses := maxi(1, roundi(h / 0.15))
	for k in courses:
		var y0 := foot + h * k / courses
		var hy := h / courses - 0.003
		if sk.has("front"):
			bu._pieces("stage/skirt/front_%d" % k, Vector3(bx0, y0 + hy * 0.5, z0 - t * 0.5), Vector3.RIGHT, bx1 - bx0, Vector2(hy, t), &"board", &"framing")
		for s: String in ["-x", "+x"]:
			if sk.has(s):
				var sx := (x0 - t * 0.5) if s == "-x" else (x1 + t * 0.5)
				bu._pieces("stage/skirt/%s_%d" % [s.trim_prefix("+").trim_prefix("-") + ("m" if s == "-x" else "p"), k], Vector3(sx, y0 + hy * 0.5, z0), Vector3.BACK, z1 - z0, Vector2(hy, t), &"board", &"framing")
	# The joists front to back across the bearers, and the boards along x on them.
	bu.band = 5
	var lines: Array[float] = []
	var p := x0 + float(js[0]) * 0.5
	while p < x1 - float(js[0]) * 0.5 - 0.15:
		lines.append(p)
		p += float(st.get("spacing", 0.406))
	lines.append(x1 - float(js[0]) * 0.5)
	for i in lines.size():
		bu.add_member("stage/joist/%02d" % i, &"joist", &"framing", Vector3(js[0], js[1], z1 - z0 - 0.004), Vector3(lines[i], (jt + jb) * 0.5, (z0 + z1) * 0.5))
	var bw := float(bu._fr.floor_board.width)
	var row := 0
	var b := bz0
	while b < z1 - 0.02:
		var b1 := minf(b + bw, z1)
		var length := bx1 - bx0
		var cuts := maxi(1, ceili(length / 4.9))
		var joints: Array[float] = [bx0]
		for k in range(1, cuts):
			# Each joint on a joist, staggered row to row.
			var want := bx0 + length * k / cuts + (0.4 if row % 2 == 1 else 0.0)
			var best := lines[0]
			for q in lines:
				if absf(q - want) < absf(best - want):
					best = q
			joints.append(best)
		joints.append(bx1)
		for k in cuts:
			bu.add_member("stage/board/%02d_%d" % [row, k], &"floor_board", &"floor", Vector3(joints[k + 1] - joints[k] - 0.003, bt, b1 - b - 0.004),
					Vector3((joints[k] + joints[k + 1]) * 0.5, top - bt * 0.5, (b + b1) * 0.5))
		b = b1
		row += 1
	# Its steps: the lab's stair, from the floor to the stage's top, no rail; in the boards' band, so
	# a stringer's head rests on the stage's boards and its foot on the floor's.
	for s: Dictionary in st.get("steps", []):
		var up := SpecBuilding._axis(String(s.dir))
		var made := Stair.build(bu, "stair/" + String(s.id), Vector3(s.head[0], top, s.head[1]), up, Vector3(absf(up.z), 0, absf(up.x)), float(s.width),
				int(s.risers), (top - foot) / int(s.risers), float(s.going), {"rail": 0, "wood": &"framing"})
		bu.ramps.append([made.ramp, made.stringers])
	# The proscenium: a post at each front corner, a header across, the rod between the posts.
	var pr: Dictionary = st.get("proscenium", {})
	var rod_y := top + 2.0
	var rod_z := z0 + 0.15
	var inner := Vector2(x0, x1)
	if not pr.is_empty():
		bu.band = 6
		var pw := float(pr.get("post", 0.12))
		var pd := float(pr.get("depth", 0.3))
		var oh := float(pr.get("opening", 2.2))
		var hh := float(pr.get("header", 0.25))
		for side in 2:
			var px := (x0 + pw * 0.5) if side == 0 else (x1 - pw * 0.5)
			bu.add_member("stage/proscenium/post_%d" % side, &"post", &"framing", Vector3(pw, oh, pd), Vector3(px, top + oh * 0.5, z0 + pd * 0.5))
		bu.add_member("stage/proscenium/header", &"beam", &"framing", Vector3(x1 - x0, hh, 0.05), Vector3((x0 + x1) * 0.5, top + oh + hh * 0.5, z0 + 0.025))
		inner = Vector2(x0 + pw, x1 - pw)
		rod_y = top + oh - 0.07
		rod_z = z0 + float(pr.get("rod", pd * 0.55))  # back from the stage's front edge
		var rod := bu.add_member("stage/proscenium/rod", &"trim", &"iron", Vector3(inner.y - inner.x, 0.025, 0.025), Vector3((inner.x + inner.y) * 0.5, rod_y, rod_z))
		PropKit.dress_member(rod, {}, "prop:iron")
	var cu: Dictionary = st.get("curtain", {})
	if not cu.is_empty():
		bu.curtain = DrawCurtain.new()
		bu.curtain.name = "Curtain"
		bu.curtain.width = inner.y - inner.x
		bu.curtain.height = rod_y - 0.03 - (top + 0.02)
		if cu.has("color"):
			bu.curtain.color = Color(cu.color[0], cu.color[1], cu.color[2])
		# Its front (+z of its own) to the house, the -z of the building.
		bu.curtain.transform = Transform3D(Basis(Vector3.UP, PI), Vector3((inner.x + inner.y) * 0.5, rod_y - 0.03, rod_z))
		bu._furnish.add_child(bu.curtain)
		bu.curtain.set_open(bool(cu.get("open", false)), true)
	var bd: Dictionary = st.get("backdrop", {})
	if not bd.is_empty():
		# A batten nailed to the wall behind the stage (its boards' face at `wall`), the drop under it.
		bu.band = 5
		var wz := float(bd.get("wall", z1 + 0.035))
		var dw := float(bd.get("width", 4.6))
		var dh := float(bd.get("height", 2.3))
		var dy := top + float(bd.get("lift", 0.08)) + dh
		var cx := (x0 + x1) * 0.5
		bu.add_member("stage/backdrop/batten", &"ledger", &"framing", Vector3(dw + 0.1, 0.06, 0.05), Vector3(cx, dy + 0.03, wz - 0.025))
		bu.backdrop = PaintedDrop.new()
		bu.backdrop.name = "Backdrop"
		bu.backdrop.width = dw
		bu.backdrop.height = dh
		bu.backdrop.art = String(bd.get("art", ""))
		bu.backdrop.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(cx, dy, wz - 0.06))
		bu._furnish.add_child(bu.backdrop)


## The stage's curtain drawn open or shut (`stage.curtain`; DrawCurtain): Payday Night's acts.
func open_curtain() -> void:
	if bu.curtain:
		bu.curtain.open_curtain()


func close_curtain() -> void:
	if bu.curtain:
		bu.curtain.close_curtain()
