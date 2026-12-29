extends TestCase
## The same three beams, spans and fabric as the lab entrance.
const Block := preload("res://src/art/occidental_block.gd")
const Canvas := preload("res://src/art/tear_canvas.gd")
var house: Structure
var panel: Canvas


func before_each() -> void:
	await _build_bays()


func _build_bays() -> void:
	house = Structure.new()
	house.structure_id = &"test_awning"
	add_child(house)
	for i in 3:
		house.add_member("street/beam/%d" % i, &"beam", &"framing", Vector3(3, 0.24, 0.16),
				Vector3((i - 1) * 3.0, 3.94, -0.084))
	Block._awnings(house, true)
	panel = house.get_member("test_awning/street/beam/1").get_node("Sunshade/CanvasContact")
	await physics_frames(2)


func after_each() -> void:
	if is_instance_valid(house):
		house.queue_free()
		await physics_frames(2)


func test_player_stretches_and_ruptures_one_bay() -> void:
	var next: Canvas = house.get_member("test_awning/street/beam/0").get_node("Sunshade/CanvasContact")
	var original := next.cover.mesh
	check_eq(panel.cover.mesh, original, "share the undamaged grid")
	check(panel.cloth != next.cloth, "independent deformation")
	check(panel.cloth.get_shader_parameter(&"wind") == true, "wind enabled")
	var player := load("res://scenes/player.tscn").instantiate() as Player
	player.input_enabled = false
	player.position = Vector3(0.54, 5.45, 0.68)
	house.add_child(player)
	var peak := 0.0
	var loss := 0.0
	var previous := 0.0
	for i in 56:
		await physics_frames(1)
		peak = maxf(peak, panel.stretch)
		loss = maxf(loss, player.velocity.y - previous)
		previous = player.velocity.y
	print("Canvas player ", peak, " m, ", panel.absorbed, " J, speed recovery ", loss, " cuts ", panel.cuts)
	check(peak >= 0.3 and panel.absorbed > 0.0 and loss > 0.0, "cushion the fall")
	check_eq(panel.cuts.size(), 1, "single hit")
	check(panel.open_at(0.54) and not panel.open_at(-0.74), "impact position")
	check(player.position.y < 3.0, "passes through")
	check(next.cuts.is_empty() and next.cover.mesh == original, "neighbour intact")
	check(panel.cover.mesh != original, "separate torn mesh")
	var flaps := panel.frame.find_children("*", "SolverCloth", false, false)
	print("Canvas flaps ", flaps.size(), " remaining ", panel.cover.mesh.surface_get_array_index_len(0),
			" original ", original.surface_get_array_index_len(0))
	check_eq(flaps.size(), 2, "two pinned flaps")
	var count: int = panel.cover.mesh.surface_get_array_index_len(0)
	for flap: SolverCloth in flaps:
		count += flap.triangles().size()
		check(flap.look.get_shader_parameter(&"loose") == true, "flutter after tearing")
		var start := flap.start_points()
		var now := flap.points_now()
		var fixed := 0
		var hanging := 0
		for i in now.size():
			if flap.core.is_pinned(i):
				fixed += 1
				check(now[i].distance_to(start[i]) < 0.001, "attached to the frame")
			elif now[i].y < start[i].y - 0.12:
				hanging += 1
		check(fixed > 2 and hanging > 5, "hinges and hangs")
	check_eq(count, original.surface_get_array_index_len(0), "every triangle accounted for")
	var active := flaps[0] as SolverCloth
	var indices := active.triangles()
	var pts := active.points_now()
	var a := pts[indices[0]]
	var b := pts[indices[1]]
	var c := pts[indices[2]]
	var centre := (a + b + c) / 3.0
	var normal := (b - a).cross(c - a).normalized()
	panel.damage.trace(centre - normal * 0.03, centre + normal * 0.03, 0.011, panel.rack)
	check(not panel.damage.shots.is_empty(), "bullet crosses a moving flap")
	player.position = Vector3(0.54, 5.45, 0.68)
	player.velocity = Vector3.ZERO
	await physics_frames(52)
	check_eq(panel.cuts.size(), 1, "same opening stays open")
	player.position = Vector3(-0.74, 5.45, 0.68)
	player.velocity = Vector3.ZERO
	await physics_frames(52)
	check_eq(panel.cuts.size(), 2, "the remaining fabric can still tear")
	check(panel.open_at(-0.74) and panel.open_at(0.54), "both holes stay open")


func test_ragdoll_rips_canvas_without_repeated_limb_hits() -> void:
	var man := HumanBody.new()
	man.position = Vector3(-0.44, 5.34, 0.58)
	house.add_child(man)
	await physics_frames(2)
	man.go_limp(Vector3.DOWN * 0.5)
	var peak := 0
	var ticks := 0
	for i in 65:
		await physics_frames(1)
		var touching := 0
		for wrap in panel.wraps:
			touching += wrap.contacts
		if touching > 0:
			peak = maxi(peak, touching)
			ticks += 1
	print("Wrap contacts ", peak, " across ", ticks, " ticks")
	check(peak > 3 and ticks >= 3, "cloth rides moving body")
	await physics_frames(40)
	check(panel.wraps.is_empty(), "body released")
	for flap: SolverCloth in panel.frame.find_children("*", "SolverCloth", false, false):
		check(not flap.core.has_body() and flap.stretch() < 1.15, "cloth lets go without runaway stretch")
	print("Canvas ragdoll ", panel.absorbed, " J, cuts ", panel.cuts, " pelvis ", man.parts.pelvis.global_position)
	check(panel.open_at(-0.44) and panel.absorbed > 0.0, "impact on the left")
	check_eq(panel.cuts.size(), 1, "one person, one cut")
	check(man.parts.pelvis.global_position.y < 3.5, "body clear below")


func test_crossing_below_and_falling_beyond_the_roller_leave_it_intact() -> void:
	var player := load("res://scenes/player.tscn").instantiate() as Player
	player.input_enabled = false
	player.position = Vector3(0, 1.0, 0.58)
	house.add_child(player)
	await physics_frames(10)
	player.position = Vector3(0, 5.35, 1.74)
	player.velocity = Vector3.ZERO
	await physics_frames(45)
	check(panel.cuts.is_empty() and panel.absorbed == 0.0, "no phantom impact")


func test_broken_beam_disables_its_cover() -> void:
	house.hide()
	await physics_frames(2)
	house.show()
	check(panel.monitoring and panel.frame.is_visible_in_tree(), "temporary hiding preserves it")
	house.get_member("test_awning/street/beam/1").broken = true
	await physics_frames(2)
	check(not panel.monitoring and not panel.frame.visible, "gone with the beam")


func test_earlier_lab_modes_have_no_contact_or_wind() -> void:
	var still := Structure.new()
	still.structure_id = &"still_awning"
	add_child(still)
	var beam := still.add_member("street/beam/0", &"beam", &"framing", Vector3(3, 0.24, 0.16),
			Vector3(-8, 3.94, -0.084))
	Block._awnings(still)
	var cover: MeshInstance3D = beam.get_node("Sunshade/Ticking")
	check(not beam.has_node("Sunshade/CanvasContact"), "no physics outside the trial")
	check(cover.material_override.get_shader_parameter(&"wind") != true, "fixed canvas")
	still.queue_free()
	await physics_frames(2)


func test_save_restores_two_tears_and_bend_without_a_second_impact() -> void:
	check(not SaveGame.capture(get_tree()).has("awnings"), "no section until a bay tears")
	var player := load("res://scenes/player.tscn").instantiate() as Player
	player.input_enabled = false
	house.add_child(player)
	for x in [-0.74, 0.54]:
		player.position = Vector3(x, 5.45, 0.68)
		player.velocity = Vector3.ZERO
		await physics_frames(56)
	var slot := "test_canvas_%d" % Time.get_ticks_usec()
	var state := SaveGame.capture(get_tree())
	check_eq(state.get("awnings", {}).size(), 1, "store only this bay")
	check_eq(SaveGame.write(state, slot), OK, "write a real save")
	var disk := SaveGame.read(slot)
	DirAccess.remove_absolute(SaveGame.path_of(slot))
	var original := panel.cover.mesh.surface_get_arrays(0)
	var spans := panel.cuts.duplicate()
	house.queue_free()
	await physics_frames(2)
	await _build_bays()
	var report := SaveGame.apply(get_tree(), {"awnings": disk.get("awnings", {})})
	check(report.missed.is_empty(), "found the beam in the new building")
	check_eq(panel.cuts, spans, "both cuts in order")
	check(panel.cover.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] == original[Mesh.ARRAY_INDEX], "same fabric left")
	check(panel.frame.rotation.x > 0.01, "permanent bend")
	check(panel.stretch == 0.0 and panel.absorbed == 0.0, "no second impact")
	check_eq(panel.frame.find_children("*Flap*", "MeshInstance3D", false, false).size(), 4, "four resting flaps")
	check_eq(SaveGame.capture(get_tree()).get("awnings"), state.get("awnings"), "stable on resave")
	player = load("res://scenes/player.tscn").instantiate() as Player
	player.input_enabled = false
	player.position = Vector3(0.54, 5.45, 0.68)
	house.add_child(player)
	await physics_frames(56)
	check(player.position.y < 3.0 and panel.absorbed == 0.0, "pass through restored hole")


func test_broken_beam_and_invalid_saved_spans_cannot_recreate_canvas() -> void:
	var damage := {"cuts": [Vector2i(-4, 100), Vector2i(62, 80), Vector2i(72, 90)],
		"depths": PackedFloat32Array([0.4, 0.4, 0.5]), "angle": 0.1}
	panel.load_dict(damage)
	check_eq(panel.cuts.size(), 1, "invalid and overlapping cuts skipped")
	check_eq(panel.rack.failed, 0, "older save without mounting data keeps both arms")
	var other: Canvas = house.get_member("test_awning/street/beam/0").get_node("Sunshade/CanvasContact")
	other.frame.get_parent().broken = true
	other.load_dict(damage)
	check(other.cuts.is_empty() and other.save_dict().is_empty(), "broken beam stays gone")


## Run with lab.py check canvas. Building the finished street requires
## the same launch flags as play canvas, including the opt-in art passes.
func test_valley_save_with_and_without_canvas_mode() -> void:
	house.queue_free()
	await physics_frames(2)
	if "--occidental-canvas" not in OS.get_cmdline_user_args():
		var dormant := {"valley_saloon/street/beam/0": {"cuts": [Vector2i(12, 40)],
			"depths": PackedFloat32Array([0.45]), "angle": 0.11}}
		var result := SaveGame.apply(get_tree(), {"awnings": dormant})
		check(result.missed.is_empty(), "an older mode can open a canvas save")
		check(not SaveGame.capture(get_tree()).has("awnings"), "no live bays in this mode")
		return
	ValleyRegion.set_to(Vector2(30, -4), 39.0, "east block")
	var scene := load("res://scenes/valley.tscn") as PackedScene
	var valley := scene.instantiate() as ValleyWorld
	add_child(valley)
	await physics_frames(5)
	var saloon: Structure = valley.buildings.saloon
	var bays := saloon.find_children("CanvasContact", "Area3D", true, false)
	if not check(bays.size() == 3, "three live covers in the valley"):
		valley.queue_free()
		ValleyRegion.off()
		return
	var middle: Canvas = saloon.get_member("valley_saloon/street/beam/1").get_node("Sunshade/CanvasContact")
	var short_bay: Canvas = saloon.get_member("valley_saloon/street/beam/0").get_node("Sunshade/CanvasContact")
	var man := HumanBody.new()
	man.position = middle.frame.to_global(Vector3(-0.18, 1.67, 0.61))
	valley.add_child(man)
	await physics_frames(2)
	man.go_limp(Vector3.DOWN * 0.4)
	await physics_frames(77)
	check_eq(middle.cuts.size(), 1, "ragdoll tore the centre")
	check(short_bay.cuts.is_empty(), "neighbour undisturbed")
	man.queue_free()
	var player := valley.get_node("Player") as Player
	player.input_enabled = false
	player.global_position = short_bay.frame.to_global(Vector3(-0.35, 1.5, 0.72))
	player.velocity = Vector3(0.2, -0.5, 0.05)
	await physics_frames(80)
	check_eq(short_bay.cuts.size(), 1, "player tore the shorter bay")
	check(player.global_position.y < short_bay.global_position.y - 2.0, "player below the canvas")
	middle.damage.puncture(Vector2(0.83, 0.37), 0.011)
	var aim := short_bay.frame.to_global(Vector3(-1.01, -0.13, 0.24))
	short_bay.light_from(aim - Vector3.UP, aim + Vector3.UP * 0.22, [])
	check(short_bay.damage.burning, "lab ignition can target the intact cloth")
	await physics_frames(21)
	short_bay.damage.douse(short_bay.global_position, 2.3, 4)
	check(not short_bay.damage.burning and short_bay.damage.radius > 0.0, "wet, charred canvas")
	var slot := "test_valley_canvas_%d" % Time.get_ticks_usec()
	check_eq(SaveGame.save(get_tree(), slot).error, OK, "save the valley")
	var saved := SaveGame.read(slot)
	DirAccess.remove_absolute(SaveGame.path_of(slot))
	check_eq(saved.get("awnings", {}).size(), 2, "two damaged bays")
	valley.queue_free()
	await physics_frames(4)
	valley = scene.instantiate() as ValleyWorld
	add_child(valley)
	await physics_frames(5)
	check(not SaveGame.capture(get_tree()).has("awnings"), "fresh valley intact")
	var report := SaveGame.apply(get_tree(), saved)
	check(report.missed.is_empty(), "all saved objects restored %s" % [report.missed])
	await physics_frames(5)
	check_eq(SaveGame.capture(get_tree()).get("awnings"), saved.get("awnings"), "two bays restored on the rebuilt street")
	valley.queue_free()
	ValleyRegion.off()
	await physics_frames(4)


func test_corner_pulls_one_mount_and_retracts_the_leading_edge() -> void:
	var player := load("res://scenes/player.tscn").instantiate() as Player
	player.input_enabled = false
	player.position = Vector3(0.76, 5.65, 0.91)
	house.add_child(player)
	await physics_frames(100)
	var rack = panel.rack
	print("Rack ", rack.failed, " motion ", rack.swing, " cuts ", panel.cuts)
	check_eq(rack.failed, 2, "right fastening pulled out")
	var left: Node3D = panel.frame.get_node("LeftArm")
	var right: Node3D = panel.frame.get_node("RightArm")
	check_near(left.position.y, -0.569, 0.001, "left still attached")
	check(right.position.y < left.position.y - 0.6, "free corner fell")
	check_near(left.position.distance_to(right.position), 2.78, 0.001, "roller length")
	check(right.rotation.x < -1.0 and is_zero_approx(left.rotation.x), "only one arm hangs")
	check_eq(panel.frame.find_children("Fringe*", "MeshInstance3D", false, false).size(), 2, "two fringes")
	var plate := left.get_child(0) as MeshInstance3D
	check(plate.get_aabb().end.y + left.position.y < 0.0, "plate below balcony")
	check(plate.get_aabb().position.y + left.position.y < -0.70, "plate spans the arm hinge")
	var first := panel.frame.get_node("Fringe") as MeshInstance3D
	var vertices := first.mesh.surface_get_arrays(0)
	check(vertices[Mesh.ARRAY_VERTEX].size() >= 18 * 30, "individual warp threads")
	var fibre := vertices[Mesh.ARRAY_TEX_UV2] as PackedVector2Array
	check(fibre[0].x == 0.0 and fibre[8].x == 1.0, "anchored roots and free tips")
	var shift: Vector3 = panel.cloth.get_shader_parameter(&"roller_shift")
	check(shift.y < -0.3, "fabric travels with the iron")
	var sample := Vector3(-0.45, -0.33, 0.68)
	var bent: Vector3 = sample + rack.displacement(sample.x, sample.z / Canvas.DEPTH)
	check(rack.sheet_point(bent, Canvas.DEPTH).distance_to(sample) < 0.001, "surface follows the tilted roller")
	var state := panel.save_dict()
	house.queue_free()
	await physics_frames(2)
	await _build_bays()
	panel.load_dict(state)
	check_eq(panel.rack.failed, 2, "failure saved")
	check_eq(panel.save_dict(), state, "unchanged on reload")
	check_eq(panel.frame.find_children("Fringe*", "MeshInstance3D", false, false).size(), 2, "fringe restored")
	var back := panel.frame.get_node("Fringe") as MeshInstance3D
	check(back.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV] == vertices[Mesh.ARRAY_TEX_UV],
			"the same threads return after loading")
	check(not back.is_physics_processing(), "no per-frame geometry rebuild after loading")
	# The intact sliver beyond the hole no longer reaches its old position.
	player = load("res://scenes/player.tscn").instantiate() as Player
	player.input_enabled = false
	player.position = Vector3(1.35, 5.65, 1.08)
	house.add_child(player)
	await physics_frames(70)
	check_eq(panel.cuts.size(), 1, "no phantom hit past the pulled-in corner")


func test_centre_load_and_two_successive_mount_failures() -> void:
	var rack = panel.rack
	rack.strike(Vector2(0.5, 0.55), 540.0)
	check_eq(rack.failed, 0, "centre load shared")
	rack.strike(Vector2(0.04, 0.1), 700.0)
	check_eq(rack.failed, 0, "little leverage near wall")
	rack.strike(Vector2(0.12, 0.8), 520.0)
	await physics_frames(80)
	check_eq(rack.failed, 1, "left mount can fail first")
	check(rack.displacement(-1.39, 1.0).y < -0.6 and rack.displacement(1.39, 1.0).length() < 0.001,
			"right end is the pivot")
	rack.strike(Vector2(0.86, 0.72), 540.0)
	await physics_frames(90)
	check_eq(rack.failed, 3, "both released")
	check_near(rack.displacement(1.39, 1.0).y, -0.65, 0.001, "roller supported by the fabric")


func test_torn_weave_is_repeatable_and_depends_on_where_it_was_hit() -> void:
	var cut := Vector2i(21, 57)
	var unique := {}
	for i in range(cut.x, cut.y + 1):
		var depth := Canvas.rip_depth(i, cut, 0.42)
		check_eq(depth, Canvas.rip_depth(i, cut, 0.42), "repeatable")
		check(depth > 0.1 and depth < 0.9, "seams intact")
		unique[roundi(depth * 500)] = true
	check(unique.size() > 18, "continuous torn edge instead of whole rows")
	check(Canvas.rip_depth(32, cut, 0.42) != Canvas.rip_depth(32, Vector2i(16, 52), 0.42),
			"sideways impact changes pattern")


func test_shots_follow_free_flight_and_save_without_tearing() -> void:
	var balls := Ballistics.new()
	house.add_child(balls)
	var block := StaticBody3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.5, 0.2, 1.0)
	var solid := CollisionShape3D.new()
	solid.shape = box
	block.add_child(solid)
	block.position = Vector3(-0.7, 4.7, 0.61)
	house.add_child(block)
	await physics_frames(2)
	var through := balls.fire(Vector3(0.4, 5.6, 0.61), Vector3.DOWN, 240, 0.016, 0.011)
	balls.fire(Vector3(-0.7, 5.6, 0.61), Vector3.DOWN, 240, 0.016, 0.011)
	await physics_frames(2)
	check(through.alive and through.position.y < 3.0, "thin canvas lets the ball through")
	if not check_eq(panel.damage.shots.size(), 1, "the covered shot stops before the cloth"):
		return
	var shot := panel.damage.shots[0]
	check_near(shot.x, 1.89, 0.005, "one actual puncture on the right")
	check(panel.cuts.is_empty(), "a ball does not drop the roller")
	balls.fire(Vector3(0.4, 1.5, 0.61), Vector3.UP, 240, 0.016, 0.011)
	await physics_frames(2)
	check_eq(panel.damage.shots.size(), 1, "same hole from underneath")
	var slot := "canvas_shots_%d" % Time.get_ticks_usec()
	check_eq(SaveGame.write(SaveGame.capture(get_tree()), slot), OK, "write holes")
	var disk := SaveGame.read(slot)
	DirAccess.remove_absolute(SaveGame.path_of(slot))
	house.queue_free()
	await physics_frames(2)
	await _build_bays()
	SaveGame.apply(get_tree(), {"awnings": disk.get("awnings", {})})
	check_eq(panel.damage.shots.size(), 1, "saved with no tears")
	check_eq(panel.cloth.get_shader_parameter(&"hole_count"), 1, "visible after loading")
	panel._detach(Vector2i(40, 75), 0.6, true)
	check_eq(panel.frame.get_node("WallFlap1").material_override.get_shader_parameter(&"hole_count"), 1,
			"same coordinates on the folded cloth")


func test_beam_fire_burns_through_and_water_preserves_the_scorch() -> void:
	house.collapses = false  # The three test beams stand without posts.
	var fire := FireSystem.new()
	house.add_child(fire)
	fire.ignite(panel.frame.get_parent())
	await physics_frames(22)
	check(panel.damage.burning, "catches from the beam")
	var radius := panel.damage.radius
	await physics_frames(55)
	check(panel.damage.radius > radius and panel.damage.gone(Vector2(0.5, 0.13)), "fire opens the weave")
	check(not panel.damage.gone(Vector2(0.83, 0.51)), "far side still carries weight")
	var lit := panel.save_dict()
	fire.douse(Vector3(6, 3.95, 0), 0.5, 2.0)
	check(panel.damage.burning, "water too far away")
	fire.douse(Vector3(0, 3.95, 0.1), 1.0, 12.0)
	check(not panel.damage.burning, "water stops the spread")
	var wet := panel.save_dict()
	await physics_frames(16)
	check_eq(wet, panel.save_dict(), "water leaves a permanent charred edge")
	house.queue_free()
	await physics_frames(2)
	await _build_bays()
	panel.load_dict(wet)
	check_eq(panel.save_dict(), wet, "cold char restored")
	var adjacent: Canvas = house.get_member("test_awning/street/beam/0").get_node("Sunshade/CanvasContact")
	adjacent.load_dict(lit)
	await physics_frames(10)
	check(adjacent.damage.burning and adjacent.damage.radius > lit.fire.z, "active burn resumes")


func test_ash_does_not_catch_a_fall_or_leave_a_floating_sign() -> void:
	panel.damage.ignite(Vector2(0.53, 0.6))
	for i in 170:
		panel.damage.step(panel, 0.1)
	check(not panel.damage.burning and panel.damage.radius >= panel.damage.ASH, "fuel runs out")
	check(not panel.frame.get_node("Roller").find_children("*", "Label3D", false, false)[0].visible, "lettering gone")
	var player := load("res://scenes/player.tscn").instantiate() as Player
	player.input_enabled = false
	player.position = Vector3(0, 5.4, 0.56)
	house.add_child(player)
	await physics_frames(55)
	check(panel.absorbed == 0.0 and panel.cuts.is_empty() and player.position.y < 3.0, "falls right through")


func test_shot_through_a_released_corner_and_restored_flap() -> void:
	panel._detach(Vector2i(34, 58), 0.48, true)
	panel.rack.restore(2)
	var a := panel.frame.to_global(Vector3(1.18, 1, 1.13))
	panel.canvas_shot(panel.get_world_3d(), a, a + Vector3.DOWN * 3.0, 0.011)
	check(panel.damage.shots.is_empty(), "shot misses pulled-in corner")
	a = panel.frame.to_global(Vector3(1.18, 1, 0.4))
	panel.canvas_shot(panel.get_world_3d(), a, a + Vector3.DOWN * 3.0, 0.011)
	check_eq(panel.damage.shots.size(), 1, "shot crosses the sloping sheet")
	panel.damage.trace(Vector3(0,-0.25,-0.3), Vector3(0,-0.25,0.25), 0.011, panel.rack)
	check_eq(panel.damage.shots.size(), 2, "shot pierces the folded wall flap")
	for i in 48:
		panel.damage.puncture(Vector2(0.01 + 0.019 * i, 0.8), 0.011)
	check_eq(panel.damage.shots.size(), 32, "bounded shader data")


func test_valley_bucket_arc_hits_the_live_rim_before_the_floor() -> void:
	panel.light_from(Vector3(0, 2, 0.6), Vector3(0, 4.1, 0.6), [])
	await physics_frames(12)
	check(panel.damage.burning, "aimed lab ignition with no fire controller")
	var at := BucketViewmodel._fly(panel.get_world_3d().direct_space_state, Vector3(0, 2, 0.6),
			Vector3.UP * 8.0, [], [panel], 0.25)
	check(at.is_finite() and not panel.damage.burning, "water arc reaches live edge")
	check(panel.damage.shots.is_empty(), "aim ray does not puncture fabric")
