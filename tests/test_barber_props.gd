extends TestCase
## ChatGPT's barber & bathhouse props that passed the review (#2047; experiments/prop_lab/barber_bathhouse/
## README.md, written by its integrate.py from ChatGPT's hand-over): each loads as a kit of its own drawn
## from its own meshes (no box drawn), its maps out of the GLB and VRAM-compressed with mipmaps; the
## floor pieces stand and the wall pieces hang; the pole shot, kicked and knocked over; the tank and the
## tub hold water and a hole lets it run; a man dropped on the tub; the hand-held things lie, and the mug
## shatters when shot. The fix batch (#2055): the chair, the dressing case, the washstand and the mug case,
## board by board: each kicked and shot, the mirror shattered, a man sat in the chair and dropped on it.
## Printed lines are the sheet's numbers; the checks are what must hold.

const FLOOR := [&"barber_pole", &"cold_water_tank", &"bath_tub", &"bath_heater", &"barber_chair", &"dressing_case", &"barber_washstand"]
const WALL := [&"barber_prices", &"mountain_print", &"mule_print", &"railway_photo", &"river_bather", &"barber_clock", &"mug_case"]
const HAND := [&"razor", &"hone", &"shaving_mug", &"strop"]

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


func _place(id: StringName, at := Vector3.ZERO) -> KitProp:
	var p := PropKit.spawn(id)
	world.add_child(p)
	p.global_position = at
	await physics_frames(KitProp.SETTLE_FRAMES + 4)
	return p


func _m(p: KitProp, id: String) -> StructureMember:
	for m in p.get_members():
		if String(m.member_id).get_slice("/", 1) == id:
			return m
	return null


static func _tris(mesh: Mesh) -> int:
	var n := 0
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		n += ((a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() if a[Mesh.ARRAY_INDEX] != null else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
	return n


func _fire(from: Vector3, to: Vector3) -> void:
	var t: RevolverTuning = load("res://config/revolver.tres")
	ballistics.fire(from, (to - from).normalized(), t.muzzle_velocity, t.bullet_mass, t.bullet_diameter)
	await physics_frames(6)


## Each a kit of its own, in the game; every member drawn from its named part, the part inside its box,
## with a mending role; the maps beside the model (the GLB carries none), compressed with mipmaps.
func test_each_loads_as_its_own_kit_drawn_from_its_model() -> void:
	for id: StringName in FLOOR + WALL + HAND:
		var def := PropKit.definition(id)
		check(not def.is_empty() and def.id == String(id) and bool(def.get("in_game", false)), "%s: its own kit file, in the game" % id)
		var model := String(id)
		for ext in ["albedo", "orm"]:
			var imp := FileAccess.get_file_as_string("res://assets/props/models/%s_%s.png.import" % [model, ext])
			check(imp.contains("compress/mode=2") and imp.contains("mipmaps/generate=true"), "%s_%s: VRAM-compressed with mipmaps" % [model, ext])
		check(FileAccess.get_file_as_bytes("res://assets/props/models/%s.glb" % model).size() < 1_000_000, "%s.glb: geometry only (its maps outside it)" % model)
		check(PropModels.pbr(model).albedo_texture != null, "%s: its albedo on its look" % model)
		if def.kind != "members":
			continue
		var tris := 0
		var worst := 0.0
		for spec: Dictionary in def.members:
			if (spec.get("draw", {}) as Dictionary).get("shape", "") != "mesh":
				continue
			var part := PropKit.model_part(String(spec.draw.model), String(spec.draw.part))
			check(part != null, "%s/%s: its part is in the model" % [id, spec.id])
			if part == null:
				continue
			tris += _tris(part)
			for d: Dictionary in spec.get("dress", []):
				var dd: Dictionary = d.get("draw", {})
				if dd.get("shape", "") == "mesh":
					tris += _tris(PropKit.model_part(String(dd.model), String(dd.part)))
			if spec.has("rot"):  # a stave turned to face out: its box isn't the prop's axes'
				continue
			var box := AABB(PropKit.vec(spec.at) - PropKit.vec(spec.size) * 0.5, PropKit.vec(spec.size))
			var got := part.get_aabb()
			worst = maxf(worst, maxf((box.position - got.position).abs().length(), (box.end - got.end).abs().length()))
			if id != &"barber_clock" or spec.has("role"):
				check(spec.has("role"), "%s/%s: a role for mending" % [id, spec.id])
		print("  %s: %d members, %d triangles, parts off their boxes by %.1f mm at most" % [id, def.members.size(), tris, worst * 1000.0])
		if id != &"barber_clock":  # ChatGPT's own boxes: the octagon's corners and the round pane approximated
			check(worst < 0.005, "%s: each part fills its member's box" % id)


## The floor pieces stand on their feet, every member drawn by its model; the wall pieces hang on nails.
func test_they_stand_and_hang() -> void:
	var x := 0.0
	for id: StringName in FLOOR:
		var p := await _place(id, Vector3(x, 0, 0))
		x += 2.5
		await physics_frames(20)
		var boxes := 0
		for m in p.get_members():
			var mi := m.drawn_node()
			if mi and mi.mesh and _tris(mi.mesh) == 12:
				boxes += 1
		var fell := p.settle()
		print("  %s: settle %s" % [id, fell])
		print("  %s: stands %s, mass %.0f kg, %d members, %d batches" % [id, not p.loose, p.mass(), p.member_count(), p.batch_count()])
		check(fell.is_empty() and not p.loose, "%s stands" % id)
		check_eq(boxes, 0, "%s: every member drawn by its model" % id)
	var wall := Structure.new()
	wall.structure_id = &"barber_wall"
	world.add_child(wall)
	for i in 9:
		wall.add_member("stud%d" % i, &"stud", &"framing", Vector3(0.05, 3.0, 0.1), Vector3(-8.0 + 2.0 * i, 1.5, -10.07))
	for i in 20:
		wall.add_member("board%d" % i, &"board", &"framing", Vector3(17.0, 0.15, 0.02), Vector3(0, 0.075 + 0.15 * i, -10.01))
	wall.infer_supports()
	x = -6.5
	for id: StringName in WALL:
		var p := await _place(id, Vector3(x, 1.8, -10.0))
		x += 2.2
		check(p.hung() and not p.loose, "%s hangs on its nails" % id)


## Sean's rule (#2030): a shot, a kick, a man dropped on it. The pole: a ball through it holes it; a
## boot to its box cracks or moves it, never more; a hard shove high up takes it over (it stands free).
func test_the_pole_shot_kicked_and_knocked_over() -> void:
	var p := await _place(&"barber_pole")
	var pole := _m(p, "pole")
	await _fire(pole.global_position + Vector3(0, 0, 3.0), pole.global_position)
	WoodFracture.finish()
	print("  pole shot: holes %d, carved %s, cracked %s, broken %s" % [pole.holes.size(), pole.voxels != null, WoodFracture.cracked(pole), pole.broken])
	check(not pole.holes.is_empty() or pole.voxels != null, "a ball holes the pole")
	var base := _m(p, "base")
	print("  before the kick: base broken %s, pole broken %s, loose %s" % [base.broken, pole.broken, p.loose])
	var kick := p.take_blow(base, base.global_position + Vector3(0, 0, 0.23), Vector3(0, 0, -48.0))
	print("  base kicked (48 N·s): %s" % kick)
	check(kick != &"broke", "a boot doesn't break its box")
	var p2 := await _place(&"barber_pole", Vector3(3, 0, 0))
	var top := _m(p2, "ball")
	var shove := p2.take_blow(top, top.global_position, Vector3(0, 0, -160.0))
	await physics_frames(90)
	print("  shoved at the ball (160 N·s): %s, loose %s" % [shove, p2.loose])
	check(p2.loose or shove == &"broke", "a hard shove high up takes it over or breaks it")


## The tank and the tub hold water (PropContents), and a ball low through a stave or a side lets it run.
func test_the_tank_and_the_tub_hold_water_and_leak_when_holed() -> void:
	for row: Array in [[&"cold_water_tank", "stave_05", 600.0], [&"bath_tub", "side_front", 150.0]]:
		var p := await _place(row[0], Vector3(0, 0, -4.0 * float(row[0] == &"bath_tub")))
		var c := p.contents
		check(c != null and c.liquid == &"water", "%s holds water" % row[0])
		if c == null:
			continue
		print("  %s: %.0f l in it, %.0f l to the brim" % [row[0], c.litres, c.capacity])
		check_near(c.litres, row[2], 1.0, "%s: as filled" % row[0])
		check(c.capacity > c.litres, "%s: room to the brim" % row[0])
		var m := _m(p, row[1])
		var at := m.global_position
		at.y = 0.15
		var out := (at - p.global_position)
		out.y = 0.0
		out = out.normalized() if out.length() > 0.01 else Vector3(0, 0, 1)
		# A ball through it low, from outside (the tub's front, a stave of the tank).
		await _fire(at + out * 2.0, at - out * 0.2)
		await physics_frames(2)
		print("  %s shot low: holes %d, leaks %d, level %.3f m, the leak's head %.3f m" % [row[0], m.holes.size(), c.leaks.size(), c.level(), c.head(c.leaks[0]) if not c.leaks.is_empty() else -1.0])
		check(c.leaks.size() >= 1, "%s: a hole low in it leaks" % row[0])
		var before := c.litres
		await physics_frames(60)
		check(c.litres < before, "%s: and the water runs out (%.2f l)" % [row[0], before - c.litres])


## A man thrown down flat onto the tub at 3 and 6 m/s (the furniture test's drop): what broke or cracked.
func test_a_man_dropped_on_the_tub() -> void:
	for speed: float in [3.0, 6.0]:
		var here := Node3D.new()
		world.add_child(here)
		var p := PropKit.spawn(&"bath_tub")
		here.add_child(p)
		p.global_position = Vector3(0, 0, 6.0)
		await physics_frames(5)
		var man := HumanBody.new()
		man.rng_seed = 7
		here.add_child(man)
		man.global_transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 3, 6.0))
		await physics_frames(1)
		var pelvis := (man.parts[&"pelvis"] as Node3D).global_position
		man.global_position += Vector3(-pelvis.x, 0.66 - pelvis.y, 6.0 - pelvis.z)
		await physics_frames(1)
		var broke: Array = []
		var on_break := func(id: StringName) -> void:
			if String(id).begins_with(String(p.structure_id) + "/"):
				broke.append(String(id).get_slice("/", 1))
		Events.member_broken.connect(on_break)
		man.go_limp()
		for rb: Variant in man.parts.values():
			(rb as RigidBody3D).linear_velocity = Vector3(0.0, -speed, 0.0)
		await physics_frames(150)
		Events.member_broken.disconnect(on_break)
		WoodFracture.finish()
		var cracked: Array = []
		for m in p.get_members():
			if not m.broken and WoodFracture.cracked(m):
				cracked.append(String(m.member_id).get_slice("/", 1))
		print("  a man onto the tub at %.0f m/s: broke %s, cracked %s, went over %s, water %.0f l" % [speed, broke, cracked, p.loose, p.contents.litres if p.contents else -1.0])
		check(not p.loose, "the tub doesn't go over under a man (%.0f m/s)" % speed)
		here.queue_free()
		await physics_frames(2)


## The hand-held things lie where they're put; the mug is china: a ball shatters it.
func test_the_hand_held_things_lie_and_the_mug_shatters() -> void:
	var x := 0.0
	for id: StringName in HAND:
		var p := PropKit.make(id) as GlassProp
		check(p != null, "%s is a rigid prop" % id)
		if p == null:
			continue
		world.add_child(p)
		p.global_position = Vector3(x, 0.02, 3.0)
		x += 0.5
		await physics_frames(40)
		check(not p.broken and p.global_position.y < 0.2, "%s lies on the floor" % id)
		if id == &"shaving_mug":
			await _fire(p.global_position + Vector3(0, 0.05, 2.0), p.global_position + Vector3(0, 0.05, 0))
			check(p.broken, "a ball shatters the mug")


## The fix batch (#2055): each carcass is its boards, so a boot or a ball breaks a board, not the piece.
## Kicked at its front low (48 N·s, the kick's), it cracks a board, breaks it or slides (a slid kit prop
## goes as one body); a ball through a side holes that board and leaves the rest standing.
func test_the_fixed_furniture_kicked_and_shot() -> void:
	for row: Array in [[&"barber_chair", "base_front", "arm_l"], [&"dressing_case", "door_l", "side_r"], [&"barber_washstand", "door", "side_l"]]:
		var p := await _place(row[0], Vector3(0, 0, -6.0))
		var n := p.member_count()
		var kicked := _m(p, row[1])
		var kick := p.take_blow(kicked, kicked.global_position + Vector3(0, 0, 0.1), Vector3(0, 0, -48.0))
		await physics_frames(60)
		WoodFracture.finish()
		var broken := p.get_members().filter(func(m: StructureMember) -> bool: return m.broken).size()
		print("  %s kicked at %s (48 N·s): %s, cracked %s, %d broken, slid (loose) %s" % [row[0], row[1], kick, WoodFracture.cracked(kicked), broken, p.loose])
		check(p.loose or broken <= 2, "%s: a kick breaks a board at most, or slides it" % row[0])
		p.queue_free()
		await physics_frames(2)
		p = await _place(row[0], Vector3(4.0, 0, -6.0))  # clear of what the kick left
		var shot := _m(p, row[2])
		var at := shot.global_position
		var side := Vector3(signf(at.x - p.global_position.x), 0, 0)
		await _fire(at + side * 3.0, at - side * 0.3)
		WoodFracture.finish()
		broken = p.get_members().filter(func(m: StructureMember) -> bool: return m.broken).size()
		var hit := p.get_members().filter(func(m: StructureMember) -> bool: return not m.holes.is_empty() or m.voxels != null).map(func(m: StructureMember) -> String: return String(m.member_id).get_slice("/", 1))
		print("  %s: holed %s" % [row[0], hit])
		print("  %s: a ball through %s: holes %d, carved %s, cracked %s, %d of %d members broken, loose %s" % [row[0], row[2], shot.holes.size(), shot.voxels != null, WoodFracture.cracked(shot), broken, n, p.loose])
		check(not shot.holes.is_empty() or shot.voxels != null or shot.broken, "%s: a ball holes %s" % [row[0], row[2]])
		check(not p.loose and broken <= 3, "%s: one ball breaks a board or two, not the piece" % row[0])
		p.queue_free()
		await physics_frames(2)


## The dressing case's mirror is glass: a ball shatters the pane it hits and not the other; its marble
## counter takes the ball as stone.
func test_the_dressing_case_mirror_shatters() -> void:
	var p := await _place(&"dressing_case", Vector3(0, 0, -8.0))
	var l := _m(p, "mirror_l")
	var r := _m(p, "mirror_r")
	check(l != null and l.kind == &"glass" and l.wood == &"glass", "the mirror is a glass member")
	await _fire(l.global_position + Vector3(0, 0, 3.0), l.global_position - Vector3(0, 0, 0.2))
	await physics_frames(10)
	print("  mirror_l shot: broken %s; mirror_r broken %s" % [l.broken, r.broken])
	check(l.broken, "a ball shatters the pane it hits")
	check(not r.broken, "and not the other")
	check(_m(p, "slab_c").wood == &"stone", "the counter is marble (stone)")


## The mug case hangs by its back: a ball along a row of holes (from the side, so it doesn't go on into
## the wall that holds the nails) splinters the strips in its way, and the case stays on its nails.
func test_the_mug_case_shot_on_its_wall() -> void:
	var wall := Structure.new()
	wall.structure_id = &"mug_wall"
	world.add_child(wall)
	for i in 3:
		wall.add_member("stud%d" % i, &"stud", &"framing", Vector3(0.05, 3.0, 0.1), Vector3(-1.0 + i, 1.5, -10.07))
	for i in 20:
		wall.add_member("board%d" % i, &"board", &"framing", Vector3(3.0, 0.15, 0.02), Vector3(0, 0.075 + 0.15 * i, -10.01))
	wall.infer_supports()
	var p := await _place(&"mug_case", Vector3(0, 1.6, -10.0))
	check(p.hung(), "the mug case hangs on its nails")
	var strip := _m(p, "divider_8")
	await _fire(strip.global_position + Vector3(3.0, 0, 0), strip.global_position - Vector3(0.3, 0, 0))
	WoodFracture.finish()
	print("  divider_8 shot: broken %s, holes %d, carved %s; hung %s, loose %s" % [strip.broken, strip.holes.size(), strip.voxels != null, p.hung(), p.loose])
	check(strip.broken or not strip.holes.is_empty() or strip.voxels != null, "the ball takes the strip")
	check(p.hung() and not p.loose, "and the case stays on its nails")


## A man sits in the chair (its seat takes his weight); a man dropped flat onto it at 3 and 6 m/s (the
## furniture test's drop): what broke or cracked, and whether it stayed up.
func test_a_man_in_the_chair_and_dropped_on_it() -> void:
	var c := await _place(&"barber_chair", Vector3(0, 0, 3.0))
	var sitter := HumanBody.new()
	world.add_child(sitter)
	sitter.set_pose(&"sit_back")
	await physics_frames(10)
	check(c.sit(sitter), "a man sits in the barber's chair")
	await physics_frames(60)
	print("  seated: loose %s, broken %d" % [c.loose, c.get_members().filter(func(m: StructureMember) -> bool: return m.broken).size()])
	check(not c.loose and not _m(c, "seat").broken, "it holds him")
	c.leave()
	sitter.queue_free()
	c.queue_free()
	await physics_frames(2)
	for speed: float in [3.0, 6.0]:
		var here := Node3D.new()
		world.add_child(here)
		var p := PropKit.spawn(&"barber_chair")
		here.add_child(p)
		p.global_position = Vector3(0, 0, 6.0)
		await physics_frames(5)
		var man := HumanBody.new()
		man.rng_seed = 7
		here.add_child(man)
		man.global_transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 3, 6.0))
		await physics_frames(1)
		var pelvis := (man.parts[&"pelvis"] as Node3D).global_position
		man.global_position += Vector3(-pelvis.x, 0.85 - pelvis.y, 5.93 - pelvis.z)
		await physics_frames(1)
		var broke: Array = []
		var on_break := func(id: StringName) -> void:
			if String(id).begins_with(String(p.structure_id) + "/"):
				broke.append(String(id).get_slice("/", 1))
		Events.member_broken.connect(on_break)
		man.go_limp()
		for rb: Variant in man.parts.values():
			(rb as RigidBody3D).linear_velocity = Vector3(0.0, -speed, 0.0)
		await physics_frames(150)
		Events.member_broken.disconnect(on_break)
		WoodFracture.finish()
		var cracked: Array = []
		for m in p.get_members():
			if not m.broken and WoodFracture.cracked(m):
				cracked.append(String(m.member_id).get_slice("/", 1))
		print("  a man onto the chair at %.0f m/s: broke %s, cracked %s, went over %s" % [speed, broke, cracked, p.loose])
		if speed < 4.0:
			check(broke.is_empty(), "a man falling into it at 3 m/s breaks nothing")
		here.queue_free()
		await physics_frames(2)
