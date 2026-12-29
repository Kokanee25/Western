extends RefCounted
## The east block, from the corner saloon to the hotel. All measurements
## are metres in the valley. The lot stays open behind the wagon.
const TRIM := preload("res://src/art/occidental_threshold.gd")
const TREES := preload("res://src/art/valley_trees.gd")
const CANVAS := preload("res://src/art/occidental_canvas.gdshader")
const Sheet := preload("res://src/art/tear_canvas.gd")
const IRON := Color("393630")


const POSTS := [9.0, 26.0, 44.0, 62.0]
const TREELINE := [Vector2(2.8, -16.5), Vector2(30, -17.3), Vector2(33.8, -21.4),
		Vector2(40, -6.2), Vector2(65.9, -6.05)]
const LOADS := [
	# Team feed at the trough, freight beside the saloon's delivery wagon.
	{"kit": "hay_bale", "x": 25.1, "z": -7.3, "pile": "feed", "rows": 2, "layer": 0.45, "yaw": -7},
	{"kit": "hay_bale", "x": 26.13, "z": -7.12, "pile": "feed", "yaw": -13},
	{"kit": "feed_sack", "x": 25.44, "z": -6.78, "pile": "feed", "yaw": 8},
	{"kit": "crate", "x": 29.2, "z": -10.22, "pile": "dock", "rows": 2, "layer": 0.60, "yaw": 8},
	{"kit": "crate", "x": 29.92, "z": -10.25, "pile": "dock", "yaw": -4},
	{"kit": "coffee_sack", "x": 30.58, "z": -10.31, "pile": "dock", "yaw": 16},
	{"kit": "grain_sacks", "x": 31.36, "z": -10.5, "pile": "dock", "yaw": -6},
	{"kit": "wagon_wheel", "x": 34.0, "z": -11.4, "yaw": 11},
	# Stores beside the jail's yard wall.
	{"kit": "crate", "x": 24.2, "z": 9.1, "pile": "stores", "rows": 2, "layer": 0.60},
	{"kit": "water_barrel", "x": 25.07, "z": 9.18, "pile": "stores"},
	{"kit": "tin_pail", "x": 25.68, "z": 9.08, "pile": "stores", "yaw": -21},
]


static func dress(saloon: Node3D, street: ValleyStreetDressing, grove: Node3D) -> void:
	if grove.has_node("EastBlock"):
		return
	var block := Node3D.new()
	block.name = "EastBlock"
	grove.add_child(block)
	_awnings(saloon, "--occidental-canvas" in OS.get_cmdline_user_args())
	_line(block, street)
	for load_spec in LOADS:
		street._entry(load_spec, "street")
	_shade(block, street, grove)
	_litter(block)
	# Match the other teams to the rail without adding any more high-poly meshes.
	for horse: Horse in street.horses:
		var x := horse.global_position.x
		if x > 0.0 and x < 65.0 and horse.parts.coat.mesh.resource_path != Horse.DIR + "occidental_coat.res":
			preload("res://src/art/occidental_patina.gd").shade(horse, roundi(x * 2.0))
	TRIM.scatter_patches(block, [
		Vector2(2.7,-16.3), Vector2(4.82,-17.3), Vector2(4.79,-19.6),
		Vector2(16.1,-7.38), Vector2(17.58,-7.31), Vector2(19.98,-7.36),
		Vector2(22.1,-7.39), Vector2(23.28,-7.16), Vector2(24.36,-7.32),
		Vector2(26.66,-7.24), Vector2(23.94,-11.4), Vector2(26.6,-12.1),
		Vector2(28.57,-10.48), Vector2(31.9,-11.12), Vector2(30.26,-17.16),
		Vector2(39.77,-6.45), Vector2(40.12,-7.12), Vector2(41.56,-11.5),
		Vector2(42.14,-7.49), Vector2(65.8,-6.13), Vector2(9.1,6.05),
		Vector2(15.6,7.33), Vector2(18.2,7.35), Vector2(20.15,8.84),
		Vector2(23.48,9.16), Vector2(26.13,6.08), Vector2(26.4,9.27),
		Vector2(30.0,9.2), Vector2(33.84,7.2), Vector2(35.43,7.15),
		Vector2(37.86,7.35), Vector2(44.13,6.14), Vector2(61.9,5.96)
	])


## Chaff at the feeding places, a few curled leaves caught against the
## trough and wheel tracks. One draw, no new collision or shadow casters.
static func _litter(block: Node3D) -> void:
	var land := ValleyTerrain.main()
	var rng := RandomNumberGenerator.new()
	rng.seed = 188208
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var patches := [Vector2(13.2,-5.6), Vector2(19.2,-6.6), Vector2(25.4,-6.6),
			Vector2(29.5,6.1), Vector2(31.2,-9.7), Vector2(22.8,-6.8), Vector2(5.2,-6.6),
			Vector2(39.9,-5.9), Vector2(4.15,-12.25)]
	for j in patches.size():
		var patch: Vector2 = patches[j]
		var leaf := j >= 5
		for i in (85 if leaf else 210):
			var x := patch.x + rng.randfn(0, 0.96)
			var z := patch.y + rng.randfn(0, 0.45)
			var p := Vector3(x, land.height(x,z) + 0.009, z)
			var dir := Vector3.RIGHT.rotated(Vector3.UP, rng.randf_range(0, TAU))
			var u := dir * rng.randf_range(0.024, 0.053 if leaf else 0.127)
			var v := dir.cross(Vector3.UP) * (0.022 if leaf else 0.004)
			var tint := Color("665030" if leaf else "986f3b").lerp(Color("ceac59" if leaf else "edce86"), rng.randf())
			st.set_color(tint.srgb_to_linear())
			st.set_normal(Vector3.UP)
			var mid := p + Vector3.UP * rng.randf_range(0.004, 0.015)
			for point in [p-u, mid+v, p+u, p+u, mid-v, p-u]:
				st.add_vertex(point)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 1.0
	var litter := MeshInstance3D.new()
	litter.name = "Chaff"
	litter.mesh = st.commit()
	litter.material_override = mat
	litter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	litter.visibility_range_end = 48
	block.add_child(litter)


static func _site(street: ValleyStreetDressing, point: Vector2, radius: float, label: String) -> Vector3:
	if not ValleyRegion.has(point, 15.0):
		return Vector3.INF
	street._group += 1
	var p := Vector3(point.x, ValleyTerrain.main().height(point.x, point.y), point.y)
	var rect := Rect2(-radius, -radius, 2.0 * radius, 2.0 * radius)
	return p if street._check(rect, Transform3D(Basis.IDENTITY, p), "street", label) else Vector3.INF


## Share the two scanned-bark crowns and wind material. Turn branches
## away from the hotel's west corner and keep the saloon lane clear.
static func _shade(block: Node3D, street: ValleyStreetDressing, grove: Node3D) -> void:
	for i in TREELINE.size():
		var original := grove.get_node_or_null("Cottonwood%d" % (i % 2))
		if not original:
			continue
		var p := _site(street, TREELINE[i], 0.32, "cottonwood")
		if not p.is_finite():
			continue
		var tree := original.duplicate() as StaticBody3D
		tree.name = "Shade%d" % i
		block.add_child(tree)
		tree.global_position = p
		tree.rotation.y = [0.35, 1.2, -0.63, 2.9, -1.73][i]
		var scale: float = [0.84, 1.08, 0.73, 0.91, 0.82][i]
		for mesh: MeshInstance3D in [tree.get_node("Bark"), tree.get_node("Leaves")]:
			mesh.scale = Vector3.ONE * scale


## Use the game's telegraph model, with two slack wires through the
## insulators. Each shaft has one body. No wire crosses an omitted pole.
static func _line(block: Node3D, street: ValleyStreetDressing) -> void:
	var previous := Vector3.INF
	var timber := TRIM._wood(Color("856748"))
	var wire := TRIM._metal(IRON, 0.53)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var spans := 0
	for x: float in POSTS:
		var p := _site(street, Vector2(x, 6.0), 0.13, "telegraph")
		if not p.is_finite():
			previous = p
			continue
		var pole := StaticBody3D.new()
		pole.name = "Telegraph%d" % int(x)
		block.add_child(pole)
		pole.global_position = p
		pole.rotation.y = PI * 0.5
		PropModels.telegraph_pole(pole)
		for piece in pole.get_children():
			if piece is MeshInstance3D and piece.name in [&"Pole", &"Arm"]:
				piece.material_override = timber
		var hit := CollisionShape3D.new()
		var shaft := BoxShape3D.new()
		shaft.size = Vector3(0.20, 7.0, 0.20)
		hit.shape = shaft
		hit.position.y = 3.5
		pole.add_child(hit)
		if previous.is_finite():
			for side: float in [-0.55, 0.55]:
				var start := previous + Vector3(0, 6.74, side)
				var a := start
				for k in range(1, 25):
					var t := k / 24.0
					var b := start + (p - previous) * t - Vector3.UP * (1.82 + side * 0.36) * t * (1.0 - t)
					TREES._limb(st, a, b, 0.012, 0.012, 5, 1, true)
					a = b
			spans += 1
		previous = p
	if spans:
		var line := MeshInstance3D.new()
		line.name = "Wires"
		line.mesh = st.commit()
		line.material_override = wire
		block.add_child(line)


## A separate frame on each of the three street beams. The sign above
## the stair and the corner facing the cross street stay clear.
static func _awnings(saloon: Node3D, live := false) -> void:
	var cloth := ShaderMaterial.new()
	cloth.shader = CANVAS
	cloth.set_shader_parameter(&"noise_map", MaterialLibrary.noise())
	var iron := TRIM._metal(IRON, 0.62)
	var mesh := _canvas()
	for i in 3:
		var beam: StructureMember = saloon.get_member("%s/street/beam/%d" % [saloon.structure_id, i])
		if not beam or beam.has_node("Sunshade"):
			continue
		var frame := Node3D.new()
		frame.name = "Sunshade"
		beam.add_child(frame)
		frame.global_transform = Transform3D(Basis.IDENTITY, beam.global_position + Vector3(0, 0.06, 0.084))
		var reach: float = [0.91, 1.0, 0.96][i]
		var contact: Sheet
		var roller := frame
		var lettering := Vector3(0, -0.696, 1.224)
		if live:
			contact = Sheet.new()
			roller = contact.rack.build(frame, iron)
			lettering -= roller.position
		else:
			for side in [-1.0, 1.0]:
				var x: float = side * 1.39
				TRIM._piece(frame, Vector3(0.048, 0.63, 0.052), Vector3(x,-0.47,-0.025), iron)
				var arm := TRIM._piece(frame, Vector3(0.03, 0.036, 1.20), Vector3(x,-0.631,0.586), iron)
				arm.rotation.x = -0.125
			TRIM._piece(frame, Vector3(3.02, 0.05, 0.05), Vector3(0,-0.569,1.168), iron)
			TRIM._join(frame)
		var cover := MeshInstance3D.new()
		cover.name = "Ticking"
		cover.mesh = mesh
		cover.material_override = cloth
		cover.visibility_range_end = 75
		frame.add_child(cover)
		TRIM._text(roller, ["ROOMS", "LAGER BEER", "FINE WINES"][i],
				lettering, 1.18 if i == 0 else 1.98, Color("f5ddad"))
		frame.scale.z = reach
		if live:
			contact.fit(cover)


static func _canvas() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stride := Sheet.COLUMNS + 1
	for row in Sheet.ROWS + 5:
		var t := minf(1.0, float(row) / Sheet.ROWS)
		var hang := maxf(0.0, (row - Sheet.ROWS) / 4.0)
		for k in stride:
			var u := float(k) / Sheet.COLUMNS
			var fold := sin(u * TAU * 8.0)
			var scallop := 0.5 - cos(u * TAU * 8.0) * 0.5
			var fall := Sheet.sag(u, t)
			var hem := 0.31 * hang + 0.055 * scallop * hang * hang
			st.set_uv(Vector2(u, t + hang))
			st.set_smooth_group(1 if row > Sheet.ROWS else 0)
			st.add_vertex(Vector3((u - 0.5) * Sheet.WIDTH, -fall - hem, Sheet.DEPTH * t + 0.01 * fold * hang))
			if row and k:
				var n := row * stride + k
				for index in [n - stride - 1, n - stride, n, n - stride - 1, n, n - 1]:
					st.add_index(index)
	st.generate_normals()
	return st.commit()
