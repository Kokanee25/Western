class_name CarvedSkin
extends RefCounted
## A carved member drawn in its own look (#2020, Sean 2026-12-17: "one shot plank turns a darker, different
## wood ... its hole is a pale blocky patch"). The voxel carver's mesh is the member's box with UVs in
## metres: drawn in it, a library board lost its own frame and shader, a kit prop its atlas and shape,
## every board its texture where it was. So the outside is the member's own mesh as it was built, with
## what was carved cut out of it: its triangles split along the voxel grid's planes where the wood went
## (so the cut's edge meets the hole's walls), every channel (UV, UV2, colour, CUSTOM0-3, tangents)
## carried along the split, and the pieces over wood that's gone dropped. The hole's own faces (the
## carver's inner surface) are raw wood: the library shader's `raw_cut`, in the board's frame and seed, so
## they bend with the board's warp and are lit as it is (`inner`, `raw_material`).
##
## Which pieces go: one on the member's box face goes where the carver's outside (its uncut, untorn faces)
## no longer covers that cell; one off the box (a turned leg inside its box, a strip's joint) where the
## voxel just under it is empty; one outside the box (a model past its member's box) stays.

const EPS := 1e-5

## Raw-wood materials made from a library material: [source, dim] -> ShaderMaterial (#2020).
static var _raw := {}


## The member's own mesh `src` (drawn by a node at `xf` in the member's space) with what's carved out of it:
## `outer` and `inner` the carver's two surfaces (member space), `size` the member's box, `voxels` its
## VoxelMember (for pieces off the box). Null when it can't be cut (no mesh, a channel it can't carry).
## `layer`: a dress layer laid over it (baize, KitProp): a piece stays where there's wood just under it.
static func cut(src: Mesh, xf: Transform3D, outer: Array, inner: Array, size: Vector3, voxels: Object, layer := false) -> ArrayMesh:
	if src == null or src.get_surface_count() == 0:
		return null
	var cell: Vector3 = voxels.cell_size() if voxels else Vector3.ONE * 0.015625
	var lo := Vector3.INF
	var hi := -Vector3.INF
	var iv: PackedVector3Array = inner[Mesh.ARRAY_VERTEX] if inner.size() > Mesh.ARRAY_VERTEX and inner[Mesh.ARRAY_VERTEX] != null else PackedVector3Array()
	for p in iv:
		lo = lo.min(p)
		hi = hi.max(p)
	var boxes := _boxes(iv, cell)
	var masks := _masks(outer, lo - cell, hi + cell, cell, size) if not iv.is_empty() else {}
	var out := ArrayMesh.new()
	var kept := []
	for s in src.get_surface_count():
		var arrays: Array = MemberMesh.arrays_of(src) if s == 0 else src.surface_get_arrays(s)
		var fmt: int = (src as ArrayMesh).surface_get_format(s) if src is ArrayMesh else 0
		if not _floats_only(arrays, fmt):
			return null
		var made := arrays
		if not iv.is_empty():
			made = _cut_surface(arrays, fmt, xf, boxes, cell, size, masks, voxels, layer)
		if made.is_empty():
			continue
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, made, [], {}, fmt & _CUSTOM_FMT_BITS)
		kept.append(made)
	if kept.size() == 1:
		out.set_meta(&"arrays", kept[0])  # (MemberMesh.arrays_of: rubble joins it without a read back)
	for k: StringName in [&"board_frame", &"strip_widths"]:
		if src.has_meta(k):
			out.set_meta(k, src.get_meta(k))
	return out


## Where the carving is: the carver's inner quads (four corners each, mesh.rs) gathered into boxes a cell
## round each, those that touch merged (a hole each, mostly: two holes apart cut their own planes, not
## every plane between them).
static func _boxes(iv: PackedVector3Array, cell: Vector3) -> Array[AABB]:
	var boxes: Array[AABB] = []
	for q in range(0, iv.size() - 3, 4):
		var lo := iv[q].min(iv[q + 1]).min(iv[q + 2].min(iv[q + 3]))
		var hi := iv[q].max(iv[q + 1]).max(iv[q + 2].max(iv[q + 3]))
		var box := AABB(lo - cell * 0.5, hi - lo + cell)
		var merged := true
		while merged:
			merged = false
			for i in range(boxes.size() - 1, -1, -1):
				if boxes[i].intersects(box):
					box = box.merge(boxes[i])
					boxes.remove_at(i)
					merged = true
		boxes.append(box)
	return boxes


const _CUSTOM_FMT_BITS := (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) \
		| (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) \
		| (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT) \
		| (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT)


## How many floats a vertex has in custom channel `c` (0-3), or -1 if it's packed bytes (not cut here).
static func _custom_width(fmt: int, c: int) -> int:
	var f := (fmt >> (Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT + c * Mesh.ARRAY_FORMAT_CUSTOM_BITS)) & Mesh.ARRAY_FORMAT_CUSTOM_MASK
	match f:
		Mesh.ARRAY_CUSTOM_R_FLOAT: return 1
		Mesh.ARRAY_CUSTOM_RG_FLOAT: return 2
		Mesh.ARRAY_CUSTOM_RGB_FLOAT: return 3
		Mesh.ARRAY_CUSTOM_RGBA_FLOAT: return 4
	return -1


static func _floats_only(arrays: Array, fmt: int) -> bool:
	if arrays.size() < Mesh.ARRAY_MAX or arrays[Mesh.ARRAY_VERTEX] == null:
		return false
	if arrays[Mesh.ARRAY_BONES] != null or arrays[Mesh.ARRAY_WEIGHTS] != null:
		return false
	for c in 4:
		if arrays[Mesh.ARRAY_CUSTOM0 + c] != null and _custom_width(fmt, c) < 0:
			return false
	return true


## The carver's outside, as which cells of each box face still show (within lo..hi): face a * 2 + (1 if +a)
## -> [b0, c0, nb, nc, PackedByteArray], the cells counted from the box's corner.
static func _masks(outer: Array, lo: Vector3, hi: Vector3, cell: Vector3, size: Vector3) -> Dictionary:
	var org := -size * 0.5
	var out := {}
	var ilo := ((lo - org) / cell).floor()
	var ihi := ((hi - org) / cell).ceil()
	for f in 6:
		var a := f >> 1
		var b := (a + 1) % 3
		var c := (a + 2) % 3
		var b0 := int(ilo[b])
		var c0 := int(ilo[c])
		var nb := maxi(int(ihi[b]) - b0, 1)
		var nc := maxi(int(ihi[c]) - c0, 1)
		var bytes := PackedByteArray()
		bytes.resize(nb * nc)
		out[f] = [b0, c0, nb, nc, bytes]
	if outer.size() <= Mesh.ARRAY_VERTEX or outer[Mesh.ARRAY_VERTEX] == null:
		return out
	var v: PackedVector3Array = outer[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = outer[Mesh.ARRAY_NORMAL]
	# The carver's quads: four corners each, in order (mesh.rs).
	for q in range(0, v.size() - 3, 4):
		var nn := n[q]
		var a := 0 if absf(nn.x) > 0.5 else (1 if absf(nn.y) > 0.5 else 2)
		var f := a * 2 + (1 if nn[a] > 0.0 else 0)
		var m: Array = out[f]
		var b := (a + 1) % 3
		var c := (a + 2) % 3
		var pmin := v[q].min(v[q + 2])
		var pmax := v[q].max(v[q + 2])
		var qb0 := maxi(roundi((pmin[b] - org[b]) / cell[b]) - int(m[0]), 0)
		var qb1 := mini(roundi((pmax[b] - org[b]) / cell[b]) - int(m[0]), int(m[2]))
		var qc0 := maxi(roundi((pmin[c] - org[c]) / cell[c]) - int(m[1]), 0)
		var qc1 := mini(roundi((pmax[c] - org[c]) / cell[c]) - int(m[1]), int(m[3]))
		var bytes: PackedByteArray = m[4]
		for j in range(qc0, qc1):
			for i in range(qb0, qb1):
				bytes[j * int(m[2]) + i] = 1
		m[4] = bytes
	return out


## One surface's arrays with the carved part cut out (see the class): split along the grid's planes
## through each of the carving's `boxes` (member space), then the pieces over wood that's gone dropped. Indexed; every channel
## the source has, in the source's space.
static func _cut_surface(arrays: Array, fmt: int, xf: Transform3D, boxes: Array[AABB], cell: Vector3, size: Vector3,
		masks: Dictionary, voxels: Object, layer := false) -> Array:
	var src_v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var nv := src_v.size()
	# Every channel as floats, one row a vertex: [slot, width, offset].
	var chans := []
	var stride := 0
	for slot: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2,
			Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3]:
		if arrays[slot] == null:
			continue
		var w := 3
		match slot:
			Mesh.ARRAY_TANGENT, Mesh.ARRAY_COLOR: w = 4
			Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2: w = 2
			Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3:
				w = _custom_width(fmt, slot - Mesh.ARRAY_CUSTOM0)
		chans.append([slot, w, stride])
		stride += w
	var rows := PackedFloat32Array()
	rows.resize(nv * stride)
	for ch: Array in chans:
		var slot: int = ch[0]
		var w: int = ch[1]
		var off: int = ch[2]
		var data: Variant = arrays[slot]
		for i in nv:
			var at := i * stride + off
			match slot:
				Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL:
					var p: Vector3 = (data as PackedVector3Array)[i]
					rows[at] = p.x
					rows[at + 1] = p.y
					rows[at + 2] = p.z
				Mesh.ARRAY_COLOR:
					var col: Color = (data as PackedColorArray)[i]
					rows[at] = col.r
					rows[at + 1] = col.g
					rows[at + 2] = col.b
					rows[at + 3] = col.a
				Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2:
					var uv: Vector2 = (data as PackedVector2Array)[i]
					rows[at] = uv.x
					rows[at + 1] = uv.y
				_:
					var fl: PackedFloat32Array = data
					for k in w:
						rows[at + k] = fl[i * w + k]
	# Where each vertex is in the member's space (the cuts and the keep are decided there).
	var pm := PackedVector3Array()
	pm.resize(nv)
	for i in nv:
		pm[i] = xf * src_v[i]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(nv))
	var work := _Work.new()
	work.pm = pm
	work.rows = rows
	work.stride = stride
	pm = PackedVector3Array()
	rows = PackedFloat32Array()
	var org := -size * 0.5
	# The grid's planes through the change, each axis: every triangle that crosses one is split by it (all
	# of them, near or not: a neighbour left whole would leave a crack where the split edge was).
	for a in 3:
		var planes := {}
		for box: AABB in boxes:
			var k0 := ceili((box.position[a] - org[a]) / cell[a] - 1e-4)
			var k1 := floori((box.end[a] - org[a]) / cell[a] + 1e-4)
			for k in range(k0, k1 + 1):
				planes[k] = true
		var ks: Array = planes.keys()
		ks.sort()
		for k: int in ks:
			var at := org[a] + k * cell[a]
			if at <= org[a] + 1e-4 or at >= -org[a] - 1e-4:
				continue  # (the box's own faces: nothing crosses them that matters)
			idx = _split(idx, work, a, at)
	pm = work.pm
	rows = work.rows
	work = null
	# Keep the pieces over wood that's still there.
	var keep := PackedInt32Array()
	var h := minf(cell.x, minf(cell.y, cell.z))
	for t in range(0, idx.size(), 3):
		var p0 := pm[idx[t]]
		var p1 := pm[idx[t + 1]]
		var p2 := pm[idx[t + 2]]
		var g := (p0 + p1 + p2) / 3.0
		if _stays(g, (p1 - p0).cross(p2 - p0), boxes, cell, size, h, masks, voxels, layer):
			keep.append_array([idx[t], idx[t + 1], idx[t + 2]])
	if keep.is_empty():
		return []
	# Only the vertices still used, in the source's channels.
	var remap := PackedInt32Array()
	remap.resize(pm.size())
	remap.fill(-1)
	var used := PackedInt32Array()
	for i in keep.size():
		var o := keep[i]
		if remap[o] < 0:
			remap[o] = used.size()
			used.append(o)
		keep[i] = remap[o]
	var made := []
	made.resize(Mesh.ARRAY_MAX)
	var n := used.size()
	for ch: Array in chans:
		var slot: int = ch[0]
		var w: int = ch[1]
		var off: int = ch[2]
		match slot:
			Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL:
				var out := PackedVector3Array()
				out.resize(n)
				for i in n:
					var at := used[i] * stride + off
					var p := Vector3(rows[at], rows[at + 1], rows[at + 2])
					out[i] = p if slot == Mesh.ARRAY_VERTEX else p.normalized()
				made[slot] = out
			Mesh.ARRAY_COLOR:
				var out := PackedColorArray()
				out.resize(n)
				for i in n:
					var at := used[i] * stride + off
					out[i] = Color(rows[at], rows[at + 1], rows[at + 2], rows[at + 3])
				made[slot] = out
			Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2:
				var out := PackedVector2Array()
				out.resize(n)
				for i in n:
					var at := used[i] * stride + off
					out[i] = Vector2(rows[at], rows[at + 1])
				made[slot] = out
			_:
				var out := PackedFloat32Array()
				out.resize(n * w)
				for i in n:
					var at := used[i] * stride + off
					for k in w:
						out[i * w + k] = rows[at + k]
				made[slot] = out
	made[Mesh.ARRAY_INDEX] = keep
	return made


## The cut's working state: the vertices in the member's space, every channel a row of floats each, and
## each vertex's distance from the plane being cut.
class _Work:
	var pm: PackedVector3Array
	var rows: PackedFloat32Array
	var stride: int
	var d := PackedFloat32Array()
	var made := {}


## Every triangle that crosses the plane (member axis `a` at `at`) split along it; the new vertices on an
## edge shared by two triangles are one vertex (no crack), their channels the edge's lerp.
static func _split(idx: PackedInt32Array, w: _Work, a: int, at: float) -> PackedInt32Array:
	var out := PackedInt32Array()
	w.made = {}
	# (Locals, and no arrays made for a triangle the plane misses, most of them: #2081, a load's time. The
	# triangles read only the vertices there before this plane; `_edge_point` appends the new ones.)
	var pm := w.pm
	var nv := pm.size()
	var d := PackedFloat32Array()
	d.resize(nv)
	for i in nv:
		var di := pm[i][a] - at
		d[i] = 0.0 if absf(di) < EPS else di
	w.d = d
	for t in range(0, idx.size(), 3):
		var i0 := idx[t]
		var i1 := idx[t + 1]
		var i2 := idx[t + 2]
		var d0 := d[i0]
		var d1 := d[i1]
		var d2 := d[i2]
		if not ((d0 > 0.0 or d1 > 0.0 or d2 > 0.0) and (d0 < 0.0 or d1 < 0.0 or d2 < 0.0)):
			out.append(i0)
			out.append(i1)
			out.append(i2)
			continue
		var tri := [i0, i1, i2]
		var ds := [d0, d1, d2]
		# The lone vertex first (on the plane, or alone on its side), the winding kept.
		var lone := -1
		for k in 3:
			if ds[k] == 0.0:
				lone = k
		if lone < 0:
			for k in 3:
				if signf(ds[k]) != signf(ds[(k + 1) % 3]) and signf(ds[k]) != signf(ds[(k + 2) % 3]):
					lone = k
		var A: int = tri[lone]
		var B: int = tri[(lone + 1) % 3]
		var C: int = tri[(lone + 2) % 3]
		if w.d[A] == 0.0:
			# On the plane, B and C either side: one cut, across BC.
			var m := _edge_point(B, C, w)
			out.append_array([A, B, m, A, m, C])
			continue
		var P := _edge_point(A, B, w)
		var Q := _edge_point(A, C, w)
		out.append_array([A, P, Q, P, B, C, P, C, Q])
	return out


## The vertex where the plane crosses edge i-j (made once for the edge, from its ends in the same order
## whichever triangle asks, so both sides of it get the same point).
static func _edge_point(i: int, j: int, w: _Work) -> int:
	var pm := w.pm  # (the same arrays as w's: appended to in place)
	var d := w.d
	var rows := w.rows
	var lo_i := i
	var hi_i := j
	if _before(pm[j], pm[i]):
		lo_i = j
		hi_i = i
	var key := Vector2i(lo_i, hi_i)
	var had: Variant = w.made.get(key)
	if had != null:
		return had
	var t := d[lo_i] / (d[lo_i] - d[hi_i])
	var n := pm.size()
	pm.append(pm[lo_i].lerp(pm[hi_i], t))
	var s := w.stride
	rows.resize(rows.size() + s)
	var a0 := lo_i * s
	var b0 := hi_i * s
	var o := n * s
	for k in s:
		rows[o + k] = lerpf(rows[a0 + k], rows[b0 + k], t)
	d.append(0.0)
	w.made[key] = n
	return n


static func _before(p: Vector3, q: Vector3) -> bool:
	if p.x != q.x:
		return p.x < q.x
	if p.y != q.y:
		return p.y < q.y
	return p.z < q.z


## Whether a piece (its middle `g`, its normal's direction `nrm`, member space) is over wood still there.
static func _stays(g: Vector3, nrm: Vector3, boxes: Array[AABB], cell: Vector3, size: Vector3, h: float, masks: Dictionary,
		voxels: Object, layer := false) -> bool:
	var near := false
	for box: AABB in boxes:
		near = near or box.has_point(g)
	if not near:
		return true  # away from anything carved
	var half := size * 0.5
	if not layer and (absf(g.x) > half.x + h * 0.5 or absf(g.y) > half.y + h * 0.5 or absf(g.z) > half.z + h * 0.5):
		return true  # outside the member's box (a model past it): nothing was carved there
	if nrm.length_squared() < 1e-20:
		return false  # (a sliver of nothing)
	var n := nrm.normalized()
	if layer:
		# A layer over it (either way its faces wind): wood within two cells under it, along its normal.
		if voxels == null:
			return true
		for d: Vector3 in [n, -n]:
			var under: PackedFloat32Array = voxels.runs(g, d, h * 2.0)
			if under.size() >= 2 and under[0] <= h * 1.9:
				return true
		return false
	var a := 0 if absf(n.x) >= absf(n.y) and absf(n.x) >= absf(n.z) else (1 if absf(n.y) >= absf(n.z) else 2)
	var s := signf(n[a])
	if absf(n[a]) > 0.95 and absf(g[a] - s * half[a]) < cell[a] * 0.25:
		# On the box's face: shown where the carver's outside still is.
		var m: Array = masks[a * 2 + (1 if s > 0.0 else 0)]
		var b := (a + 1) % 3
		var c := (a + 2) % 3
		var ib := floori((g[b] + half[b]) / cell[b]) - int(m[0])
		var ic := floori((g[c] + half[c]) / cell[c]) - int(m[1])
		if ib < 0 or ic < 0 or ib >= int(m[2]) or ic >= int(m[3]):
			return true
		return (m[4] as PackedByteArray)[ic * int(m[2]) + ib] != 0
	if voxels == null:
		return true
	# Off the box: the wood just under it.
	var runs: PackedFloat32Array = voxels.runs(g + n * h, -n, h * 2.0)
	var probe := h * 1.4
	for r in range(0, runs.size() - 1, 2):
		if runs[r] <= probe and runs[r + 1] >= probe:
			return true
	return false


# --- the hole's faces -----------------------------------------------------------------------------

## The carver's inner surface (member space) as a board in `frame` (member space: X along it 0..L, Y
## across, Z through, the library shader's layout), with the board's own seed, size, warp, nails and
## ground from `board` ([seed, CUSTOM1, CUSTOM2] or [] for the member's own: no warp), marked shaped
## (+10: its faces keep their own normals). Drawn by a `raw_material`.
static func inner(arrays: Array, frame: Transform3D, size: Vector3, board: Array) -> Array:
	if arrays.size() <= Mesh.ARRAY_VERTEX or arrays[Mesh.ARRAY_VERTEX] == null:
		return []
	var to := frame.affine_inverse()
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var nrm: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var order := _order(size)
	var L: float = size[order[0]]
	var W: float = size[order[1]]
	var T: float = size[order[2]]
	var seed := 0.0
	var c1 := Vector4(L, W, T, 0.0)
	var c2 := Vector4(0.0, 0.0, -1000.0, 0.0)
	if board.size() == 3:
		seed = float(board[0])
		c1 = board[1]
		c2 = board[2]
		if c1.x <= 0.0:
			c1 = Vector4(L, W, T, 0.0)
	var role := fmod(c2.w, 10.0)
	var pv := PackedVector3Array()
	var pn := PackedVector3Array()
	var uv := PackedVector2Array()
	var cu0 := PackedFloat32Array()
	var cu1 := PackedFloat32Array()
	var cu2 := PackedFloat32Array()
	pv.resize(v.size())
	pn.resize(v.size())
	uv.resize(v.size())
	for i in v.size():
		var p := to * v[i]
		var q := (to.basis * nrm[i]).normalized()
		pv[i] = p
		pn[i] = q
		var face := 1.0 if absf(q.x) > 0.5 else (2.0 if absf(q.y) > 0.5 else 0.0)
		uv[i] = Vector2(p.y, p.z) if face == 1.0 else (Vector2(p.x, p.z) if face == 2.0 else Vector2(p.x, p.y))
		cu0.append_array([seed, clampf(p.x / maxf(c1.x, 0.001), 0.0, 1.0), clampf(p.y / maxf(c1.y * 0.5, 0.001), -1.0, 1.0), face])
		cu1.append_array([c1.x, c1.y, c1.z, c1.w])
		cu2.append_array([c2.x, c2.y, c2.z, role + 10.0])
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = pv
	out[Mesh.ARRAY_NORMAL] = pn
	out[Mesh.ARRAY_TEX_UV] = uv
	out[Mesh.ARRAY_CUSTOM0] = cu0
	out[Mesh.ARRAY_CUSTOM1] = cu1
	out[Mesh.ARRAY_CUSTOM2] = cu2
	out[Mesh.ARRAY_INDEX] = arrays[Mesh.ARRAY_INDEX]
	return out


const INNER_FORMAT := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) \
		| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) \
		| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT)


## The axes of a box longest first.
static func _order(s: Vector3) -> Array:
	var order := [0, 1, 2]
	order.sort_custom(func(a: int, b: int) -> bool: return s[a] > s[b])
	return order


## A member's box as a board in the library's frame (PropKit.dress_lib's): X its longest side from one end,
## Y the next, Z through it.
static func box_frame(size: Vector3) -> Transform3D:
	var order := _order(size)
	var ex := Vector3.ZERO
	ex[order[0]] = 1.0
	var ey := Vector3.ZERO
	ey[order[1]] = 1.0
	return Transform3D(Basis(ex, ey, ex.cross(ey)), -ex * size[order[0]] * 0.5)


## A library board's own values from its arrays: [seed, CUSTOM1, CUSTOM2], or [] if it hasn't them.
static func board_of(arrays: Array) -> Array:
	if arrays.size() < Mesh.ARRAY_MAX or arrays[Mesh.ARRAY_CUSTOM0] == null or arrays[Mesh.ARRAY_CUSTOM1] == null or arrays[Mesh.ARRAY_CUSTOM2] == null:
		return []
	var c0: PackedFloat32Array = arrays[Mesh.ARRAY_CUSTOM0]
	var c1: PackedFloat32Array = arrays[Mesh.ARRAY_CUSTOM1]
	var c2: PackedFloat32Array = arrays[Mesh.ARRAY_CUSTOM2]
	if c0.size() < 4 or c1.size() < 4 or c2.size() < 4:
		return []
	return [c0[0], Vector4(c1[0], c1[1], c1[2], c1[3]), Vector4(c2[0], c2[1], c2[2], c2[3])]


## Raw wood (a cut, a hole's walls, a torn face) drawn by the library shader from `lib` (a scan_wood
## material: the board's own, or its wood's), `raw_cut` on: the fresh scan in the wood's new colour, its
## grain and end grain, darker deep in the board, `dim` darker still (a crack's own shadow). Shared.
static func raw_material(lib: ShaderMaterial, dim := 0.0) -> ShaderMaterial:
	var key := [lib, snappedf(dim, 0.01)]
	if not _raw.has(key):
		var mat := lib.duplicate() as ShaderMaterial
		mat.set_shader_parameter(&"raw_cut", true)
		mat.set_shader_parameter(&"raw_dim", dim)
		mat.resource_name = "raw_" + lib.resource_name
		_raw[key] = mat
	return _raw[key]


## The library material a member's raw wood is drawn from when it isn't drawn by the library itself:
## its wood's nearest entry, new.
static func lib_for(wood: StringName) -> ShaderMaterial:
	var s := String(wood)
	var entry := "common_pine_lap"
	if s.contains("walnut") or s == "dark_trim" or s.contains("dark"):
		entry = "furniture_walnut"
	elif s.contains("oak"):
		entry = "furniture_oak"
	elif s.contains("cherry"):
		entry = "fine_cherry_tg"
	elif s.contains("mahogany"):
		entry = "fine_mahogany_tg"
	elif s.contains("cottonwood"):
		entry = "rough_cottonwood_boards"
	elif s.contains("fir") or s == "framing":
		entry = "common_fir_drop"
	return PropKit.lib_material("lib:%s/new" % entry)
