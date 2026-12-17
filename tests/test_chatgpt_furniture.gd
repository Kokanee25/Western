extends TestCase
## ChatGPT's saloon chair (v2) and square card table (v3, variant 04) brought in as kit props for the
## in-game test (#1940, docs/briefs/chatgpt-assets.md; experiments/prop_lab/chatgpt_furniture/README.md),
## not in the game (in_game false), each beside ours: they load as kits drawn from their own meshes (with
## tangents for their normal maps); a man sits at the table and stands up with his thighs clear of its
## apron; kicked, shot square on and grazing, a man dropped on the table, a leg kicked out under a man.
## The results are printed (the sheet reads them); the checks are what must hold for a pass. Both sets:
## the first (chair v2, table v3) and the oiled set after the fix note (chair v3, table v4, no normal maps).

## [chair, table, ships a normal map]
const SETS := [[&"saloon_chair_v2", &"saloon_table_v3", true], [&"saloon_chair_v3", &"saloon_table_v4", false]]
const TABLES := [&"saloon_table_v3", &"saloon_table_v4"]

var world: Node3D
var ballistics: Ballistics


func before_each() -> void:
	world = Node3D.new()
	add_child(world)
	var ground := StaticBody3D.new()
	ground.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40, 1, 40)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	world.add_child(ground)
	ballistics = Ballistics.new()
	world.add_child(ballistics)
	await physics_frames(1)


func after_each() -> void:
	world.queue_free()
	await physics_frames(2)


func _place(id: StringName, at := Vector3.ZERO, yaw := 0.0) -> KitProp:
	var p := PropKit.spawn(id)
	world.add_child(p)
	p.global_transform = Transform3D(Basis(Vector3.UP, yaw), at)
	await physics_frames(5)
	return p


func _m(p: KitProp, id: String) -> StructureMember:
	for m in p.get_members():
		if String(m.member_id).get_slice("/", 1) == id:
			return m
	return null


## A drawn mesh's triangles.
static func _tris(mesh: Mesh) -> int:
	var n := 0
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		n += ((a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() if a[Mesh.ARRAY_INDEX] != null else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
	return n


## They load as kits of their own (never handed out in place of ours), every member drawn from its own
## named part of the GLB, the part inside the member's box (a few mm over for the turned stock's bulge),
## with tangents (the normal map needs them) and the model's normal map on its look.
func test_they_load_as_kits_drawn_from_their_own_meshes() -> void:
	for set: Array in SETS:
		_load_check(set[0], set[1], set[2])
	for ours: StringName in [&"chair", &"card_table"]:
		var p := PropLibrary.spawn(ours)
		check(p is KitProp and (p as KitProp).definition.id == String(ours), "ours still the game's %s" % ours)
		p.free()


func _load_check(chair: StringName, table: StringName, normal: bool) -> void:
	for id: StringName in [chair, table]:
		var def := PropKit.definition(id)
		check(not bool(def.get("in_game", true)), "%s: not in the game" % id)
		var tris := 0
		var worst := 0.0
		var tangents := true
		for spec: Dictionary in def.members:
			var part := PropKit.model_part(String(spec.draw.model), String(spec.draw.part))
			check(part != null, "%s/%s: its part %s is in the model" % [id, spec.id, spec.draw.part])
			if part == null:
				continue
			tris += _tris(part)
			tangents = tangents and (part.surface_get_format(0) & Mesh.ARRAY_FORMAT_TANGENT) != 0
			var box := AABB(PropKit.vec(spec.at) - PropKit.vec(spec.size) * 0.5, PropKit.vec(spec.size))
			var got := part.get_aabb()
			worst = maxf(worst, maxf((box.position - got.position).abs().length(), (box.end - got.end).abs().length()))
		var mat := PropModels.pbr(String(def.look).substr(4))
		print("  %s: %d members, %d triangles, the parts off their boxes by %.1f mm at most, tangents %s, normal map %s" % [
				id, def.members.size(), tris, worst * 1000.0, tangents, mat.normal_enabled])
		check(worst < 0.03, "%s: each part fills its member's box (%.1f mm off at most)" % [id, worst * 1000.0])
		if normal:
			check(tangents, "%s: tangents kept for the normal map" % id)
		check(mat.normal_enabled == normal and (mat.normal_texture != null) == normal, "%s: its look has its normal map: %s" % [id, normal])
	check_eq(PropKit.definition(chair).members.size(), 13, "the chair: 13 members, ours member for member")
	check_eq(PropKit.definition(table).members.size(), 12, "the table: 4 planks, 4 aprons, 4 legs")


## Built and standing: on its feet, no member falling, each drawn by the model (not a box).
func test_they_stand_built() -> void:
	for id: StringName in [SETS[0][0], SETS[0][1], SETS[1][0], SETS[1][1]]:
		var p := await _place(id, Vector3(0, 0, 0))
		await physics_frames(30)
		var boxes := 0
		for m in p.get_members():
			var mi := m.drawn_node()
			if mi and mi.mesh and _tris(mi.mesh) == 12:
				boxes += 1
		print("  %s: footprint %d, loose %s, members drawn as plain boxes %d, mass %.1f kg" % [id, p.footprint().size(), p.loose, boxes, p.mass_kg() if p.has_method(&"mass_kg") else -1.0])
		check(not p.loose and p.footprint().size() >= 3, "%s stands on its feet" % id)
		check_eq(boxes, 0, "%s: every member drawn by its model" % id)
		p.queue_free()
		await physics_frames(2)


## The least room between a man's body and a prop's members (m; < 0: into it), and where: each of his
## parts' capsules sampled along their length against each member's box.
static func _clearance(man: HumanBody, p: KitProp, only: Array = []) -> Array:
	var best := INF
	var where := ""
	for seg: StringName in man.parts:
		var body := man.parts[seg] as Node3D
		for c in body.get_children():
			var cs := c as CollisionShape3D
			if cs == null or not (cs.shape is CapsuleShape3D):
				continue
			var cap := cs.shape as CapsuleShape3D
			var xf := cs.global_transform
			var half := maxf(cap.height * 0.5 - cap.radius, 0.0)
			for m in p.get_members():
				var id := String(m.member_id).get_slice("/", 1)
				if not only.is_empty() and not only.any(func(o: String) -> bool: return id.begins_with(o)):
					continue
				var inv := m.global_transform.affine_inverse()
				for k in 9:
					var q := inv * (xf * Vector3(0, lerpf(-half, half, k / 8.0), 0))
					var out := (q.abs() - m.size * 0.5).max(Vector3.ZERO)
					var inside := minf(maxf(q.abs().x - m.size.x * 0.5, maxf(q.abs().y - m.size.y * 0.5, q.abs().z - m.size.z * 0.5)), 0.0)
					var d := out.length() + inside - cap.radius
					if d < best:
						best = d
						where = "%s / %s" % [seg, id]
	return [best, where]


## Sean's 14 cm: a man walks to the chair drawn up to the table, sits back in it and gets up again, his
## thighs clear of the apron (ChatGPT's own placing, the chair's middle 0.65 m from the table's, and the
## game's, 0.85 m: BuildingFurnishing's card tables), nothing of him into the table as he sits down, sits
## or gets up no more than 2 cm deeper than at ours (the sit and the stand are a pose blend that passes through what's
## in front of him at our own round table too: measured, -3.5 to -10 cm; that's the game's, not theirs);
## his walk up to it is printed, not checked. Ours at our round table is the baseline.
func test_he_sits_at_the_table_and_stands_with_his_thighs_clear_of_the_apron() -> void:
	for dist: float in [0.65, 0.85]:
		var ours := await _sit_at(&"chair", &"card_table", dist)
		for set: Array in SETS:
			var r := await _sit_at(set[0], set[1], dist)
			var t := "%s, %.2f m" % [set[1], dist]
			check(r.sat, "%s: he sits" % t)
			check(float(r.thighs[0]) > 0.0, "%s: his thighs clear of the apron (%.1f cm)" % [t, float(r.thighs[0]) * 100.0])
			check(float(r.down[0]) > float(ours.down[0]) - 0.02 and float(r.up[0]) > float(ours.up[0]) - 0.02,
					"%s: sitting down and getting up, no more than 2 cm deeper into their table than into ours (%.1f, %.1f cm; ours %.1f, %.1f)" % [
					t, float(r.down[0]) * 100.0, float(r.up[0]) * 100.0, float(ours.down[0]) * 100.0, float(ours.up[0]) * 100.0])
			check(not r.knocked, "%s: nothing knocked over" % t)


func _sit_at(chair_id: StringName, table_id: StringName, dist: float) -> Dictionary:
	var here := Node3D.new()
	world.add_child(here)
	var table := PropKit.spawn(table_id)
	here.add_child(table)
	table.global_position = Vector3(0, 0, -3.0)
	var chair := PropKit.spawn(chair_id)
	here.add_child(chair)
	# The chair on the table's +z side, turned to face it (it faces its own +z).
	chair.global_transform = Transform3D(Basis(Vector3.UP, PI), table.global_position + Vector3(0, 0, dist))
	var man := HumanBody.new()
	here.add_child(man)
	# Coming from behind the chair, as a man comes to a table.
	man.global_position = table.global_position + Vector3(0.3, 0, dist + 1.6)
	await physics_frames(5)
	var walk := [INF, ""]
	var down := [INF, ""]
	var up := [INF, ""]
	var sat := false
	var near := false
	for i in 900:
		sat = Seating.sit_step(man, chair, 1.0 / 60.0)
		await physics_frames(1)
		var c := _clearance(man, table)
		var flat := man.global_position - Seating.spot(chair)
		flat.y = 0.0
		near = near or flat.length() <= Seating.ARRIVE
		var into: Array = down if near else walk
		if float(c[0]) < float(into[0]):
			into[0] = c[0]
			into[1] = c[1]
		if sat:
			break
	for i in 40:
		await physics_frames(1)
		var c := _clearance(man, table)
		if float(c[0]) < float(down[0]):
			down = c
	var thighs := _clearance(man, table, ["apron"] if table_id in TABLES else ["top", "rim", "cleat"])
	var back := _clearance(man, chair, ["crest", "spindle", "post_back"])
	Seating.stand_up(man, chair)
	for i in 60:
		await physics_frames(1)
		var c := _clearance(man, table)
		if float(c[0]) < float(up[0]):
			up = c
	var knocked := table.loose or chair.loose
	print("  %s at %s, %.2f m out: sat %s; seated, %s %.1f cm from him (%s), the chair's back %.1f cm (%s); the table's closest walking up %.1f cm (%s), sitting %.1f cm (%s), getting up %.1f cm (%s)%s" % [
			chair_id, table_id, dist, sat, "the apron" if table_id in TABLES else "the top's underside", float(thighs[0]) * 100.0, thighs[1],
			float(back[0]) * 100.0, back[1], float(walk[0]) * 100.0, walk[1], float(down[0]) * 100.0, down[1], float(up[0]) * 100.0, up[1],
			", knocked over" if knocked else ""])
	here.queue_free()
	await physics_frames(2)
	return {"sat": sat, "thighs": thighs, "down": down, "up": up, "knocked": knocked}


## Kicked, empty: the chair skids whole as ours does (the same members); the table moves or holds,
## whole. A kick at a front leg under a sitting man snaps it, as ours.
func test_kicked() -> void:
	for id: StringName in [&"chair", SETS[0][0], SETS[1][0]]:
		var c := await _place(id, Vector3(0, 0, 0) if id == &"chair" else Vector3(0, 0, 2.0 if id == SETS[0][0] else 4.0))
		var leg := _m(c, "leg_front_l")
		var r := c.take_blow(leg, leg.global_position, Vector3(48.0, 0, 0))
		print("  %s kicked empty (48 N·s at a front leg): %s" % [id, r])
		check_eq(r, &"moved", "%s: an empty chair kicked goes skidding" % id)
	for k: Array in [[&"card_table", "pedestal"], [TABLES[0], "leg_fl"], [TABLES[1], "leg_fl"]]:
		var tt := await _place(k[0], Vector3(3.0, 0, [0.0, 3.0, 6.0][[&"card_table", TABLES[0], TABLES[1]].find(k[0])]))
		var lg := _m(tt, k[1])
		var rr := tt.take_blow(lg, Vector3(lg.global_position.x, 0.3, lg.global_position.z), Vector3(48.0, 0, 0))
		await physics_frames(30)
		var cracked := tt.get_members().filter(func(m: StructureMember) -> bool: return WoodFracture.cracked(m)).size()
		print("  %s kicked at a leg, 0.3 m up (48 N·s): %s, cracked %d, went over %s" % [k[0], rr, cracked, tt.loose])
		check(rr in [&"moved", &"held", &"broke"], "%s takes the kick (%s)" % [k[0], rr])
	for i in 2:
		var t := await _place(TABLES[i], Vector3(3.0, 0, -3.0 - 3.0 * i))
		var apron := _m(t, "apron_front")
		var r2 := t.take_blow(apron, apron.global_position, Vector3(0, 0, -80.0))
		await physics_frames(30)
		print("  %s kicked hard at its front apron (80 N·s): %s; the apron cracked %s, broken %s" % [TABLES[i], r2, WoodFracture.cracked(apron), apron.broken or apron.has_meta(&"snapped")])
		# A front leg kicked under a sitting man, harder each time on a fresh chair: the least that snaps it
		# (ours and v2, the same 35 mm legs: 48 N·s, a boot's kick; v3's 40 mm legs are sturdier).
		var snapped_at := -1.0
		for j in 4:
			var kick: float = [48.0, 64.0, 80.0, 100.0][j]
			var under := await _place(SETS[i][0], Vector3(-3.0 - 1.5 * j, 0, -3.0 * i))
			var man := HumanBody.new()
			world.add_child(man)
			man.global_position = Seating.spot(under)
			await physics_frames(2)
			under.sit(man)
			var leg2 := _m(under, "leg_front_l")
			if under.take_blow(leg2, leg2.global_position, Vector3(kick, 0, 0)) == &"broke":
				snapped_at = kick
				break
		print("  %s: a front leg kicked under a sitting man snaps at %.0f N·s" % [SETS[i][0], snapped_at])
		check(snapped_at > 0.0, "%s pinned under a man, a hard kick snaps its leg" % SETS[i][0])
		if i == 0:
			check_eq(snapped_at, 48.0, "v2's leg, ours, snaps at a boot's kick")


func _fire(from: Vector3, to: Vector3) -> void:
	var t: RevolverTuning = load("res://config/revolver.tres")
	ballistics.fire(from, (to - from).normalized(), t.muzzle_velocity, t.bullet_mass, t.bullet_diameter)
	await physics_frames(6)


## A ball square on through a plank: a hole (the voxel carve), no split. One grazing along its grain:
## the plank splits (WoodFracture), no neat hole, and the split shows (its drawn shape cut, DressTear).
func test_a_square_shot_holes_a_plank_and_a_grazing_one_splits_it() -> void:
	for i in 2:
		await _shots(TABLES[i], SETS[i][2], -2.0 - 4.0 * i)


func _shots(table: StringName, normal: bool, z: float) -> void:
	var t := await _place(table, Vector3(0, 0, z))
	var sq := _m(t, "plank_2")
	var top := sq.global_position.y + sq.size.y * 0.5
	await _fire(sq.global_position + Vector3(0.1, 1.2, 0.0), sq.global_position + Vector3(0.1, 0, 0.0))
	var t2 := await _place(table, Vector3(4.0, 0, z))
	var gr := _m(t2, "plank_2")
	var c := gr.global_position
	# Along the grain (x), just over its top, coming down a few degrees.
	await _fire(Vector3(c.x - 1.6, top + 0.25, c.z), Vector3(c.x + 0.1, top - 0.004, c.z))
	WoodFracture.finish()
	DressTear.finish()
	await physics_frames(3)
	print("  %s square: holes %d, carved %s, cracked %s; grazing: holes %d, cracked %s, split its length %s, drawn torn %s" % [
			table, sq.holes.size(), sq.voxels != null, WoodFracture.cracked(sq), gr.holes.size(), WoodFracture.cracked(gr),
			WoodFracture.split_at(gr) > -INF, DressTear.torn(gr)])
	check((not sq.holes.is_empty() or sq.voxels != null) and not WoodFracture.cracked(sq), "square on: a hole, no split")
	check(WoodFracture.cracked(gr) and gr.holes.is_empty(), "grazing: split along its grain, no neat hole")
	var torn := gr.drawn_node()
	check(DressTear.torn(gr) and torn.mesh != null and (not normal or (torn.mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_TANGENT) != 0),
			"%s: the split shows (its plank's mesh cut along it), its tangents made again for a normal map" % table)
	t.queue_free()
	t2.queue_free()
	await physics_frames(2)


## Sean (#1921): a man falling on a table cracks its planks, they split at their joints, a leg can
## snap. Limp and thrown down flat onto it at 1.5, 3 and 6 m/s (test_fall_on_furniture's drop), ours
## (the round card table) beside: what broke, split, cracked.
func test_a_man_dropped_on_the_table() -> void:
	var rows := {}
	for id: StringName in [&"card_table", TABLES[0], TABLES[1]]:
		for v: float in [1.5, 3.0, 6.0]:
			rows["%s %.1f" % [id, v]] = await _drop(id, v)
	for table: StringName in TABLES:
		var soft: Dictionary = rows["%s 1.5" % table]
		var mid: Dictionary = rows["%s 3.0" % table]
		var hard: Dictionary = rows["%s 6.0" % table]
		check((soft.snapped as Array).is_empty(), "%s: a slump onto it breaks nothing" % table)
		check(not (mid.split as Array).is_empty() or not (mid.cracked as Array).is_empty(), "%s: at 3 m/s its planks crack or split" % table)
		check(not (hard.snapped as Array).is_empty() or hard.loose, "%s: at 6 m/s something of it breaks" % table)
	var TABLE: StringName = TABLES[0]
	# The same table in our card table's oak (is the difference its timber or its 44 mm planks?), and in
	# oak with a period top's 25 mm planks (the fix note's: the top's underside kept, the apron under it).
	var oak := PropKit.definition(TABLE).duplicate(true)
	oak.wood = "oak"
	PropKit._defs[&"saloon_table_v3_oak"] = oak
	var thin := oak.duplicate(true)
	for spec: Dictionary in thin.members:
		if String(spec.id).begins_with("plank"):
			spec.size[1] = 0.025
			spec.at[1] = 0.706 + 0.0125
	PropKit._defs[&"saloon_table_v3_oak25"] = thin
	for id: StringName in [&"saloon_table_v3_oak", &"saloon_table_v3_oak25"]:
		for v: float in [1.5, 3.0, 6.0]:
			await _drop(id, v)
		PropKit._defs.erase(id)


func _drop(prop: StringName, speed: float) -> Dictionary:
	var here := Node3D.new()
	world.add_child(here)
	var p := PropKit.spawn(prop)
	here.add_child(p)
	p.global_position = Vector3(0, 0, 6.0)
	await physics_frames(5)
	var man := HumanBody.new()
	man.rng_seed = 7
	here.add_child(man)
	man.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(15.0)) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 3, 6.0))
	await physics_frames(1)
	var pelvis := (man.parts[&"pelvis"] as Node3D).global_position
	var top := PropKit.bounds(p.definition).end.y
	man.global_position += Vector3(0.2 - pelvis.x, top + 0.18 - pelvis.y, 6.0 - pelvis.z)
	await physics_frames(1)
	var out := {"snapped": [], "split": [], "cracked": [], "loose": false}
	var on_break := func(id: StringName) -> void:
		if not p.loose and String(id).begins_with(String(p.structure_id) + "/"):
			(out.snapped as Array).append(String(id).get_slice("/", 1))
	Events.member_broken.connect(on_break)
	man.go_limp()
	for rb: Variant in man.parts.values():
		(rb as RigidBody3D).linear_velocity = Vector3(0.0, -speed, 0.0)
	await physics_frames(150)
	Events.member_broken.disconnect(on_break)
	WoodFracture.finish()
	DressTear.finish()
	for m in p.get_members():
		var id := String(m.member_id).get_slice("/", 1)
		if m.broken:
			continue
		if WoodFracture.split_at(m) > -INF:
			(out.split as Array).append(id)
		elif WoodFracture.cracked(m):
			(out.cracked as Array).append(id)
	out.loose = p.loose
	print("  %s at %.1f m/s: broke %s, split %s, cracked %s%s" % [prop, speed, out.snapped, out.split, out.cracked, ", went over" if p.loose else ""])
	here.queue_free()
	await physics_frames(2)
	return out


## Turned stock: the chair's spindles and legs are kit members (boxes for their physics, the turned mesh
## drawn): kicked short of breaking they crack in their record; a crack isn't drawn on a shaped member
## until it runs its length (then its mesh is cut along it, DressTear). Printed for the sheet.
func test_turned_spindles_and_legs_crack() -> void:
	for set: Array in SETS:
		await _turned(set[0])


func _turned(chair: StringName) -> void:
	var c := await _place(chair)
	var sp := _m(c, "spindle2")
	var leg := _m(c, "leg_front_r")
	var r1 := WoodFracture.blow(sp, sp.global_position, Vector3.FORWARD, 30.0, 60.0)
	var r2 := WoodFracture.blow(leg, leg.global_position, Vector3.LEFT, 200.0, 400.0)
	WoodFracture.finish()
	DressTear.finish()
	await physics_frames(3)
	print("  %s: a spindle struck: cracked %s, split %s, torn drawn %s (%s); a front leg: cracked %s, split %s, torn drawn %s" % [
			chair, WoodFracture.cracked(sp), WoodFracture.split_at(sp) > -INF, DressTear.torn(sp), r1.keys(),
			WoodFracture.cracked(leg), WoodFracture.split_at(leg) > -INF, DressTear.torn(leg)])
	check(WoodFracture.takes(sp) and WoodFracture.takes(leg), "turned oak takes cracks like any kit wood")
	check(WoodFracture.cracked(sp) or WoodFracture.cracked(leg), "%s: struck, they crack" % chair)
	c.queue_free()
	await physics_frames(2)
