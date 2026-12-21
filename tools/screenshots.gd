extends SceneTree
## The fixed views (the goldens, the visual checks, the judge's shots): the valley in the game's own
## look, each view in its own region of it (#1615, ValleyRegion: only what stands near is built, so a
## lavapipe render fits ~9-12 GB). The old test street is retired (#1753): nothing here loads it.
##
##   xvfb-run -a godot --path . --rendering-driver vulkan -s res://tools/screenshots.gd -- --out=DIR \
##       [--only=a,b] [--variants=A.json,B.json] [--model=NAME] [--man-dist=M] [--region=all|place[,r]] \
##       [--global=name:v,...] [--suffix=_b] [--size=WxH] [--views=FILE.json]
##
## --only=a,b renders every view whose name contains a or b. A building's views share one load of
## the valley in its region (~25 min under lavapipe, then a few minutes a view; ~12.5 GB: one run at a
## time); a building's next load is fresh (--fresh is accepted for the old callers). --region=
## overrides the region (all: the whole valley, ~15 GB: over a 16 GB box without swap). --variants: after the view's own render each LookPreset file applied in
## turn and saved again as <view>_<file's name>.png. --model: the man's body in the man views
## (ShotMatch.model's default). Untyped where it names game classes: -s scripts compile before the
## autoloads exist.
##
## A view: [name, hour, lot, camera, look at, fov, setup(, region)]: `region` (`lot,radius`, #2081) loads that view
## in its own region, apart from its lot's others (the hotel's front: its 60 m region is over 15 GB under lavapipe). `lot` is a valley lot or place with a spec
## building (`saloon` is saloon B, `general_store`, `undertaker`, `church`, `hotel`): the camera and
## the point it looks at are in that building's space (x along its front from its east corner, z back
## from the street, y over the street edge's ground), so a view moves with its building. The street
## views stand in a building's space too, out in Main Street (its middle is ~10 m in front of a north
## lot). `setup` "man": a man (the Studio's, --model) stands `man_dist` m along the view's line, on
## the ground or floor there, and the camera looks at his face.

const VIEWS := [
	# Main Street: west of saloon B looking east down the street at golden hour (the north fronts
	# lit by the low sun behind you); at night from east of it looking west (its lamps, the hotel's);
	# in the morning from the store looking east into the sun.
	["street_golden_hour", 17.6, "saloon", Vector3(34.0, 1.7, -11.0), Vector3(-40.0, 3.0, -8.0), 62.0, "", "saloon,30"],
	["street_night", 23.0, "saloon", Vector3(-22.0, 1.7, -9.0), Vector3(40.0, 3.0, -6.0), 62.0, "", "saloon,30"],
	["street_morning", 7.0, "general_store", Vector3(26.0, 1.7, -11.0), Vector3(-40.0, 3.0, -8.0), 62.0, ""],
	# Saloon B (the building lab's saloon_b views): its front at dusk, the bar room by lamp.
	["saloon_front_dusk", 19.0, "saloon", Vector3(9.4, 2.4, -19.0), Vector3(9.4, 4.6, 0.0), 58.0, "", "saloon,30"],
	["saloon_night", 21.5, "saloon", Vector3(1.2, 2.65, 12.3), Vector3(8.34, 2.4, 3.5), 72.0, "", "saloon,30"],
	# The general store (the store lab's views): its front at noon, the shop by day and by lamp.
	["store_front_noon", 12.0, "general_store", Vector3(8.4, 1.75, -17.0), Vector3(8.4, 5.2, 0.0), 52.0, ""],
	["inside_store_afternoon", 16.0, "general_store", Vector3(8.4, 2.75, 1.0), Vector3(8.4, 2.6, 10.0), 72.0, ""],
	["inside_store_night", 22.0, "general_store", Vector3(8.4, 2.75, 1.0), Vector3(8.4, 2.6, 10.0), 72.0, ""],
	# The undertaker's (his lab's front and showroom).
	["undertaker_front", 17.0, "undertaker", Vector3(6.5, 1.7, -16.0), Vector3(6.1, 3.6, 0.0), 58.0, ""],
	["undertaker_showroom", 15.0, "undertaker", Vector3(11.6, 2.75, 5.7), Vector3(8.0, 1.6, 0.6), 72.0, ""],
	# The church (its lab's front and nave).
	["church_front", 17.0, "church", Vector3(4.265, 3.0, -30.0), Vector3(4.265, 6.2, 0.0), 50.0, ""],
	["church_nave", 14.0, "church", Vector3(4.265, 2.4, 1.0), Vector3(4.265, 2.6, 13.0), 72.0, ""],
	# The hotel (#2081, on its lot): its front from across Main Street by an afternoon sun and by its
	# lamps, the lobby by lamp through the arch to the stair, the dining room laid for supper, room 6
	# (a back guest room, dressed from the kit) by day.
	["hotel_front_day", 15.5, "hotel", Vector3(15.5, 1.7, -15.5), Vector3(12.0, 4.6, 0.0), 64.0, "", "hotel,40"],
	["hotel_front_night", 21.5, "hotel", Vector3(15.5, 1.7, -15.5), Vector3(12.0, 4.6, 0.0), 64.0, "", "hotel,40"],
	["hotel_lobby", 20.5, "hotel", Vector3(9.6, 2.35, 0.75), Vector3(15.2, 2.3, 7.9), 72.0, ""],
	["hotel_dining", 18.5, "hotel", Vector3(9.1, 2.4, 14.75), Vector3(1.0, 1.4, 9.3), 72.0, ""],
	["hotel_room", 16.0, "hotel", Vector3(20.55, 6.45, 9.0), Vector3(23.6, 5.4, 13.5), 72.0, ""],
	# A man close: in Main Street before saloon B at golden hour (the sun behind you), and in its
	# bar room by lamp at night.
	["close_man_golden", 17.6, "saloon", Vector3(16.0, 1.65, -13.0), Vector3(8.0, 1.6, -7.0), 34.0, "man", "saloon,30"],
	["close_man_night", 21.5, "saloon", Vector3(1.2, 2.6, 12.3), Vector3(8.34, 2.55, 3.5), 34.0, "man", "saloon,30"],
]

## --man-dist=M: the man views' man this far along the view's line (m).
var man_dist := 3.0
## --views=FILE (#2149): a lab's own views (a JSON list, as VIEWS) in place of the fixed ones.
var views: Array = VIEWS


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "user://screenshots"
	var only := ""
	var variants := PackedStringArray()
	var suffix := ""
	var size := Vector2i(1280, 720)
	var globals_after := {}
	var settings = root.get_node(^"Settings")
	settings.autosave = false
	settings.set_world(&"valley")
	# Neither the town's folk (they walk their day: two renders of a view would differ; the man views
	# bring their own man) nor the railway (behind the north side's lots, ~1.7 GB under lavapipe) are
	# built for the fixed views: what's left of a region fits a 16 GB runner.
	load("res://src/people/valley_folk.gd").folk_default = false
	load("res://src/world/valley_world.gd").railway_default = false
	# The talking men's faces at rest in the fixed views, as their goldens (FaceLife; --face-life: alive).
	# (By path: naming it compiles FaceLife, which uses the Events autoload, before the autoloads exist.)
	load("res://src/bodies/face_life.gd").enabled = OS.get_cmdline_user_args().has("--face-life")
	load("res://src/bodies/line_gesture.gd").enabled = OS.get_cmdline_user_args().has("--face-life")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.substr(6)
		elif arg.begins_with("--only="):
			only = arg.substr(7)
		elif arg.begins_with("--man-dist="):
			man_dist = float(arg.substr(11))
		elif arg.begins_with("--model="):
			load("res://src/art/shot_match.gd").model = StringName(arg.substr(8))
		elif arg.begins_with("--variants="):
			variants = arg.substr(11).split(",")
		elif arg.begins_with("--views="):
			views = JSON.parse_string(FileAccess.get_file_as_string(arg.substr(8)))
		elif arg.begins_with("--suffix="):
			suffix = arg.substr(9)
		elif arg.begins_with("--size="):
			var wh := arg.substr(7).split("x")
			size = Vector2i(int(wh[0]), int(wh[1]))
		# Any shader global for this run (after the look's own): --global=block_soft:0.5,light_bands:12
		elif arg.begins_with("--global="):
			for kv in arg.substr(9).split(","):
				var parts := kv.split(":")
				if parts.size() == 2:
					globals_after[StringName(parts[0])] = float(parts[1])
		elif arg in ["--fresh", "--painted", "--real", "--face-life"] or arg.begins_with("--region="):
			pass
		else:
			push_warning("screenshots.gd: %s isn't a valley views flag (the old street's trials are retired, #1753)" % arg)
	DirAccess.make_dir_recursive_absolute(out)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var todo: Array = views.filter(func(v: Array) -> bool:
		return only == "" or Array(only.split(",")).any(func(o: String) -> bool: return String(v[0]).contains(o)))
	# A load a building: its views in one valley (a lavapipe load of a region is most of a view's
	# ~25 min; a fresh load a view put the set past the nightly's limit).
	var by_lot := {}
	for v: Array in todo:
		# An 8th field (#2081): the view's own region (`lot,radius`), loaded apart from its lot's others.
		var key := String(v[2]) + ("|" + String(v[7]) if v.size() > 7 else "")
		(by_lot.get_or_add(key, []) as Array).append(v)
	var groups: Array = by_lot.values()
	var main: Node = null
	for group: Array in groups:
		if main != null:
			main.queue_free()
			# The renderer lets go of a freed scene some frames later.
			for _i in 150:
				await process_frame
		_region_for(group)
		main = load("res://scenes/main.tscn").instantiate()
		root.add_child(main)
		await process_frame
		for k: StringName in globals_after:
			RenderingServer.global_shader_parameter_set(k, globals_after[k])
		var vp := await _ready_valley(main, String(group[0][2]), size)
		if vp == null:
			quit(1)
			return
		for v: Array in group:
			await _view(v)
			var name := String(v[0]) + suffix
			vp.get_texture().get_image().save_png("%s/%s.png" % [out, name])
			print("saved ", name)
			print(load("res://src/world/valley_region.gd").memory_line(name))
			for path in variants:
				var looks: Variant = load("res://src/render/light_looks.gd")
				var preset: Variant = load("res://src/debug/look_preset.gd")
				looks.blend(self, looks.night_share(self))
				var file: Dictionary = preset.load_file(path)
				var missed: PackedStringArray = preset.apply(self, file)
				for i in int(file.get("frames", 8)):
					await process_frame
				await load("res://src/render/room_light.gd").settle(self)
				for i in 4:
					await process_frame
				vp.get_texture().get_image().save_png("%s/%s_%s.png" % [out, name, path.get_file().get_basename()])
				print("saved ", name, " ", path, "" if missed.is_empty() else " (not here: %s)" % ", ".join(missed))
			if not variants.is_empty():
				# The game's light back for the next view.
				var looks: Variant = load("res://src/render/light_looks.gd")
				looks.blend(self, looks.night_share(self))
	quit()


## A building's views' region (#1615): the command line's --region= if given, else ValleyRegion.for_render
## of the views' building with their cameras (30 m when every one is inside its walls, 60 m when not).
func _region_for(group: Array) -> void:
	var region: Variant = load("res://src/world/valley_region.gd")
	if (group[0] as Array).size() > 7 and not region.from_args():
		region.set_from(String(group[0][7]))
		return
	var cams := []
	for v: Array in group:
		cams.append(_v3(v[3]))
	region.for_render(String(group[0][2]), cams)


var _valley: Node3D
var _building: Node3D
var _clock: Node
var _cam: Camera3D
var _man: Node3D


## The loaded valley made ready for its views: the player parked out of sight and still, the map's
## posts and names hidden, the clock stopped, any man about hidden and still, a camera with the
## player's eye's look. The viewport, or null.
func _ready_valley(main: Node, lot: String, size: Vector2i) -> SubViewport:
	var overlay := main.get_node_or_null(^"DebugOverlay") as CanvasLayer
	if overlay:
		overlay.visible = false
	var vp: SubViewport = main.get_node(^"GameViewport")
	vp.size = size
	_valley = main.find_child("Valley", true, false)
	if _valley == null:
		push_error("screenshots.gd: no valley loaded")
		return null
	_building = _valley.get(&"buildings").get(lot)
	if _building == null:
		push_error("screenshots.gd: no building on %s in this region of the valley" % lot)
		return null
	var player = _valley.get_node_or_null(^"Player")
	var eye: Camera3D = player.camera if player else null
	if player:
		player.input_enabled = false
		for w in player.get(&"weapons"):
			w.visible = false
		player.global_position = Vector3(0, -50, 0)
		player.set_physics_process(false)
	# The valley's place names and posts are a map's, not the picture's.
	for n in _valley.find_children("*", "Label3D", true, false) + _valley.find_children("Posts", "MultiMeshInstance3D", true, false):
		n.visible = false
	_clock = _valley.find_child("DayCycle", true, false)
	if _clock:
		_clock.set_physics_process(false)
	# Any man about (the folk aren't built): out of the fixed views, so two renders agree.
	for n in _valley.find_children("*", "Node3D", true, false):
		if n.get_script() and String(n.get_script().resource_path).ends_with("human_body.gd"):
			n.visible = false
			n.process_mode = Node.PROCESS_MODE_DISABLED
	_cam = Camera3D.new()
	_cam.name = "ViewCamera"
	if eye:
		_cam.attributes = eye.attributes
		_cam.cull_mask = eye.cull_mask & ~load("res://src/bodies/layers.gd").VIS_HELD
		_cam.near = eye.near
	_cam.far = 900.0
	_valley.add_child(_cam)
	_cam.current = true
	for i in 40:
		await physics_frame
	return vp


static func _v3(a: Variant) -> Vector3:
	return a if a is Vector3 else Vector3(a[0], a[1], a[2])


## One view staged: the clock at its hour, the camera at its place, its man if it has one; then the
## look's blend, the probes and the lamps waited out.
func _view(v: Array) -> void:
	if _man:
		_man.queue_free()
		_man = null
	if _clock:
		_clock.set_time(float(v[1]))
	_cam.fov = float(v[5])
	# A 9th field (#2149): the camera in the space of the first node whose name holds it (a wagon's).
	var space: Node3D = _building
	if v.size() > 8 and String(v[8]) != "":
		for n: Node in _valley.find_children("*" + String(v[8]) + "*", "Node3D", true, false):
			space = n
			break
	_cam.global_position = space.to_global(_v3(v[3]))
	_cam.look_at(space.to_global(_v3(v[4])), Vector3.UP)
	for i in 40:
		await physics_frame
	if String(v[6]) == "man":
		await _stand_man()
	# Lavapipe: wait out the clock's re-blend of the look after the jump (~5 s).
	for i in 40:
		await process_frame
	await create_timer(5.0).timeout
	# The lamps' bounces cast (RoomLight: a few a tick, the valley's in one queue, #1615).
	await load("res://src/render/room_light.gd").settle(self)
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw


## The man views' man (the Studio's, ShotMatch.model): stood on what's under the point `man_dist` m
## along the camera's line, facing it, and the camera aimed at his face.
func _stand_man() -> void:
	var cam := _cam
	var fwd := -cam.global_basis.z
	var flat := Vector3(fwd.x, 0.0, fwd.z).normalized()
	var at := cam.global_position + flat * man_dist
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.5, at + Vector3.DOWN * 4.0)
	var hit: Dictionary = cam.get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		at.y = hit.position.y
	var man = load("res://src/bodies/human_body.gd").new()
	man.name = "ViewMan"
	man.person_id = &"stranger"
	man.body_model = load("res://src/art/shot_match.gd").model
	man.rng_seed = 7
	_valley.add_child(man)
	_man = man
	man.global_position = at
	man.face(Vector3(cam.global_position.x, at.y, cam.global_position.z))
	man.set_pose(&"stand")
	for i in 60:
		await physics_frame
	var head: Vector3 = at + Vector3.UP * 1.62
	if man.skeleton:
		var b: int = man.skeleton.find_bone("head")
		if b >= 0:
			head = man.skeleton.global_transform * man.skeleton.get_bone_global_pose(b).origin + Vector3.UP * 0.08
	cam.look_at(head, Vector3.UP)
