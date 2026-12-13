extends SceneTree
## The opening's bodies at the doctor's (#1872), rendered: the road's sheriff laid on the sick room's cot
## (SheriffDies.room_cot and lay_on, his gut wound on him), and a dead man carried over Harlan's shoulder
## and let down in the front room (PlayerCarry). Each from a few cameras, after he's still.
##   VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a godot --path . --rendering-driver vulkan \
##       -s res://tools/body_views.gd -- --out=DIR [--hour=14] [--only=cot|front_room]
## The doctor's region only (ValleyRegion, ~10 GB under lavapipe); no folk.

var out := "user://body_views"
var hour := 14.0
var only := ""  ## cot or front_room: one scene's views
var valley: Node3D
var building: Node3D
var cam: Camera3D
var vp: SubViewport


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.substr(6)
		elif arg.begins_with("--hour="):
			hour = float(arg.substr(7))
		elif arg.begins_with("--only="):
			only = arg.substr(7)
	DirAccess.make_dir_recursive_absolute(out)
	var settings = root.get_node(^"Settings")
	settings.autosave = false
	settings.set_world(&"valley")
	load("res://src/people/valley_folk.gd").folk_default = false
	load("res://src/world/valley_world.gd").railway_default = false
	load("res://src/world/valley_region.gd").for_render("doctor", [Vector3(2.0, 1.6, 9.0)])
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var overlay := main.get_node_or_null(^"DebugOverlay") as CanvasLayer
	if overlay:
		overlay.visible = false
	vp = main.get_node(^"GameViewport")
	vp.size = Vector2i(1280, 720)
	valley = main.find_child("Valley", true, false)
	building = valley.get(&"buildings").get("doctor")
	var clock: Node = valley.find_child("DayCycle", true, false)
	clock.set_time(hour)
	clock.set_physics_process(false)
	for n in valley.find_children("*", "Label3D", true, false) + valley.find_children("Posts", "MultiMeshInstance3D", true, false):
		n.visible = false
	var player = valley.get_node(^"Player")
	cam = Camera3D.new()
	cam.attributes = player.camera.attributes
	cam.cull_mask = player.camera.cull_mask & ~load("res://src/bodies/layers.gd").VIS_HELD
	cam.near = 0.05
	cam.fov = 70.0
	valley.add_child(cam)
	for i in 40:
		await physics_frame
	if only != "front_room":
		await _cot_views()
	if only != "cot":
		await _front_room_views(player)
	quit()


func _local(p: Vector3) -> Vector3:
	return building.to_global(p)


## Lavapipe draws a frame in ~1 s: nothing's drawn while he settles (`_wait`), only the shots.
func _wait(frames: int) -> void:
	RenderingServer.render_loop_enabled = false
	for i in frames:
		await physics_frame
	RenderingServer.render_loop_enabled = true


func _shot(name: String, from: Vector3, at: Vector3) -> void:
	cam.current = true
	cam.global_position = _local(from)
	cam.look_at(_local(at), Vector3.UP)
	for i in 30:
		await process_frame
	await create_timer(5.0).timeout
	await load("res://src/render/room_light.gd").settle(self)
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	print("saved ", name)


func _cot_views() -> void:
	var sd: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://config/moments/sheriff_dies.json"))
	var cot = load("res://src/missions/sheriff_dies.gd").room_cot(building, valley, sd if sd is Dictionary else {})
	var man = load("res://src/bodies/human_body.gd").new()
	man.rng_seed = 61
	man.person_id = &"dying_sheriff"
	man.has_gun = false
	man.enter(valley, cot.global_position + cot.global_basis.z * 2.0, 0.0)
	for i in 3:
		await physics_frame
	# His gut wound (the road's): what bends a standing man over.
	man.physiology.torn[&"small_intestine"] = true
	man.physiology.blood_ml = man.physiology.tuning.blood_ml * 0.7
	load("res://src/missions/sheriff_dies.gd").lay_on(man, cot)
	await _wait(600)
	var c: Vector3 = building.to_local(cot.global_position)
	print("cot at ", c, "; his parts: ", _parts(man, cot))
	await _shot("cot_side", c + Vector3(1.7, 1.5, 0.2), c + Vector3(0.0, 0.6, 0.0))
	await _shot("cot_foot", c + Vector3(1.1, 1.5, 1.4), c + Vector3(0.0, 0.6, -0.3))
	man.queue_free()


func _parts(man: Node3D, ref: Node3D) -> Dictionary:
	var o := {}
	for sid in man.get(&"parts"):
		o[sid] = (ref.global_transform.affine_inverse() * (man.get(&"parts")[sid] as Node3D).global_position).snappedf(0.01)
	return o


func _front_room_views(player: Node3D) -> void:
	var room: Array = [6.7, 0.95, 2.6]
	var at := Vector3(float(room[0]) - 1.4, float(room[1]), float(room[2]))
	var man = load("res://src/bodies/human_body.gd").new()
	man.rng_seed = 52
	man.person_id = &"earl"
	man.has_gun = false
	man.enter(valley, _local(at + Vector3(0.8, 0.05, 0.6)), 0.6)
	for i in 3:
		await physics_frame
	man.rise_ok = false
	man.physiology._die(&"gunshot")
	man.go_limp()
	await _wait(300)
	player.global_position = _local(at) + Vector3.UP * 0.1
	player.rotation.y = building.global_rotation.y - PI * 0.5  # facing the building's +x
	for i in 3:
		await physics_frame
	player.carry.take(man)
	await _wait(180)
	player.carry.drop()
	await _wait(900)
	print("let down: past its limits ", man.joint_overrun(5.0), "; parts ", _parts(man, building))
	player.global_position = Vector3(0, -50, 0)
	player.set_physics_process(false)
	var e: Vector3 = building.to_local((man.get(&"parts")[&"pelvis"] as Node3D).global_position)
	await _shot("front_room_a", e + Vector3(-1.6, 1.4, -1.2), e + Vector3(0.0, -0.2, 0.0))
	await _shot("front_room_b", e + Vector3(1.2, 1.5, 1.5), e + Vector3(0.0, -0.2, 0.0))
