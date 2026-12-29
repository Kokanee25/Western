extends RefCounted
## The saloon stretch of Main Street. Reuse the drawn terrain's triangles,
## including their diagonal and any gaps left for excavated tiles.
const STREET := Rect2(0, -8, 36, 16)
const DIVISIONS := 32


static func enable(material: ShaderMaterial) -> void:
	material.set_meta(&"refine_ground", refine)
	material.set_shader_parameter(&"occidental_relief", true)


static func refine(arrays: Array, centre: Vector3, nx: int, nz: int) -> void:
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var start := Vector2(centre.x + v[0].x, centre.z + v[0].z)
	var step := v[1].x - v[0].x
	if not STREET.intersects(Rect2(start, Vector2(nx, nz) * step)):
		return
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var count := (nx + 1) * (nz + 1)
	var keep := PackedInt32Array()
	var cells := {}
	# Both top and skirt use six indices per quad. Leave skirts alone.
	for k in range(0, idx.size(), 6):
		var a := idx[k]
		if idx[k + 4] < count and idx[k + 2] == a + nx + 1:
			var p := centre + v[a]
			if STREET.has_point(Vector2(p.x, p.z) + Vector2.ONE * step * 0.5):
				cells[a] = true
				continue
		for j in 6:
			keep.append(idx[k + j])
	if cells.is_empty():
		return
	var n: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var c: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var uv := PackedVector2Array()
	uv.resize(v.size())
	for a: int in cells:
		var b := a + 1
		var d := a + nx + 1
		var e := d + 1
		var base := v.size()
		# UV.x releases the new vertices to the displacement shader. Pin
		# the boundary to the old surface, including edges beside a dig.
		var left := not cells.has(a - 1)
		var right := not cells.has(b)
		var front := not cells.has(a - nx - 1)
		var back := not cells.has(d)
		# The cell diagonally across an excavated corner must also
		# taper along its two shared edges to meet its neighbours.
		var nw := not left and not front and not cells.has(a - nx - 2)
		var ne := not right and not front and not cells.has(a - nx)
		var sw := not left and not back and not cells.has(d - 1)
		var se := not right and not back and not cells.has(e)
		for j in DIVISIONS + 1:
			var t := float(j) / DIVISIONS
			for i in DIVISIONS + 1:
				var s := float(i) / DIVISIONS
				var f := maxf(0.0, s + t - 1.0)
				v.append(v[a] * (1.0 - s - t + f) + v[b] * (s - f) + v[d] * (t - f) + v[e] * f)
				n.append(n[a].lerp(n[b], s).lerp(n[d].lerp(n[e], s), t).normalized())
				c.append(c[a].lerp(c[b], s).lerp(c[d].lerp(c[e], s), t))
				var edge := minf(s if left else 1.0, 1.0 - s if right else 1.0)
				edge = minf(edge, minf(t if front else 1.0, 1.0 - t if back else 1.0))
				if nw:
					edge = minf(edge, maxf(s, t))
				if ne:
					edge = minf(edge, maxf(1.0 - s, t))
				if sw:
					edge = minf(edge, maxf(s, 1.0 - t))
				if se:
					edge = minf(edge, maxf(1.0 - s, 1.0 - t))
				uv.append(Vector2(smoothstep(0.0, 0.24, edge), 0))
				if i < DIVISIONS and j < DIVISIONS:
					var k := base + j * (DIVISIONS + 1) + i
					var next := k + DIVISIONS + 1
					keep.append(k)
					keep.append(k + 1)
					keep.append(next)
					keep.append(k + 1)
					keep.append(next + 1)
					keep.append(next)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_COLOR] = c
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = keep
