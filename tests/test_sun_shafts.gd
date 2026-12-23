extends TestCase
## SunShafts (#1576): the sun through a building's openings and board gaps hangs in its air as
## shafts, along the sun, gone when the sun is off that wall or down; motes only in them; dustier
## rooms by their age and keeping; stirred by a shot inside; off takes it all away.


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
