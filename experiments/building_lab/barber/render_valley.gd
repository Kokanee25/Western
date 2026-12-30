extends SceneTree
## The barber's in the game's own light (the building lab's step 5, #2049): the game's main scene in the
## valley (its real look, exposure and grade), the barber's built on lot 13 by ValleyWorld, drawn from the
## plan's views by our camera. The undertaker's render_valley.gd with his views. Untyped where it names game
## classes: -s scripts compile before autoloads.
##
##   xvfb-run -a godot --rendering-driver vulkan -s res://experiments/building_lab/barber/render_valley.gd -- \
##       --out=DIR [--views=front,shop] [--hour=H] [--size=1280x720] [--cpu] [--draws]
##
## --draws (#2060): each view's draws taken apart: the barber's meshes by what they are (batches, members'
## own, props, lamps) and with each part off in turn (his shadows, his dressing, his inside, him).
##
## ~10-15 min a view under lavapipe; never two runs at once.

## name -> [camera, look at (the building's space: x along the front from its EAST corner (west is +x),
## z back from the front, y over the walk's street edge's ground; the floor at 1.0, his room's at 4.661),
## fov, hour, inside]. Outside by the afternoon sun; inside each camera in a room's far corner, clear of
## the doors' leaves.
const VIEWS := {
	"front": [Vector3(1.0, 1.7, -15.0), Vector3(3.3, 3.6, 0.0), 58.0, 15.0, false],
	"street": [Vector3(-9.5, 1.8, -7.0), Vector3(2.5, 3.0, 3.0), 60.0, 15.0, false],
	"yard": [Vector3(-8.5, 1.8, 15.0), Vector3(1.5, 2.6, 6.0), 62.0, 15.0, false],
	"shop": [Vector3(0.5, 2.55, 6.0), Vector3(4.8, 1.3, 1.0), 72.0, 14.0, true],
	"shop_stair": [Vector3(5.5, 2.55, 0.5), Vector3(1.8, 1.6, 6.8), 72.0, 14.0, true],
	# (#2060: in the corners by the shop's wall the critic saw the bath chair's back and the coat on the pegs at
	# the lens, "a stair rail across the foreground": from the room's middle by the shop's wall now, the pegs
	# and their towel, the tub and the door in view)
	"bath_1": [Vector3(4.55, 2.25, 7.55), Vector3(4.2, 0.9, 9.8), 74.0, 14.0, true],
	"bath_2": [Vector3(1.5, 2.25, 7.65), Vector3(3.3, 1.0, 9.3), 74.0, 14.0, true],
	"heater": [Vector3(5.7, 2.3, 10.15), Vector3(1.0, 1.1, 11.9), 74.0, 14.0, true],
	"his_room": [Vector3(3.05, 6.25, 7.0), Vector3(3.05, 5.3, 0.4), 72.0, 14.0, true],
	# (#2132, the look audit) the shop and its stair by lamplight after sunset (its lamps burn 17-19; shut at 21.5).
	"shop_night": [Vector3(0.5, 2.55, 6.0), Vector3(4.8, 1.3, 1.0), 72.0, 18.75, true],
	"shop_stair_night": [Vector3(5.5, 2.55, 0.5), Vector3(1.8, 1.6, 6.8), 72.0, 18.75, true],
}

var out_dir := "build/barber_renders"
var only: PackedStringArray = []
## --hour=H: every view at that hour instead of its own (#1576: the sun through the windows at two times).
var hour := -1.0
var size := Vector2i(1280, 720)
var cpu := false
## --variants=NAME:dial=v,dial=v;NAME2:...: each view once a variant (the doctor's light_views.gd dials:
## day_fill, window_day, room.<RoomLightTuning dial>), saved as <view>_<NAME>.png: the light trials (#1035).
var variants: Array = []


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--hour="):
			hour = float(a.substr(7))
		elif a.begins_with("--views="):
			only = a.substr(8).split(",")
		elif a.begins_with("--size="):
			var p := a.substr(7).split("x")
			size = Vector2i(int(p[0]), int(p[1]))
		elif a.begins_with("--variants="):
			for part in a.substr(11).split(";"):
				var kv := part.split(":")
				var dials := {}
				for d in (kv[1] if kv.size() > 1 else "").split(",", false):
					var e := d.split("=")
					dials[e[0]] = e[1] if e[1].contains("|") else float(e[1])
				variants.append([kv[0], dials])
		elif a == "--cpu":
			cpu = true
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out_dir)
	var settings = root.get_node(^"Settings")
	settings.autosave = false
	settings.set_world(&"valley")
	# Only this building's part of the valley is built (#1615, ValleyRegion: its lot and the next door
	# by 30 m when every view is inside, 60 m else; `--region=all` for the whole valley).
	var cams := []
	for v: String in VIEWS:
		if only.is_empty() or only.has(v):
			cams.append(VIEWS[v][0])
	load("res://src/world/valley_region.gd").for_render("barber", cams)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var overlay := main.get_node_or_null(^"DebugOverlay") as CanvasLayer
	if overlay:
		overlay.visible = false
	var vp: SubViewport = main.get_node(^"GameViewport")
	vp.size = size
	_vp = vp
	var valley: Node3D = main.find_child("Valley", true, false)
	var player = valley.get_node_or_null(^"Player")
	if player:
		player.input_enabled = false
		for w in player.get(&"weapons"):
			w.visible = false
		player.global_position = Vector3(0, -50, 0)
	var building: Node3D = valley.get(&"buildings").get("barber")
	if building == null:
		push_error("no barber in the valley")
		quit(1)
		return
	# --hide-building: the same views without him (his own share of the render CPU, #2049).
	if "--hide-building" in OS.get_cmdline_user_args():
		building.visible = false
	var leaves: Array = []
	for m in building.get_members():
		if String(m.member_id).contains("/door_"):
			building.unbatch(m)
			leaves.append(m)
	# The valley's place names (its markers' labels) are a map's, not the picture's.
	for l in valley.find_children("*", "Label3D", true, false):
		l.visible = false
	var clock = valley.find_child("DayCycle", true, false)
	if clock:
		clock.set_physics_process(false)
	var cam := Camera3D.new()
	cam.name = "UndertakerCamera"
	cam.far = 900.0
	valley.add_child(cam)
	cam.current = true
	for i in 40:
		await physics_frame
	print("lamps in the building: %d" % building.find_children("*", "OilLamp", true, false).size())
	print(load("res://src/world/valley_region.gd").memory_line("loaded"))
	var vp_rid := vp.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp_rid, true)
	var cpu_lines: PackedStringArray = []
	if variants.is_empty():
		variants = [["", {}]]
	for var_: Array in variants:
		_apply(building, var_[1])
		for v: String in VIEWS:
			if not only.is_empty() and not only.has(v):
				continue
			var view: Array = VIEWS[v]
			for m in leaves:
				m.visible = not bool(view[4])
			if clock:
				clock.set_time(hour if hour >= 0.0 else float(view[3]))
			_set_look()
			_hide_notes(main)
			cam.global_position = building.to_global(view[0])
			cam.look_at(building.to_global(view[1]), Vector3.UP)
			cam.fov = float(view[2])
			# Lavapipe: wait out the clock's re-blend of the look after the jump (~5 s, CLAUDE.md).
			for i in 40:
				await process_frame
			await create_timer(5.0).timeout
			# The lamps' bounces cast (RoomLight: a few a tick, the valley's in one queue, #1615).
			await load("res://src/render/room_light.gd").settle(self)
			_apply_lights()
			for i in 8:
				await process_frame
			var draws := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			if cpu:
				var ms: Array[float] = []
				var gpu: Array[float] = []  # (#1576: the GPU's time too)
				for i in 30:
					await process_frame
					ms.append(RenderingServer.viewport_get_measured_render_time_cpu(vp_rid) + RenderingServer.get_frame_setup_time_cpu())
					gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp_rid))
				ms.sort()
				gpu.sort()
				var line := "%s%s: render CPU median %.2f ms here, %.2f at Sean's (x0.65); GPU %.2f ms; %d draws" % [v, "" if var_[0] == "" else " " + String(var_[0]), ms[15], ms[15] * 0.65, gpu[15], draws]
				print(line)
				cpu_lines.append(line)
			if "--shadow-ab" in OS.get_cmdline_user_args():
				await _shadow_ab(valley, vp, v)
			if "--shadow-ab-wood" in OS.get_cmdline_user_args():
				await _shadow_ab_wood(vp, v)
			if "--draws" in OS.get_cmdline_user_args():
				await _probe_draws(valley, building)
			if "--dump-light" in OS.get_cmdline_user_args():
				_dump_light(vp, cam)
			var path := "%s/%s%s.png" % [out_dir, v, "" if var_[0] == "" else "_" + String(var_[0])]
			vp.get_texture().get_image().save_png(path)
			print("saved %s (%d draws)" % [path, draws])
			print(load("res://src/world/valley_region.gd").memory_line(v))
	if cpu:
		FileAccess.open(out_dir + "/cpu.txt", FileAccess.WRITE).store_string("\n".join(cpu_lines) + "\n")
	quit()


## The notebook's cue and watch line (Day 1's "Town by noon" card) are the player's, not the picture's.
func _hide_notes(main: Node) -> void:
	var nb_script = load("res://src/player/notebook.gd")
	for n in main.find_children("*", "", true, false):
		if n.get_script() == nb_script and n.get(&"_layer") != null:
			n.get(&"_layer").visible = false


const LOOK_GROUPS := ["env", "real", "skylight", "sun", "grade", "finish", "view"]
var _look_dials := {}


var _look_before := {}  # each look address as it was before a variant first set it


func _set_look() -> void:
	var lp: Variant = load("res://src/debug/look_preset.gd")
	for k: String in _look_dials:
		if not _look_before.has(k):
			_look_before[k] = lp.get_value(self, k)
		if not lp.set_value(self, k, _look_dials[k]):
			push_error("look address not here: " + k)


func _apply(building: Node3D, dials: Dictionary) -> void:
	# (a variant's look dials back as they were; not LookPreset.reset: that also puts back what RealLook set
	# through it, the real look's AgX and SSIL, #1639's round 2)
	for k: String in _look_before:
		load("res://src/debug/look_preset.gd").set_value(self, k, _look_before[k])
	_look_dials.clear()
	_light_dials.clear()
	for e: Array in _wood_before:
		(e[0] as ShaderMaterial).set_shader_parameter(e[1], e[2])
	_wood_before.clear()
	_geo_before.reverse()
	for e: Array in _geo_before:
		(e[0] as Object).set(e[1], e[2])
	_geo_before.clear()
	var probe := building.get_node_or_null(^"InteriorAmbient") as ReflectionProbe
	for k: String in dials:
		if k == "day_fill":
			probe.set_meta(&"day_ambient", float(dials[k]))
		elif k == "window_day":
			building.set_meta(&"room_window_gain", float(dials[k]))
		elif k == "sun_dust":
			# (#1576: 0 full, 1 low, 2 off; SunShafts redoes itself on the change.)
			root.get_node(^"Settings").set_sun_dust([&"full", &"low", &"off"][int(dials[k])], false)
		elif k.begins_with("room."):
			# RoomLight's dials (#1611: `room.bounce_fill=0` the before; RoomLight can't be named here).
			load("res://config/room_light.tres").set(StringName(k.substr(5)), float(dials[k]))
		elif k.begins_with("wood."):
			# (#1707) a scan_wood uniform on every library material drawn (`wood.warp_gain=0`): the moire's suspects.
			var u := StringName(k.substr(5))
			for m: ShaderMaterial in _wood_mats(root):
				_wood_before.append([m, u, m.get_shader_parameter(u)])
				var dv := str(dials[k])
				if u == &"bisect":
					m.set_shader_parameter(u, int(float(dv)))
				else:
					m.set_shader_parameter(u, Vector2(float(dv.get_slice("|", 0)), float(dv.get_slice("|", 1))) if dv.contains("|") else float(dv))
			print("wood dial %s on %d materials" % [u, _wood_mats(root).size()])
		elif k in LIGHT_DIALS:
			_light_dials[k] = float(dials[k])
		elif k in ["debug_draw", "ceiling_own", "ceiling_widen", "ceiling_drop", "joists"]:
			_apply_geo(building, k, float(dials[k]))
		elif k.get_slice(".", 0) in LOOK_GROUPS:
			# (#1639) any look address (LookPreset's: env., real., skylight., sun., grade., finish.), set again
			# after each view's clock (LightLooks re-blends the day's dials on the hour's change).
			_look_dials[k] = dials[k]
		else:
			push_error("unknown dial " + k)
	_set_look()
	print("variant: %s" % [dials])
	var rl := root.get_tree().get_first_node_in_group(&"room_light")
	if rl:
		rl.call(&"redo")


var _wood_before: Array = []
var _geo_before: Array = []  # [object, property, value before] (#1725's moire suspects)
var _vp: SubViewport


func _keep(o: Object, prop: StringName, v: Variant) -> void:
	_geo_before.append([o, prop, o.get(prop)])
	o.set(prop, v)


## (#1725) The moire's geometric suspects, a variant's dials: `debug_draw=N` (the viewport's: 1 unshaded),
## `shadows=0` every light's shadows off, `ceiling_own=1` the ceiling's boards out of their instanced batch
## (each its own mesh, as before), `ceiling_widen=W` each ceiling board W m wider across (its joints shut),
## `ceiling_drop=D` the ceiling D m lower, `joists=0` the loft's joists hidden. Members taken out of their
## batch stay out (put `ceiling_own` in the variant before).
func _apply_geo(building: Node3D, k: String, v: float) -> void:
	if k == "debug_draw":
		_keep(_vp, &"debug_draw", int(v))
		return
	var n := 0
	for m in building.get_members():
		var id := String(m.member_id).trim_prefix(String(building.structure_id) + "/")
		if k.begins_with("ceiling") and id.begins_with("ceiling/"):
			building.unbatch(m)
			if k == "ceiling_widen":
				_keep(m, &"scale", Vector3((m.size.x + v) / m.size.x, 1.0, 1.0))
			elif k == "ceiling_drop":
				_keep(m, &"position", m.position - Vector3(0.0, v, 0.0))
			n += 1
		elif k == "joists" and id.begins_with("floor/") and id.contains("/joist") and not id.begins_with("floor/ground"):
			building.unbatch(m)
			_keep(m, &"visible", v > 0.5)
			n += 1
	print("geo %s=%s on %d members" % [k, v, n])


## (#1725) The lights' dials, set after each view's light has settled (RoomLight and RealLook set the shadows
## themselves as the clock moves): `shadows`, `spot_shadows`, `omni_shadows`, `sun_shadows` 0 off (every light's,
## the spots', the lamps' and bounces', the sun's); `spot_bias`, `spot_nbias` the spots' shadow bias and normal bias.
const LIGHT_DIALS := ["shadows", "spot_shadows", "omni_shadows", "sun_shadows", "spot_bias", "spot_nbias", "omni_bias", "omni_nbias",
		"atlas", "atlas_quad", "seal", "floor", "far_omni_shadows", "hide_sun", "hide_spots", "hide_other_omnis", "hide_probes"]
var _light_dials := {}


func _apply_lights() -> void:
	var counts := {}
	for k: String in _light_dials:
		var v: float = _light_dials[k]
		if k == "atlas":
			_keep(_vp, &"positional_shadow_atlas_size", int(v))
			continue
		if k == "atlas_quad":
			for q in 4:
				_keep(_vp, StringName("positional_shadow_atlas_quad_%d" % q), int(v))
			continue
		if k == "seal" or k == "floor":
			var bld: Node3D = root.find_child("Valley", true, false).get(&"buildings").get("barber")
			if k == "seal":
				_keep(bld.get_node(^"CellarSeal"), &"visible", v > 0.5)
			else:
				for m in bld.get_members():
					if String(m.member_id).contains("floor/ground/board"):
						bld.unbatch(m)
						_keep(m, &"visible", v > 0.5)
			continue
		if k.begins_with("hide_"):
			var bld3: Node3D = root.find_child("Valley", true, false).get(&"buildings").get("barber")
			var n3 := 0
			var cls: String = {"hide_sun": "DirectionalLight3D", "hide_spots": "SpotLight3D", "hide_other_omnis": "OmniLight3D", "hide_probes": "ReflectionProbe"}[k]
			for l: Node3D in root.find_children("*", cls, true, false):
				if k == "hide_other_omnis" and bld3.to_local(l.global_position).y < 1.0 and bld3.to_local(l.global_position).distance_to(Vector3(5, 0, 11)) < 8.0:
					continue
				_keep(l, &"visible", false)
				n3 += 1
			print("%s: %d hidden" % [k, n3])
			continue
		if k == "far_omni_shadows":
			# every omni's shadows off but the barber's cellar's (its lamps under the floor)
			var bld2: Node3D = root.find_child("Valley", true, false).get(&"buildings").get("barber")
			for l: Light3D in root.find_children("*", "OmniLight3D", true, false):
				if bld2.to_local(l.global_position).y > 1.0 or bld2.to_local(l.global_position).distance_to(Vector3(5, 0, 11)) > 8.0:
					_keep(l, &"shadow_enabled", false)
			for l: Light3D in root.find_children("*", "SpotLight3D", true, false):
				_keep(l, &"shadow_enabled", false)
			continue
		for l: Light3D in root.find_children("*", "Light3D", true, false):
			var hit := k == "shadows" or (k.begins_with("spot") and l is SpotLight3D) or (k.begins_with("omni") and l is OmniLight3D) \
					or (k == "sun_shadows" and l is DirectionalLight3D)
			if not hit:
				continue
			if k.ends_with("shadows"):
				_keep(l, &"shadow_enabled", v > 0.5)
			elif k.ends_with("_bias"):
				_keep(l, &"shadow_bias", v)
			elif k.ends_with("_nbias"):
				_keep(l, &"shadow_normal_bias", v)
			counts[k] = int(counts.get(k, 0)) + 1
	var seal := (root.find_child("Valley", true, false).get(&"buildings").get("barber") as Node3D).get_node_or_null(^"CellarSeal") as Node3D
	print("seal: %s %s" % [seal, [] if seal == null else seal.get_children().map(func(c: Node) -> String: return "%s L%d v%s" % [(c as MeshInstance3D).mesh.size, (c as VisualInstance3D).layers, (c as Node3D).is_visible_in_tree()])])
	print("atlas %d quads %d %d %d %d; shadowed positional lights %d" % [_vp.positional_shadow_atlas_size, _vp.positional_shadow_atlas_quad_0, _vp.positional_shadow_atlas_quad_1,
			_vp.positional_shadow_atlas_quad_2, _vp.positional_shadow_atlas_quad_3,
			root.find_children("*", "Light3D", true, false).filter(func(l: Light3D) -> bool: return not l is DirectionalLight3D and l.is_visible_in_tree() and l.shadow_enabled).size()])
	var lit := []
	for l: Light3D in root.find_children("*", "Light3D", true, false):
		if l is OmniLight3D and l.is_visible_in_tree() and l.shadow_enabled:
			lit.append("mask %d" % l.shadow_caster_mask)
		if l.visible and l.shadow_enabled:
			lit.append("%s %s bias %.3f nbias %.2f at %s mode %s range %.1f" % [l.get_class(), l.get_parent().name, l.shadow_bias, l.shadow_normal_bias,
					l.global_position, l.get(&"omni_shadow_mode"), float(l.get(&"omni_range") if l is OmniLight3D else 0.0)])
	print("lights: %s; casting: %s" % [counts, lit])


## Every scan_wood material drawn under `n` (overrides, surfaces, batches).
func _wood_mats(n: Node, out: Array = [], seen: Dictionary = {}) -> Array:
	var mats: Array = []
	if n.get(&"_lib_mats") is Dictionary:
		mats.append_array((n.get(&"_lib_mats") as Dictionary).values())
	if n is GeometryInstance3D:
		mats.append((n as GeometryInstance3D).material_override)
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		for i in (n as MeshInstance3D).mesh.get_surface_count():
			mats.append((n as MeshInstance3D).get_surface_override_material(i))
			mats.append((n as MeshInstance3D).mesh.surface_get_material(i))
	if n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh and (n as MultiMeshInstance3D).multimesh.mesh:
		var mm := (n as MultiMeshInstance3D).multimesh.mesh
		for i in mm.get_surface_count():
			mats.append(mm.surface_get_material(i))
	for m: Variant in mats:
		if m is ShaderMaterial and (m as ShaderMaterial).shader and (m as ShaderMaterial).shader.resource_path.ends_with("scan_wood.gdshader") \
				and not seen.has(m):
			seen[m] = true
			out.append(m)
	for c in n.get_children():
		_wood_mats(c, out, seen)
	return out


## The light as the picture's taken (`--dump-light`, #1615: the region's light against the whole valley's).
func _dump_light(vp: SubViewport, cam: Camera3D) -> void:
	var we := vp.find_child("WorldEnvironment", true, false) as WorldEnvironment
	var env := we.environment if we else null
	if env:
		print("LIGHT env exposure %.4f ambient %.4f sky %.3f fog %.5f vol %.5f vol_on %s ssao %s ssil %s glow %s" % [env.tonemap_exposure,
				env.ambient_light_energy, env.ambient_light_sky_contribution, env.fog_density, env.volumetric_fog_density,
				env.volumetric_fog_enabled, env.ssao_enabled, env.ssil_enabled, env.glow_enabled])
	var ca: CameraAttributes = cam.attributes if cam.attributes else (we.camera_attributes if we else null)
	if ca:
		print("LIGHT attributes exposure_multiplier %.4f" % ca.exposure_multiplier)
	var near := []
	for k in ["OmniLight3D", "SpotLight3D", "DirectionalLight3D", "ReflectionProbe", "FogVolume", "Decal"]:
		for n: Node3D in vp.find_children("*", k, true, false):
			var d := n.global_position.distance_to(cam.global_position)
			if not n.is_visible_in_tree() or (d > 25.0 and k != "DirectionalLight3D"):
				continue
			var e := ""
			if n is Light3D:
				e = "energy %.3f shadow %s colour %s" % [(n as Light3D).light_energy, (n as Light3D).shadow_enabled, (n as Light3D).light_color]
			elif n is ReflectionProbe:
				e = "ambient %.3f %s" % [(n as ReflectionProbe).ambient_color_energy, (n as ReflectionProbe).ambient_color]
			near.append("%s %s d %.1f %s" % [k, n.get_path(), d, e])
	near.sort()
	for l in near:
		print("LIGHT " + l)


## (#2060) Where the barber's draws go in this view: the frame's draws with each part of him changed in turn.
func _probe_draws(valley: Node3D, building: Node3D) -> void:
	var frame := func() -> int:
		for i in 4:
			await process_frame
		return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var base: int = await frame.call()
	var groups := {}
	var geos: Array = []
	for g in building.find_children("*", "GeometryInstance3D", true, false):
		if not (g as GeometryInstance3D).is_visible_in_tree():
			continue
		geos.append(g)
		var key := String(g.get_parent().name)
		if g is MeshInstance3D and (g as MeshInstance3D).mesh:
			key += " (%d surf)" % (g as MeshInstance3D).mesh.get_surface_count()
		groups[key] = int(groups.get(key, 0)) + 1
	var keys := groups.keys()
	keys.sort_custom(func(x, y) -> bool: return int(groups[x]) > int(groups[y]))
	print("draws %d; his visible geometry %d, by parent: %s" % [base, geos.size(), ", ".join(keys.slice(0, 14).map(func(k) -> String: return "%s x%d" % [k, groups[k]]))])
	var was := {}
	for g in geos:
		was[g] = (g as GeometryInstance3D).cast_shadow
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	print("  his shadows off: %d" % await frame.call())
	for g in geos:
		(g as GeometryInstance3D).cast_shadow = was[g]
	var furn: Node3D = building.get(&"_furnish")
	if furn:
		furn.visible = false
		print("  his furnishings hidden: %d" % await frame.call())
		furn.visible = true
	var batch := valley.find_child("PropBatch", true, false) as Node3D
	if batch:
		batch.visible = false
		print("  the street's prop batch hidden: %d" % await frame.call())
		batch.visible = true
	building.visible = false
	print("  him hidden: %d" % await frame.call())
	building.visible = true
	var sun: DirectionalLight3D = null
	for l in valley.find_children("*", "DirectionalLight3D", true, false):
		if (l as DirectionalLight3D).visible and (l as DirectionalLight3D).shadow_enabled:
			sun = l
	if sun:
		sun.shadow_enabled = false
		print("  the sun's shadows off: %d (%d splits)" % [await frame.call(), sun.directional_shadow_mode])
		sun.shadow_enabled = true
	# (#2105) what of his still casts on its own: each visible caster by its owner's kind (a kit prop's
	# own batches, a glass or loose prop's model, the dressing's StaticBatch, the building's own).
	var kinds := {}
	for g in geos:
		var gi := g as GeometryInstance3D
		if gi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			continue
		var n: Node = gi.get_parent()
		var kind := "building"
		while n != null and n != building:
			var cls: String = String(n.get_script().get_global_name()) if n.get_script() != null else ""
			if cls in ["KitProp", "GlassProp", "LooseProp", "StaticBatch"]:
				kind = cls
				break
			n = n.get_parent()
		var mat := gi.material_override
		var why := "shadow-only" if gi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY else (mat.get_class() if mat else "surface mats")
		if mat is ShaderMaterial and (mat as ShaderMaterial).shader:
			why = (mat as ShaderMaterial).shader.resource_path.get_file()
		var k := "%s: %s" % [kind, why]
		kinds[k] = int(kinds.get(k, 0)) + 1
	var ks := kinds.keys()
	ks.sort_custom(func(x, y) -> bool: return int(kinds[x]) > int(kinds[y]))
	print("  his casters by owner: %s" % ", ".join(ks.map(func(k) -> String: return "%s x%d" % [k, kinds[k]])))
	var pb := valley.find_child("PropBatch", true, false)
	if pb:
		print("  PropBatch: %d props, %d meshes" % [pb.call(&"prop_count"), pb.call(&"mesh_count")])


## --shadow-ab-wood (#2118): the buildings' instanced wood batches casting through their joined shadows
## (Structure.wood_shadows) against each casting its own, in one process as --shadow-ab, A B A B (joined,
## own, joined2, own2: the noise between two of a kind). Each its render CPU, draws and 4 frames saved as
## <view>_wood_<what>_<i>.png (grain, shimmer and TAA off) to average and diff. ~6.6 s a frame under
## lavapipe: ~5 min a state.
func _shadow_ab_wood(vp: SubViewport, v: String) -> void:
	var vp_rid := vp.get_viewport_rid()
	var lf: Variant = load("res://src/render/light_finish.gd")
	lf.set_dial(self, "grain", 0.0)
	lf.set_dial(self, "shimmer", 0.0)
	vp.use_taa = false
	var structures := root.get_tree().get_nodes_in_group(&"structures")
	var joined := Vector2i.ZERO
	for st in structures:
		joined += st.call(&"wood_shadow_count")
	print("ab wood: %d structures, %d joined shadows casting for %d batches" % [structures.size(), joined.x, joined.y])
	var state := func(what: String, on: bool) -> void:
		for st in structures:
			if is_instance_valid(st):
				st.call(&"join_wood_shadows", on)
		for i in 8:
			await process_frame
		var ms: Array[float] = []
		for i in 30:
			await process_frame
			ms.append(RenderingServer.viewport_get_measured_render_time_cpu(vp_rid) + RenderingServer.get_frame_setup_time_cpu())
		ms.sort()
		var draws := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		for i in 4:
			await process_frame
			vp.get_texture().get_image().save_png("%s/%s_wood_%s_%d.png" % [out_dir, v, what, i])
		print("ab wood %s %s: render CPU median %.2f ms here, %.2f at Sean's; %d draws" % [v, what, ms[15], ms[15] * 0.65, draws])
	await state.call("joined", true)
	await state.call("own", false)
	await state.call("joined2", true)
	await state.call("own2", false)
	for st in structures:
		if is_instance_valid(st):
			st.call(&"join_wood_shadows", true)  # (joined again for what follows)


## --shadow-ab (#2105): the joined shadows against the props' own, in one process (run to run the
## render CPU moves ~0.4 ms here), grain, shimmer and TAA off so frames hold still: as it is (twice:
## the noise between two), RoomLight's window spots casting from every layer again, the glass and
## loose props out of their cells with them (the step before: what's left joined is the old code's
## and the kit props' shadows), then every prop out (each drawing and casting its own: the shadows as
## they'd be with no batch). Each its render CPU and draws, and 6 frames saved as
## <view>_ab_<what>_<i>.png to average and diff.
func _shadow_ab(valley: Node3D, vp: SubViewport, v: String) -> void:
	var vp_rid := vp.get_viewport_rid()
	var lf: Variant = load("res://src/render/light_finish.gd")
	lf.set_dial(self, "grain", 0.0)
	lf.set_dial(self, "shimmer", 0.0)
	vp.use_taa = false
	var measure := func(what: String) -> void:
		for i in 12:
			await process_frame
		var ms: Array[float] = []
		for i in 30:
			await process_frame
			ms.append(RenderingServer.viewport_get_measured_render_time_cpu(vp_rid) + RenderingServer.get_frame_setup_time_cpu())
		ms.sort()
		var draws := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		for i in 6:
			await process_frame
			vp.get_texture().get_image().save_png("%s/%s_ab_%s_%d.png" % [out_dir, v, what, i])
		print("ab %s %s: render CPU median %.2f ms here, %.2f at Sean's; %d draws" % [v, what, ms[15], ms[15] * 0.65, draws])
	var spots := root.get_tree().get_nodes_in_group(&"room_light_opening")
	var masks := {}
	for s in spots:
		masks[s] = s.shadow_caster_mask
	await measure.call("joined")
	await measure.call("joined2")
	for s in spots:
		s.shadow_caster_mask = 0xFFFFFFFF
	await measure.call("spots_all")
	var pb := valley.find_child("PropBatch", true, false)
	var props: Array = (pb.get(&"_props") as Dictionary).keys() if pb else []
	var shadow_parts := 0
	for p in props:
		for part: Array in (pb.get(&"_props") as Dictionary)[p].parts:
			if int(part[4]) >= 0:
				shadow_parts += 1
	var glass := props.filter(func(p) -> bool: return is_instance_valid(p) and p.get(&"model") != null)
	print("ab: %d props joined, %d of them glass or loose, %d parts cast from a cell's shadow mesh" % [props.size(), glass.size(), shadow_parts])
	for p in glass:
		p.call(&"_leave_batch")
	await measure.call("before")
	for p in props:
		if is_instance_valid(p):
			p.call(&"_leave_batch")
	await measure.call("own")
	for s in spots:
		s.shadow_caster_mask = masks[s]
