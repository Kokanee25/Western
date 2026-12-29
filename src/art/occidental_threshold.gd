extends RefCounted
## The New Occidental, saloon B only. The post mouldings, sign and flyers
## travel with their supports. No new blockers on the boardwalk.
const TYPE := preload("res://assets/fonts/IMFellEnglishSC-Regular.ttf")
const PINE := preload("res://src/art/occidental_wood.gd")
const COATS := [Color("a99589"), Color("696469"), Color("c0aa97")]
var cream := _wood(Color("f0dcb4"))
var dark := _wood(Color("485048"))
var gilt := _metal(Color("cc9d52"), 0.38)
var iron := _metal(Color("433930"), 0.68)


func dress(saloon: Node3D, street: ValleyStreetDressing, grove: Node3D) -> void:
	var walk := street.town.get_node_or_null("Walk_saloon") as Boardwalk
	if not walk or saloon.has_node("StreetReflections"):
		return
	for k in 10:
		var post: StructureMember = saloon.get_member("%s/street/post/%d" % [saloon.structure_id, k])
		if post:
			_column(post, k)
	var beam: StructureMember = saloon.get_member("%s/street/beam/3" % saloon.structure_id)
	if beam:
		_marquee(beam)
	_windows(saloon)
	_stairs(walk)
	_plant(grove)
	var stall := 0
	for horse: Horse in street.horses:
		var p := horse.global_position
		if horse.tied and Rect2(10, -6, 6, 2).has_point(Vector2(p.x, p.z)):
			equip(horse, stall)
			stall += 1
	for entry in [
		{"kit": "whiskey_barrel_brandauer", "along": -0.84, "out": -3.19, "pile": "delivery", "yaw": -14},
		{"kit": "beer_keg", "along": -1.62, "out": -3.10, "pile": "delivery", "yaw": 19},
	]:
		street._entry(entry, "saloon")
	# A local exterior cube for the glass. Capture the furnished porch once.
	var probe := ReflectionProbe.new()
	probe.name = "StreetReflections"
	probe.size = Vector3(15.2, 4.4, 4.5)
	probe.box_projection = true
	probe.max_distance = 36.0
	probe.intensity = 1.25
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	saloon.add_child(probe)
	probe.global_transform = Transform3D(Basis.IDENTITY, Vector3(13.8, 2.92, -8.68))


static func equip(horse: Horse, stall: int) -> void:
	# Swap only the near meshes. Their bone slots bind directly to the original skin.
	for key: StringName in [&"coat", &"blanket", &"saddle", &"saddlebags", &"coat_lod", &"tack_lod", &"bridle"]:
		var part := horse.parts[key] as MeshInstance3D
		if key in [&"coat", &"blanket", &"saddle", &"saddlebags"]:
			part.mesh = load(Horse.DIR + "occidental_" + String(key) + ".res")
		var mat := StandardMaterial3D.new()
		var coat := key == &"coat" or key == &"coat_lod"
		mat.albedo_texture = load(Horse.COAT_FAR if key == &"coat_lod" else Horse.COAT if coat else Horse.TACK_TEXTURE)
		mat.albedo_color = COATS[stall % COATS.size()] if coat else Color("b9a288")
		mat.roughness = 0.78 if coat else 0.65
		mat.metallic_specular = 0.22 if coat else 0.36
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		part.material_override = mat


static func _wood(tint: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	const SCAN := "res://assets/textures/scans/rough_wood/"
	mat.albedo_texture = load(SCAN + "albedo.jpg")
	mat.normal_texture = load(SCAN + "normal.jpg")
	mat.normal_enabled = true
	mat.roughness_texture = load(SCAN + "rough.jpg")
	mat.albedo_color = tint
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3(0.67, 0.87, 0.67)
	return mat


static func _metal(tint: Color, amount: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.metallic = amount
	mat.roughness = 0.55
	return mat


static func _piece(root: Node3D, size: Vector3, p: Vector3, finish: Material, angle := 0.0) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	instance.mesh = box
	instance.material_override = finish
	instance.position = p
	instance.rotation.z = angle
	instance.visibility_range_end = 52
	root.add_child(instance)
	return instance


## Group the small strips by finish for each support, preserving a single
## local frame so they still follow the building's individual members.
static func _join(root: Node3D) -> void:
	var batches := {}
	for child in root.get_children():
		if not child is MeshInstance3D:
			continue
		var mat: Material = child.material_override
		if not batches.has(mat):
			batches[mat] = SurfaceTool.new()
		batches[mat].append_from(child.mesh, 0, child.transform)
		child.free()
	for mat in batches:
		var mi := MeshInstance3D.new()
		mi.mesh = batches[mat].commit()
		mi.material_override = mat
		mi.visibility_range_end = 52
		root.add_child(mi)


func _column(post: StructureMember, k: int) -> void:
	var root := Node3D.new()
	root.name = "Collars"
	post.add_child(root)
	root.global_transform = Transform3D(Basis.IDENTITY, post.global_position + Vector3.UP * post.size.y * 0.5)
	# Shod foot, plinth, necking, capital and paired diagonal knee braces.
	for profile in [[-3.388, 0.092, 0.244], [-3.135, 0.42, 0.201], [-2.92, 0.052, 0.236],
			[-2.869, 0.05, 0.185], [-0.51, 0.052, 0.194], [-0.425, 0.114, 0.176],
			[-0.149, 0.12, 0.206], [-0.081, 0.047, 0.242], [-0.029, 0.058, 0.31]]:
		_piece(root, Vector3(profile[2], profile[1], profile[2]), Vector3.UP * profile[0],
				dark if profile[0] < -3.3 or profile[1] == 0.052 else cream)
	for direction: float in [-1.0, 1.0]:
		if (k == 0 and direction > 0) or (k == 5 and direction < 0) or (k == 9 and direction < 0):
			continue
		_piece(root, Vector3(0.73, 0.112, 0.118), Vector3(0.30 * direction, -0.29, 0), cream, PI * 0.25 * direction)
		_piece(root, Vector3(0.54, 0.045, 0.123), Vector3(0.28 * direction, -0.31, 0), dark, PI * 0.25 * direction)
	if k > 5:
		root.rotate_y(-PI / 2)
	_join(root)


static func _text(root: Node3D, words: String, at: Vector3, width: float, colour: Color) -> void:
	var sign := Label3D.new()
	sign.font = TYPE
	sign.text = words
	sign.font_size = 128
	sign.pixel_size = width / TYPE.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 128).x
	sign.shaded = true
	sign.double_sided = false
	sign.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	sign.modulate = colour
	sign.outline_size = 3
	sign.outline_modulate = Color("382419")
	sign.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sign.position = at
	sign.visibility_range_end = 52
	root.add_child(sign)


func _marquee(beam: StructureMember) -> void:
	var root := Node3D.new()
	root.name = "OccidentalSign"
	beam.add_child(root)
	root.global_transform = Transform3D(Basis.IDENTITY, beam.global_position + Vector3(0, -0.52, 0.13))
	_piece(root, Vector3(2.29, 0.56, 0.068), Vector3.ZERO, dark)
	for side: float in [-1.0, 1.0]:
		_piece(root, Vector3(0.036, 0.67, 0.036), Vector3(0.825 * side, 0.35, -0.055), iron)
		_piece(root, Vector3(2.36, 0.053, 0.115), Vector3(0, 0.28 * side, 0), cream)
		_piece(root, Vector3(0.047, 0.52, 0.1), Vector3(1.13 * side, 0, 0), cream)
		_piece(root, Vector3(2.11, 0.009, 0.008), Vector3(0, 0.216 * side, 0.035), gilt)
		_piece(root, Vector3(0.61, 0.009, 0.008), Vector3(0.73 * side, 0.122, 0.035), gilt)
	_join(root)
	_text(root, "THE NEW", Vector3(0, 0.119, 0.041), 0.56, Color("ead7a3"))
	_text(root, "OCCIDENTAL", Vector3(0, -0.07, 0.041), 1.975, Color("ffdf93"))


func _windows(saloon: Node3D) -> void:
	for member: StructureMember in saloon.members_of_kind(&"glass"):
		var id := String(member.member_id)
		if not id.contains("/front/window_"):
			continue
		var pane := member.drawn_node()
		var mat := pane.material_override as ShaderMaterial
		if not mat or mat.get_shader_parameter(&"frontage") != true:
			continue
		mat.set_shader_parameter(&"clear_alpha", 0.23)
		mat.set_shader_parameter(&"tint", Color("708685"))
		if not id.ends_with("/upper/pane1_0") or pane.global_position.y > 4.2:
			continue
		var board := Node3D.new()
		board.name = "WindowBill"
		pane.add_child(board)
		board.global_transform = Transform3D(Basis.IDENTITY, pane.global_position + Vector3(0, -0.19, 0.009))
		board.rotation.z += 0.028 if id.contains("808_") else -0.046
		var paper := _metal(Color("e5c88c"), 0.0)
		var title := "DANCE" if id.contains("808_") else "SUPPER" if id.contains("488_") else "ROOMS"
		_piece(board, Vector3(0.453, 0.565, 0.002), Vector3.ZERO, paper)
		for edge: float in [-1.0, 1.0]:
			_piece(board, Vector3(0.405, 0.009, 0.001), Vector3(0, edge * 0.251, 0.002), dark)
		_text(board, title, Vector3(0, 0.078, 0.004), 0.38, Color("782a1c"))
		_text(board, "AT THE", Vector3(0, -0.045, 0.004), 0.133, Color("30241a"))
		_text(board, "OCCIDENTAL", Vector3(0, -0.15, 0.004), 0.36, Color("30241a"))


func _stairs(walk: Boardwalk) -> void:
	var mat := PINE._pine(0.88)
	mat.set_shader_parameter(&"grain_contrast", 1.28)
	mat.set_shader_parameter(&"weathering", 1.0)
	mat.set_shader_parameter(&"albedo_bias", -0.2)
	mat.set_shader_parameter(&"value_jitter", 0.16)
	mat.set_shader_parameter(&"end_rot", 0.85)
	mat.set_shader_parameter(&"edge_round", Vector2(0.007, 0.013))
	for m: StructureMember in walk.members_of_kind(&"joist"):
		if not String(m.member_id).contains("/step/"):
			continue
		walk.unbatch(m)
		var mi := m.drawn_node()
		var at := m.global_position
		var ground := ValleyTerrain.main().height(at.x, at.z)
		var seed_value := float(posmod(hash(m.member_id), 100000)) / 100000.0
		mi.mesh = PINE._step(m.size, seed_value, ground, true)
		mi.material_override = mat


## Poly Haven scans from the valley's own library, placed in the lee of the
## walk and around the cottonwood. Keep both flights of steps open.
func _plant(grove: Node3D) -> void:
	var clumps := [Vector2(3.66,-11.88), Vector2(4.18,-11.21), Vector2(4.7,-14.65),
			Vector2(5.29,-7.41), Vector2(6.82,-7.23), Vector2(7.6,-6.89),
			Vector2(10.16,-6.94), Vector2(10.76,-7.37), Vector2(12.1,-7.37), Vector2(13.5,-7.33)]
	scatter_patches(grove, clumps)


static func scatter_patches(grove: Node3D, clumps: Array) -> void:
	var terrain := ValleyTerrain.main()
	var rng := RandomNumberGenerator.new()
	rng.seed = 188209
	var scatter := ValleyScatter.new()
	for scan: String in ["grass_medium_02", "wild_rooibos_bush", "namaqualand_stones_01"]:
		var bush := scan == "wild_rooibos_bush"
		var stone := scan == "namaqualand_stones_01"
		for piece: String in (["b", "e"] if bush else ["a", "b", "c", "d"]):
			var source := load("res://assets/props/scans/%s/%s_%s_near.res" % [scan, scan, piece]) as Mesh
			var spec := {"name": scan, "range": 45, "fade": 7}
			if not stone:
				spec["plant"] = {"saturation": 0.43, "brightness": 1.3, "bend": 0.43, "foot_dark": 0.8,
					"recolour": [0.36, 0.375, 0.216] if bush else [0.57, 0.47, 0.27], "recolour_mix": 0.47}
			var batch := MultiMesh.new()
			batch.transform_format = MultiMesh.TRANSFORM_3D
			batch.mesh = scatter._tinted(source, [0.79, 0.71, 0.62] if stone else [1.0, 0.95, 0.85], spec)
			var points: Array[Transform3D] = []
			for patch: Vector2 in clumps:
				for j in (1 if bush else 10 if stone else 4):
					var p := patch + Vector2(rng.randfn(0, 0.3), rng.randfn(0, 0.17))
					if absf(p.x - 8.9) < 1.22 or (p.x < 5.1 and p.y > -10.0):
						continue
					if p.distance_to(Vector2(6.76, -6.86)) < 0.435 or p.distance_to(Vector2(5.98, -6.95)) < 0.31:
						continue
					var scale := rng.randf_range(0.48, 1.1) * (0.77 if bush else 1.0)
					var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * scale)
					var pos := Vector3(p.x, terrain.height(p.x,p.y) - 0.012, p.y)
					var centre := source.get_aabb().get_center()
					pos -= basis * Vector3(centre.x, 0.0, centre.z)
					points.append(Transform3D(basis, pos))
			batch.instance_count = points.size()
			for i in points.size():
				batch.set_instance_transform(i, points[i])
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = batch
			mi.visibility_range_end = 45.0
			grove.add_child(mi)
	scatter.free()
