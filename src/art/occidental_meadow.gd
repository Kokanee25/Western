extends RefCounted
## Late summer. Low silver leaves sit below the bunchgrass and dry
## seed heads rise above it. x, z, spread along the street, mature height.
const BEDS := [
	Vector4(3.7,-11.36,0.64,0.82), Vector4(4.18,-14.45,0.72,0.63),
	Vector4(5.36,-7.19,0.34,0.64), Vector4(7.34,-6.88,0.28,0.54),
	Vector4(10.66,-6.92,0.52,0.73), Vector4(11.72,-7.18,0.48,0.54),
	Vector4(13.72,-7.29,0.48,0.39), Vector4(16.86,-7.12,0.86,0.58),
	Vector4(18.31,-6.94,0.29,0.32), Vector4(21.72,-6.9,0.35,0.68),
	Vector4(22.66,-6.64,0.68,0.92), Vector4(23.83,-7.07,0.56,0.54),
	Vector4(25.02,-11.42,1.02,0.83), Vector4(30.54,-15.04,1.38,0.86),
	Vector4(33.22,-8.28,0.72,0.64), Vector4(40.15,-6.22,0.6,0.88),
	Vector4(4.55,6.38,0.68,0.69), Vector4(9.52,6.08,0.86,0.74),
	Vector4(15.13,7.26,1.19,0.65), Vector4(18.84,7.24,0.83,0.88),
	Vector4(29.72,8.73,1.13,0.67), Vector4(31.42,8.82,0.85,0.53),
]


static func plant(grove: Node3D) -> void:
	var block := grove.get_node("EastBlock")
	if block.has_node("SeedHeads"):
		return
	for i in 2:
		var tree := grove.get_node_or_null("Cottonwood%d" % i)
		if tree:
			var bark: StandardMaterial3D = tree.get_node("Bark").material_override
			bark.albedo_color = Color("837768") if i == 0 else Color("78695a")
			tree.get_node("Leaves").material_override.set_shader_parameter(&"summer", true)
	var grass := grove.get_node("Bunchgrass") as MeshInstance3D
	var mi := MeshInstance3D.new()
	mi.name = "SeedHeads"
	mi.mesh = meadow(ValleyTerrain.main())
	# One material for the old blades and the new stems, with the same
	# gust and fixed time in the stills. The roots never sway.
	mi.material_override = grass.material_override
	mi.material_override.set_shader_parameter(&"summer", true)
	mi.visibility_range_end = 58.0
	mi.extra_cull_margin = 0.15
	block.add_child(mi)


static func meadow(terrain: ValleyTerrain) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 188207
	for bed: Vector4 in BEDS:
		for j in ceili(18 * bed.z):
			var x := bed.x + rng.randf_range(-bed.z, bed.z)
			var z := bed.y + rng.randf_range(-0.29, 0.29)
			var root := Vector3(x, terrain.height(x, z) - 0.048, z)
			var h := bed.w * rng.randf_range(0.54, 1.18)
			var green := Color("44522e").lerp(Color("98a06b"), rng.randf()).srgb_to_linear()
			var straw := Color("987235").lerp(Color("dac185"), rng.randf()).srgb_to_linear()
			for k in 23:
				var out := Vector3.RIGHT.rotated(Vector3.UP, k * 2.4 + j)
				var side := out.cross(Vector3.UP)
				var phase := rng.randf() * TAU
				var tall := k < 7
				var r := h * rng.randf_range(0.67, 1.0)
				var reach := out * r * rng.randf_range(0.08, 0.43)
				var tip := root + reach + Vector3.UP * r
				if tall:
					var joint := root.lerp(tip, 0.73) - reach * 0.18
					_strip(st, root, joint, side, 0.0035, 0.002, straw, 0.0, r * 0.5, phase)
					_strip(st, joint, tip, side, 0.002, 0.0007, straw, r * 0.5, r, phase)
					# Alternating husks. All parts of the stalk share phase.
					for m in 9:
						var t := m * 0.1
						var p := joint.lerp(tip, t)
						var dir := out.rotated(Vector3.UP, 2.4 * m)
						var end := p + (Vector3.UP + dir * (0.86 - t * 0.6)) * r * 0.068
						var flex := r * (0.5 + t * 0.5)
						_strip(st, p, end, dir.cross(Vector3.UP), 0.005, 0.001, straw * 1.26, flex, flex, phase)
				else:
					# Arch the lance-shaped leaves, with a crease at the midrib.
					var mid := root + (out * 0.16 + Vector3.UP * 0.26) * r
					var end := root + (out * 0.38 + Vector3.UP * rng.randf_range(0.13,0.51)) * r
					var span := rng.randf_range(0.014, 0.039)
					for sign_side: float in [-1.0, 1.0]:
						var edge := mid + (side * sign_side - Vector3.UP * 0.34) * span
						var face := (Vector3.UP + out * 0.56 + side * sign_side * 0.44).normalized()
						for pt: Vector3 in [root, mid, edge, edge, mid, end]:
							var f := 0.0 if pt == root else 0.25 if pt == end else 0.12
							st.set_normal(face)
							st.set_uv(Vector2(f * r, phase))
							st.set_color(green * (0.18 + f * 4.3))
							st.add_vertex(pt)
	return st.commit()


static func _strip(st: SurfaceTool, a: Vector3, b: Vector3, side: Vector3, w: float, tip: float,
		tone: Color, start: float, finish: float, phase: float) -> void:
	st.set_normal((side.cross(b - a).normalized() + Vector3.UP * 0.6).normalized())
	for i in [0, 2, 1, 1, 2, 3]:
		var t := start if i < 2 else finish
		st.set_uv(Vector2(t, phase))
		st.set_color(tone * (0.26 + smoothstep(0.0, 0.48, t)))
		var radius := w if i < 2 else tip
		st.add_vertex((a if i < 2 else b) + side * (radius if i % 2 == 0 else -radius))
