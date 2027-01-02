extends SceneTree
## What makes the draw calls in the valley (#2220), place by place: the draws in the picture and in the shadow
## passes, render CPU and the whole frame, then each part of the scene taken out in turn (the sun's shadow, every
## lamp's and window's, the building you're at, the others, their furnishings, the walks, people, the ground) and
## what the frame is without it. Every part is taken out at the rendering server, so nothing in the game notices.
##
##   godot --path . --rendering-driver vulkan --fixed-fps 60 -s res://tools/draw_census.gd -- --world=valley --real
##       [--places=spike,bar_night] [--frames=240] [--warm=60] [--parts] [--lights] [--plain] [--size=1280x720] [--shots=DIR] [--tag=NAME]
##       [--out=file.json] [--region=saloon,60] [--crowd=30] [--switch=NAME:on|off ...]
##
## The draws are the same on any renderer and at any size: under lavapipe run it at --size=96x54 (a frame is a
## tenth of a second) with --region=; the milliseconds are only worth reading from a pod (tools/gpu_render.py run).
## `--lights` turns each shadowed light in reach off in turn and prints what its shadow costs. Untyped where it
## touches game classes: -s scripts compile before the autoloads exist.

## name -> [hour, the building the numbers are in (its own space) or "" for the valley's metres with heights over
## the ground, eye, looking at, men put in the room (-1: --crowd's)].
const PLACES := {
	"spike": [21.5, "railroad_saloon", Vector3(5.3, 1.7, 7.9), Vector3(3.6, 1.2, 4.5), 0],
	"spike_full": [21.5, "railroad_saloon", Vector3(5.3, 1.7, 7.9), Vector3(3.6, 1.2, 4.5), -1],
	"bar_night": [21.5, "saloon", Vector3(10.74, 2.6, 2.6), Vector3(4.05, 2.6, 10.5), 0],
	"bar_day": [14.0, "saloon", Vector3(10.74, 2.6, 2.6), Vector3(4.05, 2.6, 10.5), 0],
	"occ_day": [14.0, "", Vector3(0.0, 1.7, 3.0), Vector3(12.0, 3.4, -10.0), 0],
	"street_night": [21.5, "", Vector3(0.0, 1.7, 3.0), Vector3(60.0, 2.5, -3.0), 0],
	"porch_night": [21.5, "", Vector3(14.0, 1.9, -8.6), Vector3(60.0, 1.9, 0.0), 0],
}
## Eyes in a building that stand on its upper floor (their y is over that floor).
const UPSTAIRS := ["spike", "spike_full"]

const DRAW_FRAMES := 24

var places: Array = PLACES.keys()
var frames := 240
## Frames drawn before a place is measured (the look's blends, the occluders' nine; fewer will do for the draws alone).
var warm := 60
var size := Vector2i(1280, 720)
var parts := false
## --plain: the picture drawn in one plain material, so lavapipe compiles two shaders and not every one (minutes of it).
## The shadow passes are the game's own; the picture's draws the same but for what's see-through.
var plain := false
var lights := false
var shots := ""
var tag := "census"
var out := ""
var crowd := 30
var switches := {}
var vp_rid: RID
var valley: Node3D
var clock: Node
var player: Node3D
var ground: Node
## part -> [VisualInstance3D...] (`_sort_parts`)
var sets := {}
var _off := {}  # lights held without their shadow


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1) if a.contains("=") else ""
		match a.get_slice("=", 0):
			"--places": places = Array(v.split(",", false))
			"--frames": frames = int(v)
			"--warm": warm = int(v)
			"--size": size = Vector2i(int(v.get_slice("x", 0)), int(v.get_slice("x", 1)))
			"--parts": parts = true
			"--plain": plain = true
			"--lights": lights = true
			"--shots": shots = v
			"--tag": tag = v
			"--out": out = v
			"--crowd": crowd = int(v)
	_run.call_deferred()


func _run() -> void:
	var settings = root.get_node(^"Settings")
	settings.autosave = false
	settings.internal_resolution = size
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	(main.get_node(^"DebugOverlay") as CanvasLayer).visible = false
	(main.get_node(^"GameViewport") as SubViewport).render_target_update_mode = SubViewport.UPDATE_DISABLED
	var vp: SubViewport = main.get_node(^"GameViewport")
	vp_rid = vp.get_viewport_rid()
	if plain:
		vp.debug_draw = Viewport.DEBUG_DRAW_LIGHTING  # (every surface one plain material: the shadow passes as they are)
		_plain(main)
	RenderingServer.viewport_set_measure_render_time(vp_rid, true)
	valley = main.find_child("Valley", true, false)
	if valley == null:
		push_error("draw_census: it measures the valley: --world=valley")
		quit(1)
		return
	ground = valley.get_node(^"Ground")
	clock = valley.get_node(^"DayCycle")
	player = valley.get_node(^"Player")
	player.input_enabled = false
	clock.set_physics_process(false)
	var report := {"tag": tag, "gpu": RenderingServer.get_video_adapter_name(), "places": {}}
	for name: String in places:
		var p: Array = PLACES[name]
		clock.set_time(p[0])
		var b: Node3D = valley.find_child("Building_" + String(p[1]), true, false) if p[1] != "" else null
		if b == null and p[1] == "railroad_saloon":
			b = await _spike()
		if p[1] != "" and b == null:
			push_error("draw_census: %s isn't built (the region?)" % p[1])
			continue
		var eye: Vector3 = p[2]
		var to: Vector3 = p[3]
		if b:
			if name in UPSTAIRS:
				var up := float(b.get(&"spec").levels.upper.top)
				eye.y += up
				to.y += up
			eye = b.to_global(eye)
			to = b.to_global(to)
		else:
			eye.y += ground.height_at(eye.x, eye.z)
			to.y += ground.height_at(to.x, to.z)
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED  # (nothing drawn while the place is made ready)
		if int(p[4]) != 0 and b:
			await _fill(b, crowd)
		_look_from(eye, to)
		await _frames(30)
		await load("res://src/render/room_light.gd").settle(self)
		if valley.get(&"wall_occluders"):
			valley.wall_occluders.wait()
		if plain:
			_plain(main)
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		for i in warm:
			if absf(clock.time_of_day - float(p[0])) > 0.01:
				clock.set_time(p[0])  # (a mission that starts sets its own hour: run it with --no-missions too)
			# (stood still for the second half: a man on the move has the lamps by him draw their shadows again)
			if i < warm / 2:
				_look_from(eye, to)
			await process_frame
		print("  %s ready at %.0f s" % [name, Time.get_ticks_msec() / 1000.0])
		report.places[name] = await _measure(name, b if b else _nearest(eye))
		if shots != "" and DisplayServer.get_name() != "headless":
			DirAccess.make_dir_recursive_absolute(shots)
			vp.get_texture().get_image().save_png("%s/%s_%s.png" % [shots, name, tag])
	if out != "":
		var fh := FileAccess.open(out, FileAccess.WRITE)
		fh.store_string(JSON.stringify(report, " "))
		fh.close()
	await _after()
	quit()


## For a script that extends this one to ask more of the loaded valley (a working session's questions).
func _after() -> void:
	pass


## What else would be compiled: the probes' rooms in every material, the fog, the screen's passes, FSR2.
func _plain(main: Node) -> void:
	for p: ReflectionProbe in main.find_children("*", "ReflectionProbe", true, false):
		RenderingServer.instance_set_visible(p.get_instance(), false)
	var vp: SubViewport = main.get_node(^"GameViewport")
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.use_taa = false
	# (the shadow maps small: a light still has its place in them, so the draws are the same, and a frame is not 3 s)
	RenderingServer.directional_shadow_atlas_set_size(256, true)
	vp.positional_shadow_atlas_size = 512
	for w: WorldEnvironment in main.find_children("*", "WorldEnvironment", true, false):
		var e := w.environment
		if e:
			e.volumetric_fog_enabled = false
			e.ssao_enabled = false
			e.ssil_enabled = false
			e.ssr_enabled = false
			e.glow_enabled = false
			e.background_mode = Environment.BG_COLOR


func _measure(name: String, here: Node3D) -> Dictionary:
	_sort_parts(here)
	var base := await _sample()
	_say(name, "all", base, {})
	var got := {"all": base}
	print("  %s: %s" % [name, _what()])
	var vp := player.get_viewport()
	if vp.use_occlusion_culling:
		vp.use_occlusion_culling = false
		await _frames(4)
		got["no occluders"] = await _sample()
		vp.use_occlusion_culling = true
		await _frames(12)
		_say(name, "no occluders", got["no occluders"], base)
	if parts:
		var suns: Array = []
		var lamps: Array = []
		for l: Variant in sets.lights:
			if is_instance_valid(l) and l.is_visible_in_tree() and l.shadow_enabled:
				(suns if l is DirectionalLight3D else lamps).append(l)
		for e: Array in [["sun and moon's shadow", suns], ["lamps' and windows' shadows", lamps]]:
			for l: Light3D in e[1]:
				_shade(l, false)
			got[e[0]] = await _sample()
			for l: Light3D in e[1]:
				_shade(l, true)
			_say(name, "no " + e[0], got[e[0]], base)
		for part: String in sets:
			if part == "lights" or (sets[part] as Array).is_empty():
				continue
			_show(sets[part], false)
			got[part] = await _sample()
			_show(sets[part], true)
			_say(name, "no " + part, got[part], base)
	if lights:
		await _each_light(base)
	return got


## Each shadowed light's own cost, dearest first, and what in its reach makes Godot draw its shadow again every frame
## (it keeps a shadow till something in the light's reach moves, or casts with a shader that moves by itself).
func _each_light(base: Dictionary) -> void:
	var moved := await _movers()
	var rows := []
	for l: Variant in sets.lights:
		if not is_instance_valid(l) or not l.is_visible_in_tree() or not l.shadow_enabled or l is DirectionalLight3D:
			continue
		_shade(l, false)
		var s := await _sample(0)
		_shade(l, true)
		if s.shadow < base.shadow - 2:
			rows.append([base.shadow - s.shadow, l])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for r: Array in rows:
		var l: Light3D = r[1]
		var reach := l.get_param(Light3D.PARAM_RANGE)
		var ball := AABB(l.global_position - Vector3.ONE * reach, Vector3.ONE * reach * 2.0)
		var why := {}
		for g: VisualInstance3D in moved:
			if is_instance_valid(g) and (moved[g][1] as AABB).intersects(ball):
				var k := "%s (%s)" % [_short(g), moved[g][0]]
				why[k] = int(why.get(k, 0)) + 1
		print("    light %4d shadow draws a frame  %-62s %s reach %.1f mask %x  by %s" % [r[0], str(valley.get_path_to(l)).right(62),
				l.get_class(), reach, l.shadow_caster_mask, why])


## What moves by itself while you stand still: what's drawn and casts, its place or box changed over 20 frames, a
## skinned mesh, particles, or a shader the renderer counts as animated (TIME in its vertex stage, or TIME and discard).
func _movers() -> Dictionary:
	var at := {}
	var out := {}
	for part: String in sets:
		if part == "lights":
			continue
		for g: Variant in sets[part]:
			if not is_instance_valid(g) or not g.is_inside_tree() or not g.is_visible_in_tree() or g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				continue
			at[g] = g.global_transform
			var mats := [g.material_override]
			if g is MeshInstance3D and (g as MeshInstance3D).mesh:
				for i in (g as MeshInstance3D).mesh.get_surface_count():
					mats.append((g as MeshInstance3D).get_active_material(i))
			for m: Variant in mats:
				if m is ShaderMaterial and (m as ShaderMaterial).shader and _animated((m as ShaderMaterial).shader):
					out[g] = ["animated " + (m as ShaderMaterial).shader.resource_path.get_file(), g.global_transform * g.get_aabb()]
			if g is GPUParticles3D or g is CPUParticles3D:
				out[g] = ["particles", g.global_transform * g.get_aabb()]
			elif g is MeshInstance3D and (g as MeshInstance3D).skin:
				out[g] = ["skinned", g.global_transform * g.get_aabb()]
	await _frames(20)
	for g: Variant in at:
		if is_instance_valid(g) and (g as Node3D).is_inside_tree() and not (g as Node3D).global_transform.is_equal_approx(at[g]):
			out[g] = ["moved", (g as Node3D).global_transform * (g as VisualInstance3D).get_aabb()]
	return out


static func _animated(sh: Shader) -> bool:
	var code := sh.code
	if not code.contains("TIME"):
		return false
	var v := code.find("void vertex()")
	var f := code.find("void fragment()")
	return (v >= 0 and code.substr(v, maxi(f - v, 0) if f > v else -1).contains("TIME")) or code.contains("discard")


func _short(n: Node) -> String:
	var own := n
	while own and own.get_script() == null and own != valley:
		own = own.get_parent()
	return "%s/%s" % [own.name if own else "", n.name] if own != n else String(n.name)


## A light's shadow off or back (its node's own: a light's RID isn't the base its instance says). OilLamp and RealLook
## may put one on again, so those off are held off each frame (`_sample`).
func _shade(l: Light3D, on: bool) -> void:
	l.shadow_enabled = on
	if on:
		_off.erase(l)
	else:
		_off[l] = true


func _hold_off() -> void:
	for l: Variant in _off:
		if is_instance_valid(l) and l.shadow_enabled:
			l.shadow_enabled = false


func _show(list: Array, on: bool) -> void:
	for v: Variant in list:
		if is_instance_valid(v):
			RenderingServer.instance_set_visible((v as VisualInstance3D).get_instance(), on and (v as Node3D).is_visible_in_tree())


## Draws (in the picture, in the shadow passes), render CPU, GPU and the frame, ms: the medians of `n` frames.
func _sample(n := -1) -> Dictionary:
	if n < 0:
		n = frames
	await _frames(4)
	_hold_off()
	# The draws are a mean: a lamp's shadow is drawn again only in the frames something in its reach moved.
	var vis := 0.0
	var sh := 0.0
	var m := maxi(mini(n, DRAW_FRAMES), 6)
	for i in m:
		_hold_off()
		await process_frame
		vis += RenderingServer.viewport_get_render_info(vp_rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
		sh += RenderingServer.viewport_get_render_info(vp_rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
	var r := {"visible": roundi(vis / m), "shadow": roundi(sh / m)}
	if n > 0:
		var cpu: Array[float] = []
		var gpu: Array[float] = []
		var wall: Array[float] = []
		var last := Time.get_ticks_usec()
		for i in n:
			_hold_off()
			await process_frame
			var now := Time.get_ticks_usec()
			wall.append((now - last) / 1000.0)
			last = now
			cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(vp_rid) + RenderingServer.get_frame_setup_time_cpu())
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp_rid))
		for l: Array in [cpu, gpu, wall]:
			l.sort()
		r.merge({"cpu_ms": snappedf(cpu[n / 2], 0.01), "gpu_ms": snappedf(gpu[n / 2], 0.01), "frame_ms": snappedf(wall[n / 2], 0.01)})
	return r


func _say(place: String, what: String, s: Dictionary, base: Dictionary) -> void:
	var less := "" if base.is_empty() else "  (%+d picture, %+d shadow, %+.2f ms)" % [s.visible - base.visible, s.shadow - base.shadow,
			s.get("cpu_ms", 0.0) - base.get("cpu_ms", 0.0)]
	print("RESULT %s %-13s %-34s draws %5d + %5d shadow = %5d; cpu %5.2f gpu %5.2f frame %5.2f%s" % [tag, place, what,
			s.visible, s.shadow, s.visible + s.shadow, s.get("cpu_ms", 0.0), s.get("gpu_ms", 0.0), s.get("frame_ms", 0.0), less])


## Every drawn thing in the valley by what it belongs to; every light apart.
func _sort_parts(here: Node3D) -> void:
	sets = {"lights": [], "this building": [], "other buildings": [], "furnishings here": [], "furnishings elsewhere": [], "walks and yards": [], "people and horses": [], "the ground": [], "the rest": []}
	_sort(valley, "the rest", here)


func _sort(n: Node, part: String, here: Node3D) -> void:
	var cls := ""
	var s: Variant = n.get_script()
	while s != null and cls == "":
		cls = String((s as Script).get_global_name())
		s = (s as Script).get_base_script()
	if n.is_in_group(&"people") or n.is_in_group(&"horses") or cls == "HumanBody":
		part = "people and horses"
	elif n == ground or cls == "ValleyScatter":
		part = "the ground"
	elif cls in ["PropBatch", "KitProp", "LooseProp", "GlassProp", "OilLamp", "StaticBatch"]:
		part = "furnishings here" if part == "this building" or (n is Node3D and here and here.call(&"bounds_distance", (n as Node3D).global_position) < 1.0) else "furnishings elsewhere"
	elif n == here:
		part = "this building"
	elif part == "the rest" and (String(n.name).begins_with("Building_") or cls == "Homestead"):
		part = "other buildings"
	elif n.is_in_group(&"structures") and part == "the rest":
		part = "walks and yards"
	if cls == "PropBatch":
		# A cell's mesh is where it's drawn, not where its batch stands.
		for c: Node in n.get_children(true):
			if c is GeometryInstance3D:
				var mid := (c as Node3D).global_transform * (c as GeometryInstance3D).get_aabb().get_center()
				(sets["furnishings here" if here and here.call(&"bounds_distance", mid) < 3.0 else "furnishings elsewhere"] as Array).append(c)
		return
	if n is Light3D:
		(sets.lights as Array).append(n)
	elif n is GeometryInstance3D:
		(sets[part] as Array).append(n)
	for c in n.get_children(true):
		_sort(c, part, here)


## The parts as they stand: nodes shown, and how many materials and meshes they are.
func _what() -> String:
	var lines: PackedStringArray = []
	for part: String in sets:
		if part == "lights":
			continue
		var shown := 0
		var mats := {}
		for g: Variant in sets[part]:
			if is_instance_valid(g) and g.is_visible_in_tree():
				shown += 1
				mats[g.material_override] = true
		lines.append("%s %d drawn, %d materials" % [part, shown, mats.size()])
	var shaded := {}
	for l: Variant in sets.lights:
		if is_instance_valid(l) and l.is_visible_in_tree() and l.shadow_enabled and l.light_energy > 0.0:
			shaded[l.get_class()] = int(shaded.get(l.get_class(), 0)) + 1
	return "; ".join(lines) + "; shadowed lights on: %s" % [shaded]


func _nearest(eye: Vector3) -> Node3D:
	var best: Node3D = null
	for n in get_nodes_in_group(&"structures"):
		if String(n.name).begins_with("Building_") and (best == null or n.bounds_distance(eye) < best.bounds_distance(eye)):
			best = n
	return best


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _look_from(eye: Vector3, to: Vector3) -> void:
	var cam := player.get_viewport().get_camera_3d()
	var up: float = cam.global_position.y - player.global_position.y if cam else 1.7
	player.set_physics_process(false)  # (the eye stays put: a body stood at the Spike's back door is pushed out through it)
	player.global_position = eye - Vector3.UP * up
	player.velocity = Vector3.ZERO
	var d := to - eye
	player.rotation = Vector3(0.0, atan2(-d.x, -d.z), 0.0)
	player.input_enabled = true
	player.add_look(Vector2(0.0, rad_to_deg(atan2(d.y, Vector2(d.x, d.z).length())) - player.get_pitch_degrees()))
	player.input_enabled = false


## The Silver Spike on its lot, as perf_bench's rr_crowd builds it: valley.json keeps it off (`spec_waits`) for now.
func _spike() -> Node3D:
	var path := "res://config/buildings/railroad_saloon.json"
	var b: Node3D = load("res://src/structures/spec_building.gd").new()
	var sp: Dictionary = b.load_spec(path)
	b.set(&"spec_path", path)
	b.set(&"structure_id", &"valley_railroad_saloon")
	b.name = "Building_railroad_saloon"
	var at: Array = (sp.lot as Dictionary).at
	b.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(float(sp.lot.get("facing", 0.0)))), Vector3(float(at[0]), float(at[1]), float(at[2])))
	valley.add_child(b)
	await _frames(30)
	b.call(&"settle")
	if valley.get(&"wall_occluders"):
		# (untyped: a `-s` script is compiled before the autoloads Structure names are there)
		for st: Node in b.find_children("*", "", true, false) + [b]:
			if st.get_script() and st.has_signal(&"member_hurt"):
				valley.wall_occluders.add(st)
	if valley.get(&"room_shadows"):
		valley.room_shadows.add(b)
	await _frames(10)
	return b


## `n` townsfolk stood in the room (perf_bench's rr_crowd in small): at its use points, then on a grid.
func _fill(b: Node3D, n: int) -> void:
	var spec: Dictionary = b.get(&"spec")
	var w := float(spec.lot.width)
	var d := float(spec.lot.depth)
	var tops := [float(spec.levels.upper.top), float(spec.levels.ground.top)]
	var at: Array[Vector3] = []
	var x := 0.8
	while x < w - 0.6:
		var z := 1.0
		while z < d - 1.8:
			at.append(Vector3(x, tops[0 if at.size() % 4 < 3 else 1], z))
			z += 0.95
		x += 0.95
	var vt = load("res://tools/valley/valley_townsfolk.gd")
	var where = valley.get("folk").places if valley.get("folk") else null
	for i in mini(n, at.size()):
		var k := (i * 7) % at.size()
		vt.make(valley, i, b.to_global(at[k]), b.to_global(Vector3(w * 0.5, at[k].y + 1.5, d * 0.5)), true, where)
	await _frames(30)
