class_name DressTear
extends RefCounted
## A dress torn where the board under it splits (#1954; Sean 2026-12-15 on #1949, B: "the baize tears").
## A kit member drawn as a shape (a table's top board cut round) or with a `dress` laid on it (baize
## glued on, KitProp) keeps its drawing when it cracks (WoodFracture.shaped): its cracks are built on the
## box. Once a crack runs its whole length (WoodFracture.split_at), it shows here instead: the board's
## own drawn shape is cut along the crack (a real gap through it, its torn faces in the fresh wood), and
## each dress layer over it tears along the same line, wider and ragged as cloth tears (frayed, pulled
## back off the gap), the wood showing through. Any member with a dress or a shape gets it: the cut
## works on whatever triangles its meshes have (a disc, a lathe, a library board), in its own frame.
##
## Drawn from the crack record (`WoodFracture.on`) and the meshes as they were built (kept on each node,
## meta `untorn`), so a load or a second split draws it again the same. Numbers: config/wood_fracture.json
## (`tear_*`). Ideas: polygon clipping of each triangle against the tear's outline (Godot's Geometry2D),
## the cut faces' attributes by barycentric interpolation.

const UNTORN := &"untorn"
const WALLS_NODE := "TearFaces"


## The splits (cracks the whole length) on `m`, widest first.
static func splits(m: StructureMember) -> Array:
	var f := WoodFracture.frame(m.size)
	var L := m.size[f.x]
	var out := []
	for r: Dictionary in WoodFracture.on(m).get("list", []):
		if WoodFracture._through(r, L):
			out.append(r)
	out.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return float(p.w) > float(q.w))
	return out


## Whether `m` is drawn torn now.
static func torn(m: StructureMember) -> bool:
	if not is_instance_valid(m) or m.broken:
		return false
	var mi := m.drawn_node()
	return mi != null and mi.has_meta(UNTORN)


## Tear `m`'s drawing along its splits (nothing if it has none): cut on a worker (a disc board and its
## baize, a few hundred triangles, ~8 ms of script), put on it when done, a frame or two later.
static var _jobs := []  # [member, task id, holder, stamp]


static func tear(m: StructureMember) -> void:
	if not is_instance_valid(m) or m.broken:
		return
	var list := splits(m)
	if list.is_empty():
		return
	var mi := WoodFracture.mesh_of(m)
	if mi == null or mi.mesh == null:
		return
	var f := WoodFracture.frame(m.size)
	var L := m.size[f.x]
	var cfg := WoodFracture.cfg()
	var fray := float(cfg.get("tear_fray_m", 0.006))
	var back := float(cfg.get("tear_back_m", 0.003))
	var step := float(cfg.get("tear_step_m", 0.012))
	var seed := String(m.member_id).hash()
	# The wood: the gap as the crack opens it (`_edges`' jagged sides), its torn faces in the fresh wood;
	# a dress layer torn wider, ragged, its own cut edges in its own cloth.
	var wood_bands := []
	var cloth_bands := []
	for r: Dictionary in list:
		wood_bands.append(_band(r, L, step, 0.0, 0.0, seed))
		cloth_bands.append(_band(r, L, step, back, fray, seed + 7))
	var parts := []
	for node: MeshInstance3D in [mi] + _layers(mi):
		if not node.has_meta(UNTORN):
			node.set_meta(UNTORN, node.mesh)
		var src := node.get_meta(UNTORN) as Mesh
		if src == null or src.get_surface_count() == 0:
			continue
		var own := node != mi
		parts.append({"node": node, "a": src.surface_get_arrays(0), "to_m": mi.transform * (node.transform if own else Transform3D.IDENTITY),
				"bands": cloth_bands if own else wood_bands, "own": own})
	var holder := {"parts": parts, "f": f}
	var id := WorkerThreadPool.add_task(_work.bind(holder), true, "dress tear")
	_jobs.append([m, id, holder, int(WoodFracture.on(m).get("hits", 0))])
	var tree := Engine.get_main_loop() as SceneTree
	if tree and not tree.process_frame.is_connected(_collect):
		tree.process_frame.connect(_collect)


static func _layers(mi: MeshInstance3D) -> Array:
	var out := []
	for c in mi.get_children():
		if c is MeshInstance3D and String(c.name).begins_with("Dress"):
			out.append(c)
	return out


static func _work(holder: Dictionary) -> void:
	for part: Dictionary in holder.parts:
		part["out"] = _cut(part.a, part.to_m, holder.f, part.bands, part.own)


## Every job done put on its member (`wait`: the rest waited for too: a test, a load).
static func _collect(wait := false) -> void:
	var left := []
	for j: Array in _jobs:
		if not wait and not WorkerThreadPool.is_task_completed(j[1]):
			left.append(j)
			continue
		WorkerThreadPool.wait_for_task_completion(j[1])
		var m: Variant = j[0]
		if is_instance_valid(m) and not (m as StructureMember).broken and int(WoodFracture.on(m).get("hits", 0)) == int(j[3]):
			_apply(m, j[2])
	_jobs = left
	var tree := Engine.get_main_loop() as SceneTree
	if _jobs.is_empty() and tree and tree.process_frame.is_connected(_collect):
		tree.process_frame.disconnect(_collect)


static func finish() -> void:
	_collect(true)


static func busy() -> bool:
	return not _jobs.is_empty()


static func _apply(m: StructureMember, holder: Dictionary) -> void:
	for part: Dictionary in holder.parts:
		var node: MeshInstance3D = part.node
		if not is_instance_valid(node) or not part.has("out"):
			continue
		var out: Array = part.out
		node.mesh = _mesh(out[0])
		if part.own:
			continue
		var raw := node.get_node_or_null(WALLS_NODE) as MeshInstance3D
		if raw == null:
			raw = MeshInstance3D.new()
			raw.name = WALLS_NODE
			raw.layers = node.layers
			raw.cast_shadow = node.cast_shadow
			node.add_child(raw)
		raw.material_override = WoodFracture.raw_material(m)
		raw.mesh = _mesh(out[1])


static func _mesh(a: Array) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if not a.is_empty() and not (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return mesh


## A tear along crack `r` (2D: x along the grain, y across, member space), past both ends: its two
## edges at stations {l, r, y0, step}. `back` m pulled back off the gap each side, `fray` m of ragged
## edge (cloth), else the wood's jagged gap.
static func _band(r: Dictionary, L: float, step: float, back: float, fray: float, seed: int) -> Dictionary:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var n := maxi(int(ceil((L + 0.04) / step)), 2)
	step = (L + 0.04) / n
	var s := int(r.s) + seed
	for i in n + 1:
		var y := lerpf(-L * 0.5 - 0.02, L * 0.5 + 0.02, float(i) / n)
		var yc := clampf(y, -L * 0.5, L * 0.5)
		var c := WoodFracture._x(r, yc)
		var h := maxf(WoodFracture._open(r, yc, L), 0.0015)
		var q := int(round(y * 400.0))
		var hl := h * 0.5 * (1.0 + 0.45 * WoodFracture._n(s + 17, q)) + back + fray * (0.3 + 0.7 * absf(WoodFracture._n(s + 3, i)))
		var hr := h * 0.5 * (1.0 + 0.45 * WoodFracture._n(s + 29, q)) + back + fray * (0.3 + 0.7 * absf(WoodFracture._n(s + 5, i)))
		left.append(Vector2(y, c - hl))
		right.append(Vector2(y, c + hr))
	return {"l": left, "r": right, "y0": -L * 0.5 - 0.02, "step": step}


## Its outline over [ya, yb] along (from a station before to one after; the whole of it by default).
static func _outline(band: Dictionary, ya := -INF, yb := INF) -> PackedVector2Array:
	var l: PackedVector2Array = band.l
	var rr: PackedVector2Array = band.r
	var i0 := clampi(int(floor((ya - float(band.y0)) / float(band.step))) if ya > -INF else 0, 0, l.size() - 2)
	var i1 := clampi(int(ceil((yb - float(band.y0)) / float(band.step))) if yb < INF else l.size() - 1, i0 + 1, l.size() - 1)
	var out := l.slice(i0, i1 + 1)
	var back := rr.slice(i0, i1 + 1)
	back.reverse()
	out.append_array(back)
	return out


## A mesh's arrays `a` cut by `bands` (2D in the member's frame; `to_m` the mesh's space into member
## space): the triangles' parts outside them kept, with their normals, uvs and colours; the cut's own faces
## (down each band's sides, through the mesh's thickness where there was something) with them
## (`own_walls`: cloth's edges in its cloth) or apart. Pure (a worker's): [its arrays, the walls' arrays].
static func _cut(a: Array, to_m: Transform3D, f: Vector3i, bands: Array, own_walls := false) -> Array:
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL] if a[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
	var uvs: PackedVector2Array = a[Mesh.ARRAY_TEX_UV] if a[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	var cols: PackedColorArray = a[Mesh.ARRAY_COLOR] if a[Mesh.ARRAY_COLOR] != null else PackedColorArray()
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	if idx.is_empty():
		idx.resize(vs.size())
		for i in vs.size():
			idx[i] = i
	var from_m := to_m.affine_inverse()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var flat := []  # the faces seen from above (2D, with their bounds), to tell where there's something to cut through
	var boxes: Array[Rect2] = []
	for band: Dictionary in bands:
		var bb := Rect2((band.l as PackedVector2Array)[0], Vector2.ZERO)
		for v in band.l:
			bb = bb.expand(v)
		for v in band.r:
			bb = bb.expand(v)
		boxes.append(bb)
	var lo := INF
	var hi := -INF
	for i in range(0, idx.size() - 2, 3):
		var k := [idx[i], idx[i + 1], idx[i + 2]]
		var p: Array[Vector3] = [to_m * vs[k[0]], to_m * vs[k[1]], to_m * vs[k[2]]]
		var q := PackedVector2Array([Vector2(p[0][f.x], p[0][f.y]), Vector2(p[1][f.x], p[1][f.y]), Vector2(p[2][f.x], p[2][f.y])])
		for v in p:
			lo = minf(lo, v[f.z])
			hi = maxf(hi, v[f.z])
		var area := (q[1] - q[0]).cross(q[2] - q[0])
		if absf(area) < 1e-8:
			# Edge-on (a side): kept unless it stands in a tear.
			var mid := (q[0] + q[1] + q[2]) / 3.0
			if not _inside_any(mid, bands, boxes):
				for j in 3:
					_vert(st, a, k[j], ns, uvs, cols, vs[k[j]])
			continue
		var tb := Rect2(q[0], Vector2.ZERO).expand(q[1]).expand(q[2])
		if area > 0.0:
			flat.append([q, tb])
		var near := false
		for bb in boxes:
			near = near or bb.intersects(tb)
		if not near:
			for j in 3:
				_vert(st, a, k[j], ns, uvs, cols, vs[k[j]])
			continue
		var parts: Array = [q]
		for bi in bands.size():
			if not boxes[bi].intersects(tb):
				continue
			# (only the tear's stretch over this triangle: a whole tear's outline made each clip ~100 us)
			var band := _outline(bands[bi], tb.position.x, tb.end.x)
			var next := []
			for poly: PackedVector2Array in parts:
				# (a hole only if a tear lay wholly inside one triangle: it can't, it runs past its ends)
				next.append_array(Geometry2D.clip_polygons(poly, band))
			parts = next
		if parts.size() == 1 and (parts[0] as PackedVector2Array).size() == 3 and absf(_area(parts[0]) - absf(area) * 0.5) < 1e-10:
			for j in 3:
				_vert(st, a, k[j], ns, uvs, cols, vs[k[j]])
			continue
		for poly: PackedVector2Array in parts:
			if Geometry2D.is_polygon_clockwise(poly):
				poly.reverse()
			var tris := Geometry2D.triangulate_polygon(poly)
			for t in range(0, tris.size(), 3):
				var tri := [poly[tris[t]], poly[tris[t + 1]], poly[tris[t + 2]]]
				var ta: float = ((tri[1] as Vector2) - (tri[0] as Vector2)).cross((tri[2] as Vector2) - (tri[0] as Vector2))
				if absf(ta) < 1e-10:
					continue
				if signf(ta) != signf(area):
					tri = [tri[0], tri[2], tri[1]]
				for pt: Vector2 in tri:
					var w := _bary(pt, q)
					var pm: Vector3 = p[0] * w.x + p[1] * w.y + p[2] * w.z
					_lerp_vert(st, k, w, ns, uvs, cols, from_m * pm)
	# The cut's faces: down each band's sides, where the mesh was there to cut.
	var out := st
	if not own_walls:
		out = SurfaceTool.new()
		out.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	if hi - lo < 1e-4:
		bands = []
	for band: Dictionary in bands:
		for side in 2:
			var edge: PackedVector2Array = band.l if side == 0 else band.r
			for i in edge.size() - 1:
				var e0: Vector2 = edge[i]
				var e1: Vector2 = edge[i + 1]
				var mid := (e0 + e1) * 0.5
				var inward := Vector2(0.0, 1.0 if side == 0 else -1.0)
				if not _inside_flat(mid - inward * 0.0005, flat):
					continue
				var nrm := Vector3.ZERO
				nrm[f.y] = inward.y
				var c := [_lift(e0, lo, f), _lift(e1, lo, f), _lift(e1, hi, f), _lift(e0, hi, f)]
				var order := [0, 1, 2, 0, 2, 3]
				var tn: Vector3 = ((c[1] as Vector3) - (c[0] as Vector3)).cross((c[2] as Vector3) - (c[0] as Vector3))
				if tn.dot(nrm) < 0.0:
					order = [0, 2, 1, 0, 3, 2]
				for o: int in order:
					var pw: Vector3 = from_m * c[o]
					out.set_normal((from_m.basis * nrm).normalized())
					if own_walls and not cols.is_empty():
						out.set_color(cols[0])
					out.set_uv(Vector2(c[o][f.x], c[o][f.z]) * 4.0)
					out.add_vertex(pw)
				any = true
	st.index()
	# A mesh drawn with a normal map (ChatGPT's planks, #1940) keeps its tangents, made again for the cut.
	if a[Mesh.ARRAY_TANGENT] != null and not uvs.is_empty() and not ns.is_empty():
		st.generate_tangents()
	var cut := st.commit_to_arrays()
	return [cut, out.commit_to_arrays() if any and not own_walls else []]


static func _area(poly: PackedVector2Array) -> float:
	var t := 0.0
	for i in poly.size():
		t += poly[i].cross(poly[(i + 1) % poly.size()])
	return absf(t) * 0.5


static func _lift(p: Vector2, z: float, f: Vector3i) -> Vector3:
	var v := Vector3.ZERO
	v[f.x] = p.x
	v[f.y] = p.y
	v[f.z] = z
	return v


static func _inside_any(p: Vector2, bands: Array, boxes: Array[Rect2]) -> bool:
	for i in bands.size():
		if boxes[i].has_point(p) and Geometry2D.is_point_in_polygon(p, _outline(bands[i], p.x - 0.001, p.x + 0.001)):
			return true
	return false


static func _inside_flat(p: Vector2, flat: Array) -> bool:
	for e: Array in flat:
		var q: PackedVector2Array = e[0]
		if (e[1] as Rect2).grow(1e-5).has_point(p) and Geometry2D.point_is_inside_triangle(p, q[0], q[1], q[2]):
			return true
	return false


static func _bary(p: Vector2, q: PackedVector2Array) -> Vector3:
	var v0 := q[1] - q[0]
	var v1 := q[2] - q[0]
	var v2 := p - q[0]
	var d := v0.cross(v1)
	if absf(d) < 1e-12:
		return Vector3(1, 0, 0)
	var b := v2.cross(v1) / d
	var c := v0.cross(v2) / d
	return Vector3(1.0 - b - c, b, c)


static func _vert(st: SurfaceTool, _a: Array, i: int, ns: PackedVector3Array, uvs: PackedVector2Array, cols: PackedColorArray, v: Vector3) -> void:
	if not ns.is_empty():
		st.set_normal(ns[i])
	if not uvs.is_empty():
		st.set_uv(uvs[i])
	if not cols.is_empty():
		st.set_color(cols[i])
	st.add_vertex(v)


static func _lerp_vert(st: SurfaceTool, k: Array, w: Vector3, ns: PackedVector3Array, uvs: PackedVector2Array, cols: PackedColorArray, v: Vector3) -> void:
	if not ns.is_empty():
		st.set_normal((ns[k[0]] * w.x + ns[k[1]] * w.y + ns[k[2]] * w.z).normalized())
	if not uvs.is_empty():
		st.set_uv(uvs[k[0]] * w.x + uvs[k[1]] * w.y + uvs[k[2]] * w.z)
	if not cols.is_empty():
		st.set_color(cols[k[0]] * w.x + cols[k[1]] * w.y + cols[k[2]] * w.z)
	st.add_vertex(v)
