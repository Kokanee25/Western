extends TestCase
## SunShafts (#1576): the sun through a building's openings and board gaps hangs in its air as
## shafts, along the sun, gone when the sun is off that wall or down; motes only in them; dustier
## rooms by their age and keeping; stirred by a shot inside; off takes it all away. A ball's hole the sun
## gets through (#2176) has its own pencil of dust and a spot where it lands, by day only.


var was_real := false
var was_dust := &"full"


func before_each() -> void:
	was_real = Settings.real_look
	was_dust = Settings.sun_dust
	Settings.real_look = true
	Settings.room_light = false
	Settings.sun_dust = &"full"
	RoomLight.active = false
	SunShafts.active = false


func after_each() -> void:
	Settings.room_light = false
	Settings.real_look = was_real
	Settings.sun_dust = was_dust


## A plain building, a clock with its sun coming `toward` (the way the light travels).
func _scene(toward: Vector3) -> Array:
	var clock := DayCycle.new()
	clock.config = load("res://config/day_cycle.tres")
	var sun := DirectionalLight3D.new()
	clock.sun = sun
	clock.add_child(sun)
	clock.world_environment = WorldEnvironment.new()
	clock.world_environment.environment = Environment.new()
	clock.add_child(clock.world_environment)
	add_child(clock)
	clock.set_process(false)
	clock.set_physics_process(false)
	clock.set_time(12.0)
	sun.light_energy = 1.0
	sun.global_transform = Transform3D(Basis.looking_at(toward.normalized(), Vector3.UP), Vector3(0, 30, -30))
	var b := FalseFrontBuilding.new()
	b.structure_id = &"dusty_store"
	b.furnished = false
	b.porch = false
	add_child(b)
	var rl := RoomLight.new()
	add_child(rl)
	var ss := SunShafts.new()
	add_child(ss)
	await physics_frames(2)
	Settings.room_light = true
	await _settle(ss)
	return [b, rl, ss, clock, sun]


func _settle(ss: SunShafts) -> void:
	for i in 300:
		await physics_frames(1)
		await process_frames(1)
		if i > 4 and SunShafts.active and not ss.busy():
			break
	await process_frames(2)


func _tidy(parts: Array) -> void:
	Settings.room_light = false
	await process_frames(2)
	for n: Node in parts:
		if n is DirectionalLight3D:
			continue
		n.queue_free()


func test_the_sun_through_the_front_hangs_in_the_room_along_its_way() -> void:
	var l := Vector3(0.0, -0.55, 1.0).normalized()
	var parts: Array = await _scene(l)
	var b: FalseFrontBuilding = parts[0]
	var ss: SunShafts = parts[2]
	var h := ss.house_of(b)
	check(h != null, "the building is looked at")
	check(not h.boxes.is_empty(), "shafts through the front's openings (%d)" % h.boxes.size())
	for box: Dictionary in h.boxes:
		var e: Vector3 = box.e
		check(rad_to_deg(e.normalized().angle_to(l)) < 0.5, "along the sun")
		var start := b.to_local(box.a)
		check(absf(start.z) < 0.2, "from the front wall (z %.2f)" % start.z)
		var end := b.to_local((box.a as Vector3) + e)
		# (Down to the floor; through a floor's gap a ray runs on under it: the depth stops it where it's drawn.)
		check(end.z > 0.3 and end.y < start.y + (box.v as Vector3).y, "into the room and down (%s)" % end)
	check(h.mesh != null and h.mesh.visible, "drawn")
	check(h.motes != null and h.motes.visible and h.motes.amount >= SunShafts.tune().min_motes, "motes in them")
	# Every mote starts inside a shaft.
	var tex := h.process.emission_point_texture as ImageTexture
	var img := tex.get_image()
	var inside := 0
	for i in img.get_width():
		var c := img.get_pixel(i, 0)
		var p := Vector3(c.r, c.g, c.b)
		for box: Dictionary in h.boxes:
			var m := Basis(box.u, box.v, box.e)
			var u := m.inverse() * (p - (box.a as Vector3))
			if u.x > -0.01 and u.x < 1.01 and u.y > -0.01 and u.y < 1.01 and u.z > -0.01 and u.z < 1.01:
				inside += 1
				break
	check(inside == img.get_width(), "every mote's start inside a shaft (%d of %d)" % [inside, img.get_width()])
	# Each mote knows its own shaft (#1669: it fades as it drifts out): its home box holds it, and the
	# box's map (as the motes' shader reads it) puts it in the unit cube.
	var homes := (h.process.emission_color_texture as ImageTexture).get_image()
	var maps := SunShafts.box_maps(h.boxes)
	var at_home := 0
	for i in img.get_width():
		var c := img.get_pixel(i, 0)
		var p := Vector3(c.r, c.g, c.b)
		var hc := homes.get_pixel(i, 0)
		var k := roundi(hc.r * 255.0) + 256 * roundi(hc.g * 255.0)
		var u := Vector3.ZERO
		for r in 3:
			var row := maps.get_pixel(k, r)
			u[r] = row.r * p.x + row.g * p.y + row.b * p.z + row.a
		if u.x > -0.001 and u.x < 1.001 and u.y > -0.001 and u.y < 1.001 and u.z > -0.001 and u.z < 1.001:
			at_home += 1
	check(at_home == img.get_width(), "every mote in its own box (%d of %d)" % [at_home, img.get_width()])
	check(h.mote_material.get_shader_parameter(&"boxes") != null, "the motes' shader has the boxes")
	# The beams take the sunlit floor's hue (#1669): a wood floor's gold, white with no RoomLight.
	check(SunShafts.floor_tint(null, b) == Color.WHITE, "no RoomLight: the sun's own colour")
	var tint := SunShafts.floor_tint(parts[1], b)
	check(tint.r >= tint.g and tint.g >= tint.b, "the floor's hue is warm or white (%s)" % tint)
	var sun_light: Vector3 = h.material.get_shader_parameter(&"sun_light")
	check(sun_light.z <= sun_light.x, "the shaft's light no bluer than red (%s)" % sun_light)
	# A shot inside stirs them.
	Events.shot_fired.emit(b.to_global(Vector3(b.width * 0.5, 1.5, b.depth * 0.5)), Vector3.FORWARD, null)
	check(h.stir > 0.3, "a shot inside stirs the dust (%.2f)" % h.stir)
	await process_frames(2)
	check(h.process.turbulence_influence_max > SunShafts.tune().turbulence_rest, "stirred motes turn more")
	# The sun down: gone.
	(parts[4] as DirectionalLight3D).visible = false
	await process_frames(2)
	check(not h.mesh.visible and not h.motes.visible, "no sun, no shaft")
	await _tidy(parts)


## (#1831) By night the moon's light through the front makes the same shafts and motes, in its own colour;
## moon_gain 0 leaves the night dark as before.
func test_the_moon_through_the_front_hangs_in_the_room_at_night() -> void:
	var l := Vector3(0.0, -0.55, 1.0).normalized()
	var parts: Array = await _scene(l)
	var b: FalseFrontBuilding = parts[0]
	var ss: SunShafts = parts[2]
	var clock: DayCycle = parts[3]
	var sun: DirectionalLight3D = parts[4]
	var moon := DirectionalLight3D.new()
	clock.moon = moon
	clock.add_child(moon)
	moon.light_color = Color(0.55, 0.65, 1.0)
	moon.light_energy = 0.4
	moon.global_transform = Transform3D(Basis.looking_at(Vector3(0.3, -0.6, 1.0).normalized(), Vector3.UP), Vector3(0, 30, -30))
	sun.visible = false
	check(SunShafts.shaft_light(clock) == moon, "the moon's light with the sun down")
	await _settle(ss)
	var h := ss.house_of(b)
	check(not h.boxes.is_empty() and h.mesh.visible, "shafts by moonlight (%d)" % h.boxes.size())
	for box: Dictionary in h.boxes:
		check(rad_to_deg((box.e as Vector3).normalized().angle_to(-moon.global_basis.z)) < 0.5, "along the moon")
	var lit: Vector3 = h.material.get_shader_parameter(&"sun_light")
	check(lit.z > lit.x, "in the moon's cool colour (%s)" % lit)
	# (#1838) no board gaps' shafts by the moon (`moon_gaps` off): they landed as blobs on saloon B's ceiling
	check(h.boxes.all(func(x: Dictionary) -> bool: return x.kind != &"gap"), "no board gaps' shafts by the moon")
	# (and with `moon_gaps` on, a gap facing the moon is cast: the jobs, not the boxes, whose cells a stud may shade)
	var ml := -moon.global_basis.z
	if h.gaps.any(func(g: SunShafts.Aperture) -> bool: return ml.dot((b.global_basis * g.inward).normalized()) > 0.05):
		var room: RoomLight = parts[1]
		var gap_jobs := func() -> bool: return h.jobs.any(func(j: Dictionary) -> bool: return (j.ap as SunShafts.Aperture).kind == &"gap")
		ss._begin_cast(h, ml, room, true)
		check(not gap_jobs.call(), "by the moon no gap is cast")
		SunShafts.tune().moon_gaps = true
		ss._begin_cast(h, ml, room, true)
		check(gap_jobs.call(), "moon_gaps on: the gaps facing it are")
		SunShafts.tune().moon_gaps = false
		ss.redo()
		await _settle(ss)
	var was := SunShafts.tune().moon_gain
	SunShafts.tune().moon_gain = 0.0
	check(SunShafts.shaft_light(clock) == sun, "moon_gain 0: the sun's only")
	await _settle(ss)
	check(not h.mesh.visible and not h.motes.visible, "and the night dark as before")
	SunShafts.tune().moon_gain = was
	moon.queue_free()
	await _tidy(parts)


func test_the_sun_on_the_back_wall_lets_none_in_at_the_front() -> void:
	var parts: Array = await _scene(Vector3(0.0, -0.55, -1.0))
	var b: FalseFrontBuilding = parts[0]
	var ss: SunShafts = parts[2]
	var h := ss.house_of(b)
	for box: Dictionary in h.boxes:
		check(b.to_local(box.a).z > b.depth * 0.5, "a shaft only from the back (z %.2f)" % b.to_local(box.a).z)
	await _tidy(parts)


func test_off_takes_it_away() -> void:
	var parts: Array = await _scene(Vector3(0.0, -0.55, 1.0))
	var b: FalseFrontBuilding = parts[0]
	check(b.find_children("SunShafts", "MeshInstance3D", false, false).size() == 1, "a shaft mesh")
	Settings.sun_dust = &"off"
	await process_frames(3)
	check(not SunShafts.active, "off")
	check(b.find_children("SunShafts", "MeshInstance3D", false, false).is_empty(), "the mesh gone")
	check(b.find_children("DustMotes", "GPUParticles3D", false, false).is_empty(), "the motes gone")
	await _tidy(parts)


func test_the_board_gaps_are_found_from_the_siding() -> void:
	var b := FalseFrontBuilding.new()
	b.structure_id = &"gappy"
	b.furnished = false
	b.porch = false
	add_child(b)
	await physics_frames(1)
	var gaps := SunShafts.board_gaps(b)
	var siding := b.get_members().filter(func(m: StructureMember) -> bool: return String(m.member_id).contains("/siding/c"))
	if siding.is_empty():
		check(gaps.is_empty(), "lap siding: no gaps")
	else:
		check(not gaps.is_empty(), "vertical boards: gaps between them (%d)" % gaps.size())
		for g: SunShafts.Aperture in gaps:
			check(g.rect.size.x >= SunShafts.tune().gap_min and g.rect.size.x <= SunShafts.tune().gap_max, "a gap's width")
			check(g.inward.length() > 0.99, "it knows which way is in")
	b.queue_free()


## #1669: cells merge into one box only while their runs into the room agree. A window whose lower
## rows stop on a gallery floor (2 m) and upper rows fly on past its edge (8 m) is two boxes, so
## none of its light runs on through the floor.
func test_cells_whose_runs_differ_are_separate_boxes() -> void:
	var nx := 3
	var ny := 4
	var lit := PackedFloat32Array()
	lit.resize(nx * ny)
	for j in ny:
		for i in nx:
			lit[j * nx + i] = 2.0 if j < 2 else 8.0
	var rects := SunShafts.cell_rects(lit, nx, ny)
	check(rects.size() == 2, "a short box and a long one (%d)" % rects.size())
	for r: Array in rects:
		check(SunShafts.runs_agree(float(r[5]), float(r[2])), "each box's cells agree (%.1f to %.1f)" % [r[5], r[2]])
		check(int(r[3]) == 0 and int(r[4]) == nx, "each the window's width")
	# A step along a row splits it too; even runs (a little ragged) stay one box.
	lit[1] = 8.0
	check(SunShafts.cell_rects(lit, nx, ny).size() > 2, "a long cell in a short row splits the row")
	for k in lit.size():
		lit[k] = 5.0 + 0.1 * float(k % 3)
	check(SunShafts.cell_rects(lit, nx, ny).size() == 1, "even runs: one box")
	lit[4] = -1.0
	var holed := SunShafts.cell_rects(lit, nx, ny)
	var cells := 0
	for r: Array in holed:
		cells += (int(r[1]) - int(r[0])) * (int(r[4]) - int(r[3]))
	check(cells == nx * ny - 1, "a shaded cell is left out, the rest kept (%d)" % cells)


## The box map the motes read (SunShafts.box_maps) takes a box's corners to the unit cube's.
func test_a_box_map_takes_its_corners_to_the_unit_cube() -> void:
	var box := {"a": Vector3(1, 2, 3), "u": Vector3(0.5, 0, 0), "v": Vector3(0, 1.2, 0), "e": Vector3(0.3, -1.0, 2.0)}
	var img := SunShafts.box_maps([box])
	var to_unit := func(p: Vector3) -> Vector3:
		var u := Vector3.ZERO
		for r in 3:
			var row := img.get_pixel(0, r)
			u[r] = row.r * p.x + row.g * p.y + row.b * p.z + row.a
		return u
	check((to_unit.call(box.a) as Vector3).length() < 1e-4, "its corner to 0")
	var far: Vector3 = box.a + box.u + box.v + box.e
	check((to_unit.call(far) as Vector3).distance_to(Vector3.ONE) < 1e-4, "its far corner to 1")
	check(absf(img.get_pixel(0, 3).b - (box.e as Vector3).length()) < 1e-4, "its length in row 3")


func test_dust_by_age_and_keeping() -> void:
	var shack := Node.new()
	shack.set_meta(&"x", 0)
	var old := SpecLike.new()
	old.spec = {"use": {"years": 25, "clean": 0.0}}
	var kept := SpecLike.new()
	kept.spec = {"use": {"years": 1, "clean": 0.85}}
	check(SunShafts.dust_of(old) > 0.9, "an old room never swept is as dusty as it gets (%.2f)" % SunShafts.dust_of(old))
	check(SunShafts.dust_of(kept) < 0.15, "a new, kept room nearly clean (%.2f)" % SunShafts.dust_of(kept))
	check(SunShafts.dust_of(shack) > SunShafts.dust_of(kept), "no age known: between")
	for n: Node in [shack, old, kept]:
		n.free()


class SpecLike:
	extends Node
	var spec := {}


func test_a_building_is_near_by_where_the_camera_is_now() -> void:
	# #2169: looked for again only once the camera has moved far enough for one to come or go.
	var parts: Array = await _scene(Vector3(0.2, -0.8, 0.6))
	var b: FalseFrontBuilding = parts[0]
	var ss: SunShafts = parts[2]
	var h := ss.house_of(b)
	var cam := Camera3D.new()
	add_child(cam)
	cam.global_position = b.to_global(Vector3(b.width * 0.5, 1.6, -5.0))
	cam.make_current()
	await process_frames(2)
	check(h.near and h.mesh.visible, "5 m off: its shafts drawn")
	var near := SunShafts.tune().near
	cam.global_position = b.to_global(Vector3(b.width * 0.5, 1.6, -near - 1.0))
	await process_frames(2)
	check(not h.near and not h.mesh.visible and not h.motes.visible, "past `near`: put away within a frame")
	cam.global_position = b.to_global(Vector3(b.width * 0.5, 1.6, -near + 1.0))
	await process_frames(2)
	check(h.near and h.mesh.visible, "two metres nearer: back within a frame")
	cam.queue_free()
	await _tidy(parts)


func test_the_shafts_shaders_follow_the_light() -> void:
	# #2169: sent only when changed, so a change must go.
	var parts: Array = await _scene(Vector3(0.2, -0.8, 0.6))
	var h := (parts[2] as SunShafts).house_of(parts[0])
	var sun: DirectionalLight3D = parts[4]
	var was: Vector3 = h.material.get_shader_parameter(&"sun_light")
	sun.light_energy = 0.5
	await process_frames(2)
	var now: Vector3 = h.material.get_shader_parameter(&"sun_light")
	check(now.distance_to(was * 0.5) < 0.01 * was.length(), "half the sun, half the light in them (%s, %s)" % [was, now])
	for u: StringName in [&"gain", &"phase_g", &"steps", &"extinction", &"sun_dir"]:
		check(h.material.get_shader_parameter(u) != null, "%s sent" % u)
	await _tidy(parts)


## (#2176, Sean's hero moment) A ball's hole breaks nothing, so it's no opening: the hole the sun gets through
## has a thin shaft in the dust down the sun's own line and a spot where it lands, by day only; a hole in a wall
## the sun is off has none. The holed board casts its own carved shadow (out of its batch's joined one, #2118), so
## its shadow follows the hole too.
func test_a_balls_hole_the_sun_gets_through_has_a_pencil_of_dust_and_a_spot() -> void:
	if not StructureMember.voxels_available():
		check(false, "the native plugin carves (VoxelMember registered, voxel damage on)")
		return
	# The sun on the left wall (it has no window), in and down across the room.
	var l := Vector3(1.0, -0.5, 0.15).normalized()
	var parts: Array = await _scene(l)
	var b: FalseFrontBuilding = parts[0]
	var ss: SunShafts = parts[2]
	var sun: DirectionalLight3D = parts[4]
	var h := ss.house_of(b)
	check(h.hole_lines.is_empty(), "no holes: no pencils")
	var bal := Ballistics.new()
	add_child(bal)
	var space := b.get_world_3d().direct_space_state
	# A place on the left wall's boards with no stud behind it, on the sun's line.
	var at := Vector3.INF
	var board: StructureMember = null
	for i in 12:
		var p := b.to_global(Vector3(0.0, 2.0, b.depth * 0.35 + 0.11 * i))
		var q := PhysicsRayQueryParameters3D.create(p - l * 1.5, p + l * 0.25, Layers.WORLD)
		var first := space.intersect_ray(q)
		if first.is_empty() or not first.collider is StructureMember:
			continue
		q.exclude = [first.rid]
		if space.intersect_ray(q).is_empty():
			at = p
			board = first.collider
			break
	check(board != null, "a board of the left wall with nothing behind it")
	if board == null:
		await _tidy(parts + [bal])
		return
	var whole := board.drawn_node().mesh if board.drawn_node() else null
	var gun := RevolverTuning.new()
	var ball := bal.fire(at - l * 1.5, l, gun.muzzle_velocity, gun.bullet_mass, gun.bullet_diameter)
	for i in 90:
		await physics_frames(1)
		if bal.bullets.is_empty():
			break
	check(not ball.hits.is_empty() and ball.hits[0].penetrated, "the ball goes through the board")
	check(not board.holes.is_empty(), "and leaves its hole in it")
	var works := b.get_node_or_null(^"VoxelWorks") as VoxelWorks
	if works:
		works.finish()
	await _settle(ss)
	# The board's shadow follows its hole: out of its batch (and so its joined shadow), its own carved mesh casting.
	var drawn := board.drawn_node()
	check(not b._batched.has(board), "the holed board is out of its batch")
	check(drawn != null and drawn.visible and drawn.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON,
			"it casts its own shadow")
	check(drawn != null and drawn.mesh != whole, "from its carved mesh: the hole is in its shadow")
	# The pencil and its spot.
	check_eq(h.hole_lines.size(), 1, "the sun gets through the hole")
	if h.hole_lines.size() == 1:
		var line: Dictionary = h.hole_lines[0]
		check((line.from as Vector3).distance_to(at) < 0.05, "from the hole (%.3f m off)" % (line.from as Vector3).distance_to(at))
		check(rad_to_deg(((line.to as Vector3) - (line.from as Vector3)).angle_to(l)) < 0.5, "down the sun's line")
		var lands := b.to_local(line.to)
		check(lands.x > 0.3 and lands.x < b.width + 0.1 and lands.y < 2.0, "on into the room and down (%s)" % lands)
		check(is_instance_valid(h.hole_mesh) and h.hole_mesh.visible and h.hole_mesh.mesh != null, "its pencil drawn")
		check(float(h.hole_material.get_shader_parameter(&"gain")) > 0.0, "lit in the room's dust")
		# The sun's image through a pinhole (#2163's critic: no gold rod): the hole's own width at the wall, wider by
		# the sun's half degree a metre, in a box that holds it; and the dust lit round its mouth, a second box.
		var r := SunShafts.hole_radius(line)
		check(float(line.get("radius", 0.0)) > 0.0 and r >= SunShafts.tune().hole_radius_min and r <= SunShafts.tune().hole_radius_max,
				"the hole's own radius, within the dials (%.4f m of %.4f)" % [r, float(line.get("radius", 0.0))])
		check_eq(float(h.hole_material.get_shader_parameter(&"pencil")), 1.0, "drawn as a pinhole's beam")
		if is_instance_valid(h.hole_mesh) and h.hole_mesh.mesh != null:
			var arrays := h.hole_mesh.mesh.surface_get_arrays(0)
			var info: PackedFloat32Array = arrays[Mesh.ARRAY_CUSTOM3]
			check_eq((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(), 24, "three boxes: its beam, the dust's glow round it and its mouth's glow")
			check_near(info[0], r, 0.0001, "the beam's box carries the hole's radius")
			check_near(info[1], 2.0 * (r + SunShafts.SUN_HALF * float(line.run)) + 0.004, 0.0005,
					"as wide as the sun's image at its far end (%.3f m over %.2f m)" % [info[1], float(line.run)])
			# (#2163) ... and the dust's glow round it (`hole_halo`), to where that's gone.
			var tnh := SunShafts.tune()
			check(tnh.hole_halo > 0.0 and tnh.hole_halo_size > 0.0, "the game has the dust's glow round a pencil on")
			# (CUSTOM3 is four floats a vertex, eight vertices a box: the second box's start at 32)
			check_near(info[32], 1.0 + r, 0.0001, "the glow's box says so (1 + the radius)")
			check_near(info[33], 4.4 * (r + SunShafts.SUN_HALF * float(line.run) + tnh.hole_halo_size), 0.0005,
					"wide enough for the glow to be gone at its sides (%.3f m)" % info[33])
			check_eq(float(h.hole_material.get_shader_parameter(&"halo")), tnh.hole_halo, "the glow sent to the shader")
			check(info[1] > 2.0 * r + 0.01, "wider than the hole: it spreads")
			check_near(info[64], -SunShafts.tune().hole_aureole_size, 0.0001, "the glow's box its ball's radius, marked by its sign")
		var spots := h.hole_spots.filter(func(d: Decal) -> bool: return d.visible)
		check_eq(spots.size(), 1, "one spot where it lands")
		if spots.size() == 1:
			var d: Decal = spots[0]
			check(d.global_position.distance_to(line.to) < 0.01, "where the sun lands")
			check(d.emission_energy > 0.0, "lit by the sun (%.2f)" % d.emission_energy)
			check(d.size.x > maxf(2.0 * r, SunShafts.tune().hole_spot_size) * 2.0, "the sun's own image: wider the further it's thrown (%.3f m)" % d.size.x)
		# (#2163) The pencil is dusty air: finer clumps that drift, and motes crossing it, by the air's own clock.
		var tna := SunShafts.tune()
		check(tna.hole_fine > 0.0 and tna.hole_motes_per_m > 0.0, "the game has a pencil's clumps and motes on")
		check_eq(float(h.hole_material.get_shader_parameter(&"fine")), tna.hole_fine, "the finer clumps sent to the shader")
		check(is_instance_valid(h.hole_motes) and h.hole_motes.visible, "its motes drawn")
		if is_instance_valid(h.hole_motes):
			check_eq(h.hole_motes.multimesh.instance_count, int(float(line.run) * tna.hole_motes_per_m), "so many a metre of it")
			check(h.hole_motes.custom_aabb.has_point(line.from) and h.hole_motes.custom_aabb.has_point(line.to), "kept in view from its mouth to its landing")
			check(float(h.hole_mote_material.get_shader_parameter(&"gain")) > 0.0, "lit by the pencil in the room's dust")
			check((h.hole_mote_material.get_shader_parameter(&"sun_dir") as Vector3).is_equal_approx(h.hole_sun), "along the pencil's own line")
			# (the dust's first critic: "specks too big near", and far off they "cut the thin beams into dashes")
			check_eq(float(h.hole_mote_material.get_shader_parameter(&"max_px")), tna.hole_mote_most_px, "a mote never drawn bigger than its cap")
			check_eq(float(h.hole_mote_material.get_shader_parameter(&"far")), tna.hole_mote_far, "and gone by its distance")
			check(tna.hole_mote_most_px >= tna.mote_min_px and tna.hole_mote_far > 1.0, "the cap over the least a mote is drawn, the distance past arm's length")
		var t0: float = h.hole_material.get_shader_parameter(&"air_clock")
		await process_frames(10)
		var t1: float = h.hole_material.get_shader_parameter(&"air_clock")
		check(t1 > t0, "the air moves (%.3f s in ten frames)" % (t1 - t0))
		if is_instance_valid(h.hole_motes):
			check_eq(float(h.hole_mote_material.get_shader_parameter(&"air_clock")), t1, "the motes on the same clock as the clumps")
		# The shots' own dust: a stirred room's pencils are brighter, and its air quicker.
		var calm: float = h.hole_material.get_shader_parameter(&"gain")
		Events.shot_fired.emit(b.to_global(Vector3(b.width * 0.5, 1.5, b.depth * 0.5)), Vector3.FORWARD, null)
		await process_frames(2)
		check(float(h.hole_material.get_shader_parameter(&"gain")) > calm, "brighter in the dust a shot raised")
		var t2: float = h.hole_material.get_shader_parameter(&"air_clock")
		await process_frames(10)
		check(float(h.hole_material.get_shader_parameter(&"air_clock")) - t2 > (t1 - t0) * 1.5, "and the stirred air moves faster")
	# A ball out through the far wall, the wall the sun is off: its hole has no sun behind it.
	var out_at := b.to_global(Vector3(b.width, 1.2, b.depth * 0.5))
	bal.fire(out_at - Vector3.RIGHT * 1.0, Vector3.RIGHT, gun.muzzle_velocity, gun.bullet_mass, gun.bullet_diameter)
	for i in 90:
		await physics_frames(1)
		if bal.bullets.is_empty():
			break
	if works == null:
		works = b.get_node_or_null(^"VoxelWorks") as VoxelWorks
	if works:
		works.finish()
	await _settle(ss)
	check(h.holed.size() >= 2, "the second ball's hole is known (%d members holed)" % h.holed.size())
	check_eq(h.hole_lines.size(), 1, "a hole in the wall the sun is off has no pencil")
	# By day only: the sun down, they're out.
	sun.visible = false
	await process_frames(2)
	check(not h.hole_mesh.visible, "no sun, no pencil")
	check(h.hole_spots.all(func(d: Decal) -> bool: return not d.visible), "and no spot")
	await _tidy(parts + [bal])


## (#2163, film's way: `hole_wall_reach`) A level shot with the sun high: the sun's line doesn't run through the
## hole (the board's own thickness stands in it), so by the true test it has no shaft. With the dial it has one,
## from the hole's mouth on the room's side, down the sun's line.
func test_a_level_shots_hole_has_its_shaft_as_film_has_it() -> void:
	if not StructureMember.voxels_available():
		check(false, "the native plugin carves (VoxelMember registered, voxel damage on)")
		return
	var l := Vector3(1.0, -0.9, 0.15).normalized()  # (on the left wall, 42 degrees up)
	var parts: Array = await _scene(l)
	var b: FalseFrontBuilding = parts[0]
	var ss: SunShafts = parts[2]
	var h := ss.house_of(b)
	var tn := SunShafts.tune()
	var was := tn.hole_wall_reach
	check(was > 0.0, "the game has it on (%.2f m)" % was)
	tn.hole_wall_reach = 0.0
	var bal := Ballistics.new()
	add_child(bal)
	var space := b.get_world_3d().direct_space_state
	var way := Vector3.RIGHT  # (level, square on to the left wall)
	# A place on the left wall's boards with no stud behind it, nor in the sun's line on into the room.
	var at := Vector3.INF
	for i in 16:
		var p := b.to_global(Vector3(0.0, 2.0, b.depth * 0.35 + 0.11 * i))
		var q := PhysicsRayQueryParameters3D.create(p - way * 1.5, p + way * 0.25, Layers.WORLD)
		var first := space.intersect_ray(q)
		if first.is_empty() or not first.collider is StructureMember:
			continue
		q.exclude = [first.rid]
		if not space.intersect_ray(q).is_empty():
			continue
		var inside: Vector3 = first.position + way * 0.06
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(inside, inside + l * 0.6, Layers.WORLD)).is_empty():
			at = p
			break
	check(at.is_finite(), "a board of the left wall with nothing behind it")
	if not at.is_finite():
		tn.hole_wall_reach = was
		await _tidy(parts + [bal])
		return
	var gun := RevolverTuning.new()
	var ball := bal.fire(at - way * 1.5, way, gun.muzzle_velocity, gun.bullet_mass, gun.bullet_diameter)
	for i in 90:
		await physics_frames(1)
		if bal.bullets.is_empty():
			break
	check(not ball.hits.is_empty() and ball.hits[0].penetrated, "the ball goes through the board")
	var works := b.get_node_or_null(^"VoxelWorks") as VoxelWorks
	if works:
		works.finish()
	await _settle(ss)
	var holed := h.holed.size()
	check(holed >= 1, "its hole is known (%d members holed)" % holed)
	check(h.stir > 0.0, "the ball threw the board's dust into the room (stir %.2f)" % h.stir)
	check_eq(h.hole_lines.size(), 0, "by the true test the sun doesn't run through a level hole: no shaft")
	tn.hole_wall_reach = was
	ss.redo()
	await _settle(ss)
	check_eq(h.hole_lines.size(), 1, "as film has it: the hole has its shaft")
	if h.hole_lines.size() == 1:
		var line: Dictionary = h.hole_lines[0]
		check((line.from as Vector3).distance_to(at) < 0.08, "from the hole's mouth in the room (%.3f m off)" % (line.from as Vector3).distance_to(at))
		check(b.to_local(line.from).x > 0.0, "on the room's side of the board")
		check(rad_to_deg(((line.to as Vector3) - (line.from as Vector3)).angle_to(l)) < 0.5, "down the sun's line, not the ball's")
		var lands := b.to_local(line.to)
		check(lands.x > 0.3 and lands.x < b.width + 0.1 and lands.y < 2.0, "on into the room and down (%s)" % lands)
		check_eq(h.hole_spots.filter(func(d: Decal) -> bool: return d.visible).size(), 1, "one spot where it lands")
		# Its landing gives a little of the sun back to the room (`hole_bounce_*`).
		var back: Array = h.hole_lights.filter(func(s: SpotLight3D) -> bool: return s.visible)
		check_eq(back.size(), 1, "one light back off where it lands")
		if back.size() == 1:
			var s: SpotLight3D = back[0]
			check(not s.shadow_enabled and s.light_specular == 0.0, "a bounce: no shadow, no highlight")
			check(s.light_energy > 0.0 and s.light_energy <= tn.hole_bounce_most, "lit, within the dial (%.3f)" % s.light_energy)
			var sunny := s.light_color.r >= s.light_color.g and s.light_color.g >= s.light_color.b
			check(sunny and s.light_color.b > 0.25, "the sun's colour warmed by the boards, not the boards' own (%s)" % s.light_color)
			check((-s.global_basis.z).dot(line.normal as Vector3) > 0.99, "facing into the room off what the sun lands on")
			check(s.global_position.distance_to(line.to) < 0.35, "from where it lands")
	# A ball out through the far wall, which the sun is off: the room's own walls and roof shade that line.
	var out_at := b.to_global(Vector3(b.width, 1.2, b.depth * 0.5))
	bal.fire(out_at - way * 1.0, way, gun.muzzle_velocity, gun.bullet_mass, gun.bullet_diameter)
	for i in 90:
		await physics_frames(1)
		if bal.bullets.is_empty():
			break
	if works == null:
		works = b.get_node_or_null(^"VoxelWorks") as VoxelWorks
	if works:
		works.finish()
	await _settle(ss)
	check(h.holed.size() > holed, "the second ball's hole is known (%d members holed)" % h.holed.size())
	check_eq(h.hole_lines.size(), 1, "a hole in the wall the sun is off still has none")
	await _tidy(parts + [bal])


func test_the_holes_landings_merge_into_a_few_lights() -> void:
	# (#2163, `hole_bounce_*`) Forty holes are not forty lights: landings near one another on one face are one.
	var l := Vector3(1.0, -1.0, 0.0).normalized()
	var lines: Array = []
	for i in 10:  # (ten on the floor, within a metre)
		var to := Vector3(2.0 + 0.1 * i, 0.0, 1.0)
		lines.append({"from": to - l * 2.0, "to": to, "normal": Vector3.UP, "colour": Color(0.4, 0.3, 0.2), "lands": true})
	for i in 3:  # (three on the far wall)
		var to := Vector3(6.0, 1.0 + 0.2 * i, 1.0)
		lines.append({"from": to - l * 2.0, "to": to, "normal": Vector3.LEFT, "colour": Color(0.8, 0.8, 0.8), "lands": true})
	lines.append({"from": Vector3.ZERO, "to": l * 9.0, "normal": -l, "colour": Color.WHITE, "lands": false})  # (out a door)
	lines.append({"from": Vector3(0, 3, 9), "to": Vector3(3, 0, 9), "normal": Vector3.UP, "colour": Color(0.4, 0.3, 0.2), "lands": true})  # (one alone, far off)
	var all: Array = SunShafts.hole_clusters(lines, 1.6, 8)
	check_eq(all.size(), 3, "the floor's, the wall's and the one alone")
	if all.size() == 3:
		check(is_equal_approx(all[0].holes, 10.0 * l.dot(Vector3.DOWN)), "the floor's first: ten holes, by how squarely the sun lands (%.2f)" % all[0].holes)
		check((all[0].pos as Vector3).distance_to(Vector3(2.45, 0.0, 1.0)) < 0.01, "at their middle")
		check((all[0].normal as Vector3).is_equal_approx(Vector3.UP), "facing up off the floor")
		check((all[0].colour as Color).is_equal_approx(Color(0.4, 0.3, 0.2)), "in the boards' colour")
		check((all[1].normal as Vector3).is_equal_approx(Vector3.LEFT), "then the wall's")
	check_eq(SunShafts.hole_clusters(lines, 1.6, 2).size(), 2, "no more than the dial's count: the most holes kept")
	check_eq(SunShafts.hole_clusters([], 1.6, 3).size(), 0, "no holes, no lights")


func test_a_pencils_motes_are_its_own() -> void:
	# (#2163, `hole_motes_per_m`) Each pencil has its motes by its length; a building's are capped, every pencil
	# thinned alike; and a hole's motes stay as they are when another ball comes through.
	var l := Vector3(1.0, -1.0, 0.0).normalized()
	var one := {"from": Vector3(1.0, 2.0, 3.0), "to": Vector3(1.0, 2.0, 3.0) + l * 2.0, "run": 2.0, "radius": 0.01}
	var two := {"from": Vector3(1.0, 1.5, 4.0), "to": Vector3(1.0, 1.5, 4.0) + l * 1.0, "run": 1.0, "radius": 0.012}
	var a := SunShafts.hole_mote_data([one], 50.0, 1000)
	check_eq(a.size(), 100 * 16, "fifty a metre of a two-metre pencil, 16 floats each")
	if a.size() == 100 * 16:
		check(Vector3(a[3], a[7], a[11]).is_equal_approx(one.from), "each at its hole's mouth (the shader places it along the pencil)")
		check(is_equal_approx(a[12], 2.0) and is_equal_approx(a[13], SunShafts.hole_radius(one)), "carrying its pencil's run and the hole's radius as drawn")
		check(is_equal_approx(a[16 + 15], 1.0) and is_equal_approx(a[99 * 16 + 15], 99.0), "numbered within its hole")
		check(a[14] >= 0.0 and a[14] <= 1.0, "with its hole's seed (%.4f)" % a[14])
	var both := SunShafts.hole_mote_data([two, one], 50.0, 1000)
	check_eq(both.size(), 150 * 16, "another hole's motes beside them")
	if both.size() == 150 * 16 and a.size() == 100 * 16:
		check(both.slice(50 * 16) == a, "the first hole's motes are as they were")
		check(not is_equal_approx(both[14], a[14]), "the new hole's seed its own")
	var capped := SunShafts.hole_mote_data([two, one], 50.0, 60)
	check_eq(capped.size(), 60 * 16, "no more than the building's most")
	if capped.size() == 60 * 16:
		check(is_equal_approx(capped[12], 1.0) and is_equal_approx(capped[20 * 16 + 12], 2.0), "every pencil thinned alike (20 and 40)")
	check_eq(SunShafts.hole_mote_data([one], 0.0, 1000).size(), 0, "none a metre: none")
	check_eq(SunShafts.hole_mote_data([], 50.0, 1000).size(), 0, "no holes: none")


func test_a_low_suns_dust_is_thinner() -> void:
	# (#2163) Beams lying flat across a whole room: the eye looks through all of them at once.
	var tn := SunShaftTuning.new()
	check(is_equal_approx(SunShafts.low_sun(tn, 0.9), 1.0), "the sun high: all of the gain")
	check(is_equal_approx(SunShafts.low_sun(tn, 0.6), 1.0), "and at 37 degrees still")
	check(is_equal_approx(SunShafts.low_sun(tn, 0.0), tn.low_sun_gain), "on the horizon: the dial")
	var mid := SunShafts.low_sun(tn, 0.165)
	check(mid < 0.6 and mid > tn.low_sun_gain, "an hour and a half before sunset, most of the way to it (%.2f)" % mid)
	check(tn.low_sun_gain < 1.0 and tn.low_sun_gain > 0.0, "thinner, never gone")

