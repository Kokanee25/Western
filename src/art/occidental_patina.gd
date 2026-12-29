extends RefCounted
## Late summer at the Occidental, on top of the furnished entrance.
const HIDE := preload("res://src/art/occidental_hide.gdshader")
const COATS := [Color("492e23"), Color("342926"), Color("754e38")]
const WOOD := preload("res://src/art/occidental_wood.gd")


static func dress(saloon: Node3D, street: ValleyStreetDressing) -> void:
	var stall := 0
	var locks: ArrayMesh
	for horse: Horse in street.horses:
		if horse.parts.coat.mesh.resource_path == Horse.DIR + "occidental_coat.res":
			if not locks:
				locks = _tail(horse.parts.coat.skin)
			groom(horse, stall, locks)
			stall += 1
	var walk := street.town.get_node("Walk_saloon") as Boardwalk
	_carpentry(saloon, walk)


static func groom(horse: Horse, stall: int, locks: ArrayMesh) -> void:
	shade(horse, stall)
	var coat := horse.parts.coat as MeshInstance3D
	var fall := MeshInstance3D.new()
	fall.name = "TailHair"
	fall.mesh = locks
	fall.skin = coat.skin
	fall.skeleton = coat.skeleton
	fall.transform = coat.transform
	fall.visibility_range_end = coat.visibility_range_end
	coat.get_parent().add_child(fall)


static func shade(horse: Horse, stall: int) -> void:
	for key: StringName in [&"coat", &"coat_lod", &"blanket", &"saddle", &"saddlebags", &"bridle", &"tack_lod"]:
		var part := horse.parts[key] as MeshInstance3D
		var coat := key in [&"coat", &"coat_lod"]
		var mat := ShaderMaterial.new()
		mat.shader = HIDE
		var path := Horse.COAT_FAR if key == &"coat_lod" else Horse.COAT if coat else Horse.TACK_TEXTURE
		mat.set_shader_parameter(&"pigment", load(path))
		mat.set_shader_parameter(&"grain", MaterialLibrary.noise())
		mat.set_shader_parameter(&"bay", COATS[stall % COATS.size()])
		mat.set_shader_parameter(&"offset", stall * 0.37)
		mat.set_shader_parameter(&"blanket", key == &"blanket")
		mat.set_shader_parameter(&"leather", not coat and key != &"blanket")
		part.material_override = mat


static func _carpentry(saloon: Node3D, walk: Boardwalk) -> void:
	# Local library instances keep this off the hotel and the other walks.
	for part in ["trim", "exterior"]:
		var finish: Dictionary = saloon.finish(part)
		var paint: ShaderMaterial = saloon._lib_material(finish, saloon.global_position.y)
		paint.set_shader_parameter(&"patina", true)
		paint.set_shader_parameter(&"age", 0.83 if part == "trim" else 0.76)
		paint.set_shader_parameter(&"value_jitter", 0.26)
		paint.set_shader_parameter(&"streaks", 1.42)
		paint.set_shader_parameter(&"paint_peel", 1.24)
		paint.set_shader_parameter(&"paint_thin", 1.04)
	var pine := WOOD._pine(0.92)
	pine.set_shader_parameter(&"patina", true)
	pine.set_shader_parameter(&"grain_contrast", 1.36)
	pine.set_shader_parameter(&"albedo_bias", -0.36)
	pine.set_shader_parameter(&"edge_round", Vector2(0.006, 0.012))
	pine.set_shader_parameter(&"checks", 0.8)
	pine.set_shader_parameter(&"value_jitter", 0.22)
	for m: StructureMember in walk.get_members():
		var part := String(m.member_id).get_slice("/", 1)
		if part in ["plank", "fascia", "joist", "post"]:
			var surface := m.drawn_material() as ShaderMaterial
			if surface:
				surface.set_shader_parameter(&"patina", true)
			continue
		if part != "step" and part != "end_step":
			continue
		# Reuse the full damageable member and the walking ramp. Each end
		# flight faces out along X, so its plank runs along the local Z axis.
		walk.unbatch(m)
		var mi := m.drawn_node()
		var size := m.size
		if part == "end_step":
			var flight := int(String(m.member_id).get_slice("/", 2).get_slice("_", 0))
			var side := -1.0 if walk.end_steps[flight].x == 0 else 1.0
			size = Vector3(size.z, size.y, size.x)
			var along := Vector3.BACK * side
			mi.transform = Transform3D(Basis(along, Vector3.RIGHT * side, Vector3.UP), -along * size.x * 0.5)
		var p := m.global_position
		var seed_value := float(posmod(hash(m.member_id), 100000)) / 100000.0
		mi.mesh = WOOD._step(size, seed_value, ValleyTerrain.main().height(p.x, p.z), true, true)
		mi.material_override = pine


## Tapered locks over the existing tail. Use bind-space points from the bay
## so the six animated joints drive the swish without another simulation.
static func _tail(skin: Skin) -> ArrayMesh:
	var slots := {}
	for i in skin.get_bind_count():
		slots[skin.get_bind_name(i)] = i
	var joints := PackedInt32Array()
	var line := PackedVector3Array()
	for i in 6:
		var slot: int = slots[StringName("tail%d" % (i + 1))]
		joints.append(slot)
		line.append(skin.get_bind_pose(slot).affine_inverse().origin)
	line.append(Vector3(0.97, 0.44, 0.0))
	line.append(Vector3(1.00, 0.20, 0.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1882
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for lock in 96:
		var angle := lock * 2.39996
		var outward := Vector3(cos(angle), 0, sin(angle))
		var across := outward.cross(Vector3.DOWN)
		var width := rng.randf_range(0.002, 0.009)
		var spread := rng.randf_range(0.033, 0.116)
		var length := rng.randf_range(5.55, 6.94)
		var pigment := Color("241a16").srgb_to_linear() * rng.randf_range(0.45, 1.6)
		pigment.a = 1
		for k in 19:
			var t := k / 18.0
			var u := length * t
			var j := int(u)
			var f := u - j
			var p := line[j].lerp(line[j + 1], f)
			var wave := sin(angle + 14.0 * t)
			var radius := spread * smoothstep(0.0, 0.35, t) * (1.0 + 0.08 * wave)
			p += outward * radius + across * (t * 0.025 * wave)
			var half_edge := across * width * (1.0 - t * t * 0.97)
			for side in [-1.0, 1.0]:
				st.set_color(pigment)
				st.set_normal(outward)
				st.set_bones(PackedInt32Array([joints[mini(5, j)], joints[mini(5, j+1)], 0, 0]))
				st.set_weights(PackedFloat32Array([1.0 - f, f, 0.0, 0.0]))
				st.add_vertex(p + half_edge * float(side))
			if k > 0:
				var i := (lock * 19 + k) * 2
				for v in [i - 2, i, i - 1, i - 1, i, i + 1]:
					st.add_index(v)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.55
	st.set_material(mat)
	return st.commit()
