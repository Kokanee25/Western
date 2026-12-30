class_name WalkWood
extends RefCounted
## The town's boardwalks in the material library's sawn pine (#2301; from ChatGPT's Occidental lab, whose
## `wood` trial did it for the saloon's walk alone): each plank, sleeper, post and fascia board drawn as
## scan_wood.gdshader draws a building's boards, with its own grain, checks, nails and boots' wear, and
## each step a thick tread nosed over the block it stands on. A look only: the members, their bodies and
## what holds them are Boardwalk's, and a board shot, burnt or fallen is drawn by its own mesh as any
## library board is. The boards are shared by shape (PropKit.shared_board), so a walk's whole deck is one
## instanced batch. Numbers: config/walk_wood.json.

const CONFIG := "res://config/walk_wood.json"

static var _dials := {}
static var _mats := {}


static func dials() -> Dictionary:
	if _dials.is_empty():
		_dials = JSON.parse_string(FileAccess.get_file_as_string(CONFIG))
	return _dials


## The library's wood as `deck` (walked on) or `frame` (under it): one material each for every walk.
static func material(part: String) -> ShaderMaterial:
	if not _mats.has(part):
		var d: Dictionary = dials()[part]
		var mat := ShaderMaterial.new()
		mat.shader = load("res://src/render/scan_wood.gdshader")
		MaterialLibrary.apply(mat, MaterialLibrary.entry(String(dials().entry)), float(d.age), &"wall")
		mat.set_shader_parameter(&"edge_round", Vector2(0.003, 0.008))
		mat.set_shader_parameter(&"joint_close", 0.0)
		mat.set_shader_parameter(&"wall_top", 3.0)
		for k: String in d:
			if k == "age":
				continue
			var v: Variant = d[k]
			mat.set_shader_parameter(StringName(k), Color(v[0], v[1], v[2]) if v is Array else float(v))
		mat.resource_name = "walk_" + part
		_mats[part] = mat
	return _mats[part]


## The walk's members drawn in it, before they're batched (Boardwalk's _before_batch). Its rail and its
## awning stay as their own builders draw them.
static func dress(walk: Boardwalk) -> void:
	var deck := material("deck")
	var frame := material("frame")
	var nails := Vector2(dials().nails[0], dials().nails[1])
	var origin := walk.global_position.y if walk.is_inside_tree() else walk.position.y
	for m in walk.get_members():
		var part := String(m.member_id).trim_prefix(String(walk.structure_id) + "/").get_slice("/", 0)
		var ground := origin + walk._under_y(m.position.x, m.position.z)
		match part:
			"plank":
				_board(m, deck, Vector3.UP, nails, float(dials().warp), ground, PropKit.LIB_ROLES.walk)
			"step":
				_step(m, deck, Vector3.FORWARD, ground)
			"end_step":
				_step(m, deck, Vector3.LEFT if m.position.x < walk.length * 0.5 else Vector3.RIGHT, ground)
			"fascia", "end_board":
				_board(m, frame, Vector3.FORWARD if part == "fascia" else Vector3.RIGHT, Vector2.ZERO, 0.0, ground)
			"sleeper", "joist", "post":
				_board(m, frame, Vector3.FORWARD, Vector2.ZERO, 0.0, ground)


static func seed_of(m: StructureMember) -> float:
	return float(posmod(hash(m.member_id), 100000)) / 100000.0


## One member as one board: its long side along the grain, its `face` (the member's own space) outward.
static func _board(m: StructureMember, mat: ShaderMaterial, face: Vector3, nails: Vector2, warp: float, ground: float, role := 0.0) -> void:
	var s := m.size
	var ax := s.max_axis_index()
	var x := Vector3.ZERO
	x[ax] = 1.0
	var z := face if absf(x.dot(face)) < 0.5 else Vector3.RIGHT
	var y := z.cross(x)
	var mi := m.drawn_node()
	mi.transform = Transform3D(Basis(x, y, z), -x * s[ax] * 0.5)
	PropKit.shared_board(mi, s[ax], absf(s.dot(y)), absf(s.dot(z)), seed_of(m), warp, nails, ground, role)
	mi.material_override = mat


## A step: a tread `cap` thick to the member's own top and nose, dished where it's walked, on the block
## under it (courses of sawn timber), set back by `nose`. All inside the member's box: what a boot or a
## ball meets is as it was.
static func _step(m: StructureMember, mat: ShaderMaterial, out: Vector3, ground: float) -> void:
	var t: Dictionary = dials().tread
	var s := m.size
	var x := out.cross(Vector3.UP)
	var length := absf(s.dot(x))
	var depth := absf(s.dot(out))
	var cap := minf(float(t.cap), s.y)
	var seed := seed_of(m)
	var segments := int(t.segments)
	var top := PropKit.board_mesh(length, depth, cap, seed, 0.0, Vector2(dials().nails[0], 0.62), ground, PropKit.LIB_ROLES.tread, segments)
	var a: Array = top.get_meta(&"arrays")
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var dish := lerpf(float(t.dish[0]), float(t.dish[1]), seed)
	# Where most boots land: near the middle, never quite on it.
	var mid := 0.5 + (fposmod(seed * 7.0, 1.0) - 0.5) * 0.16
	for i in v.size():
		var walked := 1.0 - smoothstep(0.0, 0.42, absf(v[i].x / length - mid))
		var nose := smoothstep(-0.2, 1.0, v[i].y / (depth * 0.5))
		if v[i].z > 0.0:
			v[i].z -= dish * walked * lerpf(0.35, 1.0, nose)
		v[i].z += (s.y - cap) * 0.5
	a[Mesh.ARRAY_VERTEX] = v
	var under := s.y - cap
	if under > 0.02:
		var rows := maxi(1, ceili(under / float(t.course)))
		var h := under / rows
		for r in rows:
			var grain := fposmod(seed + 0.43 + 0.317 * r, 1.0)
			var set_back := float(t.nose) * (0.8 + 0.4 * grain)
			var block := PropKit.board_mesh(length - 0.02 * grain, depth - set_back, h - 0.003, grain, 0.0, Vector2.ZERO, ground)
			_join(a, block.get_meta(&"arrays"), Vector3(0.01 * grain, -set_back * 0.5, h * (r + 0.5) - s.y * 0.5))
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, top.surface_get_format(0))
	mesh.set_meta(&"arrays", a)
	mesh.set_meta(&"board_frame", true)
	var mi := m.drawn_node()
	mi.transform = Transform3D(Basis(x, out, Vector3.UP), -x * length * 0.5)
	mi.mesh = mesh
	mi.material_override = mat


static func _join(a: Array, b: Array, at: Vector3) -> void:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var first := v.size()
	for p: Vector3 in b[Mesh.ARRAY_VERTEX]:
		v.append(p + at)
	a[Mesh.ARRAY_VERTEX] = v
	for k in [Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2]:
		var c: Variant = a[k]
		c.append_array(b[k])
		a[k] = c
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for i: int in b[Mesh.ARRAY_INDEX]:
		idx.append(i + first)
	a[Mesh.ARRAY_INDEX] = idx
