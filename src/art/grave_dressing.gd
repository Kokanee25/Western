class_name GraveDressing
extends RefCounted
## A new grave's dressing (#2163, the funeral at dawn: the scene's own stand-ins were stacked boxes, the first
## thing a camera at the graveside saw): the spoil heaped at the grave's head and the gravedigger's spade stood
## in it. Drawn only: the funeral keeps its own body under the heap (src/missions/funeral.gd).
##
## The heap is a ridge of loose earth at its angle of repose (about 37 degrees: dry sandy loam; a heap
## `size.y` high stands on a footprint about 2.7 times that wide), its long way along z, broken by the
## barrow loads it was tipped in and the clods on it, damp and dark where it was last thrown and drying
## pale on the clods' tops. Seeded: the same heap every run.

## Fresh-dug subsoil, damp, and the same dried on a clod's top (the cemetery's settled mounds are
## Cemetery's 0.45, 0.37, 0.28: the yard's own colour).
const DAMP := Color(0.15, 0.108, 0.072)
const DRY := Color(0.33, 0.26, 0.185)
const HANDLE := Color(0.46, 0.40, 0.31)
const IRON := Color(0.16, 0.15, 0.14)


## The heap, its middle on the ground at the node's origin: `size` its footprint (x across, z along) and
## its height.
static func heap(size: Vector3, seed_n := 1882) -> MeshInstance3D:
	var big := FastNoiseLite.new()
	big.seed = seed_n
	big.frequency = 1.3
	big.fractal_octaves = 2
	var clod := FastNoiseLite.new()
	clod.seed = seed_n + 7
	clod.frequency = 7.0
	clod.fractal_octaves = 3
	var nx := 30
	var nz := 46
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	# The ridge's crest: a line along z, short of the ends by the heap's half-width.
	var crest := maxf(hz - hx, 0.0)
	var heights := PackedFloat32Array()
	heights.resize((nx + 1) * (nz + 1))
	for j in nz + 1:
		for i in nx + 1:
			var x := lerpf(-hx, hx, float(i) / nx)
			var z := lerpf(-hz, hz, float(j) / nz)
			var d := Vector2(x, z - clampf(z, -crest, crest)).length() / hx
			# The slope's own wander (barrow loads tipped side by side), then the rounded crest.
			d += 0.16 * big.get_noise_2d(x, z)
			var up := clampf(1.0 - d, 0.0, 1.0)
			# A straight slope to a rounded crest (a hyperbola: the crest's radius about a seventh of the slope).
			var h := size.y * (1.0 - sqrt((1.0 - up) * (1.0 - up) + 0.02)) / (1.0 - sqrt(0.02))
			# Clods: on the slopes, none where the heap runs out onto the ground.
			h += 0.045 * clod.get_noise_2d(x, z) * smoothstep(0.0, 0.25, up)
			heights[j * (nx + 1) + i] = maxf(h, 0.0) if up > 0.0 else -0.02
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in nz + 1:
		for i in nx + 1:
			var x := lerpf(-hx, hx, float(i) / nx)
			var z := lerpf(-hz, hz, float(j) / nz)
			var dry := smoothstep(-0.1, 0.45, clod.get_noise_2d(x + 31.0, z - 17.0))
			st.set_color(DAMP.lerp(DRY, dry * 0.7))
			st.set_uv(Vector2(float(i) / nx, float(j) / nz))
			st.add_vertex(Vector3(x, heights[j * (nx + 1) + i], z))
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
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	mat.metallic_specular = 0.1
	var mi := MeshInstance3D.new()
	mi.name = "EarthHeap"
	mi.mesh = st.commit()
	mi.material_override = mat
	return mi


## The hole's lip (the funeral's hole is a dark patch on undug ground: with a crisp edge it reads as a cloth laid
## on the yard): a low ragged bank of the same earth round a hole `size` (x, z), broken turf and what fell back
## off the spades, `width` wide and a few centimetres high, highest at the hole's edge and cut straight there.
static func rim(size: Vector2, width := 0.28, seed_n := 1882) -> MeshInstance3D:
	var n := FastNoiseLite.new()
	n.seed = seed_n + 3
	n.frequency = 5.0
	n.fractal_octaves = 2
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hx := size.x * 0.5
	var hz := size.y * 0.5
	# Round the hole: its edge, a crest a little out, the bank's ragged foot.
	var ring: Array[Vector2] = []
	var step := 0.07
	for i in int(size.x / step):
		ring.append(Vector2(-hx + i * step, -hz))
	for i in int(size.y / step):
		ring.append(Vector2(hx, -hz + i * step))
	for i in int(size.x / step):
		ring.append(Vector2(hx - i * step, hz))
	for i in int(size.y / step):
		ring.append(Vector2(-hx, hz - i * step))
	var count := ring.size()
	for i in count:
		var p := ring[i]
		var out := Vector2(signf(p.x) if absf(absf(p.x) - hx) < 0.001 else 0.0, signf(p.y) if absf(absf(p.y) - hz) < 0.001 else 0.0).normalized()
		var w := width * (0.75 + 0.5 * n.get_noise_2d(p.x * 3.0, p.y * 3.0))
		var top := 0.035 + 0.03 * n.get_noise_2d(p.x * 6.0 + 9.0, p.y * 6.0)
		var dry := smoothstep(-0.2, 0.4, n.get_noise_2d(p.x * 4.0 - 5.0, p.y * 4.0))
		var col := DAMP.lerp(DRY, 0.25 + 0.6 * dry)
		for ring_k: Array in [[0.0, top * 0.8], [0.3, top], [1.0, -0.01]]:
			var q := p + out * w * float(ring_k[0])
			st.set_color(col)
			st.set_normal(Vector3(out.x * 0.4, 1.0, out.y * 0.4).normalized())
			st.add_vertex(Vector3(q.x, float(ring_k[1]), q.y))
	for i in count:
		var a := i * 3
		var b := ((i + 1) % count) * 3
		for k in 2:
			st.add_index(a + k)
			st.add_index(b + k)
			st.add_index(a + k + 1)
			st.add_index(b + k)
			st.add_index(b + k + 1)
			st.add_index(a + k + 1)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	mat.metallic_specular = 0.1
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.name = "GraveRim"
	mi.mesh = st.commit()
	mi.material_override = mat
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
