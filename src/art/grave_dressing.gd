class_name GraveDressing
extends RefCounted
## A new grave's dressing (#2163, the funeral at dawn: the scene's own stand-ins were stacked boxes, the first
## thing a camera at the graveside saw): the spoil heaped at the grave's head and the gravedigger's spade stood
## in it. Drawn only: the funeral keeps its own body under the heap (src/missions/funeral.gd).
##
## The heap is a ridge of loose earth at its angle of repose (about 37 degrees: dry sandy loam; a heap
## `size.y` high stands on a footprint about 2.7 times that wide), its long way along z, broken by the
## barrow loads it was tipped in and the clods on it, damp and dark where it was last thrown and drying
## pale on the clods' tops. Seeded: the same heap every run. The hole's lip (`rim`), loose `clods`, and an old
## grave's settled `mound` (the cemetery's) are the same earth.

## Fresh-dug subsoil, damp, and the same dried on a clod's top.
const DAMP := Color(0.15, 0.108, 0.072)
const DRY := Color(0.33, 0.235, 0.15)
## The yard's settled earth (Cemetery's), for an old grave's mound and where a heap's spill thins out onto it.
## (Warmer than Cemetery's old 0.45, 0.37, 0.28: beside the ground's own drawn earth that read as grey.)
const YARD := Color(0.45, 0.31, 0.2)
const HANDLE := Color(0.46, 0.40, 0.31)
const IRON := Color(0.16, 0.15, 0.14)


## The heap, its middle on the ground at the node's origin: `size` its footprint (x across, z along) and
## its height. Past its foot the spill thins out over a quarter of its half-width more, in crumbs (the mesh dips
## under the ground between them, so its edge is ragged, not a line), and `clods` lie on it and round it.
static func heap(size: Vector3, seed_n := 1882) -> MeshInstance3D:
	var big := FastNoiseLite.new()
	big.seed = seed_n
	big.frequency = 1.3
	big.fractal_octaves = 2
	var clod := FastNoiseLite.new()
	clod.seed = seed_n + 7
	clod.frequency = 7.0
	clod.fractal_octaves = 3
	var grit := FastNoiseLite.new()
	grit.seed = seed_n + 11
	grit.frequency = 23.0
	grit.fractal_octaves = 2
	var nx := 52
	var nz := 80
	var hx := size.x * 0.5 * SPILL
	var hz := size.z * 0.5 + size.x * 0.5 * (SPILL - 1.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for j in nz + 1:
		for i in nx + 1:
			var x := lerpf(-hx, hx, float(i) / nx)
			var z := lerpf(-hz, hz, float(j) / nz)
			var h := _heap_h(x, z, size, big, clod, grit)
			# Damp in the hollows and where it was last thrown, drying pale on the lumps' tops and out on the spill.
			var lump := clod.get_noise_2d(x, z) + 0.6 * grit.get_noise_2d(x, z)
			var dry := smoothstep(-0.15, 0.5, lump) * 0.75 + 0.25 * smoothstep(-0.2, 0.3, big.get_noise_2d(x * 2.0 + 31.0, z * 2.0 - 17.0))
			var out := _heap_d(x, z, size, big)
			var col := DAMP.lerp(DRY, clampf(dry, 0.0, 1.0) * 0.75)
			st.set_color(col.lerp(YARD.darkened(0.25), smoothstep(0.95, SPILL, out) * 0.7))
			st.set_uv(Vector2(float(i) / nx, float(j) / nz))
			st.add_vertex(Vector3(x, h, z))
	for j in nz:
		for i in nx:
			var a := j * (nx + 1) + i
			var b := a + 1
			var c := a + nx + 1
			var e := c + 1
			st.add_index(a)
			st.add_index(b)
			st.add_index(c)
			st.add_index(b)
			st.add_index(e)
			st.add_index(c)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "EarthHeap"
	mi.mesh = st.commit()
	mi.material_override = _earth()
	# Its clods: on its slopes and rolled out past its foot.
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_n + 23
	var spots: Array[Vector3] = []
	while spots.size() < 110:
		var p := Vector2(rng.randf_range(-hx, hx), rng.randf_range(-hz, hz))
		var d := _heap_d(p.x, p.y, size, big)
		# (Most at the foot, where they roll to; few near the crest.)
		if d > SPILL + 0.12 or rng.randf() > smoothstep(0.1, 0.95, d):
			continue
		spots.append(Vector3(p.x, maxf(_heap_h(p.x, p.y, size, big, clod, grit), 0.0), p.y))
	mi.add_child(clods(spots, seed_n + 29))
	return mi


## How far the spill runs past a heap's foot, as a share of its half-width.
const SPILL := 1.25


## How far out from a heap's crest line a point is: 0 on it, 1 at its foot (wandering: barrow loads tipped side by
## side).
static func _heap_d(x: float, z: float, size: Vector3, big: FastNoiseLite) -> float:
	var hx := size.x * 0.5
	var crest := maxf(size.z * 0.5 - hx, 0.0)
	return Vector2(x, z - clampf(z, -crest, crest)).length() / hx + 0.16 * big.get_noise_2d(x, z)


## A heap's height at a point: a straight slope to a rounded crest (a hyperbola: the crest's radius about a
## seventh of the slope), lumps and grit on it; past its foot a thin spill that the lumps lift over the ground
## here and there.
static func _heap_h(x: float, z: float, size: Vector3, big: FastNoiseLite, clod: FastNoiseLite, grit: FastNoiseLite) -> float:
	var d := _heap_d(x, z, size, big)
	var up := clampf(1.0 - d, 0.0, 1.0)
	var h := size.y * (1.0 - sqrt((1.0 - up) * (1.0 - up) + 0.02)) / (1.0 - sqrt(0.02))
	var lumps := 0.05 * clod.get_noise_2d(x, z) + 0.018 * grit.get_noise_2d(x, z)
	if up > 0.0:
		return maxf(h + lumps * smoothstep(0.0, 0.2, up) + 0.35 * lumps * (1.0 - smoothstep(0.0, 0.2, up)), 0.004)
	var t := clampf((d - 1.0) / (SPILL - 1.0), 0.0, 1.0)
	return lerpf(0.004, -0.03, t) + 0.6 * lumps


## Loose earth's one material: its colour is in the vertices (or a clod's own).
static func _earth() -> StandardMaterial3D:
	if _earth_mat == null:
		_earth_mat = StandardMaterial3D.new()
		_earth_mat.vertex_color_use_as_albedo = true
		_earth_mat.roughness = 1.0
		_earth_mat.metallic_specular = 0.1
	return _earth_mat

static var _earth_mat: StandardMaterial3D
static var _clod_mesh: ArrayMesh
static var _mounds := {}


## Clods of dug earth at `spots` (each on the surface it lies on), 4 to 12 cm, no two alike in size or lie: one
## drawn batch (a MultiMesh of one lump, turned and squashed).
static func clods(spots: Array[Vector3], seed_n := 1882) -> MultiMeshInstance3D:
	if _clod_mesh == null:
		# A lump: a coarse ball knocked out of round.
		var ball := SphereMesh.new()
		ball.radius = 0.5
		ball.height = 1.0
		ball.radial_segments = 7
		ball.rings = 4
		var arrays := ball.get_mesh_arrays()
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var knock := FastNoiseLite.new()
		knock.seed = 5
		knock.frequency = 1.6
		for k in verts.size():
			verts[k] *= 1.0 + 0.3 * knock.get_noise_3dv(verts[k] * 2.0)
		arrays[Mesh.ARRAY_VERTEX] = verts
		var st := SurfaceTool.new()
		st.create_from_arrays(arrays)
		st.generate_normals()
		_clod_mesh = st.commit()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_n
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _clod_mesh
	mm.instance_count = spots.size()
	for k in spots.size():
		var size := rng.randf_range(0.04, 0.075) * (1.6 if rng.randf() < 0.15 else 1.0)
		var basis := Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, rng.randf_range(-0.5, 0.5)))
		basis = basis.scaled(Vector3(size * rng.randf_range(0.8, 1.4), size * rng.randf_range(0.5, 0.8), size))
		mm.set_instance_transform(k, Transform3D(basis, spots[k] + Vector3.UP * size * 0.2))
		mm.set_instance_color(k, DAMP.lerp(DRY, rng.randf_range(0.0, 0.55)))
	var mi := MultiMeshInstance3D.new()
	mi.name = "Clods"
	mi.multimesh = mm
	mi.material_override = _earth()
	return mi


## The hole's lip (the funeral's hole is a dark patch on undug ground: with a crisp edge it reads as a cloth laid
## on the yard): a ragged bank of the same earth round a hole `size` (x, z): broken ground and what fell back
## off the spades, from a hand to two hands wide (about `width`) and a few centimetres high, crumbling a little
## way in over the hole's edge (no more than 5 cm: the edge is not a ruled line), with clods on it.
static func rim(size: Vector2, width := 0.34, seed_n := 1882) -> MeshInstance3D:
	var n := FastNoiseLite.new()
	n.seed = seed_n + 3
	n.frequency = 5.0
	n.fractal_octaves = 3
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var hx := size.x * 0.5
	var hz := size.y * 0.5
	# Round the hole, by the clock seen from above: each point of its edge and which way is out from it.
	var ring: Array[Vector2] = []
	var outs: Array[Vector2] = []
	var step := 0.05
	for i in int(size.x / step):
		ring.append(Vector2(-hx + i * step, -hz))
		outs.append(Vector2(-1.0 if i == 0 else 0.0, -1.0).normalized())
	for i in int(size.y / step):
		ring.append(Vector2(hx, -hz + i * step))
		outs.append(Vector2(1.0, -1.0 if i == 0 else 0.0).normalized())
	for i in int(size.x / step):
		ring.append(Vector2(hx - i * step, hz))
		outs.append(Vector2(1.0 if i == 0 else 0.0, 1.0).normalized())
	for i in int(size.y / step):
		ring.append(Vector2(-hx, hz - i * step))
		outs.append(Vector2(-1.0, 1.0 if i == 0 else 0.0).normalized())
	var count := ring.size()
	# Across the bank: in over the edge, the edge, its crest, its back, its ragged foot under the ground.
	var across: Array[float] = [-1.0, 0.0, 0.22, 0.5, 0.78, 1.0]
	var lumps: Array[Vector3] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_n + 31
	for i in count:
		var p := ring[i]
		var out := outs[i]
		var w := width * (0.7 + 0.9 * absf(n.get_noise_2d(p.x * 1.3, p.y * 1.3)) + 0.25 * n.get_noise_2d(p.x * 9.0, p.y * 9.0))
		var top := 0.04 + 0.035 * n.get_noise_2d(p.x * 3.0 + 9.0, p.y * 3.0)
		var over := 0.05 * clampf(0.5 + n.get_noise_2d(p.x * 11.0 - 3.0, p.y * 11.0), 0.0, 1.0)
		for t: float in across:
			var q := p + out * (w * t if t >= 0.0 else -over)
			var y := top * (0.55 if t < 0.0 else 0.8 if t == 0.0 else 1.0 if t < 0.3 else 0.75 if t < 0.6 else 0.35 if t < 0.9 else -0.25)
			y += 0.012 * n.get_noise_2d(q.x * 17.0, q.y * 17.0) * (0.0 if t == 1.0 else 1.0)
			var dry := smoothstep(-0.25, 0.35, n.get_noise_2d(q.x * 6.0 - 5.0, q.y * 6.0))
			var col := DAMP.lerp(DRY, 0.2 + 0.65 * dry)
			st.set_color(col.lerp(YARD.darkened(0.25), smoothstep(0.6, 1.0, t) * 0.7) if t >= 0.0 else DAMP.darkened(0.35))
			st.add_vertex(Vector3(q.x, y, q.y))
		if rng.randf() < 0.28:
			var t2 := rng.randf_range(0.05, 1.15)
			var q2 := p + out * w * t2
			lumps.append(Vector3(q2.x, maxf(top * (1.0 - t2), 0.0), q2.y))
	var rows := across.size()
	for i in count:
		var a := i * rows
		var b := ((i + 1) % count) * rows
		for k in rows - 1:
			st.add_index(a + k)
			st.add_index(a + k + 1)
			st.add_index(b + k)
			st.add_index(b + k)
			st.add_index(a + k + 1)
			st.add_index(b + k + 1)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "GraveRim"
	mi.mesh = st.commit()
	mi.material_override = _earth()
	mi.add_child(clods(lumps, seed_n + 37))
	return mi


## An old grave's mound, settled (Cemetery's, one a grave): a low oval of the yard's own earth, slumped and
## uneven, a unit across (x and z, from -0.5 to 0.5) and a unit high: scale it to the grave. Six shapes, each
## made once; `tone` darkens or lightens it a little (0 to 2, as the yard's mounds were).
static func mound(shape: int, tone := 0) -> MeshInstance3D:
	shape = posmod(shape, 6)
	if not _mounds.has(shape):
		var n := FastNoiseLite.new()
		n.seed = 1870 + shape
		n.frequency = 2.2
		n.fractal_octaves = 3
		var nx := 22
		var nz := 12
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(0)
		for j in nz + 1:
			for i in nx + 1:
				var x := lerpf(-0.56, 0.56, float(i) / nx)
				var z := lerpf(-0.56, 0.56, float(j) / nz)
				# An oval squared off a little (it was a box-shaped hole), its edge wandering.
				var r := pow(pow(absf(x) * 2.0, 2.6) + pow(absf(z) * 2.0, 2.6), 1.0 / 2.6) + 0.12 * n.get_noise_2d(x * 2.0, z * 2.0)
				var h := pow(clampf(1.0 - r * r, 0.0, 1.0), 0.7) * (0.8 + 0.35 * n.get_noise_2d(x * 3.0 + 7.0, z * 3.0))
				# (Slumped toward one end, and under the ground past its edge.)
				h *= 1.0 - 0.25 * (x + 0.5) * (0.5 + 0.5 * sin(float(shape) * 2.1))
				h = h if r < 1.0 else -0.25 * (r - 1.0) - 0.05
				var pale := 0.5 + 0.5 * n.get_noise_2d(x * 9.0 - 3.0, z * 9.0)
				st.set_color(YARD.darkened(0.22).lerp(YARD.lightened(0.08), clampf(pale * (0.4 + 0.6 * clampf(h, 0.0, 1.0)), 0.0, 1.0)))
				st.set_uv(Vector2(float(i) / nx, float(j) / nz))
				st.add_vertex(Vector3(x, h, z))
		for j in nz:
			for i in nx:
				var a := j * (nx + 1) + i
				var b := a + 1
				var c := a + nx + 1
				var e := c + 1
				st.add_index(a)
				st.add_index(b)
				st.add_index(c)
				st.add_index(b)
				st.add_index(e)
				st.add_index(c)
		st.generate_normals()
		_mounds[shape] = st.commit()
	var mi := MeshInstance3D.new()
	mi.mesh = _mounds[shape]
	var key := "tone%d" % clampi(tone, 0, 2)
	if not _mounds.has(key):
		var mat := _earth().duplicate() as StandardMaterial3D
		mat.albedo_color = Color.WHITE.lightened(0.0).darkened(0.08 * float(2 - clampi(tone, 0, 2)))
		_mounds[key] = mat
	mi.material_override = _mounds[key]
	return mi


## A gravedigger's spade stood in the earth: its blade's lower half is under the node's origin (in the
## heap), the ash handle and its D grip `length` over it. Lean it with the node's rotation.
static func spade(length := 1.05) -> Node3D:
	var root := Node3D.new()
	root.name = "Spade"
	var wood := StandardMaterial3D.new()
	wood.albedo_color = HANDLE
	wood.roughness = 0.85
	var iron := StandardMaterial3D.new()
	iron.albedo_color = IRON
	iron.roughness = 0.6
	iron.metallic = 0.6
	var blade := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.19, 0.30, 0.006)
	bm.material = iron
	blade.mesh = bm
	blade.position = Vector3(0.0, 0.02, 0.0)
	root.add_child(blade)
	var shaft := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.017
	sm.bottom_radius = 0.019
	sm.height = length - 0.25
	sm.radial_segments = 10
	sm.rings = 1
	sm.material = wood
	shaft.mesh = sm
	shaft.position = Vector3(0.0, 0.15 + sm.height * 0.5, 0.0)
	root.add_child(shaft)
	# The D grip: two cheeks and the cross bar.
	var top := 0.15 + sm.height
	for side: float in [-1.0, 1.0]:
		var cheek := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(0.016, 0.11, 0.026)
		cm.material = wood
		cheek.mesh = cm
		cheek.position = Vector3(side * 0.05, top + 0.045, 0.0)
		cheek.rotation.z = side * deg_to_rad(-14.0)
		root.add_child(cheek)
	var bar := MeshInstance3D.new()
	var barm := CylinderMesh.new()
	barm.top_radius = 0.013
	barm.bottom_radius = 0.013
	barm.height = 0.13
	barm.radial_segments = 8
	barm.rings = 1
	barm.material = wood
	bar.mesh = barm
	bar.position = Vector3(0.0, top + 0.1, 0.0)
	bar.rotation.z = deg_to_rad(90.0)
	root.add_child(bar)
	return root
