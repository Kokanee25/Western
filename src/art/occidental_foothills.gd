extends RefCounted
## Middle distance seen from the Occidental. The outlying folds, farm
## buildings and belts of trees are scenery, with no collision or AI links.
const Trees := preload("res://src/art/valley_trees.gd")
const Meadow := preload("res://src/art/occidental_meadow.gd")
const PASTURES := [Vector2(-91, -65), Vector2(53, -94), Vector2(134, -19), Vector2(157, 31)]
const COMBES := [Vector2(-111, -44), Vector2(-88, -92), Vector2(-27, -89),
	Vector2(12, -97), Vector2(56, -86), Vector2(99, -67), Vector2(120, -28),
	Vector2(151, 15), Vector2(110, 39), Vector2(83, 61), Vector2(-107, 37)]
var rng := RandomNumberGenerator.new()
var field := FastNoiseLite.new()
var terrain := ValleyTerrain.main()
var art := ValleyGroundArt.main()
var timber := SurfaceTool.new()


func plant(grove: Node3D) -> void:
	if grove.has_node("Foothills"):
		return
	rng.seed = 188209
	field.seed = 188203
	field.frequency = 0.014
	field.fractal_octaves = 5
	var group := Node3D.new()
	group.name = "Foothills"
	grove.add_child(group)
	var grass := grove.get_node("Bunchgrass") as MeshInstance3D
	for mi: MeshInstance3D in grove.find_children("*", "MeshInstance3D", true, false):
		var mat := mi.material_override as ShaderMaterial
		if mat and mat.shader == preload("res://src/art/occidental_wind.gdshader"):
			mat.set_shader_parameter(&"foothills", true)
	var verge := _mesh(grove, "WildOats", _oats(), grass.material_override)
	verge.extra_cull_margin = 0.25
	verge.visibility_range_end = 105.0
	var clay := StandardMaterial3D.new()
	clay.vertex_color_use_as_albedo = true
	clay.roughness = 1.0
	clay.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mesh(group, "RollingGround", _folds(), clay).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shelterbelts(group)
	timber.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in PASTURES.size():
		_farm(PASTURES[i], i)
	_mesh(group, "Outbuildings", timber.commit(), clay)
	# One common range from the settlement for the distant dressing.
	# The town's playable ground and buildings are left in place.
	for part: GeometryInstance3D in group.get_children():
		# MultiMesh bounds can still be empty while the instance data uploads.
		part.custom_aabb = AABB(Vector3(-420, -70, -420), Vector3(840, 140, 840))
		part.visibility_range_end = 75.0
		part.visibility_range_end_margin = 23.0
		part.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF


static func _mesh(group: Node3D, label: String, shape: Mesh, material: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = shape
	part.material_override = material
	group.add_child(part)
	return part


## Sparse, wind-combed margins. Short scattered stalks meet the dirt,
## while taller stands gather near the original tree and sage patches.
func _oats() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var patches := Meadow.BEDS.duplicate()
	patches.append_array([Vector4(24.15, -9.7, 1.4, 0.46), Vector4(26.8, -13.9, 2.6, 0.54),
		Vector4(27.7, -22.8, 3.6, 0.72), Vector4(36.9, -6.25, 1.1, 0.42),
		Vector4(54, 7.1, 3.2, 0.48), Vector4(69, 6.3, 2.8, 0.62)])
	for bed: Vector4 in patches:
		for i in ceili(bed.z * 30):
			var r := sqrt(rng.randf())
			var p := Vector2(bed.x, bed.y) + Vector2.from_angle(rng.randf() * TAU) * Vector2(bed.z * 1.55, 0.92) * r
			if absf(p.y) < 5.56 or (p.x > 7.45 and p.x < 10.51 and p.y > -9.0):
				continue
			if p.y < -7.4 and p.y > -10.0 and p.x > 5.7 and p.x < 20.8:
				continue
			var at := Vector3(p.x, terrain.height(p.x, p.y) - 0.046, p.y)
			var h := bed.w * (1.2 - r * 0.78) * rng.randf_range(0.52, 1.19)
			var straw := Color("7b7439").lerp(Color("e0b678"), rng.randf()).srgb_to_linear()
			for j in rng.randi_range(7, 19):
				var dir := Vector3.RIGHT.rotated(Vector3.UP, j * 2.4)
				var side := dir.cross(Vector3.UP)
				var root := at + dir * rng.randf_range(0.0, 0.084)
				var size := h * rng.randf_range(0.48, 1.0)
				var phase := rng.randf() * TAU
				var mid := root + (dir * 0.12 + Vector3.UP * 0.56) * size
				var tip := root + (dir * 0.46 + Vector3(0.18, rng.randf_range(0.58, 1.06), 0.0)) * size
				Meadow._strip(st, root, mid, side, 0.008, 0.006, straw, 0.0, size * 0.37, phase)
				Meadow._strip(st, mid, tip, side, 0.006, 0.0004, straw, size * 0.37, size, phase)
	return st.commit()


## The baked valley supplies the base elevation. Shallow noise breaks
## the flat apron, growing into rougher, cooler ridges beyond the farms.
func _rise(p: Vector2) -> float:
	var distance := p.length()
	var high := smoothstep(155.0, 345.0, distance)
	var wash := smoothstep(7.0, 48.0, absf(p.y)) if p.x > 0.0 else 1.0
	var lift := maxf(0.0, 0.47 + field.get_noise_2dv(p)) * (2.45 + 24.0 * high)
	return lift * wash * smoothstep(84.0, 168.0, distance)


func _point(p: Vector2) -> Vector3:
	return Vector3(p.x, terrain.height(p.x, p.y) + _rise(p), p.y)


func _folds() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 200
	for z in N + 1:
		for x in N + 1:
			var p := Vector2(x - N / 2, z - N / 2) * 4.0
			var mottling := field.get_noise_2dv(p * 4.0)
			var dye := Color("74644a").lerp(Color("bda375"), smoothstep(-0.44, 0.46, mottling))
			dye = dye.lerp(Color("796e5f"), smoothstep(130.0, 362.0, p.length()) * 0.7)
			st.set_color(dye.srgb_to_linear())
			st.add_vertex(_point(p) - Vector3.UP * (0.26 + 3.0 * (1.0 - smoothstep(68.0, 104.0, p.length()))))
	for z in N:
		for x in N:
			if Vector2(x - N / 2, z - N / 2).length_squared() < 16 * 16:
				continue
			var a := z * (N + 1) + x
			for j in [a, a + 1, a + N + 1, a + 1, a + N + 2, a + N + 1]:
				st.add_index(j)
	st.generate_normals()
	return st.commit()


## Lower cottonwoods follow the draws. Smaller groups of ponderosas
## pick out the higher ridges. Share the game's five baked tree meshes.
func _shelterbelts(group: Node3D) -> void:
	for pine in [false, true]:
		var species := &"pine" if pine else &"cottonwood"
		var variants := [[], [], [], [], []]
		for i in (88 if pine else COMBES.size()):
			var centre: Vector2 = Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(189, 345) if pine else COMBES[i]
			for j in rng.randi_range(4, 12):
				var p := centre + Vector2(rng.randfn(0, 13.5), rng.randfn(0, 6.3))
				if p.length() < 79.0 or art.kept_clear(p.x, p.y, 2.6) or art.water_at(p.x, p.y) < 1.5:
					continue
				var on_farm := false
				for site: Vector2 in PASTURES:
					if p.distance_to(site) < 11.0:
						on_farm = true
				if on_farm:
					continue
				var size := rng.randf_range(0.22, 0.86)
				var base := _point(p) - Vector3.UP * 0.65
				var rotation := Basis(Vector3.UP, rng.randf() * TAU)
				var xf := Transform3D(rotation.scaled(Vector3.ONE * size), base)
				variants[rng.randi_range(0, 4)].append(xf)
		for i in variants.size():
			var points: Array = variants[i]
			if points.is_empty():
				continue
			var parts := Trees.meshes(species, false, i)
			for key in ["trunk", "crown"]:
				var batch := MultiMesh.new()
				batch.transform_format = MultiMesh.TRANSFORM_3D
				batch.use_custom_data = true
				batch.mesh = parts[key]
				batch.instance_count = points.size()
				for j in points.size():
					var hue := rng.randf_range(0.65, 1.04)
					batch.set_instance_transform(j, points[j])
					batch.set_instance_custom_data(j, Color(hue, hue * 0.94, hue * 0.84, rng.randf()))
				var stand := MultiMeshInstance3D.new()
				stand.name = "%s_%s_%d" % [species, key, i]
				stand.multimesh = batch
				stand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				group.add_child(stand)


## Split rails, a gable barn and two wind pumps on the open lots.
## All wood and roofs go into one opaque surface for the whole valley.
func _farm(site: Vector2, index: int) -> void:
	var at := _point(site)
	var yaw: float = [-0.38, 0.19, 1.17, -1.0][index]
	var frame := Transform3D(Basis(Vector3.UP, yaw), at)
	var wall := Color("904d35") if index % 2 == 0 else Color("97795a")
	var roof := Color("4e4842")
	var shade := Color("32271f")
	var height := 4.3 if index % 2 == 0 else 2.9
	var pitch := 0.54
	for i in 25:
		var x := (i - 12) * 0.32
		var h := height + (4.0 - absf(x)) * tan(pitch)
		_box(frame, Vector3(x, h * 0.5 - 0.42, 0), Vector3(0.32, h + 0.84, 10.0),
				wall.darkened(rng.randf_range(0.0, 0.18)))
	for sign_side: float in [-1.0, 1.0]:
		var slope := Basis(Vector3.BACK, -sign_side * pitch)
		_box(frame, Vector3(sign_side * 2.14, height + 1.22, 0), Vector3(5.18, 0.21, 11.1), roof, slope)
		_box(frame, Vector3(0, 1.36, 5.05 * sign_side), Vector3(3.24, 3.6, 0.14), shade)
		_box(frame, Vector3(0, height + 0.62, 5.06 * sign_side), Vector3(1.26, 0.86, 0.18), shade)
		for i in 3:
			_box(frame, Vector3(sign_side * 4.03, 1.94, 3.1 * (i - 1)), Vector3(0.13, 0.9, 1.1), shade)
	if index % 2 == 1:
		_box(frame, Vector3(-1.5, 4.8, -2.1), Vector3(0.54, 2.8, 0.63), roof)
	else:
		_pump(site + Vector2(12, 5))
	var last := Vector3.INF
	for i in 17:
		var p := site + Vector2(i * 2.9 - 22.0, 10.0).rotated(-yaw)
		if i == 8 or art.kept_clear(p.x, p.y, 1.5):
			last = Vector3.INF
			continue
		var foot := _point(p)
		_box(Transform3D.IDENTITY, foot + Vector3.UP * 0.54, Vector3(0.17, 2.04, 0.17), shade)
		if last.is_finite():
			for h in [0.53, 1.16]:
				var offset := Vector3.UP * float(h)
				_rail(last + offset, foot + offset, 0.14, shade)
		last = foot


func _pump(site: Vector2) -> void:
	var foot := _point(site)
	var hub := foot + Vector3.UP * 10.8
	var board := Color("59422d")
	for i in 4:
		var dir := Vector3.RIGHT.rotated(Vector3.UP, i * PI / 2.0 + 0.37)
		var next := dir.rotated(Vector3.UP, PI * 0.5)
		_rail(foot + dir * 1.7 - Vector3.UP * 0.5, hub + dir * 0.31, 0.2, board)
		for j in 3:
			var a := foot + Vector3.UP * (j * 3.0) + dir * (1.64 - j * 0.38)
			var b := foot + Vector3.UP * ((j + 1) * 3.0) + next * (1.26 - j * 0.38)
			_rail(a, b, 0.094, board)
	var head := Transform3D(Basis(Vector3.UP, -0.6), hub)
	_box(head, Vector3(0, 0, -0.92), Vector3(0.22, 0.22, 4.1), board)
	_box(head, Vector3(0, 0.26, -2.85), Vector3(0.13, 1.2, 1.54), Color("8d4225"))
	for i in 20:
		var rot := Basis(Vector3.BACK, TAU * i / 20)
		_box(head, rot * Vector3(0, 1.52, 1.08), Vector3(0.37, 1.06, 0.09),
				Color("bfa77b"), rot * Basis(Vector3.UP, 0.4))
		if i % 4 == 0:
			_box(head, rot * Vector3(0, 0.65, 1.08), Vector3(0.09, 1.3, 0.09), board, rot)


func _rail(a: Vector3, b: Vector3, width: float, colour: Color) -> void:
	_box(Transform3D.IDENTITY, (a + b) * 0.5, Vector3(width, width, a.distance_to(b)), colour,
			Basis.looking_at(b - a, Vector3.UP))


func _box(frame: Transform3D, at: Vector3, size: Vector3, colour: Color, rot := Basis.IDENTITY) -> void:
	var xf := frame * Transform3D(rot, at)
	timber.set_color(colour.srgb_to_linear())
	for normal: Vector3 in [Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT, Vector3.BACK, Vector3.FORWARD]:
		var u := Vector3.RIGHT if normal.x == 0 else Vector3.UP
		var v: Vector3 = normal.cross(u)
		timber.set_normal(xf.basis * normal)
		for p in [normal - u - v, normal - u + v, normal + u + v, normal + u + v, normal + u - v, normal - u - v]:
			timber.add_vertex(xf * (p * size * 0.5))
