extends SceneTree
## The lighting bake-off (#1870): the same room in the valley, the game's own grade, lamps and cameras, lit by
## each method in turn, as built and after a wall is shot out and a lamp smashed and burning; and the hero test
## (the undertaker's showroom shuttered by day, a volley through the wall). A branch's tool, not the game's.
##   A RoomLight (today); B baked lightmaps (LightmapGI: the lamps, moon, sun and sky's bounce baked, their direct
##   light still live, "dynamic"); C VoxelGI, one for the building; E the bake as built, RoomLight once broken.
##   (D, HDDAGI, isn't in Godot 4.7 or 4.8: skipped.)
##
##   xvfb-run -a godot --path . --rendering-driver vulkan --fixed-fps 60 -s res://tools/lighting_bakeoff/bakeoff.gd -- \
##       --lot=saloon|undertaker --out=DIR [--frames=DIR] [--size=1280x720] [--methods=A,B,C] [--steps=stills,pan,bench,hero,break]
##       [--bake=DIR] [--density=16] [--quality=1] [--subdiv=2] [--views=wide,...]
##
## --bake: the bake's project folder (made there if it has no data.bin). Untyped where it names the game's classes:
## -s scripts compile before the autoloads exist. Never two at once.

const LOTS := {
	"saloon": {
		# Three in the morning, the lamps still lit: the hour the moon gets in at the side windows (probe.gd).
		"hour": 3.0,
		# The room lit by the bake at full density, and what's drawn unbatched for B (the bar room and its well).
		"room": [Vector3(-0.2, 0.7, -0.2), Vector3(13.1, 8.6, 13.7)],
		"views": {
			"wide": [Vector3(10.74, 2.6, 2.6), Vector3(4.05, 2.6, 10.5), 72.0],
			"bar": [Vector3(4.6, 2.55, 4.2), Vector3(1.0, 1.9, 9.0), 66.0],
			"window": [Vector3(6.4, 2.55, 9.4), Vector3(12.4, 1.5, 6.0), 72.0],
			"dark": [Vector3(5.4, 2.55, 9.2), Vector3(0.3, 3.6, 13.2), 66.0],
		},
		# The wall shot out: [wall, patch (along, up)], and where the smashed lamp's oil burns.
		"break": [&"right", Rect2(5.2, 0.9, 1.9, 2.4)],
		"fire_at": Vector3(11.6, 0.95, 7.2),
	},
	"undertaker": {
		# The front faces north and never has the sun: the alley's wall has it, 13:00 to 16:00 (probe.gd).
		"hour": 15.0,
		"room": [Vector3(4.2, 0.9, -0.2), Vector3(12.5, 5.0, 6.4)],
		# B's lightmapped boards: the whole ground floor (the rooms seen through the doors), coarser past the showroom.
		"drawn": [Vector3(-0.2, 0.9, -0.2), Vector3(12.5, 5.0, 15.5)],
		"views": {
			"wide": [Vector3(11.6, 2.75, 5.7), Vector3(8.0, 1.6, 0.6), 72.0],
			"bar": [Vector3(7.6, 2.75, 3.4), Vector3(5.0, 1.7, 5.9), 66.0],
			"window": [Vector3(7.0, 2.75, 0.9), Vector3(11.8, 1.9, 3.8), 74.0],
			"dark": [Vector3(8.4, 2.75, 2.4), Vector3(4.5, 3.6, 6.1), 66.0],
		},
		"break": [&"right", Rect2(3.7, 1.15, 1.7, 2.3)],
		"fire_at": Vector3(11.3, 1.15, 4.4),
		# The volley: the alley wall's boards (along it, up it), the sun's own side of the showroom.
		"hero_wall": &"right",
		"hero_patch": Rect2(0.35, 1.5, 5.6, 2.5),
		"hero_hour": 16.0,
		"hero_view": [Vector3(7.0, 2.75, 0.9), Vector3(11.8, 1.9, 3.8), 74.0],
	},
}

var L: Variant = load("res://tools/lighting_bakeoff/lm_layout.gd")
var lot := "saloon"
var out_dir := "build/bakeoff"
var frames_dir := ""
var bake_dir := ""
var size := Vector2i(1280, 720)
var methods := ["A", "B", "C"]
var steps := ["stills", "pan", "bench", "hero", "break"]
var only_views: PackedStringArray = []
var density := 16.0
var quality := 1
var subdiv := 2
var pan_secs := 10.0
var hole_gain := 5.0
var warm := 10  # frames drawn before a picture (the probes, the shadows, the voxels' light, TAA)
var hour := -1.0
var hero_hour := -1.0

var spec: Dictionary
var vp: SubViewport
var valley: Node3D
var b: Node3D
var rl: Node
var clock: Node
var cam: Camera3D
var room: AABB
var report := {}
var method := "A"
var env: Environment

var _proxies: Node3D
var _voxel: VoxelGI
var _lm: LightmapGI
var _lit: Array = []  # [[MeshInstance3D, mesh before, material before, mesh lit, material lit, uv rect, slice]]
var _users := {}  # member id -> [uv rect, slice]
var _mats := {}
var _shaders := {}
var _muted := false
var _shutters: Array = []


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var k := a.get_slice("=", 0)
		var v := a.substr(k.length() + 1)
		match k:
			"--lot": lot = v
			"--out": out_dir = v
			"--frames": frames_dir = v
			"--bake": bake_dir = v
			"--size": size = Vector2i(int(v.get_slice("x", 0)), int(v.get_slice("x", 1)))
			"--methods": methods = Array(v.split(","))
			"--steps": steps = Array(v.split(","))
			"--views": only_views = v.split(",")
			"--density": density = float(v)
			"--quality": quality = int(v)
			"--subdiv": subdiv = int(v)
			"--pan-secs": pan_secs = float(v)
			"--warm": warm = int(v)
			"--hole-gain": hole_gain = float(v)
			"--hour": hour = float(v)
			"--hero-hour": hero_hour = float(v)
	_run.call_deferred()


func say(what: String) -> void:
	print("RESULT %.0fs %s" % [Time.get_ticks_msec() / 1000.0, what])


func _run() -> void:
	spec = LOTS[lot]
	if hour < 0.0:
		hour = spec.hour
	if frames_dir == "":
		frames_dir = out_dir + "/frames"
	if bake_dir == "":
		bake_dir = ProjectSettings.globalize_path("res://build/bake_" + lot)
	room = AABB(spec.room[0], spec.room[1] - spec.room[0])
	DirAccess.make_dir_recursive_absolute(out_dir)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var settings = root.get_node(^"Settings")
	settings.autosave = false
	settings.set_world(&"valley")
	load("res://src/world/valley_region.gd").set_from(lot + ",30")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	vp = main.get_node(^"GameViewport")
	vp.size = size
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	valley = main.find_child("Valley", true, false)
	var player = valley.get_node_or_null(^"Player")
	if player:
		player.input_enabled = false
		for w in player.get(&"weapons"):
			w.visible = false
		player.global_position = Vector3(0, -50, 0)
	b = valley.get(&"buildings").get(lot)
	for n in valley.find_children("*", "Label3D", true, false) + valley.find_children("Posts", "MultiMeshInstance3D", true, false):
		n.visible = false
	clock = valley.find_child("DayCycle", true, false)
	clock.set_physics_process(false)
	clock.set_time(hour)
	cam = Camera3D.new()
	cam.name = "BakeoffCamera"
	cam.far = 900.0
	valley.add_child(cam)
	cam.current = true
	_look(spec.views.wide)
	await _tick(90)
	for n in main.find_children("*", "CanvasLayer", true, false):
		n.visible = false
	clock.set_time(hour)
	rl = get_first_node_in_group(&"room_light")
	env = (valley.find_child("WorldEnvironment", true, false) as WorldEnvironment).environment
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
	RenderingServer.voxel_gi_set_quality(RenderingServer.VOXEL_GI_QUALITY_HIGH)
	RenderingServer.gi_set_use_half_resolution(false)
	await _settle(120)
	for p: Node in get_nodes_in_group(&"people"):  # the same poses for every method
		p.process_mode = Node.PROCESS_MODE_DISABLED
	report["gpu"] = RenderingServer.get_video_adapter_name()
	report["lot"] = lot
	report["hour"] = hour
	report["members"] = b.get_members().size()
	report["base"] = _memory()
	say("loaded %s: %d members, %s, %s" % [lot, b.get_members().size(), report.gpu, report.base])

	if "B" in methods:
		_bake()
	# As built: A and C first (batched, as the game draws), B last (its members out of their batches).
	for m: String in methods:
		if m != "B":
			await _state(m, "built", true)
	if "B" in methods:
		await _state("B", "built", true)
	if "hero" in steps and spec.has("hero_view"):
		await _hero()
	if "break" in steps:
		await _break()
		for m: String in ["A", "C", "Crebaked", "B"]:
			if m.left(1) in methods:
				await _state(m, "broken", false)
	await _set_method("A")
	FileAccess.open(out_dir + "/report.json", FileAccess.WRITE).store_string(JSON.stringify(report, " "))
	say("done")
	quit()


## One method in one state of the room: its stills, and as built its pan and its numbers.
func _state(m: String, state: String, whole: bool) -> void:
	await _set_method(m)
	if whole:
		if m == "A":
			report["level_A"] = await _level(m)
		elif report.has("level_A"):
			await _match_levels(m)
	var key := "%s_%s" % [m, state]
	var r := {}
	report[key] = r
	r["memory"] = _memory()
	if "stills" in steps:
		for v: String in spec.views:
			if not only_views.is_empty() and not only_views.has(v):
				continue
			await _still(spec.views[v], "%s_%s_%s" % [state, v, m])
	if whole and "bench" in steps:
		r["bench"] = await _bench()
		say("%s bench %s" % [key, r.bench])
	if whole and "pan" in steps:
		await _pan("%s_%s" % [state, m])
	say("%s done, %s" % [key, r.memory])


func _look(v: Array) -> void:
	cam.global_position = b.to_global(v[0])
	cam.look_at(b.to_global(v[1]), Vector3.UP)
	cam.fov = float(v[2])


func _tick(ticks: int) -> void:
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	for i in ticks:
		await physics_frame


## Runs with nothing drawn (the game's systems find their places), then a few frames drawn.
func _settle(frames := 30) -> void:
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	for i in frames:
		await process_frame
	if not _muted:
		await load("res://src/render/room_light.gd").settle(self)
	else:
		_hide_spots()
	if not _shutters.is_empty():
		# (RoomLight isn't told of boards over a window: left to itself its sky and sun spots glow on through them.)
		rl.set_process(false)
		_hide_spots()
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for i in warm:
		await process_frame


func _still(v: Array, name: String) -> void:
	_look(v)
	await _settle(24)
	var img := vp.get_texture().get_image()
	img.save_png("%s/%s.png" % [out_dir, name])
	print("saved %s (mean %.4f)" % [name, _mean(img)])


func _mean(img: Image) -> float:
	var s: Image = img.duplicate()
	s.resize(16, 9, Image.INTERPOLATE_TRILINEAR)
	var t := 0.0
	for y in 9:
		for x in 16:
			t += s.get_pixel(x, y).srgb_to_linear().get_luminance()
	return t / 144.0


## The slow pan: the wide camera turned 60 degrees over `pan_secs` and back a little (its ends still).
func _turn(t: float) -> void:
	_look(spec.views.wide)
	cam.rotate_y(deg_to_rad(lerpf(-24.0, 30.0, smoothstep(0.0, 1.0, t))))


func _pan(name: String) -> void:
	var dir := frames_dir + "/" + name
	DirAccess.make_dir_recursive_absolute(dir)
	_turn(0.0)
	await _settle(24)
	var n := int(pan_secs * 30.0)
	for i in n:
		_turn(float(i) / n)
		await process_frame
		await process_frame
		vp.get_texture().get_image().save_png("%s/%04d.png" % [dir, i])


## The same pan with nothing saved: each frame's wall time (uncapped), its render CPU and GPU.
func _bench() -> Dictionary:
	var wall: Array[float] = []
	var cpu: Array[float] = []
	var gpu: Array[float] = []
	var draws := 0
	var rid := vp.get_viewport_rid()
	_turn(0.0)
	await _settle(24)
	var n := int(pan_secs * 60.0)
	var was := Time.get_ticks_usec()
	for i in n:
		_turn(float(i) / n)
		await process_frame
		var now := Time.get_ticks_usec()
		if i > 10:
			wall.append((now - was) / 1000.0)
			cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu())
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
			draws = maxi(draws, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		was = now
	var sum := 0.0
	for w in wall:
		sum += w
	wall.sort()
	cpu.sort()
	gpu.sort()
	var k := wall.size()
	return {"fps_avg": snappedf(1000.0 * k / sum, 0.1), "fps_worst": snappedf(1000.0 / wall[k - 1], 0.1), "fps_1pc": snappedf(1000.0 / wall[int(k * 0.99)], 0.1),
			"render_cpu_ms": snappedf(cpu[k / 2], 0.01), "gpu_ms": snappedf(gpu[k / 2], 0.01), "gpu_worst_ms": snappedf(gpu[int(k * 0.99)], 0.01), "draws": draws}


func _memory() -> Dictionary:
	return {"video_mb": roundi(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0),
			"texture_mb": roundi(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0),
			"static_mb": roundi(OS.get_static_memory_usage() / 1048576.0)}


# --- the methods ---------------------------------------------------------------------------------

func _set_method(m: String) -> void:
	method = m
	_lightmaps(false)
	if _voxel:
		_voxel.visible = false
	var ambient := ReflectionProbe.AMBIENT_COLOR if m == "A" else ReflectionProbe.AMBIENT_DISABLED
	for n in b.find_children("*", "ReflectionProbe", false, false):
		if n.name in [&"InteriorAmbient", &"CellarAmbient"]:
			n.ambient_mode = ambient
	if m == "A":
		if _muted:
			_muted = false
			rl.set_process(true)
			rl.redo()
	else:
		# RoomLight stands down: its spots and fills off. (Left running: its openings, which the sun's dust shafts are cast through.)
		_muted = true
		rl.set_process(false)
		_hide_spots()
	if m.begins_with("C"):
		if _voxel == null or m == "Crebaked":
			_voxelise()
		_voxel.visible = true
	elif m == "B":
		_lightmaps(true)
	await _settle(60)


func _hide_spots() -> void:
	for n in b.find_children("*", "SpotLight3D", false, false):
		n.visible = false


## Every standing member of every structure in the building's box (his furniture too), as a plain box in its
## material's mean colour, under one node: what the bake and the voxels see. The engine's voxeliser takes any
## shader material as white, and members in batches have no node of their own to bake.
func _proxy_tree(lm_density: bool) -> Node3D:
	var RoomLight = load("res://src/render/room_light.gd")
	var top := Node3D.new()
	top.name = "Room"
	var box := AABB(Vector3.ZERO, Vector3(b.width, b.wall_height + 4.0, b.depth)).grow(1.2)
	box.position.y -= 3.0
	box.size.y += 3.0
	var inv := b.global_transform.affine_inverse()
	var meshes := {}
	var n := 0
	for st in get_nodes_in_group(&"structures"):
		if not (st as Node3D).is_visible_in_tree():
			continue
		if st != b and not box.has_point(inv * (st as Node3D).global_position):
			continue
		for m in st.get_members():
			if m.broken or m.consumed or m.kind == &"glass":
				continue
			var xf: Transform3D = inv * m.global_transform
			if not box.has_point(xf.origin) or xf.origin.y < room.position.y - 0.5:
				continue  # (the cellar's lights and boards don't reach the room: left out of the bake and the voxels)
			var d := _density(m, xf) if st == b else 2.0
			var key := [m.size.snappedf(0.001), d]
			if not meshes.has(key):
				meshes[key] = L.box(m.size, d) if lm_density else _plain_box(m.size)
			var mi := MeshInstance3D.new()
			mi.name = "m_%d" % n
			mi.set_meta(&"id", String(m.member_id) if st == b else "")
			mi.mesh = meshes[key]
			mi.transform = xf
			mi.material_override = _flat(_albedo(RoomLight, m))
			top.add_child(mi)
			n += 1
	for s: Node3D in _shutters:
		var mi := MeshInstance3D.new()
		mi.mesh = _plain_box(s.get_meta(&"size"))
		mi.transform = inv * s.global_transform
		mi.material_override = _flat(Color(0.2, 0.14, 0.09))
		top.add_child(mi)
	# The ground round it, for the light it gives back through the windows (under the ground floor).
	var g := MeshInstance3D.new()
	g.name = "ground"
	g.mesh = L.box(Vector3(b.width + 14.0, 0.2, b.depth + 14.0), 0.5)
	g.position = Vector3(b.width * 0.5, -0.25, b.depth * 0.5)
	g.material_override = _flat(Color(0.33, 0.27, 0.2))
	top.add_child(g)
	return top


## A member's lightmap texels a metre.
func _density(m: Node3D, xf: Transform3D) -> float:
	return density if room.grow(0.15).intersects(xf * AABB(-m.size * 0.5, m.size)) else 3.0


func _plain_box(s: Vector3) -> BoxMesh:
	var bm := BoxMesh.new()
	bm.size = s
	return bm


func _albedo(RoomLight: Variant, m: Node) -> Color:
	var mat: Material = m.drawn_material()
	if mat == null and m.drawn_mesh() and m.drawn_mesh().get_surface_count() > 0:
		mat = m.drawn_mesh().surface_get_material(0)
	var key := mat.get_instance_id() if mat else 0
	if not _mats.has(key):
		var c: Variant = RoomLight.material_albedo(mat) if mat else null
		_mats[key] = c if c is Color else RoomLight.surface_colour(m)
	return _mats[key]


var _flats := {}


func _flat(c: Color) -> StandardMaterial3D:
	var s := c.linear_to_srgb()
	var key := Vector3i(int(s.r * 63.0), int(s.g * 63.0), int(s.b * 63.0))
	if not _flats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(s.r, s.g, s.b)
		m.roughness = 1.0
		_flats[key] = m
	return _flats[key]


## C: one VoxelGI round the building, baked at run time from the boxes.
func _voxelise() -> void:
	var t0 := Time.get_ticks_usec()
	var tree := _proxy_tree(false)
	b.add_child(tree)
	if _voxel == null:
		_voxel = VoxelGI.new()
		_voxel.name = "BakeoffVoxel"
		b.add_child(_voxel)
		_voxel.position = Vector3(b.width * 0.5, (b.wall_height + 1.0) * 0.5, b.depth * 0.5)
		_voxel.size = Vector3(b.width + 1.0, b.wall_height + 3.0, b.depth + 1.0)
		_voxel.subdiv = subdiv
	_voxel.data = VoxelGIData.new()
	var t1 := Time.get_ticks_usec()
	_voxel.bake(tree)
	var t2 := Time.get_ticks_usec()
	_voxel.data.interior = false
	_voxel.data.use_two_bounces = true
	_voxel.data.propagation = 0.7
	_voxel.data.energy = float(_gains.get("C", 1.0))
	tree.free()
	var r := {"gather_ms": (t1 - t0) / 1000.0, "voxelise_ms": (t2 - t1) / 1000.0, "cell_cm": snappedf(100.0 * maxf(_voxel.size.x, maxf(_voxel.size.y, _voxel.size.z)) / (64 << subdiv), 0.1)}
	report["voxel_%s" % ("first" if not report.has("voxel_first") else "again")] = r
	say("VoxelGI baked: %s" % r)


## B: the bake, in the editor (tools/lighting_bakeoff/bake_project), from the same boxes, lamps, moon, sun and sky.
func _bake() -> void:
	if not FileAccess.file_exists(bake_dir + "/data.bin"):
		var t0 := Time.get_ticks_msec()
		DirAccess.make_dir_recursive_absolute(bake_dir + "/addons/baker")
		for f in ["project.godot", "addons/baker/plugin.cfg", "addons/baker/plugin.gd"]:
			DirAccess.copy_absolute(ProjectSettings.globalize_path("res://tools/lighting_bakeoff/bake_project/" + f), bake_dir + "/" + f)
		var top := _proxy_tree(true)
		var ids := {}
		for mi in top.get_children():
			mi.owner = top
			if String(mi.get_meta(&"id", "")) != "":
				ids[String(mi.name)] = mi.get_meta(&"id")
			mi.remove_meta(&"id")
		var lm := LightmapGI.new()
		lm.name = "Lightmap"
		lm.quality = quality
		lm.bounces = 3
		# Probes for what moves and for the furniture: a grid through the room, not the whole box's (its cells
		# would be metres across).
		lm.generate_probes_subdiv = LightmapGI.GENERATE_PROBES_DISABLED
		var step := room.size / Vector3(ceilf(room.size.x / 1.1), ceilf(room.size.y / 1.1), ceilf(room.size.z / 1.1))
		var solid := AABB(room.position + Vector3(0.45, 0.4, 0.45), room.size - Vector3(0.9, 0.8, 0.9))
		for ix in int(room.size.x / step.x) + 1:
			for iy in int(room.size.y / step.y) + 1:
				for iz in int(room.size.z / step.z) + 1:
					var pr := LightmapProbe.new()
					pr.position = (room.position + step * Vector3(ix, iy, iz)).clamp(solid.position, solid.end)
					top.add_child(pr)
					pr.owner = top
		lm.max_texture_size = 4096
		lm.environment_mode = LightmapGI.ENVIRONMENT_MODE_CUSTOM_COLOR
		var sky := _sky_mean()
		lm.environment_custom_color = Color(sky.r, sky.g, sky.b).linear_to_srgb() if sky.get_luminance() <= 1.0 else (sky / sky.get_luminance()).linear_to_srgb()
		lm.environment_custom_energy = maxf(1.0, sky.get_luminance())
		top.add_child(lm)
		lm.owner = top
		var inv := b.global_transform.affine_inverse()
		var lamps := 0
		for l in b.find_children("*", "OilLamp", true, false):
			if not l.shines() or (inv * l.global_position).y < room.position.y - 0.5:
				continue
			var src := l._light as OmniLight3D
			var o := OmniLight3D.new()
			o.position = inv * src.global_position
			o.light_color = src.light_color
			o.light_energy = src.light_energy  # (as the look has set it: hung lamps are scaled)
			o.omni_range = src.omni_range
			o.omni_attenuation = src.omni_attenuation
			o.light_size = 0.03
			o.shadow_enabled = true
			o.light_bake_mode = Light3D.BAKE_DYNAMIC
			top.add_child(o)
			o.owner = top
			lamps += 1
		for src: DirectionalLight3D in [clock.sun, clock.moon]:
			if src.visible and src.light_energy > 0.001:
				var d := DirectionalLight3D.new()
				d.transform = Transform3D((inv * src.global_transform).basis.orthonormalized(), Vector3(0, 20, 0))
				d.light_color = src.light_color
				d.light_energy = src.light_energy
				d.shadow_enabled = true
				d.light_bake_mode = Light3D.BAKE_DYNAMIC
				top.add_child(d)
				d.owner = top
		var ps := PackedScene.new()
		ps.pack(top)
		ResourceSaver.save(ps, bake_dir + "/room.scn")
		var f := FileAccess.open(bake_dir + "/ids.bin", FileAccess.WRITE)
		f.store_var(ids)
		f.close()
		say("bake scene: %d boxes, %d lamps, sky %s; %d ms" % [top.get_child_count(), lamps, sky, Time.get_ticks_msec() - t0])
		top.free()
		t0 = Time.get_ticks_msec()
		var said: Array = []
		OS.execute("timeout", ["1500", OS.get_executable_path(), "--path", bake_dir, "--editor", "--rendering-driver", "vulkan"], said, true)
		for l in String(said[0]).split("\n"):
			if l.contains("BAKER") or l.contains("lightmap"):
				say(l)
		report["bake_editor_s"] = (Time.get_ticks_msec() - t0) / 1000.0
	if not FileAccess.file_exists(bake_dir + "/data.bin"):
		push_error("no bake: B left out")
		methods.erase("B")
		return
	var data: Dictionary = FileAccess.open(bake_dir + "/data.bin", FileAccess.READ).get_var()
	var ids: Dictionary = FileAccess.open(bake_dir + "/ids.bin", FileAccess.READ).get_var()
	var users: Array = data.users
	for i in range(0, users.size(), 4):
		var name := String(users[i]).get_file()
		if ids.has(name):
			_users[ids[name]] = [users[i + 1], int(users[i + 2])]
	var slices: Array[Image] = []
	for i in (data.files as Array).size():
		var img := Image.load_from_file(bake_dir + "/" + String(data.files[i]))
		img.convert(Image.FORMAT_RGBH)
		var h := img.get_height() / int(data.layers[i])
		for k in int(data.layers[i]):
			slices.append(img.get_region(Rect2i(0, h * k, img.get_width(), h)))
	_slices = slices
	_baked = data
	_lm = LightmapGI.new()
	_lm.name = "BakeoffLightmap"
	b.add_child(_lm)
	_lm.visible = false
	_lightmap_gain(1.0)
	var arr: TextureLayered = _lm.light_data.lightmap_textures[0]
	report["bake"] = {"ms": data.bake_ms, "users": users.size() / 4, "atlas": "%dx%dx%d" % [arr.get_width(), arr.get_height(), arr.get_layers()],
			"atlas_mb_raw": snappedf(arr.get_width() * arr.get_height() * arr.get_layers() * 8.0 / 1048576.0, 0.1),
			"atlas_mb_bc6": snappedf(arr.get_width() * arr.get_height() * arr.get_layers() / 1048576.0, 0.1), "probes": (data.probes.points as PackedVector3Array).size()}
	say("bake: %s" % report.bake)


var _slices: Array[Image] = []
var _baked := {}
var _gains := {}


## The bake's light times `gain` (its maps and its probes).
func _lightmap_gain(gain: float) -> void:
	var out: Array[Image] = []
	for img in _slices:
		var x: Image = img.duplicate()
		if not is_equal_approx(gain, 1.0):
			x.convert(Image.FORMAT_RGBF)
			var f := x.get_data().to_float32_array()
			for i in f.size():
				f[i] *= gain
			x = Image.create_from_data(x.get_width(), x.get_height(), false, Image.FORMAT_RGBF, f.to_byte_array())
			x.convert(Image.FORMAT_RGBH)
		out.append(x)
	var arr := Texture2DArray.new()
	arr.create_from_images(out)
	var gi := LightmapGIData.new()
	gi.set_lightmap_textures([arr] as Array[TextureLayered])
	gi.set_uses_spherical_harmonics(bool(_baked.sh))
	var probes: Dictionary = (_baked.probes as Dictionary).duplicate(true)
	var sh: PackedColorArray = probes.sh
	for i in sh.size():
		sh[i] = sh[i] * gain
	probes.sh = sh
	gi.set(&"probe_data", probes)
	_lm.light_data = gi
	for e: Array in _lit:  # (given to the instances again: the lightmap's own texture is new)
		if is_instance_valid(e[0]) and (e[0] as MeshInstance3D).mesh == e[3]:
			RenderingServer.instance_geometry_set_lightmap((e[0] as MeshInstance3D).get_instance(), _lm.get_instance(), e[5], e[6])


## B's and C's light set so the room's level is today's (A's): the game's exposure is fixed and RoomLight's
## gains are tuned to it, so an untuned method would be judged on its level and not on its light.
func _level(m: String) -> float:
	_look(spec.views.wide)
	await _settle(4)
	var t: Array[float] = []
	for v: String in ["wide", "bar", "dark"]:
		_look(spec.views[v])
		for i in warm:
			await process_frame
		var s := vp.get_texture().get_image()
		s.resize(48, 27, Image.INTERPOLATE_TRILINEAR)
		var l := 0.0  # the log average, as an exposure meter's: neither the windows nor the darks alone
		for y in 27:
			for x in 48:
				l += log(s.get_pixel(x, y).srgb_to_linear().get_luminance() + 0.002)
		t.append(exp(l / (27.0 * 48.0)))
	return (t[0] + t[1] + t[2]) / 3.0


func _match_levels(m: String) -> void:
	var want: float = report.level_A
	var gain := 1.0
	var was := Vector2.ZERO  # (log gain, log level) of the step before
	for i in 7:
		_set_gain(m, gain)
		var got: float = await _level(m)
		say("level %s x%.2f: %.4f (A %.4f)" % [m, gain, got, want])
		if absf(got - want) < 0.07 * want:
			break
		var at := Vector2(log(gain), log(got))
		var slope := clampf((at.y - was.y) / (at.x - was.x), 0.15, 1.5) if i > 0 and absf(at.x - was.x) > 0.01 else 0.7
		was = at
		gain = clampf(exp(at.x + clampf((log(want) - at.y) / slope, -1.8, 1.8)), 0.05, 30.0)
	_gains[m] = gain
	_set_gain(m, gain)
	report["gain_" + m] = gain


func _set_gain(m: String, gain: float) -> void:
	if m == "B":
		_lightmap_gain(gain)
	elif m == "C":
		_voxel.data.energy = gain


## The sky's mean light from above now (linear), for the bake's environment.
func _sky_mean() -> Color:
	var img := RenderingServer.environment_bake_panorama(env.get_rid(), false, Vector2i(64, 32))
	if img == null:
		return Color(0, 0, 0)
	var sum := Color(0, 0, 0, 0)
	var w := 0.0
	for y in 15:
		var s := sin(PI * (y + 0.5) / 32.0)
		for x in 64:
			sum += img.get_pixel(x, y) * s
			w += s
	return Color(sum.r / w, sum.g / w, sum.b / w)


## B's drawing on or off: each member in the room out of its batch, its mesh with the bake's UV2, its instance
## given its place in the atlas; the furnishings out of theirs, lit by the bake's probes.
func _lightmaps(on: bool) -> void:
	if _lm == null:
		return
	if on and _lit.is_empty():
		_prepare_lightmapped()
	for e: Array in _lit:
		if not is_instance_valid(e[0]):
			continue
		var mi := e[0] as MeshInstance3D
		if on and mi.mesh == e[1]:
			mi.mesh = e[3]
			mi.material_override = e[4]
			RenderingServer.instance_geometry_set_lightmap(mi.get_instance(), _lm.get_instance(), e[5], e[6])
		elif not on and mi.mesh == e[3]:
			RenderingServer.instance_geometry_set_lightmap(mi.get_instance(), RID(), Rect2(), 0)
			mi.mesh = e[1]
			mi.material_override = e[2]
	for g: Variant in _captured:
		if is_instance_valid(g):
			g.gi_mode = GeometryInstance3D.GI_MODE_STATIC
	_captured.clear()
	if on:
		_capture()
	_lm.visible = on


var _captured: Array = []


## Everything else in the building (furniture, lamps, glass, men, boards broken or changed since the bake): lit by the
## bake's probes. Without a lightmap or a probe a surface takes the whole open sky's light.
func _capture() -> void:
	var own := {}
	for e: Array in _lit:
		if is_instance_valid(e[0]) and (e[0] as MeshInstance3D).mesh == e[3]:
			own[e[0]] = true
	var box := AABB(Vector3(-0.3, -3.0, -0.3), Vector3(b.width + 0.6, b.wall_height + 5.0, b.depth + 0.6))
	for g: GeometryInstance3D in valley.find_children("*", "GeometryInstance3D", true, false):
		if g.gi_mode == GeometryInstance3D.GI_MODE_STATIC and not own.has(g) and box.has_point(b.to_local(g.global_transform * g.get_aabb().get_center())):
			g.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
			_captured.append(g)


func _prepare_lightmapped() -> void:
	var t0 := Time.get_ticks_msec()
	var drawn: Array = spec.get("drawn", spec.room)
	var grown := AABB(drawn[0], drawn[1] - drawn[0]).grow(0.15)
	for pb in valley.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n.has_method(&"leave") and n.get(&"_props") is Dictionary):
		for p: Variant in (pb.get(&"_props") as Dictionary).keys():
			if is_instance_valid(p) and grown.has_point(b.to_local((p as Node3D).global_position)):
				pb.leave(p)
	for m in b.get_members():
		if m.broken or m.consumed or m.kind == &"glass" or not _users.has(String(m.member_id)):
			continue
		if not grown.intersects(m.transform * AABB(-m.size * 0.5, m.size)):
			continue
		b.unbatch(m)
		var mi := m.drawn_node() as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var u: Array = _users[String(m.member_id)]
		_lit.append([mi, mi.mesh, mi.material_override, L.drawn(mi.mesh, mi.transform, m.size, _density(m, m.transform)), _lit_material(mi.material_override), u[0], u[1]])
	report["lightmapped"] = {"members": _lit.size(), "ms": Time.get_ticks_msec() - t0}
	say("lightmapped: %s" % report.lightmapped)


## The library's shaders read UV2 (what covers a board's edges): B's copy reads it from CUSTOM3.
func _lit_material(m: Material) -> Material:
	if not m is ShaderMaterial or (m as ShaderMaterial).shader == null:
		return m
	if not _mats.has(m):
		var sm := m as ShaderMaterial
		var code := sm.shader.code
		if not code.contains("UV2"):
			_mats[m] = m
		else:
			if not _shaders.has(sm.shader):
				var sh := Shader.new()
				var re := RegEx.create_from_string("\\bUV2\\b")
				sh.code = re.sub(code, "CUSTOM3.xy", true)
				_shaders[sm.shader] = sh
			var c := sm.duplicate() as ShaderMaterial
			c.shader = _shaders[sm.shader]
			_mats[m] = c
	return _mats[m]


# --- the wall, the lamp, the fire ----------------------------------------------------------------

func _fire_balls(from: Vector3, dir: Vector3, at_speed := 270.0) -> void:
	valley.find_child("Ballistics", true, false).fire(b.to_global(from), b.global_basis * dir, at_speed, 0.0165, 0.0116)


func _break() -> void:
	await _set_method("A")
	var RoomLight = load("res://src/render/room_light.gd")
	var patch: Rect2 = spec.break[1]
	var list := []
	var pushes: Array[Vector3] = []
	for m in b.get_members():
		if m.broken:
			continue
		var found: Dictionary = RoomLight.wall_patch(b, m.transform * AABB(-m.size * 0.5, m.size))
		if found.get("wall", &"") == spec.break[0] and (found.rect as Rect2).intersects(patch) and not m.kind in [&"sill", &"plate"]:
			list.append(m)
			pushes.append(b.global_basis * Vector3(3.0, 0.4, 0.0))
	var typed := Array([], TYPE_OBJECT, StringName(list[0].get_class()), list[0].get_script())
	typed.assign(list)
	b.break_members(typed, pushes)
	# The lamp nearest the wall smashed; its oil alight on the floor by the hole.
	var at: Vector3 = b.to_global(spec.fire_at)
	var lamp: Node3D = null
	for l in b.find_children("*", "OilLamp", true, false):
		if not l.broken and (lamp == null or l.global_position.distance_to(at) < lamp.global_position.distance_to(at)):
			lamp = l
	lamp.smash(Vector3.DOWN)
	var fire = get_first_node_in_group(&"fire_system")
	if fire == null:  # (the valley has no fire, FireSystem.in_play: this film's own, as saloon B's break_film)
		fire = load("res://src/fire/fire_system.gd").new()
		fire.name = "FireSystem"
		valley.add_child(fire)
		await _tick(10)
	var lit := 0
	for m in b.get_members():
		if not m.broken and not m.consumed and m.position.distance_to(spec.fire_at) < 1.6 and m.position.y < spec.fire_at.y + 1.8:
			fire.ignite(m)
			lit += 1
	await _tick(360)
	# Held as it is, so every method is given the same fire.
	fire.set_physics_process(false)
	fire.process_mode = Node.PROCESS_MODE_DISABLED
	await _settle(120)
	report["break"] = {"members": list.size(), "lamp": String(lamp.get_parent().name), "alight": lit,
			"fire_lights": fire.lights().filter(func(l: Node) -> bool: return l.visible).size(), "openings": rl.openings_of(b).size()}
	say("broken: %s" % report.break)


# --- the hero test: shot at in a dark room -------------------------------------------------------

## The showroom's openings boarded over, then a volley through its sunny wall from the alley: does the sun come
## in through the holes, in every method. Level shots and shots down the sun's own line (a wall boarded both
## sides lets the sun through only where both holes line up with it).
func _hero() -> void:
	await _set_method("A")
	if hero_hour < 0.0:
		hero_hour = spec.hero_hour
	clock.set_time(hero_hour)
	for o: Dictionary in rl.openings_of(b):
		var w: Dictionary = o.frame
		var r: Rect2 = o.rect
		var s := StaticBody3D.new()
		s.collision_layer = 1
		var sz := Vector3(r.size.x + 0.25, r.size.y + 0.25, 0.035)
		var cs := CollisionShape3D.new()
		cs.shape = BoxShape3D.new()
		(cs.shape as BoxShape3D).size = sz
		s.add_child(cs)
		var mi := MeshInstance3D.new()
		mi.mesh = _plain_box(sz)
		mi.material_override = _flat(Color(0.2, 0.14, 0.09))
		s.add_child(mi)
		s.set_meta(&"size", sz)
		b.add_child(s)
		s.transform = Transform3D(Basis.looking_at(w.inward, Vector3.UP), (w.origin as Vector3) + (w.along as Vector3) * r.get_center().x + Vector3.UP * r.get_center().y + (w.inward as Vector3) * (b.STUD_D + 0.06))
		_shutters.append(s)
		o["area_was"] = o.get("area", r.get_area())
		o["area"] = 0.0001
	rl.redo()
	_recast_shafts()
	await _tick(60)
	await _hero_stills("dark")
	var sun: Vector3 = b.global_basis.inverse() * -clock.sun.global_basis.z
	var rng := RandomNumberGenerator.new()
	rng.seed = 1870
	var wf: Dictionary = load("res://src/render/room_light.gd")._wall_frame(b, spec.hero_wall)
	var inward: Vector3 = wf.inward
	var patch: Rect2 = spec.hero_patch
	var spots: Array[Vector2] = []
	var tries := 0
	while spots.size() < 40 and tries < 4000:  # (on the boards, clear of the windows)
		tries += 1
		var p := Vector2(rng.randf_range(patch.position.x, patch.end.x), rng.randf_range(patch.position.y, patch.end.y))
		var clear := true
		for o: Dictionary in rl.openings_of(b):
			if o.wall == spec.hero_wall and (o.rect as Rect2).grow(0.12).has_point(p):
				clear = false
		if clear:
			spots.append(p)
	for i in spots.size():
		var dir := (inward + (wf.along as Vector3) * rng.randf_range(-0.05, 0.05) + Vector3.UP * rng.randf_range(-0.03, 0.03)).normalized() if i < 16 else sun.normalized()
		if dir.dot(inward) < 0.15:
			dir = inward
		var at: Vector3 = (wf.origin as Vector3) + (wf.along as Vector3) * spots[i].x + Vector3.UP * spots[i].y
		_fire_balls(at - dir * (1.2 / dir.dot(inward)), dir)
	_recast_shafts()
	await _tick(180)
	var holes: Array = []
	for m in b.get_members():
		for h: Dictionary in m.holes:
			if h.through:
				holes.append(b.global_transform.affine_inverse() * (m.global_transform * ((h.entry + h.exit) * 0.5)))
	report["hero"] = {"sun": str(sun.snappedf(0.01)), "sun_energy": clock.sun.light_energy, "balls": spots.size(), "holes_through_members": holes.size(), "hour": hero_hour}
	say("hero: %s" % report.hero)
	await _hero_stills("shot")
	# The dust shafts are cast only through openings (a broken board): a ball's hole breaks nothing, so none of
	# them has a shaft. A prototype of the shot the scene is after, the same for every method.
	await _hole_shafts(spots, wf, sun)
	await _hero_stills("shafts")
	for n: Node in _hole_nodes:
		n.queue_free()
	_hole_nodes.clear()
	for s: Node in _shutters:
		s.queue_free()
	_shutters.clear()
	_muted = true  # (so A's next turn starts RoomLight again)
	for o: Dictionary in rl.openings_of(b):
		if o.has("area_was"):
			o["area"] = o.area_was
	if _voxel:  # (as built again, for the break: what C shows when its voxels are left as they were)
		_voxelise()
	clock.set_time(hour)
	_recast_shafts()
	await _set_method("A")


var _hole_nodes: Array[Node] = []


## Each hole the sun gets through (a ray down the sun's line through the carved boards, both skins): a thin shaft
## (SunShafts' own mesh and shader) as far as it runs, and its spot on what it lands on, in that surface's colour.
func _hole_shafts(spots: Array[Vector2], wf: Dictionary, sun: Vector3) -> void:
	var SunShafts = load("res://src/render/sun_shafts.gd")
	var RoomLight = load("res://src/render/room_light.gd")
	var space := b.get_world_3d().direct_space_state
	var l: Vector3 = (b.global_basis * sun).normalized()
	var boxes: Array = []
	var disc := GradientTexture2D.new()
	disc.fill = GradientTexture2D.FILL_RADIAL
	disc.fill_from = Vector2(0.5, 0.5)
	disc.fill_to = Vector2(0.5, 0.0)
	disc.gradient = Gradient.new()
	disc.gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	disc.gradient.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color.BLACK])
	var through := 0
	for p in spots:
		var at: Vector3 = b.to_global((wf.origin as Vector3) + (wf.along as Vector3) * p.x + Vector3.UP * p.y)
		var hit := {}
		var from := Vector3.ZERO
		for k in 9:  # (anywhere in the hole)
			var o := at + (b.global_basis * ((wf.along as Vector3) * (k % 3 - 1) + Vector3.UP * (k / 3 - 1))) * 0.003
			hit = SunShafts._ray(space, o - l * 0.8, l, 14.0)
			if not hit.is_empty() and o.distance_to(hit.position) > 0.6 and l.dot((hit.position as Vector3) - o) > 0.0:
				from = o
				break
		if from == Vector3.ZERO:
			continue
		through += 1
		var u := l.cross(Vector3.UP).normalized() * 0.036
		var v := l.cross(u).normalized() * 0.036
		boxes.append({"a": from - (u + v) * 0.5, "u": u, "v": v, "e": (hit.position as Vector3) - from, "kind": &"hole"})
		var d := Decal.new()
		d.texture_emission = disc
		d.texture_albedo = null
		d.size = Vector3(0.065, 0.3, 0.065)
		var c: Color = RoomLight.drawn_albedo(hit.collider, hit.normal) if hit.collider is Node else Color(0.3, 0.25, 0.2)
		d.modulate = Color(c.r, c.g, c.b).linear_to_srgb()
		d.emission_energy = clock.sun.light_energy * 1.0
		valley.add_child(d)
		d.global_transform = Transform3D(Basis(u.normalized(), -l, u.normalized().cross(-l)).orthonormalized(), hit.position)
		_hole_nodes.append(d)
	report.hero["sun_through"] = through
	say("hole shafts: the sun gets through %d of %d" % [through, spots.size()])
	var made: Array = SunShafts.shaft_mesh(boxes)
	if made.is_empty():
		return
	var h: Variant = SunShafts.find(self).house_of(b)
	var mi := MeshInstance3D.new()
	mi.mesh = made[0]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	var mat := ShaderMaterial.new()
	mat.shader = SunShafts.SHAFT_SHADER
	var tn: Variant = SunShafts.tune()
	# The sun's colour, warmed as the room's own shafts are by its sunlit boards (the bible: gold, never white).
	var c: Color = clock.sun.light_color.srgb_to_linear() * Color(1.0, 0.8, 0.52) * clock.sun.light_energy
	mat.set_shader_parameter(&"sun_light", Vector3(c.r, c.g, c.b))
	mat.set_shader_parameter(&"sun_dir", l)
	# A pencil of light crosses only centimetres of air: gunsmoke and shaken dust, thicker than the room's.
	mat.set_shader_parameter(&"gain", hole_gain * maxf(h.dust if h else 0.5, 0.3))
	mat.set_shader_parameter(&"phase_g", tn.phase_g)
	mat.set_shader_parameter(&"phase_share", tn.phase_share)
	mat.set_shader_parameter(&"edge_soft", 0.013)
	mat.set_shader_parameter(&"penumbra", 0.002)
	mat.set_shader_parameter(&"fade_in", 0.05)
	mat.set_shader_parameter(&"extinction", 0.06)
	mat.set_shader_parameter(&"clump_scale", tn.clump_scale)
	mat.set_shader_parameter(&"clump", 0.45)
	mi.material_override = mat
	mi.top_level = true
	valley.add_child(mi)
	mi.global_transform = Transform3D.IDENTITY
	_hole_nodes.append(mi)


func _recast_shafts() -> void:
	var ss: Variant = load("res://src/render/sun_shafts.gd").find(self)
	if ss:
		ss.redo()


func _hero_stills(what: String) -> void:
	for m: String in ["A", "C", "B"]:
		if not m in methods:
			continue
		if m == "C" and _voxel:  # (the room as it is now: voxels again)
			_voxelise()
		await _set_method(m)
		await _still(spec.hero_view, "hero_%s_%s" % [what, m])
