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
	await physics_frames(60)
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
