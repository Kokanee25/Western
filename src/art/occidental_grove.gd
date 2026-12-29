extends RefCounted
## Two watered street trees for the Occidental study. One at the side walk,
## one just past the trough. Only the trunks have collision.
const SITES := [Vector2(3.8, -11.5), Vector2(22.8, -7.0)]
const FOOT := Rect2(-0.32, -0.32, 0.64, 0.64)
const WIND := preload("res://src/art/occidental_wind.gdshader")
const DUST := preload("res://src/art/occidental_dust.gdshader")
const TREES := preload("res://src/art/valley_trees.gd")
const PAINT := {&"paint_chalk": 0.72, &"paint_relief": 0.73, &"paint_thin": 0.48,
	&"streaks": 1.05, &"grime": 0.92, &"value_jitter": 0.16}
var foothills := "--occidental-foothills" in OS.get_cmdline_user_args()
var frontage := "--occidental-frontage" in OS.get_cmdline_user_args()
var rng := RandomNumberGenerator.new()
var materials: Array[ShaderMaterial] = []


func plant(parent: Node, saloon: Node3D, street = null) -> Node3D:
	var group := Node3D.new()
	group.name = "OccidentalGrove"
	parent.add_child(group)
	var terrain := ValleyTerrain.main()
	var foliage := _material(WIND)
	var shapes := {}
	var args := OS.get_cmdline_user_args()
	var skyline := frontage and "--occidental-horizon" in args
	for i in SITES.size():
		var site: Vector2 = SITES[i]
		var at := Vector3(site.x, terrain.height(site.x, site.y), site.y)
		if street:
			street._group += 1
			if not street._check(FOOT, Transform3D(Basis.IDENTITY, at), "saloon", "cottonwood"):
				continue
		rng.seed = 1882 + i * 187
		if skyline:
			shapes[i] = crown(i)
		_tree(group, at, i, foliage, shapes.get(i, []))
	rng.seed = 1879
	_grass(group, terrain)
	_dust(group, terrain)
	if not saloon:
		return group
	_weather(saloon)
	if not frontage:
		return group
	preload("res://src/art/occidental_frontage.gd").dress(saloon)
	if not street or not "--occidental-threshold" in args:
		return group
	preload("res://src/art/occidental_threshold.gd").new().dress(saloon, street, group)
	if not "--occidental-patina" in args:
		return group
	preload("res://src/art/occidental_patina.gd").dress(saloon, street)
	if not "--occidental-block" in args:
		return group
	preload("res://src/art/occidental_block.gd").dress(saloon, street, group)
	if not "--occidental-canopy" in args:
		return group
	preload("res://src/art/occidental_canopy.gd").dress(group, street)
	if "--occidental-surface" in args:
		preload("res://src/art/occidental_surface.gd").dress(saloon, street)
		if "--occidental-relief" in args:
			preload("res://src/art/occidental_surface.gd").relief(saloon, street, group)
			if skyline:
				preload("res://src/art/occidental_crowns.gd").dress(group, self, shapes)
				if "--occidental-detail" in args:
					preload("res://src/art/occidental_surface.gd").detail(saloon, group)
					if "--occidental-shopfront" in args:
						preload("res://src/art/occidental_shopfront.gd").new().dress(saloon, street)
						if foothills:
							preload("res://src/art/occidental_foothills.gd").new().plant(group)
	return group


func _weather(saloon: Node3D) -> void:
	# The building keeps a local copy of this finish. The room, trim and
	# other lots keep theirs. A little chalk and road grime on young paint.
	var finish: Dictionary = saloon.finish("exterior")
	if finish.get("entry") == "painted_oxblood_batten":
		var paint: ShaderMaterial = saloon._lib_material(finish, saloon.global_position.y)
		for key in PAINT:
			paint.set_shader_parameter(key, PAINT[key])


func _material(shader: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	materials.append(m)
	return m


func freeze(seconds: float) -> void:
	for material in materials:
		material.set_shader_parameter(&"study_time", seconds)


func _surface() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


func _draw(parent: Node3D, label: String, mesh: ArrayMesh, mat: Material, limit: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = label
	mi.mesh = mesh
	mi.material_override = mat
	mi.visibility_range_end = limit
	mi.extra_cull_margin = 0.3
	parent.add_child(mi)
	return mi


func _tree(parent: Node3D, at: Vector3, index: int, foliage: ShaderMaterial, meshes: Array) -> void:
	var body := StaticBody3D.new()
	body.name = "Cottonwood%d" % index
	body.position = at
	parent.add_child(body)
	var shape := CollisionShape3D.new()
	var trunk := CylinderShape3D.new()
	trunk.radius = 0.26
	trunk.height = 2.75
	shape.shape = trunk
	shape.position.y = 1.29
	body.add_child(shape)
	if meshes.is_empty():
		meshes = _original_crown(index)
	var bark := TREES._bark(Color("c5b8a6"))
	const SCAN := "res://assets/textures/scans/Wood086/albedo.jpg"
	if ResourceLoader.exists(SCAN):
		bark.albedo_texture = load(SCAN)
	else:
		bark.albedo_color = Color("776253")
	if frontage:
		bark.vertex_color_use_as_albedo = true
		if bark.albedo_texture:
			bark.albedo_color = Color("ac9f91")
		bark.uv1_scale = Vector3(2.8, 0.46, 2.8)
		bark.normal_scale = 2.2
	_draw(body, "Bark", meshes[0], bark, 200.0)
	_draw(body, "Leaves", meshes[1], foliage, 200.0)


func _original_crown(index: int) -> Array:
	var wood := _surface()
	var leaves := _surface()
	var fork := Vector3(-0.07, 2.55, 0.05)
	if frontage:
		_trunk(wood, fork, index)
	else:
		TREES._limb(wood, Vector3.DOWN * 0.13, fork, 0.27, 0.195, 12, 4)
		for j in 7:
			var d := Vector3.RIGHT.rotated(Vector3.UP, j * 0.898)
			TREES._limb(wood, Vector3.UP * 0.35, d * rng.randf_range(0.43, 0.84) - Vector3.UP * 0.06,
					0.15, 0.03, 6, 2)
	# High upright leaders, shorter spreading limbs, then forked sprays.
	# Keep the near side of each crown back from the balcony.
	for j in 10:
		var dir := Vector3.RIGHT.rotated(Vector3.UP, j * 2.4 + index)
		if (dir.x > 0.0) == (index == 0):
			dir.x *= 0.18 if index == 0 else 0.44
		var rise := rng.randf_range(4.2, 6.35) if j < 4 else rng.randf_range(1.8, 3.9)
		var end := fork + dir * (1.45 if j < 4 else 2.75) + Vector3.UP * rise
		end.x += -0.52 if index == 0 else 0.32
		var elbow := fork.lerp(end, 0.48) + dir * 0.33
		var base := fork - Vector3.UP * 0.14
		if frontage:
			# Stagger branch collars along the leader. The low branches
			# reach towards daylight and the upper ones fork upright.
			var along := (9 - j) / 10.0
			base = fork + Vector3(-0.22, 3.5, 0.15) * along
			end += dir * rng.randf_range(-0.45, 0.77)
			elbow = base.lerp(end, rng.randf_range(0.32, 0.68)) + dir * 0.24
			elbow += Vector3(rng.randf_range(-0.2, 0.2), -0.18, rng.randf_range(-0.43, 0.43))
		TREES._limb(wood, base, elbow, 0.105, 0.066, 7, 2, frontage)
		TREES._limb(wood, elbow, end, 0.062, 0.026, 6, 2, frontage)
		for k in 7:
			var from := elbow.lerp(end, (k + 1) / 7.0)
			var side := Vector3.RIGHT.rotated(Vector3.UP, k * 2.4 + j)
			var tip := from + (dir * 0.55 + side * 0.84) + Vector3.UP * rng.randf_range(0.48, 1.5)
			if index == 0:
				tip.x = minf(tip.x, 0.52)
			TREES._limb(wood, from, tip, 0.032, 0.012, 5, 1, frontage)
			for m in 6:
				var sprig := tip + Vector3.RIGHT.rotated(Vector3.UP, m * 2.4 + j) * rng.randf_range(0.33, 0.68)
				sprig.y += rng.randf_range(-0.42, 0.72)
				TREES._limb(wood, tip, sprig, 0.012, 0.005, 3, 1, frontage)
				_spray(leaves, tip, sprig)
	return [wood.commit(), leaves.commit()]


## The root flares and the bark ridges share a continuous surface. Narrow
## furrows catch less sky light than the ridges, even under the crown.
func _trunk(st: SurfaceTool, fork: Vector3, index: int) -> void:
	const SIDES := 96
	const LEVELS := 80
	var noise := FastNoiseLite.new()
	noise.seed = 1882 + index
	noise.frequency = 1.0
	var previous := []
	for k in LEVELS + 1:
		var t := float(k) / LEVELS
		var y := lerpf(-0.14, fork.y + 3.5, t)
		var lower := clampf(y / fork.y, 0.0, 1.0)
		var upper := maxf(0.0, (y - fork.y) / 3.5)
		var base := exp(-maxf(0.0, y) * 4.6)
		var centre := Vector3(0.065, 0, -0.075) * sin(PI * lower) + Vector3(fork.x, 0, fork.z) * lower
		centre += Vector3(-0.22, 0, 0.15) * upper
		var ring := []
		for j in SIDES:
			var a := TAU * j / SIDES
			var radial := Vector3(cos(a), 0, sin(a))
			var warp := noise.get_noise_3dv(radial * 2.5 + Vector3.UP * y)
			var twist := a + index + 0.16 * warp
			var root := pow(0.5 + 0.5 * cos(7.0 * twist + sin(3.0 * twist)), 3.0)
			var sample_at := Vector3(cos(twist) * 6.8, y * 1.2, sin(twist) * 6.8)
			var groove := smoothstep(-0.07, 0.43, noise.get_noise_3dv(sample_at))
			var r := lerpf(0.275, 0.186, lower) - upper * 0.129 + base * (0.075 + 0.32 * root)
			r += (0.027 * warp - 0.014 * groove) * (1.0 - 0.7 * upper)
			var pos := centre + Vector3.UP * y + radial * r
			var shade := (1.0 - 0.68 * groove) * (1.0 - 0.52 * base)
			ring.append([pos, Color(shade, shade, shade), Vector2(a / TAU, y)])
		if k > 0:
			for j in SIDES:
				var n := (j + 1) % SIDES
				# The flare can twist a quad, so check both triangle normals.
				var a: Vector3 = ring[j][0] - previous[j][0]
				var b: Vector3 = ring[n][0] - previous[j][0]
				var c: Vector3 = previous[n][0] - previous[j][0]
				var face := a.cross(b).normalized()
				var other := b.cross(c).normalized()
				var quad := [previous[j], ring[n], ring[j], previous[j], previous[n], ring[n]]
				var twisted := face.dot(other) < 0.0
				for i in quad.size():
					var v: Array = quad[i]
					st.set_normal(other if twisted and i >= 3 else face)
					st.set_color(v[1])
					st.set_uv(v[2])
					st.add_vertex(v[0])
		previous = ring
	st.set_color(Color.WHITE)


func _spray(st: SurfaceTool, tip: Vector3, sprig: Vector3) -> void:
	var tint := Color("527331").lerp(Color("bdc853"), rng.randf()).srgb_to_linear()
	if frontage:
		tint = Color("344523").lerp(Color("90a54e"), rng.randf()).srgb_to_linear()
	for k in (72 if frontage else 48):
		var phi := k * 2.4
		var side := Vector3(cos(phi), 0.0, sin(phi))
		var offset := side * sqrt(rng.randf()) * 0.39 + Vector3.UP * rng.randf_range(-0.33, 0.35)
		var p := tip.lerp(sprig, rng.randf_range(0.35, 1.33)) + offset
		var along := (side + Vector3.UP * rng.randf_range(-1.4, 0.68)).normalized()
		var half_span := along * rng.randf_range(0.065, 0.122)
		if frontage:
			half_span *= 0.66
		var width := side.cross(Vector3.UP).rotated(along, rng.randf_range(-1.3, 1.3)) * half_span.length() * 0.72
		var normal := (offset.normalized() + Vector3.UP * 0.74).normalized()
		var phase := rng.randf() * TAU
		var colour := tint * rng.randf_range(0.58, 1.2) * clampf(p.y / 8.0, 0.55, 1.0)
		if frontage:
			# Broad shoulder, pointed tip and a crease down the midrib.
			var rib := p + normal * half_span.length() * 0.19
			var a := p - half_span
			var b := p + half_span
			for sign_side in [-1.0, 1.0]:
				var edge: Vector3 = p - half_span * 0.27 + width * sign_side
				var face: Vector3 = (normal + width.normalized() * 0.32 * sign_side).normalized()
				for v in [a, edge, rib, rib, edge, b]:
					st.set_color(colour * (0.74 if v == a else 1.0))
					st.set_normal(face)
					st.set_uv(Vector2(1.0 if v == b else 0.55, phase))
					st.add_vertex(v)
			continue
		for v in [p - half_span, p + width, p + half_span, p - half_span, p + half_span, p - width]:
			st.set_color(colour)
			st.set_normal(normal)
			st.set_uv(Vector2(1.0 if v == p + half_span else 0.55, phase))
			st.add_vertex(v)


func _grass(parent: Node3D, terrain: ValleyTerrain) -> void:
	var st := _surface()
	var patches := [
		Vector2(4.77, -14.1), Vector2(4.56, -11.5), Vector2(4.72, -10.5),
		Vector2(5.55, -7.43), Vector2(6.78, -7.34), Vector2(10.98, -7.36),
		Vector2(11.64, -7.45), Vector2(14.6, -7.42), Vector2(16.4, -7.45),
		Vector2(21.6, -7.25), Vector2(22.85, -6.92), Vector2(23.5, -7.4),
	]
	if frontage:
		patches.append_array([Vector2(3.48, -11.62), Vector2(3.98, -11.02),
			Vector2(4.14, -12.06), Vector2(7.23, -6.98), Vector2(10.64, -6.75)])
	for patch: Vector2 in patches:
		var lush := patch.x > 20.0 or patch.y < -10.0
		for clump in rng.randi_range(9, 26):
			var foot := patch + Vector2(rng.randfn(0.0, 0.33), rng.randfn(0.0, 0.14))
			if foot.x > 7.38 and foot.x < 10.5:
				continue
			var height := rng.randf_range(0.14, 0.57) * (1.25 if lush else 0.85)
			if frontage and patch.y > -7.1 and patch.x < 11.0:
				height *= 0.43
			var tint := Color("647233" if lush else "998445").lerp(Color("dcc482"), rng.randf()).srgb_to_linear()
			for j in 38:
				var face := Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU)
				var bent := rng.randf_range(0.08, 0.85)
				var x := foot.x + face.x * bent * 0.12
				var z := foot.y + face.z * bent * 0.12
				var p := Vector3(x, terrain.height(x, z) - 0.024, z)
				var h := height * rng.randf_range(0.68, 1.23)
				var mid := p + (Vector3.UP * 0.55 + face * bent * 0.2) * h
				var end := p + (Vector3.UP * (1.0 - bent * 0.48) + face * bent) * h
				var w := face.cross(Vector3.UP) * rng.randf_range(0.004, 0.011)
				var tone := tint * rng.randf_range(0.58, 1.15)
				var phase := rng.randf() * TAU
				for pt in [p - w, mid - w, p + w, p + w, mid - w, mid + w, mid - w, end, mid + w]:
					var t: float = (pt.y - p.y) / h
					st.set_color(tone * (0.26 + 0.95 * t))
					st.set_normal((face + Vector3.UP * 0.6).normalized())
					st.set_uv(Vector2(t * t * h, phase))
					st.add_vertex(pt)
	var mat := _material(WIND)
	mat.set_shader_parameter(&"grass", true)
	_draw(parent, "Bunchgrass", st.commit(), mat, 64.0)


func _dust(parent: Node3D, terrain: ValleyTerrain) -> void:
	var st := _surface()
	for i in 30:
		var x := rng.randf_range(2.5, 21.0)
		var z := rng.randf_range(-5.55, -3.2)
		var centre := Vector3(x, terrain.height(x, z) + 0.12, z)
		var phase := Color(rng.randf(), rng.randf(), 0.0)
		for uv in [Vector2.ZERO, Vector2.DOWN, Vector2.RIGHT, Vector2.RIGHT, Vector2.DOWN, Vector2.ONE]:
			st.set_color(phase)
			st.set_uv(uv)
			st.add_vertex(centre)
	var mi := _draw(parent, "RoadDust", st.commit(), _material(DUST), 42.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 5.0


func crown(kind: int) -> Array:
	return preload("res://src/art/occidental_crowns.gd").new().build(self, kind, foothills)
