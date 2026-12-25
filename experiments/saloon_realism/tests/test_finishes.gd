extends SceneTree
## Small Vulkan material proof. These dimensioned test pieces are deliberately
## independent of game startup and do not count as valley or gameplay verification.
const Finish := preload("res://experiments/saloon_realism/variant/finishes.gd")
const OAK := "res://assets/textures/scans/oak_veneer_01/"
var finish := Finish.new()
var stage := Node3D.new()
var targets: Array = []
var cam := Camera3D.new()
var dest := ""


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			dest = arg.trim_prefix("--out=")
	_test.call_deferred()


func _flat(c: Color, smooth := 0.64) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.roughness = smooth
	return mat


func _piece(mesh: Mesh, pos: Vector3, base: Material, after: Material = null, group := "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = base
	stage.add_child(mi)
	if after:
		targets.append([mi, after, group])
	return mi


func _turned(profile: Array, segments := 96) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in segments:
		for j in range(profile.size() - 1):
			var d: Vector2 = profile[j+1] - profile[j]
			for k in [0,1,2,2,1,3]:
				var a: float = TAU * (i + k % 2) / float(segments)
				var p: Vector2 = profile[j + (k >> 1)]
				st.set_normal(Vector3(d.y*cos(a), -d.x, d.y*sin(a)).normalized())
				st.set_uv(Vector2(a, p.y))
				st.add_vertex(Vector3(p.x*cos(a), p.y, p.x*sin(a)))
	return st.commit()


func _plank(seed_value: float) -> ArrayMesh:
	# Front of a board in scan_wood's local XYZ frame, then turn it face up.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for channel in 3:
		st.set_custom_format(channel, SurfaceTool.CUSTOM_RGBA_FLOAT)
	for k in [0,2,1,1,2,3]:
		var x := float(k % 2)
		var y := float(k >> 1) * 2.0 - 1.0
		st.set_normal(Vector3.BACK)
		st.set_custom(0, Color(seed_value, x, y, 0))
		st.set_custom(1, Color(4, 0.182, 0.03, 0))
		st.set_custom(2, Color(0, 0, 0, 0))
		st.set_uv(Vector2(x * 4, y * 0.091))
		st.add_vertex(Vector3(x * 4, y * 0.091, 0))
	return st.commit()


func _test() -> void:
	root.add_child(stage)
	var light := OmniLight3D.new()
	light.position = Vector3(-0.44,1.62,0.30)
	light.light_color = Color(1,0.78,0.53)
	light.light_energy = 1.25
	light.omni_range = 4.5
	light.shadow_enabled = true
	stage.add_child(light)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-32, 138, 0)
	rim.light_color = Color(0.74,0.84,1)
	rim.light_energy = 0.35
	rim.shadow_enabled = true
	stage.add_child(rim)
	cam.environment = Environment.new()
	cam.environment.background_mode = Environment.BG_COLOR
	cam.environment.background_color = Color("1b1817")
	cam.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	cam.environment.ambient_light_color = Color(1,0.85,0.68)
	cam.environment.ambient_light_energy = 0.23
	cam.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	root.msaa_3d = Viewport.MSAA_4X
	stage.add_child(cam)
	cam.position = Vector3(0.64,1.56,1.12)
	cam.look_at(Vector3(0,0.73,0.035))
	cam.fov = 36.0
	cam.current = true
	var wood := ShaderMaterial.new()
	wood.shader = load(Finish.WOOD)
	for key in ["albedo", "rough", "normal"]:
		wood.set_shader_parameter(key + "_a", load(OAK + key + ".jpg"))
	wood.set_shader_parameter("big_noise", load(OAK + "rough.jpg"))
	wood.set_shader_parameter("age", 0.39)
	wood.set_shader_parameter("tint_new", Color("b48669"))
	wood.set_shader_parameter("tint_mid", Color("ad8266"))
	var upgrade := finish.wood_finish(wood)
	assert(upgrade != wood and upgrade.get_shader_parameter("albedo_a") == wood.get_shader_parameter("albedo_a"))
	for i in range(-12,13):
		var plank := _piece(_plank(fposmod(0.56 + float(i)*0.621, 1.0)), Vector3(-2,0,i*0.184), wood, upgrade, "timber")
		plank.rotation.x = -PI * 0.5
	var stain := _flat(Color("492d20"))
	var oak := finish.joinery("card_table",false)
	_piece(_turned([Vector2(0.12,0.08),Vector2(0.07,0.2),Vector2(0.09,0.32),Vector2(0.06,0.45),Vector2(0.06,0.6),Vector2(0.1,0.71)]),Vector3.ZERO,stain,oak,"table")
	_piece(_turned([Vector2(0.001,0.71),Vector2(0.60,0.72),Vector2(0.60,0.766),Vector2(0.54,0.772),Vector2(0.54,0.76)]),Vector3.ZERO,stain,oak,"table")
	_piece(_turned([Vector2(0.542,0.761),Vector2(0.00001,0.761)]),Vector3.ZERO,_flat(Color("214935")),finish.joinery("card_table",true),"baize")
	var glass := ShaderMaterial.new()
	glass.shader = load(Finish.GLASS)
	glass.set_shader_parameter("tint", Color(0.35,0.56,0.38,0.48))
	var bottle := _turned([Vector2(0.001,0),Vector2(0.037,0),Vector2(0.041,0.007),Vector2(0.041,0.166),Vector2(0.039,0.18),Vector2(0.031,0.192),Vector2(0.017,0.208),Vector2(0.014,0.26),Vector2(0.018,0.265),Vector2(0.018,0.279),Vector2(0.012,0.279),Vector2(0.012,0.266)])
	_piece(bottle,Vector3(-0.29,0.762,-0.13),glass,finish.glass_finish(glass),"glass")
	var brass := _flat(Color("bf8c46"))
	brass.metallic = 0.78
	brass.resource_name = "pbr_bar_rails"
	var ring := _piece(_turned([Vector2(0.60,0.728),Vector2(0.602,0.730),Vector2(0.602,0.734),Vector2(0.60,0.736)]),Vector3.ZERO,brass)
	for j in 3:
		for i in [4,8,6][j]:
			var chip := CylinderMesh.new()
			chip.top_radius = 0.0195
			chip.bottom_radius = 0.0195
			chip.height = 0.0035
			_piece(chip,Vector3(0.13 + 0.045*j,0.7628+i*0.0036,0.11),_flat([Color("b64638"),Color("d9c9a9"),Color("325884")][j]))
	for step in ["base","timber","furniture","fittings","reset"]:
		if step == "reset":
			finish.restore()
			assert(ring.material_override == brass and finish.edits.is_empty() and finish.faults.is_empty())
		elif step == "fittings":
			finish._metal(ring)
			assert(ring.material_override != brass)
		for e: Array in targets:
			if step == {"timber":"timber","baize":"furniture","table":"furniture","glass":"fittings"}[e[2]]:
				finish._put(e[0],e[1],e[2])
		assert(finish.held())
		for i in 8:
			await process_frame
		if not dest.is_empty():
			DirAccess.make_dir_recursive_absolute(dest)
			if root.get_texture().get_image().save_png(dest.path_join(step + ".png")) != OK:
				quit(2)
				return
		print("BENCH ",step," ",finish.counts)
	print("BENCH PASS ", RenderingServer.get_video_adapter_name())
	quit()
