extends RefCounted
## Build the town's saloon and side walk using the valley's own placement code.
## The world is only a factory here. It never enters the tree or starts missions.
static func build(vp: SubViewport, town, neighbours := false) -> bool:
	var factory = load("res://src/world/valley_world.gd").new()
	factory.markers = load("res://src/world/valley_markers.gd").new()
	factory.markers.town = town
	factory.layout = load("res://src/world/valley_layout.gd").new()
	if neighbours:
		factory.layout = town.layout
	else:
		factory.layout.data = {"town": {"north": [town.layout.lot("saloon")]}}
		load("res://src/world/valley_region.gd").set_to(Vector2(14.0, -21.0), 1.0, "saloon lot")
	factory._make_buildings()
	var buildings: Dictionary = factory.buildings
	factory.markers.free()
	for part in factory.get_children():
		factory.remove_child(part)
		vp.add_child(part)
		part.process_mode = Node.PROCESS_MODE_DISABLED
	factory.free()
	for lamp in vp.get_tree().get_nodes_in_group(&"oil_lamps"):
		lamp.set_lit(false)
	for house in buildings.values():
		var interior := house.get_node_or_null("Furnishings") as Node3D
		if interior:
			interior.visible = false
		for child in house.find_children("*", "Light3D", true, false):
			child.visible = false
		for child in house.find_children("*", "ReflectionProbe", true, false):
			child.visible = false
		print(house.name, " ", house.member_count(), " members at ", house.position)
		if house.member_count() == 0:
			return false
	return buildings.has("hotel") and buildings.has("jail") if neighbours else buildings.has("saloon")


static func _street(vp: SubViewport) -> bool:
	var block = load("res://tools/occidental/street_study.gd").new()
	var town := vp.get_node("Town") as ValleyTown
	ValleyRegion.set_to(Vector2(26.0, -3.0), 45.0, "Main Street")
	# The first town already supplied the saloon walk. Build only the other
	# two walks, using their real lot dimensions and ground heights.
	var adjacent := ValleyTown.new()
	adjacent.name = "Neighbours"
	adjacent.layout = ValleyLayout.new({"town": {"north": [town.layout.lot("hotel")],
		"south": [town.layout.lot("jail")], "main_street": town.layout.town().main_street}})
	vp.add_child(adjacent)
	if not build(vp, adjacent, true):
		push_error("Missing neighbouring building")
		return false
	block.layout = town.layout
	block.town = town
	vp.add_child(block)
	block.process_mode = Node.PROCESS_MODE_DISABLED
	return block.complete()


static func shoot(vp: SubViewport, cam: Camera3D, sun: DirectionalLight3D, out: String,
		scatter: ValleyScatter, extension: Array, land: ValleyGround) -> int:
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
	var horizon = hills.new()
	vp.add_child(horizon)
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
	var grove := "--grove" in OS.get_cmdline_user_args()
	var street := "--street" in OS.get_cmdline_user_args()
	var road := "--road" in OS.get_cmdline_user_args()
	var landscape := "--landscape" in OS.get_cmdline_user_args()
	var frontage := "--frontage" in OS.get_cmdline_user_args()
	var threshold := "--threshold" in OS.get_cmdline_user_args()
	var patina := "--patina" in OS.get_cmdline_user_args()
	var foothills := "--foothills" in OS.get_cmdline_user_args()
	var shopfront := "--shopfront" in OS.get_cmdline_user_args()
	var detail := "--detail" in OS.get_cmdline_user_args()
	var skyline := "--horizon" in OS.get_cmdline_user_args()
	var relief := "--relief" in OS.get_cmdline_user_args()
	var surface := "--surface" in OS.get_cmdline_user_args()
	var canopy := "--canopy" in OS.get_cmdline_user_args()
	var east_block := "--block" in OS.get_cmdline_user_args()
	var motion := grove and "--wind-loop" in OS.get_cmdline_user_args()
	var plants
	for trial in [false, true]:
		# For the grove, switch the light on before the control and leave it on.
		if (grove and not trial) or (not grove and trial):
			env.ssao_light_affect = 0.2
			env.ssil_enabled = true
			env.fog_enabled = true
			env.tonemap_exposure = light.exposure(1.0)
			light.apply(env, sun, 1.0)
		# Round 4 adds the trees in its trial. Round 5 keeps them in both views.
		if grove and trial != street:
			plants = load("res://src/art/occidental_grove.gd").new()
			plants.plant(vp, vp.get_node("Building_saloon"))
			plants.freeze(0.5)
		if motion and not trial:
			continue
		# Round 6 keeps the Round 5 street in both views.
		if street and trial != road and not _street(vp):
			light.restore()
			return 1
		if road and trial != landscape:
			scatter.art.material.set_shader_parameter(&"occidental_road", true)
			var gravel := Node3D.new()
			vp.add_child(gravel)
			for s in scatter._species:
				if s.d.name == "pebbles":
					var bounds := preload("res://src/art/occidental_verge.gd").ROAD
					scatter.add_road_gravel(gravel, s, Vector3.ZERO, bounds, PackedVector3Array())
		if landscape and trial != frontage:
			horizon.ring_instance.mesh = horizon.ring_mesh(scatter.terrain, true)
			horizon.ring_instance.set_instance_shader_parameter(&"occidental_landscape", true)
			scatter.art.material.set_shader_parameter(&"occidental_landscape", true)
			scatter.occidental_landscape = true
			_grow_east(scatter)
		if frontage and trial:
			# Switch the same local materials and lighting used by play.
			# RealSky normally supplies these input values on each tick.
			light.restore()
			light.frontage = true
			sun.light_color = Color("fff0d6")
			env.ambient_light_energy = 0.52
			env.fog_density = 0.0
			env.fog_light_color = Color("dde1dc")
			light.apply(env, sun, 1.0)
			var saloon := vp.get_node("Building_saloon")
			vp.get_node("OccidentalGrove").free()
			plants.frontage = true
			plants.plant(vp, saloon)
			plants.freeze(0.5)
			var interior := saloon.get_node_or_null("Furnishings") as Node3D
			if interior:
				interior.visible = true
			for child in saloon.find_children("*", "ReflectionProbe", true, false):
				child.visible = true
		if motion:
			var result := await _loop(vp, cam, plants, out, street)
			light.restore()
			return result
		var views := [
			["corner", Vector3(0.4, 1.75, 3.5), Vector3(12.2, 5.3, -12.4), 49.0],
			["entry", Vector3(5.85, 1.78, -3.05), Vector3(10.25, 1.78, -9.8), 55.0],
		]
		if street:
			views.append(["main", Vector3(3.0, 1.85, -0.6), Vector3(28, 3.45, -2.1), 54.0])
			views.append(["yard", Vector3(15.8, 1.72, -1.9), Vector3(21.3, 1.4, -9.4), 51.0])
		if road:
			views.append(["track", Vector3(7.9, 1.02, -1.8), Vector3(10.0, 0.04, -2.52), 55.0])
		if landscape:
			var eye := Vector3(141.0, scatter.terrain.height(141, -2.8) + 1.68, -2.8)
			var east := ["east", eye, eye + Vector3(20, -1.5, 2.0), 52.0]
			views = [east, views[2], views[0], views[3]]
		if frontage:
			views = [
				["front", Vector3(3.8, 1.73, 0.8), Vector3(10.6, 2.35, -10.4), 43.0],
				["entry", Vector3(5.85, 1.78, -3.05), Vector3(10.25, 1.78, -9.8), 55.0],
				["side", Vector3(1.16, 1.82, -8.1), Vector3(7.6, 2.45, -15.6), 51.0],
			]
		if threshold:
			if not trial:
				continue
			views.append(["rail", Vector3(8.92, 1.46, -3.74), Vector3(12.75, 1.19, -5.58), 42.0])
			var before := views.slice(3) if "--reuse-frontage" in OS.get_cmdline_user_args() else views
			if not patina and not await _views(vp, cam, before, extension, out, false):
				return 1
			var block := vp.get_node("MainStreetDressing") as ValleyStreetDressing
			preload("res://src/art/occidental_threshold.gd").new().dress(
					vp.get_node("Building_saloon"), block, vp.get_node("OccidentalGrove"))
			if not block.skipped.is_empty():
				push_error(str(block.skipped))
				return 1
			await vp.get_tree().process_frame
			if patina:
				if not east_block and not await _views(vp, cam, views, extension, out, false):
					return 1
				preload("res://src/art/occidental_patina.gd").dress(vp.get_node("Building_saloon"), block)
				scatter.art.material.set_shader_parameter(&"occidental_patina", true)
				await vp.get_tree().process_frame
			if east_block:
				views = [
					["main", Vector3(3.0, 1.85, -0.6), Vector3(28, 3.45, -2.1), 54.0],
					["yard", Vector3(15.8, 1.72, -1.9), Vector3(21.3, 1.4, -9.4), 51.0],
					["saloon", Vector3(21.8, 1.85, 4.9), Vector3(12.7, 3.7, -9.6), 46.0],
					views[0],
				]
				if not canopy and not await _views(vp, cam, views, extension, out, false):
					return 1
				preload("res://src/art/occidental_block.gd").dress(vp.get_node("Building_saloon"), block,
						vp.get_node("OccidentalGrove"))
				if not block.skipped.is_empty():
					push_error(str(block.skipped))
					return 1
				var density := env.fog_density
				var colour := env.fog_light_color
				light.street_haze(env, 1.0)
				await vp.get_tree().process_frame
				if canopy:
					if not surface and not await _views(vp, cam, views, extension, out, false):
						return 1
					preload("res://src/art/occidental_canopy.gd").dress(vp.get_node("OccidentalGrove"), block)
					if not block.skipped.is_empty():
						push_error(str(block.skipped))
						return 1
					env.fog_density = density
					env.fog_light_color = colour
					light.canopy_light(env, sun, 1.0)
					await vp.get_tree().process_frame
					if surface:
						views.append(["steps", Vector3(7.74, 1.37, -4.10), Vector3(8.95, 0.54, -6.65), 49.0])
						views.append(["gallery", Vector3(10.3, 2.63, -8.05), Vector3(13.2, 2.38, -10.22), 46.0])
						if relief:
							views.append(["rut", Vector3(7.1, 0.32, -2.75), Vector3(12.4, 0.60, -5.35), 50.0])
						if not shopfront:
							await _warm_porch(vp, cam, views[3], 18 if skyline else 10)
						if not relief and not await _views(vp, cam, views, extension, out, false):
							return 1
						preload("res://src/art/occidental_surface.gd").dress(vp.get_node("Building_saloon"), block)
						scatter.art.material.set_shader_parameter(&"occidental_surface", true)
						light.surface_fill(env, 1.0)
						await vp.get_tree().process_frame
						if relief:
							if not skyline and not await _views(vp, cam, views, extension, out, false):
								return 1
							preload("res://src/art/occidental_surface.gd").relief(vp.get_node("Building_saloon"),
									block, vp.get_node("OccidentalGrove"))
							preload("res://src/art/occidental_relief.gd").enable(scatter.art.material)
							for patch in land._blocks.values():
								patch.mi.mesh = land._block_mesh(patch)
							await vp.get_tree().process_frame
							if skyline:
								if not detail and not await _views(vp, cam, views, extension, out, false):
									return 1
								plants.foothills = foothills
								preload("res://src/art/occidental_crowns.gd").dress(vp.get_node("OccidentalGrove"), plants)
								horizon.ring_instance.mesh = horizon.ring_mesh(scatter.terrain, true, true)
								horizon.horizon_air()
								light.street_depth(env, sun, 1.0)
								await vp.get_tree().process_frame
			if detail:
				if not shopfront and not await _views(vp, cam, views, extension, out, false):
					return 1
				_detail(vp, env, sun)
				if shopfront:
					preload("res://src/art/occidental_shopfront.gd").new().dress(vp.get_node("Building_saloon"), block)
					if foothills:
						preload("res://src/art/occidental_foothills.gd").new().plant(vp.get_node("OccidentalGrove"))
						light.raking_light(env, sun, 1.0)
						if light.afternoon:
							light.road_fill(sun, 1.0)
					# Only the new views. Keep the original viewport resolution.
					views = _shopfront_views(views)
				await _warm_porch(vp, cam, views[0] if shopfront else views[3], 18)
		if foothills and "--main-street" in OS.get_cmdline_user_args():
			# Keep the established street camera, then look across the road
			# at the storefront from the same eye height as the entry study.
			views = [views[5], ["across", Vector3(8.4, 1.78, 1.8), Vector3(13.6, 2.16, -9.7), 42.0]]
		if not await _views(vp, cam, views, extension, out, trial, 1 if shopfront else 2, shopfront):
			return 1
		if threshold and not patina:
			# Re-use the entry camera, keeping every prop and the sun fixed.
			if DirAccess.copy_absolute(out + "/entry_trial.png", out + "/bounce_control.png") != OK:
				return 1
			light.restore()
			light.bounce = true
			sun.light_energy = 2.5
			env.ambient_light_energy = 0.52
			light.apply(env, sun, 1.0)
			var entry: Array = views[1].duplicate()
			entry[0] = "bounce"
			if not await _views(vp, cam, [entry], extension, out, true, 6):
				return 1
	light.restore()
	return 0


## Front and gallery first. The new cameras look down at the tools and
## squarely at the bills. The remaining views retain the earlier framing.
static func _shopfront_views(views: Array) -> Array:
	var bench := ["bench", Vector3(13.74, 2.32, -8.14), Vector3(14.97, 1.73, -10.0), 48.0]
	var bills := ["bills", Vector3(12.72, 2.66, -7.97), Vector3(12.72, 2.79, -10.08), 60.0]
	return [views[3], views[5], bills, bench, views[2], views[0], views[1]]


static func _detail(vp: SubViewport, env: Environment, sun: DirectionalLight3D) -> void:
	const Light := preload("res://src/art/occidental_light.gd")
	preload("res://src/art/occidental_surface.gd").detail(vp.get_node("Building_saloon"),
			vp.get_node("OccidentalGrove"))
	Light.daylight(env, sun, 1.0)
	for key in Light.AA_DETAIL:
		vp.set(key, Light.AA_DETAIL[key])
	vp.anisotropic_filtering_level = Viewport.ANISOTROPY_16X


## Give the porch and interior reflection probes time to finish their
## cubemaps before either set of shots. Capturing mid-update can leave
## parts of the shaded wood black. Only the camera buffer shrinks here.
static func _warm_porch(vp: SubViewport, cam: Camera3D, view: Array, frames: int) -> void:
	var size := vp.size
	vp.size = Vector2i(320, 180)
	cam.position = view[1]
	cam.look_at(view[2], Vector3.UP)
	cam.fov = view[3]
	print("Warming porch probes for ", frames, " frames")
	for i in frames:
		print("Probe frame ", i + 1, " of ", frames)
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
	vp.size = size


static func _views(vp: SubViewport, cam: Camera3D, views: Array, extension: Array,
		out: String, trial: bool, frames := 2, native_size := false) -> bool:
	for view in views:
		for ground: MeshInstance3D in extension:
			ground.visible = view[0] == "east"
		cam.position = view[1]
		cam.look_at(view[2], Vector3.UP)
		cam.fov = view[3]
		print("Drawing ", view[0], " trial ", trial)
		for j in frames:
			vp.render_target_update_mode = SubViewport.UPDATE_ONCE
			await RenderingServer.frame_post_draw
			print("Frame ", j, " at ", Time.get_ticks_msec())
		var picture := vp.get_texture().get_image()
		if native_size:
			if picture.get_size() != Vector2i(1920, 1080):
				push_error("Expected a native 1080p frame")
				return false
		else:
			picture.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
		var path := "%s/%s_%s.png" % [out, view[0], "trial" if trial else "control"]
		if picture.save_png(path) != OK:
			return false
		print("Saved ", path)
	return true


## Build only the study's visible cells. In play these stream with ValleyScatter.
static func _grow_east(scatter: ValleyScatter) -> void:
	const Scrub := preload("res://src/art/occidental_landscape.gd")
	for s: ValleyScatter.Species in scatter._species:
		if not Scrub.PLANTS.has(s.d.name):
			continue
		var side := float(s.d.cell)
		var start := Vector2i((Scrub.EDGE.position / side).floor())
		var end := Vector2i((Scrub.EDGE.end / side).ceil())
		for x in range(start.x, end.x):
			for z in range(start.y, end.y):
				var key := Vector3i(s.index, x, z)
				if scatter._dist(key, Vector3(141, 0, -2.8)) <= s.d.range + side * 0.71:
					scatter._make(key)
	print("East Road scatter ", scatter.placed)


## Four seconds at 10 fps. Hold the camera and daylight fixed. The street
## excerpt also advances the horses and the reins tied to their bits.
static func _loop(vp: SubViewport, cam: Camera3D, plants, out: String, street: bool) -> int:
	vp.size = Vector2i(720, 450)
	cam.position = Vector3(-1.5, 1.75, -1.7)
	cam.look_at(Vector3(7.7, 4.65, -13.6), Vector3.UP)
	cam.fov = 49.0
	var horses: Array[Horse] = []
	if street:
		cam.position = Vector3(8.05, 1.62, -7.25)
		cam.look_at(Vector3(12.6, 1.30, -5.45), Vector3.UP)
		horses = (vp.get_node("MainStreetDressing") as ValleyStreetDressing).horses
	for frame in range(-1, 40):
		if frame > 0:
			for horse in horses:
				horse._process(0.1)
		plants.freeze(maxi(0, frame) * 0.1)
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		if frame < 0:
			continue
		var name := "rail" if street else "wind"
		if vp.get_texture().get_image().save_png("%s/%s_%02d.png" % [out, name, frame]) != OK:
			return 1
		print(name, " ", frame)
	return 0
