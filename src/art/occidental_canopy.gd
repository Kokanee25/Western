extends RefCounted
## The wetter pockets at the crossing and along the back fences. The two
## old trees south of Main cast real moving shade over the wagon ruts.
const BLOCK := preload("res://src/art/occidental_block.gd")
# x, z, scale, yaw. Alternate the two crowns. Face the longer limbs away
# from the buildings, leaving the middle of the crossing open.
const SITES := [
	Vector4(-5.3, 6.1, 1.46, 0.66), Vector4(4.2, 6.1, 1.32, -0.52),
	Vector4(-5, -6.3, 1.08, -0.8), Vector4(-4.5, -23, 0.79, 2.6),
	Vector4(25, -30, 1.14, 0.45), Vector4(32, -34, 0.89, -0.45),
	Vector4(39, 11.2, 0.90, -0.9), Vector4(55, 11, 1.14, 0.92),
	Vector4(70.5, 10, 0.76, 1.9)
]
# Grass and silver sage collect along the edges where the wheels and
# hooves don't reach. x, z, patch radius, relative height.
const POCKETS := [
	Vector4(3.96, -12.0, 0.73, 0.94), Vector4(3.67, -15.4, 0.87, 1.23),
	Vector4(22.8, -7.1, 0.69, 0.93), Vector4(23.7, -7.4, 0.56, 0.58),
	Vector4(25.2, -13.8, 1.32, 1.4), Vector4(29.4, -17.2, 1.53, 1.55),
	Vector4(33.1, -21.2, 1.28, 1.47), Vector4(40.6, -7.4, 0.7, 1.05),
	Vector4(41.2, -12.1, 0.6, 1.38), Vector4(41.1, -16.1, 0.73, 1.23),
	Vector4(41.3, -18.5, 0.51, 1.05), Vector4(65.7, -6.5, 0.67, 0.98),
	Vector4(9.1, 6.21, 0.56, 0.75), Vector4(23.2, 8.65, 0.74, 1.16),
	Vector4(26.5, 8.4, 1.06, 1.12), Vector4(30, 8.9, 0.97, 0.98),
	Vector4(35.5, 8.61, 1.2, 1.32), Vector4(37.3, 7.4, 0.83, 1.14),
	Vector4(44.3, 6.08, 0.62, 0.83), Vector4(61.93, 6.31, 0.68, 0.76)
]


static func dress(grove: Node3D, street: ValleyStreetDressing) -> void:
	var block := grove.get_node("EastBlock")
	if block.has_node("Canopy"):
		return
	var group := Node3D.new()
	group.name = "Canopy"
	block.add_child(group)
	var patches := POCKETS.duplicate()
	for i in SITES.size():
		var s: Vector4 = SITES[i]
		var original := grove.get_node_or_null("Cottonwood%d" % (1 - i % 2))
		if not original:
			continue
		var at := BLOCK._site(street, Vector2(s.x, s.y), 0.3 * s.z, "cottonwood")
		if not at.is_finite():
			continue
		var tree := original.duplicate() as StaticBody3D
		tree.name = "Crossing%d" % i
		group.add_child(tree)
		tree.global_position = at
		tree.rotation.y = s.w
		for part in ["Bark", "Leaves"]:
			tree.get_node(part).scale = Vector3.ONE * s.z
		# Keep transforms rigid and resize only this tree's trunk collider.
		var hit := tree.find_children("*", "CollisionShape3D", false, false)[0] as CollisionShape3D
		var trunk := hit.shape.duplicate() as CylinderShape3D
		trunk.radius *= s.z
		trunk.height *= s.z
		hit.shape = trunk
		hit.position.y *= s.z
		patches.append(root_patch(s))
	# Both originals and their copies share one local wind material.
	var leaves := grove.get_node_or_null("Cottonwood0/Leaves") as MeshInstance3D
	if leaves:
		leaves.material_override.set_shader_parameter(&"canopy", true)
	_understory(group, patches)


static func root_patch(site: Vector4) -> Vector4:
	return Vector4(site.x, site.y, minf(1.2, absf(site.y) - 5.25), site.z)


## Fit the scans to a height in metres so grass fills the gaps below the sage.
static func _understory(group: Node3D, patches: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 188204
	var scatter := ValleyScatter.new()
	for shrub in [true, false]:
		var kind := "wild_rooibos_bush" if shrub else "grass_medium_01"
		var plant := {"saturation": 0.42, "brightness": 1.12, "bend": 0.55, "foot_dark": 0.83,
			"recolour": [0.40, 0.425, 0.29] if shrub else [0.64, 0.55, 0.30],
			"vary": 0.24, "recolour_mix": 0.58, "translucency": 0.32}
		for piece in (["b", "d"] if shrub else ["large_b_lod0", "tall_a_lod0", "mid_a_lod0"]):
			var mesh := load("res://assets/props/scans/%s/%s_%s_near.res" % [kind, kind, piece]) as Mesh
			var points := samples(mesh, patches, shrub, rng)
			if points.is_empty():
				continue
			var batch := MultiMesh.new()
			batch.transform_format = MultiMesh.TRANSFORM_3D
			batch.mesh = scatter._tinted(mesh, [1.0, 0.98, 0.93], {"name": kind, "plant": plant, "range": 85, "fade": 14})
			batch.instance_count = points.size()
			for i in points.size():
				batch.set_instance_transform(i, points[i])
			var node := MultiMeshInstance3D.new()
			node.name = kind + "_" + piece
			node.multimesh = batch
			node.visibility_range_end = 100.0
			group.add_child(node)
	scatter.free()


static func samples(mesh: Mesh, patches: Array, shrub: bool, rng: RandomNumberGenerator) -> Array[Transform3D]:
	var land := ValleyTerrain.main()
	var centre := mesh.get_aabb().get_center()
	var height := mesh.get_aabb().end.y
	var points: Array[Transform3D] = []
	for patch: Vector4 in patches:
		var anchor := Vector2(patch.x, patch.y)
		if not ValleyRegion.has(anchor, 15.0):
			continue
		for j in (2 if shrub else 9):
			var p := anchor + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * patch.z
			if absf(p.y) < 5.1 or absf(p.x) < 2.7:
				continue
			var h := rng.randf_range(0.35, 0.85) if shrub else rng.randf_range(0.16, 0.49)
			var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * (h * patch.w / height))
			var pos := Vector3(p.x, land.height(p.x, p.y) - 0.035, p.y)
			points.append(Transform3D(basis, pos - basis * Vector3(centre.x, 0, centre.z)))
	return points
