extends RefCounted
## Temporary Realism 08 appearance and idle study.
## The standalone actor uses its own hierarchy. In the running room install with
## animate=false to leave the flat body rig, gaze and schedules in game control.

const CHANNELS := [&"look_left", &"look_right", &"look_up", &"look_down", &"blink_l", &"blink_r"]
const JOINTS := [&"abdomen", &"chest", &"neck", &"head", &"upper_arm_r", &"upper_arm_l",
		&"forearm_r", &"forearm_l", &"hand_r", &"hand_l"]
var _skeleton: Skeleton3D
var _joints := {}
var _faces: Array = []
var _surfaces: Array = []
var _brim := Plane()
var _cards: Array[ShaderMaterial] = []


func changed_count() -> int:
	return _surfaces.size()


func _family(tag: String) -> String:
	for key in ["lash", "brow", "beard", "stache", "hair", "groom"]:
		if tag.contains(key):
			return "hair"
	if tag.contains("eye"):
		return "eyes"
	if tag.contains("skin") or tag.contains("head") or tag.contains("face"):
		return "skin"
	for key in ["shirt", "vest", "trouser", "hat", "coat"]:
		if tag.contains(key):
			return "cloth"
	return ""


func _imported(base: StandardMaterial3D, family: String) -> StandardMaterial3D:
	# Share maps. Limit the highest frequencies before the moving camera sees
	# them. A depth prepass keeps the dense parts of overlapping hair cards.
	var mat := base.duplicate() as StandardMaterial3D
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	match family:
		"skin":
			mat.subsurf_scatter_enabled = true
			mat.subsurf_scatter_skin_mode = true
			mat.subsurf_scatter_strength = 0.24
			mat.metallic_specular = 0.34
			mat.normal_scale *= 0.88
		"eyes":
			mat.clearcoat_enabled = true
			mat.clearcoat = 0.32
			mat.clearcoat_roughness = 0.09
			mat.normal_scale *= 0.65
		"hair":
			mat.roughness = 0.64
			mat.metallic_specular = 0.19
			if mat.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
				mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
		"cloth":
			mat.normal_scale *= 0.72
			mat.metallic_specular = 0.22
	return mat


func _room(base: ShaderMaterial, family: String) -> ShaderMaterial:
	if not base.shader:
		return null
	var path := base.shader.resource_path
	if not path.begins_with("res://src/bodies/shaders/body_"):
		return null
	# Keep the engine/game shaders and maps. Each shader variant only
	# receives controls it declares, including the stock garment shaders.
	var settings := {}
	var shader_name := path.get_file()
	if shader_name.begins_with("body_skin_mh"):
		settings = {"spec_scale": 0.82, "sss": 0.48, "pore_strength": 0.28}
	elif shader_name.begins_with("body_eye_mh"):
		settings = {"cornea_coat": 0.48, "cornea_roughness": 0.09}
	elif shader_name.begins_with("body_groom_mh"):
		settings = {"groom_specular": 0.19, "groom_roughness": 0.64, "hair_sheen": 0.78}
	elif shader_name in ["body_skin.gdshader", "body_skin_double.gdshader"]:
		settings = {"light_steps": 0.0}
		match family:
			"skin": settings["roughness_value"] = 0.59
			"hair": settings["roughness_value"] = 0.72
			"cloth": settings["roughness_value"] = 0.84
			"eyes": settings["roughness_value"] = 0.13
	else:
		return null
	var mat: ShaderMaterial
	for prop: Dictionary in base.shader.get_shader_uniform_list():
		var key := String(prop.name)
		if not settings.has(key):
			continue
		if not mat:
			mat = base.duplicate() as ShaderMaterial
		mat.set_shader_parameter(key, settings[key])
	return mat


func _fit_brim(parts: Array[Node]) -> void:
	# Fit the bottom of the brim near the front and rear of the band.
	# Exclude the curved tips on both sides. Read only the small hat mesh.
	for hat: MeshInstance3D in parts:
		if not hat.visible or not hat.mesh or not String(hat.name).to_lower().contains("hat"):
			continue
		var bounds := hat.mesh.get_aabb()
		var middle := bounds.get_center()
		var ends := [Vector3.INF, Vector3.INF]
		for surface in hat.mesh.get_surface_count():
			var vertices: PackedVector3Array = hat.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
			for v in vertices:
				var d := v - middle
				if absf(d.x) > 0.26*bounds.size.x or absf(d.z) < 0.24*bounds.size.z:
					continue
				var side := int(d.z > 0)
				if v.y < ends[side].y:
					ends[side] = v
		if ends.has(Vector3.INF):
			continue
		var axis: Vector3 = ends[1] - ends[0]
		var n := axis.cross(Vector3.RIGHT).normalized()
		var point: Vector3 = (ends[0] + ends[1])*0.5 + n*0.002
		var head_rest := _skeleton.get_bone_global_rest(_joints[&"head"][0])
		var hat_to_head := (_skeleton.global_transform * head_rest).affine_inverse() * hat.global_transform
		_brim = hat_to_head * Plane(n, point)
		return


func _crown(base: StandardMaterial3D) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://experiments/saloon_realism/variant/brim.gdshader")
	mat.set_shader_parameter("strands", base.albedo_texture)
	mat.set_shader_parameter("tint", base.albedo_color)
	_cards.append(mat)
	return mat


func _appearance(node: MeshInstance3D) -> void:
	for i in (1 if node.material_override else node.mesh.get_surface_count()):
		var base := node.get_active_material(i)
		if not base:
			continue
		var tag := String(node.name).get_slice("_",0) if base is ShaderMaterial else base.resource_name
		var family := _family(tag.to_lower())
		if family.is_empty() and base is StandardMaterial3D:
			family = _family(String(node.name).to_lower())
		if family.is_empty():
			continue
		var copy: Material
		if base is StandardMaterial3D:
			var crown := family == "hair" and String(node.name).to_lower().contains("hair")
			if crown and _brim.normal != Vector3.ZERO and base.albedo_texture:
				copy = _crown(base)
			else:
				copy = _imported(base, family)
		elif base is ShaderMaterial:
			copy = _room(base, family)
		if not copy:
			continue
		if node.material_override:
			_surfaces.append([node,-1,node.material_override])
			node.material_override = copy
		else:
			_surfaces.append([node,i,node.get_surface_override_material(i)])
			node.set_surface_override_material(i,copy)


func install(person: Node3D, animate := true) -> bool:
	restore()
	if not is_instance_valid(person):
		return false
	var parts := person.find_children("*", "MeshInstance3D", true, false)
	if animate:
		var found := person.find_children("*", "Skeleton3D", true, false)
		if found.size() != 1:
			return false
		_skeleton = found[0]
		for name: StringName in JOINTS:
			var bone := _skeleton.find_bone(name)
			var parent := _skeleton.get_bone_parent(bone) if bone >= 0 else -1
			if parent < 0:
				restore()
				return false
			var frame := _skeleton.get_bone_global_rest(parent).basis.orthonormalized()
			_joints[name] = [bone, _skeleton.get_bone_pose_rotation(bone), frame]
		_fit_brim(parts)
	for mesh: MeshInstance3D in parts:
		if not mesh.mesh or not mesh.skin or not mesh.visible:
			continue
		_appearance(mesh)
		if animate:
			for name: StringName in CHANNELS:
				var index := mesh.find_blend_shape_by_name(name)
				if index >= 0:
					_faces.append([mesh,index,name,mesh.get_blend_shape_value(index)])
	if animate:
		sample(0)
	return animate or not _surfaces.is_empty()


func _pose(name: StringName, pitch: float, yaw: float, roll: float) -> void:
	var entry: Array = _joints[name]
	var parent: Basis = entry[2]
	var local := Basis.from_euler(Vector3(pitch, yaw, roll) * (PI/180.0))
	var offset := (parent.transposed() * local * parent).get_rotation_quaternion()
	_skeleton.set_bone_pose_rotation(entry[0], (offset * entry[1]).normalized())


func sample(seconds: float) -> void:
	if not is_instance_valid(_skeleton):
		return
	# The eyes shift first. The head comes up a fraction later. Use model-
	# space joint axes so mirrored bind rotations do not twist either sleeve.
	var t := maxf(0,seconds)
	var breath := sin(1.57*t - 0.31)
	var look := smoothstep(1.08, 1.20, t)
	var lift := smoothstep(1.22, 1.96, t)
	var turn := smoothstep(2.32, 3.79, t)
	var blink := smoothstep(1.16, 1.24, t) * (1.0 - smoothstep(1.27, 1.40, t))
	_pose(&"abdomen", -3.1 + 0.34*breath, -2.6, -1.4)
	_pose(&"chest", -1.8 + 0.48*breath, -3.9 - 1.2*turn, 0.8)
	_pose(&"neck", -2.2 + 2.5*lift, -3.2 + 1.7*lift, 0.9)
	_pose(&"head", -3.0 + 3.9*lift - 0.42*breath, -6.4 + 5.1*lift - 5.9*turn, -2.1 + 1.4*lift)
	_pose(&"upper_arm_r", 8.0 - 0.6*breath, 3.0, 5.8)
	_pose(&"upper_arm_l", -1.0 - 0.6*breath, -2.0, -4.7)
	_pose(&"forearm_r", 38.0 + 3.0*lift, 16.0, -1.0)
	_pose(&"forearm_l", 14.0, -7.0, 0)
	_pose(&"hand_r", -5.0, 3.0, -5.0)
	_pose(&"hand_l", -3.0, -2.0, 2.0)
	var gaze := 0.32*(1.0-look) - 0.16*(look-lift) + 0.14*turn
	var eyes := {&"look_left":maxf(-gaze,0.0), &"look_right":maxf(gaze,0.0),
			&"look_up":0.29*(look-lift), &"look_down":0.24*(1.0-look),
			&"blink_l":blink, &"blink_r":blink}
	for face: Array in _faces:
		face[0].set_blend_shape_value(face[1],eyes[face[2]])
	if not _cards.is_empty():
		var head := _skeleton.get_bone_global_pose(_joints[&"head"][0])
		var plane := _skeleton.global_transform * head * _brim
		var n := plane.normal
		for mat in _cards:
			mat.set_shader_parameter("brim_plane", Vector4(n.x, n.y, n.z, -plane.d))


func restore() -> void:
	if is_instance_valid(_skeleton):
		for entry: Array in _joints.values():
			_skeleton.set_bone_pose_rotation(entry[0], entry[1])
	for face: Array in _faces:
		if is_instance_valid(face[0]):
			face[0].set_blend_shape_value(face[1],face[3])
	for entry: Array in _surfaces:
		var node: MeshInstance3D = entry[0]
		if is_instance_valid(node):
			if entry[1] == -1:
				node.material_override = entry[2]
			else:
				node.set_surface_override_material(entry[1],entry[2])
	_skeleton = null
	_brim = Plane()
	_cards.clear()
	_joints.clear()
	_faces.clear()
	_surfaces.clear()
