extends SceneTree
## Saloon B's light at night as numbers (#1768): every light in or by the building after RoomLight has
## settled (the lamps, RoomLight's bounces and openings), each zone's fill, the env's ambient and exposure,
## written as JSON for night_pools.py, which maps the light on the bar room's floor and at a face's height
## and gives the pools' contrast. Headless: no picture, so a round costs seconds, not a GPU job.
##
##   godot --headless -s res://experiments/building_lab/saloon_b/night_lights.gd -- --out=FILE [--hour=21.5] [--grade=remington]
##       [--dials=room.fill_gain=2,lamp.attenuation=2,...]  (as render_frame.gd's variants: room.* and look addresses)

var out := "build/saloon_b_night_lights.json"
var hour := 21.5
var grade := "remington"
var dials := {}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--hour="):
			hour = float(a.substr(7))
		elif a.begins_with("--grade="):
			grade = a.substr(8)
		elif a.begins_with("--dials="):
			for d in a.substr(8).split(",", false):
				var kv := d.split("=")
				dials[kv[0]] = float(kv[1])
	_run.call_deferred()


func _run() -> void:
	var settings = root.get_node(^"Settings")
	settings.autosave = false
	settings.set_world(&"valley")
	load("res://src/world/valley_region.gd").for_render("saloon", [Vector3(10.74, 2.6, 2.6)])
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	settings.set_period_grade(grade)
	var valley: Node3D = main.find_child("Valley", true, false)
	var building: Node3D = valley.get(&"buildings").get("saloon")
	var player = valley.get_node_or_null(^"Player")
	if player:
		player.input_enabled = false
		player.global_position = building.to_global(Vector3(10.74, 1.0, 2.6))
	var clock = valley.find_child("DayCycle", true, false)
	clock.set_physics_process(false)
	var cam := Camera3D.new()
	valley.add_child(cam)
	cam.current = true
	cam.global_position = building.to_global(Vector3(10.74, 2.6, 2.6))
	cam.look_at(building.to_global(Vector3(4.05, 2.6, 10.5)), Vector3.UP)
	for i in 30:
		await physics_frame
	var lp: Variant = load("res://src/debug/look_preset.gd")
	for k: String in dials:
		if k.begins_with("room."):
			load("res://config/room_light.tres").set(StringName(k.substr(5)), dials[k])
		elif not k.begins_with("lamp."):
			lp.set_value(self, k, dials[k])
	clock.set_time(hour)
	_lamp_dials(building)
	for k: String in dials:
		if not k.begins_with("room.") and not k.begins_with("lamp."):
			lp.set_value(self, k, dials[k])
	var rl := get_first_node_in_group(&"room_light")
	if rl:
		rl.call(&"redo")
	for i in 10:
		await process_frame
	await load("res://src/render/room_light.gd").settle(self)
	for i in 6:
		await process_frame
	var inv := building.global_transform.affine_inverse()
	var lights := []
	for l: Node in root.find_children("*", "Light3D", true, false):
		var light := l as Light3D
		if not light.is_visible_in_tree() or light.light_energy <= 0.0 or light is DirectionalLight3D:
			continue
		var p: Vector3 = inv * light.global_position
		if p.x < -3.0 or p.z < -3.0 or p.x > 16.0 or p.z > 30.0:
			continue
		var e := {"name": String(light.get_path()).get_file(), "parent": String(light.get_parent().name),
				"kind": light.get_class(), "pos": [p.x, p.y, p.z], "energy": light.light_energy,
				"colour": [light.light_color.r, light.light_color.g, light.light_color.b],
				"shadows": light.shadow_enabled, "indirect": light.light_indirect_energy}
		if light is OmniLight3D:
			e.range = (light as OmniLight3D).omni_range
			e.attenuation = (light as OmniLight3D).omni_attenuation
		elif light is SpotLight3D:
			var s := light as SpotLight3D
			e.range = s.spot_range
			e.attenuation = s.spot_attenuation
			e.angle = s.spot_angle
			e.angle_attenuation = s.spot_angle_attenuation
			var d: Vector3 = inv.basis * -light.global_basis.z
			e.dir = [d.x, d.y, d.z]
		lights.append(e)
	var zones := []
	for pr: Node in get_nodes_in_group(&"interior_ambient"):
		var probe := pr as ReflectionProbe
		var p: Vector3 = inv * probe.global_position
		if p.x < -3.0 or p.z < -3.0 or p.x > 16.0 or p.z > 30.0:
			continue
		zones.append({"name": String(probe.name), "pos": [p.x, p.y, p.z], "size": [probe.size.x, probe.size.y, probe.size.z],
				"energy": probe.ambient_color_energy, "colour": [probe.ambient_color.r, probe.ambient_color.g, probe.ambient_color.b],
				"mode": probe.ambient_mode, "night_meta": probe.get_meta(&"night_ambient", -1.0),
				"room_fill_night": probe.get_meta(&"room_fill_night", -1.0)})
	var env: Environment = (main.find_child("WorldEnvironment", true, false) as WorldEnvironment).environment
	var data := {"hour": hour, "grade": grade, "dials": dials, "lights": lights, "zones": zones,
			"env": {"ambient": env.ambient_light_energy, "ambient_colour": [env.ambient_light_color.r, env.ambient_light_color.g, env.ambient_light_color.b],
				"ambient_source": env.ambient_light_source, "sky_contribution": env.ambient_light_sky_contribution,
				"exposure": env.tonemap_exposure, "sdfgi": env.sdfgi_enabled, "ssil": env.ssil_enabled, "ssao": env.ssao_enabled,
				"tonemapper": env.tonemap_mode}}
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	FileAccess.open(out, FileAccess.WRITE).store_string(JSON.stringify(data, " "))
	print("night_lights: %d lights, %d zones -> %s" % [lights.size(), zones.size(), out])
	quit()


## `lamp.*` dials on the building's OilLamps: energy (x), range (x), attenuation (=), shadows (0/1).
func _lamp_dials(building: Node3D) -> void:
	for l: Node in building.find_children("*", "OilLamp", true, false):
		var lamp: Node = l  # (not typed: an -s script compiles OilLamp before the autoloads)
		if dials.has("lamp.energy"):
			lamp.energy *= dials["lamp.energy"]
		if dials.has("lamp.range"):
			lamp.light_range *= dials["lamp.range"]
		if dials.has("lamp.attenuation"):
			lamp.attenuation = dials["lamp.attenuation"]
