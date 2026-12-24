extends "res://tools/lighting_bakeoff/bakeoff.gd"
## One isolated process per take. The valley still opens its usual saloon path.
const LAB := "res://experiments/saloon_realism/"
const ORIGINAL := "res://config/buildings/saloon_b.json"
const COPY := LAB + "variant/saloon_b.json"
const HERO := "bar_room_tables_21.5h"
const T1 := preload("res://experiments/saloon_realism/t1_cast.gd")
var tour := false
var audit := false
var take := "control"
var walk_dir := ""
var walk_log: FileAccess
var walk_index := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var check := args.has("--probe")
	audit = args.has("--audit")
	tour = args.has("--tour")
	if args.has("--copy"):
		take = "copy"
	for arg in args:
		if arg.begins_with("--out="):
			out_dir = arg.trim_prefix("--out=")
		elif arg.begins_with("--walk-frames="):
			walk_dir = arg.trim_prefix("--walk-frames=")
	if audit and (check or tour or args.has("--live") or args.has("--stock") or not out_dir.is_absolute_path() or DirAccess.dir_exists_absolute(out_dir)):
		push_error("Use --audit with T1 and a new absolute --out folder.")
		quit(2)
		return
	if not audit and not check and not args.has("--live") and (not out_dir.is_absolute_path() or DisplayServer.get_name() == "headless"):
		push_error("Use a Vulkan display and an absolute --out directory for captures.")
		quit(2)
		return
	if take == "copy" and not _overlay():
		push_error("Cannot verify the lab copy. Refusing to render the wrong building.")
		quit(2)
		return
	if not check:
		report["cast"] = {"model": "stock"}
		if not args.has("--stock"):
			var applied := T1.install()
			if applied.is_empty():
				quit(2)
				return
			report["cast"] = applied
			report["rosters"] = {}
			print("REALISM01 T1 ", applied.model, " mapped roles=", applied.roles)
	if args.has("--live") and not check:
		seed(1882)
		_start_valley.call_deferred()
		return
	plan = (JSON.parse_string(FileAccess.get_file_as_string(LAB + "plan.json")) as Dictionary).lighting.plan
	if args.has("--quick"):
		only_rooms = PackedStringArray(["bar_room"])
	var shots := _plan_shots()
	var expected := 7 if args.has("--quick") else 59
	if plan.lot != "saloon" or shots.size() != expected:
		push_error("Unexpected saloon capture plan.")
		quit(2)
		return
	report["take"] = take
	report["engine"] = Engine.get_version_info().string
	report["spec_sha256"] = FileAccess.get_sha256(COPY if take == "copy" else ORIGINAL)
	report["plan_sha256"] = FileAccess.get_sha256(LAB + "plan.json")
	if check:
		print("REALISM01 ", take, " ", shots.size(), " ", report.spec_sha256)
		quit()
		return
	warm = 30
	size = Vector2i(1280, 720)
	seed(1882)
	_run.call_deferred()


func _start_valley() -> void:
	var settings = root.get_node(^"Settings")
	settings.autosave = false
	settings.set_world(&"valley")
	if not walk_dir.is_empty():
		if DisplayServer.get_name() == "headless" or not walk_dir.is_absolute_path() or DirAccess.dir_exists_absolute(walk_dir):
			push_error("Use a new absolute --walk-frames directory and a display.")
			quit(2)
			return
		if DirAccess.make_dir_recursive_absolute(walk_dir) != OK:
			quit(2)
			return
		walk_log = FileAccess.open(walk_dir.path_join("feet.csv"), FileAccess.WRITE)
		if not walk_log:
			quit(2)
			return
		walk_log.store_line("frame,tick,local_x,local_y,local_z")
		RenderingServer.frame_post_draw.connect(_record_player)
	print("REALISM01 LIVE ", take, " ", FileAccess.get_sha256(COPY if take == "copy" else ORIGINAL))
	if change_scene_to_file("res://scenes/main.tscn") != OK:
		push_error("Could not load the valley.")
		quit(2)


func _record_player() -> void:
	# Observe the game camera and physical player without moving either of them.
	if not is_instance_valid(valley):
		valley = root.find_child("Valley", true, false) as Node3D
	if not valley:
		return
	var player := valley.get_node_or_null(^"Player") as Node3D
	var saloon := valley.get("buildings").get("saloon") as Node3D
	if not player or not saloon:
		return
	var feet := saloon.to_local(player.global_position)
	var frame := root.get_texture().get_image()
	if frame.save_jpg(walk_dir.path_join("%05d.jpg" % walk_index), 0.95) != OK:
		push_error("Failed to save walkthrough frame")
		quit(2)
		return
	walk_log.store_line("%d,%d,%.4f,%.4f,%.4f" % [walk_index, Engine.get_physics_frames(), feet.x, feet.y, feet.z])
	walk_index += 1


func _overlay() -> bool:
	# A private pack shadows one JSON file until Godot exits. Add legal JSON
	# whitespace so a failed mount is detectable even on the unmodified copy.
	var path := OS.get_cache_dir().path_join("saloon-01-%s.pck" % OS.get_process_id())
	var raw := FileAccess.get_file_as_string(COPY)
	var data: Variant = JSON.parse_string(raw)
	if not data is Dictionary or data.get("id") != "saloon_b":
		return false
	var pack := PCKPacker.new()
	var marker := path + ".json"
	var source := FileAccess.open(marker, FileAccess.WRITE)
	if not source:
		return false
	source.store_string(raw + "\n")
	source.close()
	var ok := pack.pck_start(path) == OK and pack.add_file(ORIGINAL, marker) == OK and pack.flush() == OK
	DirAccess.remove_absolute(marker)
	if not ok or not ProjectSettings.load_resource_pack(path, true):
		DirAccess.remove_absolute(path)
		return false
	root.tree_exiting.connect(func(): DirAccess.remove_absolute(path), CONNECT_ONE_SHOT)
	return FileAccess.get_file_as_string(ORIGINAL) == raw + "\n"


func _still(v: Array, name: String) -> void:
	await super._still(v, name)
	if report.has("rosters"):
		var actual := T1.roster(self)
		report.rosters[name] = actual.ids
		if not actual.wrong.is_empty() or (name == HERO and actual.ids.is_empty()):
			push_error("T1 cast mismatch at %s, unexpected roles %s" % [name, actual.wrong])
			quit(2)


func _shoot_plan() -> void:
	if audit:
		await _audit_plan()
		return
	await super._shoot_plan()
	if not tour:
		return
	# The final block is 21:30. Keep the same camera locations as the stills.
	# Three short camera moves with hard cuts, no interpolation through walls.
	var route := ["bar_room_from_door_21.5h", HERO, "bar_room_bar_21.5h"]
	var index := 0
	var folder := out_dir.path_join("tour")
	DirAccess.make_dir_recursive_absolute(folder)
	for key in route:
		for shot: Array in _plan_shots():
			if "%s_%s_%sh" % [shot[0], shot[1], shot[2]] != key:
				continue
			for i in 120:
				_look(shot[3])
				cam.rotate_y(deg_to_rad(lerpf(-12.0, 12.0, smoothstep(0.0, 119.0, float(i)))))
				if i == 0:
					await _settle(24)
				await process_frame
				await process_frame
				if vp.get_texture().get_image().save_png(folder.path_join("%04d.png" % index)) != OK:
					push_error("Failed to save tour frame")
					quit(2)
					return
				index += 1
	report["tour_frames"] = index


func _audit_plan() -> void:
	# Run the occupied valley with the normal still clock and settle intervals.
	# Never write "shots" or images. A scene audit cannot pass check_take().
	report["scene_audit"] = {}
	await _set_method("A")
	var last := -1.0
	var lights: Array[Node] = []
	for shot: Array in _plan_shots():
		if shot[4] != last:
			last = shot[4]
			clock.set_time(last)
			rl.redo()
			_recast_shafts()
			await _tick(120)
			await _settle(90)
			lights = valley.find_children("*", "Light3D", true, false)
		var key := "%s_%s_%sh" % [shot[0], shot[1], shot[2]]
		_look(shot[3])
		await _settle(24)
		var roster := T1.roster(self)
		if not roster.wrong.is_empty() or roster.ids.is_empty():
			push_error("T1 audit failed at " + key)
			quit(2)
			return
		report.rosters[key] = roster.ids
		var active: Array[String] = []
		for node in lights:
			if not is_instance_valid(node) or node is DirectionalLight3D:
				continue
			var lamp := node as Light3D
			var pos := b.to_local(lamp.global_position)
			if pos.x < 0 or pos.x > 12.8 or pos.z < 0 or pos.z > 21.95:
				continue
			if lamp.is_visible_in_tree() and lamp.light_energy > 0:
				active.append("%.3f %.3f %.3f %.4f %s" % [pos.x, pos.y, pos.z, lamp.light_energy, lamp.shadow_enabled])
		active.sort()
		report.scene_audit[key] = {"camera": str(cam.global_transform), "fov": cam.fov,
				"hour": last, "lights": active.size(), "light_hash": JSON.stringify(active).sha256_text()}
		say("scene audit %s, %d actors, %d lights" % [key, roster.ids.size(), active.size()])
