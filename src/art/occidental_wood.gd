extends RefCounted
## Alternate visuals for the saloon walk. Each piece stays on its own damageable
## member. All geometry is in the scan shader's frame (X along, Z out).
const DECK := Basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP)
const STAIR := Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP)
const POST := Basis(Vector3.UP, Vector3.RIGHT, Vector3.FORWARD)
const TREAD := 0.045
const LIP := 0.023


static func _pine(age: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://src/render/scan_wood.gdshader")
	MaterialLibrary.apply(mat, MaterialLibrary.entry("rough_pine_batten"), age, &"wall")
	mat.set_shader_parameter(&"use_wear", 0.85)
	mat.set_shader_parameter(&"edge_round", Vector2(0.003, 0.008))
	mat.set_shader_parameter(&"joint_close", 0.0)
	mat.set_shader_parameter(&"wall_top", 3.0)
	return mat


static func dress(members: Array[StructureMember], ground_at: Callable) -> void:
	var pine := _pine(0.72)
	pine.set_shader_parameter(&"grain_contrast", 0.9)
	pine.set_shader_parameter(&"value_jitter", 0.21)
	pine.set_shader_parameter(&"weathering", 0.86)
	pine.set_shader_parameter(&"tint_old", Color("d8c6b2"))
	pine.set_shader_parameter(&"contact", 0.8)
	pine.set_shader_parameter(&"checks", 0.45)
	pine.set_shader_parameter(&"end_rot", 0.6)
	var rough := _pine(0.82)
	for m in members:
		var part := String(m.member_id).get_slice("/", 1)
		var mi := m.drawn_node()
		var s := m.size
		var seed_value := float(posmod(hash(m.member_id), 100000)) / 100000.0
		var ground := float(ground_at.call(m.position.x, m.position.z))
		match part:
			"plank":
				mi.transform = Transform3D(DECK, Vector3.FORWARD * s.z * 0.5)
				PropKit.shared_board(mi, s.z, s.x, s.y, seed_value, 0.36, Vector2(2, 0.68), ground, PropKit.LIB_ROLES.walk)
				mi.material_override = pine
			"step":
				mi.transform = Transform3D(STAIR, Vector3.LEFT * s.x * 0.5)
				mi.mesh = _step(s, seed_value, ground)
				mi.material_override = pine
			"fascia", "joist":
				mi.transform = Transform3D(Basis.IDENTITY, Vector3.LEFT * s.x * 0.5)
				var nails := Vector2(2, 0.55) if part == "fascia" else Vector2.ZERO
				PropKit.shared_board(mi, s.x, s.y, s.z, seed_value, 0.08, nails, ground)
				mi.material_override = rough
			"post":
				mi.transform = Transform3D(POST, Vector3.DOWN * s.y * 0.5)
				PropKit.shared_board(mi, s.y, s.x, s.z, seed_value, 0.0, Vector2.ZERO, ground)
				mi.material_override = rough


## A 45 mm tread over a recessed riser. Merge the boards in one frame
## so the existing carver, batching, ramp and collision still see a single step.
static func _step(s: Vector3, seed_value: float, ground: float, worn := false, coursed := false, chipped := false) -> ArrayMesh:
	var segments := 112 if chipped else (56 if worn else 0)
	var cap := PropKit.board_mesh(s.x, s.z, TREAD, seed_value, 0.0, Vector2(2, 0.62), ground, PropKit.LIB_ROLES.tread, segments)
	var a: Array = cap.get_meta(&"arrays")
	if chipped:
		_nosing(a, segments, seed_value)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var offset := v.size()
	for i in offset:
		if worn:
			# Worn hollow under boots, split lip and rounded leading edge.
			# Evaluate all faces in the board frame to keep seams shut.
			var u := v[i].x / s.x
			var lip := smoothstep(0.0, s.z * 0.5, v[i].y)
			var traffic := 1.0 - smoothstep(0.02, 0.46, absf(u - 0.48 - 0.08 * seed_value))
			var split := pow(maxf(0.0, sin(78.0 * u + 11.0 * seed_value)), 14.0)
			var top := smoothstep(-0.02, 0.02, v[i].z)
			v[i].z -= traffic * (0.004 + 0.008 * lip) + lip * top * (0.004 + 0.005 * split)
			if coursed:
				var knot := smoothstep(0.0, 1.0, 1.0 - absf(u - (0.12 + 0.67 * seed_value)) * 21.0)
				v[i].y -= lip * (knot * 0.026 + 0.006 + 0.006 * sin(u * 33.0 + seed_value * 21.0))
				v[i].z -= lip * knot * top * 0.013
			v[i].y -= lip * (0.004 * top + 0.009 * split + 0.008 * traffic)
		v[i].z += (s.y - TREAD) * 0.5
	# Set the riser back under the cap. Stack rough courses at the sides
	# of tall steps, leaving a narrow reveal where two timbers meet.
	var rows := maxi(1, roundi((s.y - TREAD) / 0.19)) if coursed else 1
	var height := (s.y - TREAD) / rows
	for row in rows:
		var grain := fposmod(seed_value + 0.43 + 0.317 * row, 1.0)
		var inset := (0.022 + grain * 0.019) if coursed else 0.0
		var base := PropKit.board_mesh(s.x - 2.0 * inset, s.z - LIP, height - (0.005 if coursed else 0.0),
				grain, 0.0, Vector2.ZERO, ground)
		var b: Array = base.get_meta(&"arrays")
		offset = v.size()
		for p: Vector3 in b[Mesh.ARRAY_VERTEX]:
			v.append(p + Vector3(inset, -LIP * 0.5, height * (row + 0.5) - s.y * 0.5))
		for k in [Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2]:
			a[k].append_array(b[k])
		for i: int in b[Mesh.ARRAY_INDEX]:
			a[Mesh.ARRAY_INDEX].append(i + offset)
	a[Mesh.ARRAY_VERTEX] = v
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, cap.surface_get_format(0))
	mesh.set_meta(&"arrays", a)
	mesh.set_meta(&"board_frame", true)
	return mesh


## Cut a variable bevel across the leading edge of the tread. Use separate
## vertices for its worn face so it can catch light independently of the top.
## Leave the two end caps intact by running the bevel out at both ends.
static func _nosing(a: Array, segments: int, grain: float) -> void:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var c0: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
	var c1: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM1]
	var c2: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM2]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var rng := RandomNumberGenerator.new()
	rng.seed = 1882 + roundi(grain * 100000.0)
	var chip := rng.randf_range(0.23, 0.76)
	var rim := v.size()
	# PropKit.board_mesh builds the top, underside, then the +Y edge
	# running back from the other end. The duplicate corners must meet.
	var row := segments + 1
	for i in row:
		var top := 2 * row + i
		var side := 7 * row + segments - i
		var u := float(i) / segments
		var loss := 1.0 - smoothstep(0.005, 0.052, absf(u - chip))
		var wear := sin(PI * u) * 0.008 + 0.005 + rng.randf_range(-0.002, 0.002)
		var depth := (wear + loss * rng.randf_range(0.008, 0.025)) if i > 0 and i < segments else 0.0
		var drop := minf(0.014, depth * 0.72)
		v[top].y -= depth
		v[side].z -= drop
		uv[top].y -= depth
		uv[side].y -= drop
		var normal := Vector3(0.0, drop, depth).normalized() if depth else Vector3.BACK
		for p: Vector3 in [v[top], v[side]]:
			v.append(p)
			n.append(normal)
			uv.append(Vector2(p.x, p.z))
			for j in 4:
				c0.append(c0[4 * side + j])
				c1.append(c1[4 * side + j])
				c2.append(c2[4 * side + j])
		if i > 0:
			var k := rim + 2 * i
			if i > 1:
				idx.append_array([k - 2, k - 1, k])
			if i < segments:
				idx.append_array([k, k - 1, k + 1])
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_CUSTOM0] = c0
	a[Mesh.ARRAY_CUSTOM1] = c1
	a[Mesh.ARRAY_CUSTOM2] = c2
	a[Mesh.ARRAY_INDEX] = idx
