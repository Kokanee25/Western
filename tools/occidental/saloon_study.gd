extends RefCounted
## Build the town's saloon and side walk using the valley's own placement code.
## The world is only a factory here. It never enters the tree or starts missions.
static func build(vp: SubViewport, town) -> bool:
	var factory = load("res://src/world/valley_world.gd").new()
	factory.markers = load("res://src/world/valley_markers.gd").new()
	factory.markers.town = town
	factory.layout = load("res://src/world/valley_layout.gd").new()
	factory.layout.data = {"town": {"north": [town.layout.lot("saloon")]}}
	load("res://src/world/valley_region.gd").set_to(Vector2(14.0, -21.0), 1.0, "saloon lot")
	factory._make_buildings()
	var saloon = factory.buildings.get("saloon")
	factory.markers.free()
	if not saloon:
		factory.free()
		return false
	for part in factory.get_children():
		factory.remove_child(part)
		vp.add_child(part)
		part.process_mode = Node.PROCESS_MODE_DISABLED
	factory.free()
	# Daylight study. Keep the lamps off and omit interior reflection captures.
	saloon.get_node("Furnishings").visible = false
	for lamp in vp.get_tree().get_nodes_in_group(&"oil_lamps"):
		lamp.set_lit(false)
	for child in saloon.find_children("*", "Light3D", true, false):
		child.visible = false
	for child in saloon.find_children("*", "ReflectionProbe", true, false):
		child.visible = false
	print("Occidental ", saloon.member_count(), " members at ", saloon.position)
	return saloon.member_count() > 0


static func shoot(vp: SubViewport, cam: Camera3D, sun: DirectionalLight3D, out: String) -> int:
	var env := cam.environment
	var toward := sun.global_basis.z
	var sky := ShaderMaterial.new()
	sky.shader = load("res://src/world/sky.gdshader")
	sky.set_shader_parameter(&"sun_dir", toward)
	sky.set_shader_parameter(&"gold", 0.0)
	sky.set_shader_parameter(&"top_color", Color("3469a2"))
	sky.set_shader_parameter(&"horizon_color", Color("dde1dc"))
	sky.set_shader_parameter(&"cloud_cover", 0.435)
	sky.set_shader_parameter(&"cloud_scale", 1.1)
	sky.set_shader_parameter(&"cloud_band", Vector2(1.15, 0.95))
	var hills = load("res://src/render/far_land.gd")
	vp.add_child(hills.new())
	hills.set_haze(Vector3(0.63, 0.72, 0.84), 1.4)
	hills.set_light(toward, Vector3(2.5, 2.1, 1.7), Vector3(0.16, 0.29, 0.55), Vector3(0.65, 0.68, 0.71))
	env.sky = Sky.new()
	env.sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.sky.sky_material = sky
	env.background_mode = Environment.BG_SKY
	sun.shadow_caster_mask = load("res://src/bodies/layers.gd").ALL_BUT_WALLS
	sun.directional_shadow_max_distance = 48.0
	var light = load("res://src/art/occidental_light.gd").new()
	env.fog_density = 0.0
	env.fog_light_color = Color("dde1dc")
	for trial in [false, true]:
		if trial:
			env.ssao_light_affect = 0.2
			env.ssil_enabled = true
			env.fog_enabled = true
			env.tonemap_exposure = light.exposure(1.0)
			light.apply(env, sun, 1.0)
		for view in [
			["corner", Vector3(0.4, 1.75, 3.5), Vector3(12.2, 5.3, -12.4), 49.0],
			["entry", Vector3(5.85, 1.78, -3.05), Vector3(10.25, 1.78, -9.8), 55.0],
		]:
			cam.position = view[1]
			cam.look_at(view[2], Vector3.UP)
			cam.fov = view[3]
			print("Drawing ", view[0], " trial ", trial)
			for j in 2:
				vp.render_target_update_mode = SubViewport.UPDATE_ONCE
				await RenderingServer.frame_post_draw
				print("Frame ", j, " at ", Time.get_ticks_msec())
			var picture := vp.get_texture().get_image()
			picture.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
			var path := "%s/%s_%s.png" % [out, view[0], "trial" if trial else "control"]
			if picture.save_png(path) != OK:
				return 1
			print("Saved ", path)
	light.restore()
	return 0
