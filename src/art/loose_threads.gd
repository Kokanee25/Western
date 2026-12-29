extends MeshInstance3D
## A narrow fan of warp threads at each torn edge. Rebuild one batch while
## the flap swings, then leave only the same wind shader that moves its hem.
var _solver: SolverCloth
var _edge: Array[int]
var _uv: PackedVector2Array
var _seed: int


func attach(parent: Node3D, solver: SolverCloth, anchors: Array[int], tex: PackedVector2Array,
		points: PackedVector3Array, fabric: ShaderMaterial, seed_value: int) -> void:
	_solver = solver
	_edge = anchors
	_uv = tex
	_seed = seed_value
	name = "Fringe"
	material_override = fabric
	visibility_range_end = 16.0
	extra_cull_margin = 1.4
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(self, true)
	process_physics_priority = 1
	_draw(points)
	set_physics_process(solver != null)


func _physics_process(_dt: float) -> void:
	_draw(_solver.points_now())
	if _solver.resting:
		set_physics_process(false)


func _draw(points: PackedVector3Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for id in _edge:
		var root := points[id]
		var uv := _uv[id]
		for strand in rng.randi_range(2, 4):
			var width := rng.randf_range(0.0011, 0.0031)
			var span := rng.randf_range(0.013, 0.062)
			if rng.randf() < 0.13:
				span *= 2.1
			var tip := root + Vector3(rng.randf_range(-0.42, 0.42), -1, rng.randf_range(-0.38, 0.38)) * span
			var mid := (root + tip) * 0.5 + Vector3(rng.randf_range(-0.011, 0.011), 0, 0.005)
			var across := Vector3(width, 0, width * rng.randf_range(-1.0, 1.0))
			for k in [0, 1, 2, 2, 1, 3, 2, 3, 4]:
				var t := float(k >> 1) * 0.5
				st.set_uv(uv)
				st.set_uv2(Vector2(t, 1.0))
				st.set_normal(Vector3.BACK)
				var pos := root if k < 2 else (mid if k < 4 else tip)
				st.add_vertex(pos + across * (1.0 - t) * (-1.0 if k % 2 else 1.0))
	var batch := mesh as ArrayMesh
	if batch:
		batch.clear_surfaces()
	mesh = st.commit(batch)
