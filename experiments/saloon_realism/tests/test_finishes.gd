extends SceneTree
## Small Vulkan material proof. These dimensioned test pieces are deliberately
## independent of game startup and do not count as valley or gameplay verification.
const Finish := preload("res://experiments/saloon_realism/variant/finishes.gd")
const Deal := preload("res://experiments/saloon_realism/variant/deal.gd")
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


func _plank(seed_value: float, width := 0.182, role := 0.0) -> ArrayMesh:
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
		st.set_custom(1, Color(4, width, 0.03, 0))
		st.set_custom(2, Color(0, 0, 0, role))
		st.set_uv(Vector2(x * 4, y * width * 0.5))
		st.add_vertex(Vector3(x * 4, y * width * 0.5, 0))
	return st.commit()


func _study_prop(parent: Node3D, kit: String, at: Vector3, yaw: float, version := 0) -> void:
	# Draw Western's own meshes and texture sets without bringing up the valley.
	var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/props/kit/" + kit + ".json"))
	var model: String = str(spec.get("model","")).trim_prefix("glb:")
	var names := {}
	if spec.has("members"):
		var member: Dictionary = spec.members[0]
		model = member.draw.model
		names[member.draw.part] = member.look
		for layer: Dictionary in member.get("dress",[]):
			names[layer.draw.part] = layer.look
		# Model parts are authored about the prop's foot. The game's draw_mesh
		# cancels the member offset, so do not add the collision box centre here.
	else:
		for key: String in spec.looks:
			names[key % version if key.contains("%d") else key] = spec.looks[key]
	var path := "res://assets/props/models/"
	var obj := (load(path + model + ".glb") as PackedScene).instantiate() as Node3D
	parent.add_child(obj)
	obj.position = at
	obj.rotation.y = deg_to_rad(yaw)
	var found := 0
	var bottom := INF
	for node: MeshInstance3D in obj.find_children("*","MeshInstance3D",true,false):
		if not names.has(String(node.name)):
			node.visible = false
			continue
		found += 1
		var bounds := node.global_transform * node.get_aabb()
		bottom = minf(bottom, bounds.position.y)
		var look: String = names[String(node.name)]
		if look.begins_with("glass:"):
			var glass := ShaderMaterial.new()
			glass.shader = load(Finish.GLASS)
			glass.set_shader_parameter("tint",Color(0.42,0.20,0.05,0.78) if look == "glass:amber" else Color(0.62,0.66,0.64,0.12))
			node.material_override = glass
			if parent == stage:
				targets.append([node,finish.glass_finish(glass),"glass"])
			else:
				node.material_override = finish.glass_finish(glass)
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			var base := path + look.trim_prefix("pbr:")
			var mat := StandardMaterial3D.new()
			mat.albedo_texture = load(base + "_albedo.png")
			mat.roughness_texture = load(base + "_orm.png")
			mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
			mat.metallic_texture = mat.roughness_texture
			mat.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
			mat.metallic = 1.0
			node.material_override = mat
	assert(found == names.size())
	assert(absf(bottom-at.y) < 0.001, "Unsupported " + kit)


func _chairs() -> void:
	var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/props/kit/chair.json"))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for member: Dictionary in spec.members:
		var box := BoxMesh.new()
		box.size = Vector3(member.size[0], member.size[1], member.size[2])
		var start := Vector3(member.at[0], member.at[1], member.at[2])
		var repeat: Dictionary = member.get("repeat", {"step":[0,0,0],"count":1})
		for i in int(repeat.count):
			var xform := Transform3D(Basis.IDENTITY,start + Vector3.RIGHT * float(repeat.step[0]) * i)
			st.append_from(box,0,xform)
	var chair := st.commit()
	for i in 4:
		var a := deg_to_rad(15.0 + 90.0*i)
		var off := Vector3(sin(a),0,cos(a)) * 0.85
		var seat := _piece(chair,off,_flat(Color("775037")),finish.joinery("chair",false),"table")
		seat.rotation.y = atan2(-off.x,-off.z)


func _bar(wood: ShaderMaterial) -> void:
	# Local origin at the top's centre line. X follows saloon Z, Z points
	# toward the work side. Preserve the bottle and ledger positions.
	var counter := wood.duplicate() as ShaderMaterial
	counter.set_shader_parameter("furniture",1.0)
	counter.set_shader_parameter("varnish",0.85)
	var top := _piece(_plank(0.23,0.84,1.0),Vector3(-2,1.095,0),counter,finish.wood_finish(counter),"timber")
	top.rotation.x = -PI*0.5
	var slab := BoxMesh.new()
	slab.size = Vector3(4,0.065,0.84)
	_piece(slab,Vector3(0,1.062,0),_flat(Color("472815")))
	var wall := BoxMesh.new()
	wall.size = Vector3(4,1,0.68)
	_piece(wall,Vector3(0,0.52,0),_flat(Color("462a1a")))
	for i in range(-29,23):
		var board := _piece(_plank(fposmod(i*0.113,1.0)),Vector3(i*0.184,0,-1.7),wood,finish.wood_finish(wood),"timber")
		board.rotation.z = PI*0.5
	for d in [8.2,9.4]:
		_study_prop(stage,"shot_glass",Vector3(d-9,1.095,-0.17),0)
	_study_prop(stage,"liquor_quart",Vector3(-0.2,1.095,-0.07),90)
	var at := Vector3(0.65,1.095,0.03)
	var metal := _flat(Color("976431"),0.5)
	metal.metallic = 0.72
	metal.resource_name = "pbr_bar_rails"
	var body := _piece(_turned([Vector2(0.072,0),Vector2(0.076,0.012),Vector2(0.07,0.03),Vector2(0.05,0.045),Vector2(0.042,0.06),Vector2(0.058,0.08),Vector2(0.062,0.1),Vector2(0.04,0.122),Vector2(0.026,0.13),Vector2(0.034,0.145),Vector2(0.03,0.155)]),at,metal)
	var chimney := ShaderMaterial.new()
	chimney.shader = load(Finish.CHIMNEY)
	chimney.set_shader_parameter("glow",1.0)
	var shade := _piece(_turned([Vector2(0.03,0.155),Vector2(0.044,0.18),Vector2(0.05,0.21),Vector2(0.046,0.245),Vector2(0.032,0.285),Vector2(0.023,0.32),Vector2(0.022,0.38)]),at,chimney)
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var flame := OmniLight3D.new()
	flame.position = at + Vector3.UP * 0.22
	flame.light_color = Color(1.0,0.65,0.34)
	flame.light_energy = 0.34
	flame.omni_attenuation = 1.35
	flame.omni_range = 4.5
	flame.shadow_enabled = true
	stage.add_child(flame)
	cam.position = Vector3(0.65,1.79,1.27)
	cam.look_at(Vector3(-0.04,1.22,0))
	cam.fov = 38
	var tray := Node3D.new()
	stage.add_child(tray)
	for step in ["base","timber","fittings","dressed","reset"]:
		if step == "timber":
			for e: Array in targets:
				if e[2] == "timber":
					finish._put(e[0],e[1],e[2])
		elif step == "fittings":
			for e: Array in targets:
				if e[2] == "glass":
					finish._put(e[0],e[1],e[2])
			finish._metal(body)
			finish._metal(shade)
		elif step == "dressed":
			for entry: Dictionary in Deal.entries():
				if entry.at[0] < 3 and entry.at[2] > 7:
					_study_prop(tray,entry.kit,Vector3(entry.at[2]-9,1.095,2.53-entry.at[0]),entry.facing+90,entry.get("variant",0))
		elif step == "reset":
			tray.free()
			finish.restore()
		assert(finish.held())
		await _save("bar-" + step)


func _save(step: String) -> void:
	for i in 12:
		await process_frame
	if not dest.is_empty():
		DirAccess.make_dir_recursive_absolute(dest)
		if root.get_texture().get_image().save_png(dest.path_join(step + ".png")) != OK:
			quit(2)
			return
	print("BENCH ",step," ",finish.counts)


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
	cam.environment.ssao_enabled = true
	cam.environment.ssao_radius = 0.16
	cam.environment.ssao_intensity = 3.0
	cam.environment.ssao_light_affect = 0.56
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
	wood.set_shader_parameter("tint_new", Color("aaa59a"))
	wood.set_shader_parameter("tint_mid", Color("8a8176"))
	wood.set_shader_parameter("grain_v_a", true)
	var upgrade := finish.wood_finish(wood)
	assert(upgrade != wood and upgrade.get_shader_parameter("albedo_a") == wood.get_shader_parameter("albedo_a"))
	for i in range(-12,13):
		var plank := _piece(_plank(fposmod(0.56 + float(i)*0.621, 1.0)), Vector3(-2,0,i*0.184), wood, upgrade, "timber")
		plank.rotation.x = -PI * 0.5
	if "--service" in OS.get_cmdline_user_args():
		light.light_energy = 0.38
		rim.light_energy = 0.16
		await _bar(wood)
		print("BENCH PASS ", RenderingServer.get_video_adapter_name())
		quit()
		return
	_chairs()
	for i in range(-19,20):
		var board := _piece(_plank(fposmod(i*0.113,1.0)),Vector3(i*0.184,0,-1.85),wood,upgrade,"timber")
		board.rotation.z = PI*0.5
	for i in range(-11,12):
		var panel := _piece(_plank(fposmod(i*0.37,1.0)),Vector3(-1.86,0,i*0.184),wood,upgrade,"timber")
		panel.basis = Basis(Vector3.UP,PI*0.5) * Basis(Vector3.BACK,PI*0.5)
	var stain := _flat(Color("492d20"))
	var oak := finish.joinery("card_table",false)
	_piece(_turned([Vector2(0.12,0.08),Vector2(0.07,0.2),Vector2(0.09,0.32),Vector2(0.06,0.45),Vector2(0.06,0.6),Vector2(0.1,0.71)]),Vector3.ZERO,stain,oak,"table")
	_piece(_turned([Vector2(0.001,0.71),Vector2(0.60,0.72),Vector2(0.60,0.766),Vector2(0.54,0.772),Vector2(0.54,0.76)]),Vector3.ZERO,stain,oak,"table")
	_piece(_turned([Vector2(0.542,0.761),Vector2(0.00001,0.761)]),Vector3.ZERO,_flat(Color("214935")),finish.joinery("card_table",true),"baize")
	# Keep one bottle in every local state as a glass witness. The valley
	# places this bottle with the other additions at the dressing step.
	var beer: Dictionary = Deal.entries()[0]
	_study_prop(stage,beer.kit,Vector3(beer.at[0]-9.1,0.761,beer.at[2]-10.55),beer.facing,beer.variant)
	var brass := _flat(Color("bf8c46"))
	brass.metallic = 0.78
	brass.resource_name = "pbr_bar_rails"
	var ring := _piece(_turned([Vector2(0.60,0.728),Vector2(0.602,0.730),Vector2(0.602,0.734),Vector2(0.60,0.736)]),Vector3.ZERO,brass)
	_study_prop(stage, "card_deck",Vector3(-0.12,0.761,-0.10),55)
	_study_prop(stage, "chip_stacks",Vector3(0.18,0.761,0.14),10)
	var tray := Node3D.new()
	stage.add_child(tray)
	for step in ["base","timber","furniture","fittings","dressed","reset"]:
		if step == "reset":
			tray.free()
			finish.restore()
			assert(ring.material_override == brass and finish.edits.is_empty() and finish.faults.is_empty())
		elif step == "fittings":
			finish._metal(ring)
			assert(ring.material_override != brass)
		elif step == "dressed":
			var count := Deal.loose_hand(tray, Vector3.UP * 0.761)
			assert(count == 26)
			for entry: Dictionary in Deal.entries():
				if entry.at[0] > 8.0 and entry.id != beer.id:
					_study_prop(tray, entry.kit,Vector3(entry.at[0]-9.1,0.761,entry.at[2]-10.55),entry.facing,entry.get("variant",0))
		for e: Array in targets:
			if step == {"timber":"timber","baize":"furniture","table":"furniture","glass":"fittings"}[e[2]]:
				finish._put(e[0],e[1],e[2])
		assert(finish.held())
		await _save(step)
	print("BENCH PASS ", RenderingServer.get_video_adapter_name())
	quit()
