extends RefCounted
## Main Street trial. The north walk ends at z = -7.65. Keep the flight of steps
## centred at x = 8.9 clear. Each group follows a sheltered bit of the walk,
## with stones spilling further into the road than the dry bunch grass.
const PATCHES := [
	Vector2(5.8, 0.35), Vector2(6.8, 0.42),
	Vector2(10.9, 0.38), Vector2(11.85, 0.55), Vector2(13.3, 0.27),
	Vector2(15.55, 0.46), Vector2(16.85, 0.58), Vector2(19.8, 0.29),
]


static func samples(kind: String, cell: Rect2) -> Array[Vector4]:
	var out: Array[Vector4] = []
	if kind != "pebbles" and kind != "grasstwo":
		return out
	if not cell.intersects(Rect2(5.0, -7.65, 16.0, 1.6)):
		return out
	var stones := kind == "pebbles"
	var rng := RandomNumberGenerator.new()
	rng.seed = 1882 if stones else 1883
	for patch: Vector2 in PATCHES:
		var count := rng.randi_range(11, 23) if stones else rng.randi_range(3, 7)
		for i in count:
			var x := patch.x + rng.randf_range(-patch.y, patch.y)
			var spread := pow(rng.randf(), 2.4)
			var z := -7.55 + spread * (1.3 if stones else 0.28)
			var scale := rng.randf_range(0.24, 1.1) if stones else rng.randf_range(1.45, 3.35)
			var yaw := rng.randf() * TAU
			if cell.has_point(Vector2(x, z)):
				out.append(Vector4(x, z, scale, yaw))
	return out


## Keep the normal valley batches untouched. Only these few metres cast
## small-object shadows, with varied dusty stone and sun-bleached grass.
static func verge_mesh(source: Mesh, kind: String, piece: int) -> Mesh:
	var mesh := source.duplicate() as Mesh
	for surface in mesh.get_surface_count():
		var mat := mesh.surface_get_material(surface).duplicate() as Material
		if kind == "pebbles" and mat is StandardMaterial3D:
			var colours := [Color("908274"), Color("b49f89"), Color("76685a")]
			mat.albedo_color *= colours[piece % colours.size()]
		elif mat is ShaderMaterial:
			var blades := [Color("9e9c60"), Color("c7b073"), Color("858751")]
			mat.set_shader_parameter(&"tint", blades[piece % blades.size()])
			mat.set_shader_parameter(&"foot_dark", 0.66)
			mat.set_shader_parameter(&"translucency", 0.22)
		mesh.surface_set_material(surface, mat)
	return mesh
