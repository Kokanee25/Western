extends SceneTree
## Standalone harness loaded alongside the pinned Western export.
var out := OS.get_environment("GATE_OUTPUT")
var night := OS.get_environment("GATE_TIME")=="lamps"
var candidate := OS.get_environment("GATE_MODE")=="lab"
var check := OS.get_environment("GATE_CHECK")=="1"
var base: String = get_script().resource_path.get_base_dir()
var main: Node
var vp: SubViewport
var b: Node3D
var cam: Camera3D
var clock: Node
var env: Environment
var rl: Node
var broken := 0
var hud: Label
var settings
var run_data := {}

func _initialize() -> void:
	boot.call_deferred()

func script_at(path: String) -> GDScript:
	var script := GDScript.new()
	script.source_code = FileAccess.get_file_as_string(base.path_join(path))
	if script.reload()!=OK:
		return null
	return script

func detach_ground(blocks: Dictionary) -> void:
	# The ground quadtree has strong parent and child links.
	for block in blocks.values():
		block.parent = null
		block.kids.clear()

func detach_town(hp, badge) -> void:
	# Only after ValleyFolk has left the isolated test tree. Its helpers
	# retain their owners and each other by strong RefCounted references.
	if hp:
		for helper in [hp.last,hp.money,hp.replies,hp.tomorrow,hp.trouble,hp.strangers]:
			if helper:
				helper.hp = null
		if hp.strangers:
			for helper in [hp.strangers.rough,hp.strangers.night]:
				if helper:
					helper.s = null
	if badge and badge.job:
		var job = badge.job
		job.badge = null
		for helper in [job.papers,job.fines]:
			if helper:
				helper.job = null

func finish(reason := "") -> void:
	if reason!="":
		push_error("Gate failed "+reason)
	else:
		print("GATE COMPLETE")
	load("res://src/main/game_quit.gd").quit(self,0 if reason=="" else 11)

func boot() -> void:
	if not DirAccess.dir_exists_absolute(out) or not ClassDB.class_exists("FireCore") or not RenderingServer.get_rendering_device():
		quit(10)
		return
	var overlay := CanvasLayer.new()
	overlay.layer = 120
	root.add_child(overlay)
	hud = Label.new()
	hud.position = Vector2(14,10)
	hud.add_theme_color_override("font_outline_color",Color.BLACK)
	hud.add_theme_constant_override("outline_size",7)
	hud.text = "Occidental    /    Loading Western 9283…"
	overlay.add_child(hud)
	await RenderingServer.frame_post_draw
	seed(1882)
	settings = root.get_node("Settings")
	settings.autosave = false
	settings.set_world(&"valley")
	load("res://src/world/valley_region.gd").set_from("saloon,30")
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	vp = main.get_node("GameViewport")
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	vp.size = Vector2i(1280,720) if check else Vector2i(1920,1080)
	var valley := main.find_child("Valley",true,false)
	var ground := valley.get_node_or_null("Ground/Chunks")
	if ground and ground.get("_blocks") is Dictionary:
		ground.tree_exited.connect(detach_ground.bind(ground.get("_blocks")),CONNECT_ONE_SHOT)
	var folk = valley.get("folk")
	if folk:
		folk.tree_exited.connect(detach_town.bind(folk.happen,folk.badge),CONNECT_ONE_SHOT)
	var player := valley.get_node("Player")
	player.input_enabled = false
	player.set_physics_process(false)
	player.set_process(false)
	for weapon in player.get("weapons"):
		weapon.visible = false
	# The first-person camera rig rewrites its pose even with input disabled.
	# Keep the Western finish and lens, isolating only the route transform.
	var rig: Camera3D = player.get("camera")
	player.global_position = Vector3(0,-50,0)
	cam = Camera3D.new()
	valley.add_child(cam)
	cam.near = rig.near
	cam.far = rig.far
	cam.cull_mask = rig.cull_mask
	cam.attributes = rig.attributes
	cam.compositor = rig.compositor
	cam.environment = rig.environment
	cam.current = true
	b = valley.get("buildings").get("saloon")
	clock = valley.find_child("DayCycle",true,false)
	clock.set_physics_process(false)
	clock.day = 1
	clock.set_time(21.5 if night else 16.75)
	cam.global_position = b.to_global(Vector3(9.9,2.52,3.0))
	cam.look_at(b.to_global(Vector3(2.55,2.4,9.6)),Vector3.UP)
	cam.fov = 63.
	for n in main.find_children("*","CanvasLayer",true,false):
		n.visible = false
	for n in main.find_children("*","Label3D",true,false):
		n.visible = false
	for person in get_nodes_in_group("people"):
		person.process_mode = Node.PROCESS_MODE_DISABLED
		if person is Node3D and person!=player:
			person.visible = false
	for i in 120:
		await physics_frame
	rl = get_first_node_in_group("room_light")
	var world := valley.find_child("WorldEnvironment",true,false) as WorldEnvironment
	env = world.environment
	if rl==null or not rl.active or not settings.real_look or not settings.room_light:
		finish("RoomLight unavailable")
		return
	rl.redo()
	await load("res://src/render/room_light.gd").settle(self)
	var finish_api = load("res://src/render/light_finish.gd")
	var looks = load("res://src/render/light_looks.gd")
	var attrs := cam.attributes if cam.attributes else world.camera_attributes
	if attrs:
		attrs.auto_exposure_enabled = false
	var finish_on: bool = finish_api.active()
	if rig.has_node("LightFinish"):
		rig.get_node("LightFinish").reparent(cam,false)
	cam.current = true
	vp.scaling_3d_scale = 1.
	var has_finish := cam.has_node("LightFinish")
	run_data = {"build":9283,"gpu":RenderingServer.get_video_adapter_name(),"engine":Engine.get_version_info().string,
		"cpu":OS.get_processor_name(),"os":OS.get_name()+" "+OS.get_version(),"driver":"Vulkan",
		"window":[root.size.x,root.size.y],"size":[vp.size.x,vp.size.y],"grade":settings.period_grade,
		"light_look":looks.current,"finish":has_finish,"finish_required":finish_on,"room_light":rl.active,
		"members":b.get_members().size(),"hour":21.5 if night else 16.75,"lab":candidate,"diagnostic":check,
		"exposure":[env.tonemap_exposure,attrs.exposure_multiplier if attrs else 1.0]}
	print("GATE READY ",run_data)
	if looks.current!=0 or has_finish!=finish_on or vp.get_camera_3d()!=cam:
		finish("Western camera or light settings")
		return
	var driver = script_at("measure.gd")
	if driver==null:
		finish("Missing measurement script")
		return
	await driver.new().run(self,attrs)
