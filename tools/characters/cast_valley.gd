extends SceneTree
## The private cast in the valley (#2092, every man T1): the valley loaded with its townsfolk and the
## cast on (config/private_cast.json; T1 laid in by tools/characters/fetch_private.sh --cast), at noon
## on Main Street and then at night in saloon B. At each: every HumanBody counted by what he's played
## by (the cast's private man, a woman's own model kept, or an old character: none should be), and the
## memory; drawn, a picture from the street and one from the bar room (the screenshots' cameras).
##   godot --headless -s res://tools/characters/cast_valley.gd -- --out=DIR              # the count
##   xvfb-run -a godot --path . --rendering-driver vulkan -s res://tools/characters/cast_valley.gd -- \
##       --out=DIR --draw [--only=a,b] [--size=960x540] [--region=saloon,40]
## Drawn, lavapipe can't hold the 40 m region with the cast (13.3 GB before the first frame, killed on
## a 15 GB box, #2092): draw one view in a smaller region (--only=saloon --region=saloon,20).
## One valley game at a time. Writes DIR/cast_valley.json (and DIR/<view>.png drawn).
## Untyped where it touches game classes: -s scripts compile before the autoloads exist.

## [name, hour, camera, looks at, fov] in saloon B's space (tools/screenshots.gd's street and bar views).
const VIEWS := [
	["main_street_noon", 12.0, Vector3(34.0, 1.7, -11.0), Vector3(-40.0, 3.0, -8.0), 62.0],
	["saloon_b_night", 21.5, Vector3(1.2, 2.65, 12.3), Vector3(8.34, 2.4, 3.5), 72.0],
]

var out := "build/cast_valley"
var draw := false
## --only=a,b: the views whose names hold a or b.
var only := ""
var size := Vector2i(960, 540)
var report := {}


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var region: Variant = load("res://src/world/valley_region.gd")
	var region_set := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a == "--draw":
			draw = true
		elif a.begins_with("--only="):
			only = a.substr(7)
		elif a.begins_with("--size="):
			var wh := a.substr(7).split("x")
			size = Vector2i(int(wh[0]), int(wh[1]))
		elif a.begins_with("--region="):
			region_set = true
	DirAccess.make_dir_recursive_absolute(out)
	var settings = root.get_node(^"Settings")
	settings.autosave = false
	settings.set_world(&"valley")
	load("res://src/world/valley_world.gd").railway_default = false
	if not region_set:
		region.set_from("saloon,40")
	var pb = load("res://src/bodies/people_bodies.gd")
	pb.cast_suspended = false
	report["cast_on"] = pb.cast_on()
	report["cast_build"] = String(pb._cast_data().get("build", ""))
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 30:
		await process_frame
	var valley: Node3D = main.find_child("Valley", true, false)
	if valley == null:
		push_error("cast_valley: no valley loaded")
		quit(1)
		return
	var building: Node3D = valley.get(&"buildings").get("saloon")
	var player = valley.get_node_or_null(^"Player")
	var eye: Camera3D = player.camera if player else null
	if player:
		player.input_enabled = false
		for w in player.get(&"weapons"):
			w.visible = false
	for n in valley.find_children("*", "Label3D", true, false) + valley.find_children("Posts", "MultiMeshInstance3D", true, false):
		n.visible = false
	var clock: Node = valley.find_child("DayCycle", true, false)
	var vp: SubViewport = main.get_node(^"GameViewport")
	var cam := Camera3D.new()
	if draw:
		var overlay := main.get_node_or_null(^"DebugOverlay") as CanvasLayer
		if overlay:
			overlay.visible = false
		vp.size = size
		if eye:
			cam.attributes = eye.attributes
			cam.cull_mask = eye.cull_mask & ~load("res://src/bodies/layers.gd").VIS_HELD
			cam.near = eye.near
		cam.far = 900.0
		valley.add_child(cam)
		cam.current = true
	for v: Array in VIEWS:
		if only != "" and not Array(only.split(",")).any(func(o: String) -> bool: return String(v[0]).contains(o)):
			continue
		if clock:
			clock.set_time(float(v[1]))
		# The town's day caught up to the hour (its men to their posts), a few game minutes.
		for i in 900:
			await physics_frame
		if player:
			# Out of the picture and out of the men's way (they'd turn to him).
			player.global_position = Vector3(0, -50, 0)
		if clock:
			clock.set_physics_process(false)
		var census := _census(building)
		census["memory"] = region.memory_line(String(v[0]))
		print(census.memory)
		if draw:
			cam.fov = float(v[4])
			cam.global_position = building.to_global(v[2])
			cam.look_at(building.to_global(v[3]), Vector3.UP)
			for i in 40:
				await process_frame
			await create_timer(5.0).timeout
			await load("res://src/render/room_light.gd").settle(self)
			for i in 8:
				await process_frame
			await RenderingServer.frame_post_draw
			vp.get_texture().get_image().save_png("%s/%s.png" % [out, v[0]])
			census["memory_drawn"] = region.memory_line(String(v[0]) + " drawn")
			print("saved ", v[0], ": ", census.memory_drawn)
		if clock:
			clock.set_physics_process(true)
		report[String(v[0])] = census
		print("%s: %d men cast, %d women kept, %d old characters %s" % [v[0], census.cast, census.women, census.old.size(), census.old])
	var f := FileAccess.open(out.path_join("cast_valley.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(report, " "))
	f.close()
	quit()


## Every man in the valley by what plays him: `cast` (a private/ model), `women` (a kept woman's own
## model), `old` (anyone else: an old character still in the town), with where each stands.
func _census(building: Node3D) -> Dictionary:
	var c := {"cast": 0, "women": 0, "old": [], "men": []}
	var keep: Array = load("res://src/bodies/people_bodies.gd")._cast_data().get("keep_models", [])
	for n in root.find_children("*", "Node3D", true, false):
		if not (n.get_script() and String(n.get_script().resource_path).ends_with("human_body.gd")):
			continue
		var id := String(n.get(&"person_id"))
		var model := String(n.get(&"body_model"))
		if id == "player":
			continue
		var at: Vector3 = building.to_local(n.global_position)
		(c.men as Array).append({"id": id, "model": model, "visible": n.is_visible_in_tree(),
				"at": [snappedf(at.x, 0.1), snappedf(at.y, 0.1), snappedf(at.z, 0.1)]})
		if model.begins_with("private/"):
			c.cast += 1
		elif keep.any(func(k: String) -> bool: return model.begins_with(k)):
			c.women += 1
		else:
			(c.old as Array).append("%s (%s)" % [id, model])
	return c
